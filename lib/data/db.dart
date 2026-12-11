import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models.dart';

/// Everything persistent lives in one SQLite file (`innerforge.db`).
/// Nothing is sent to any server — the app is fully offline.
class Db {
  Db._();
  static final Db instance = Db._();

  Database? _db;

  static const _settingsKeys = <String>[
    'currency_symbol',
    'decimals',
    'theme_index',
    'passcode_enabled',
    'passcode_hash',
    'pin_salt',
    'first_day_of_week',
    'seed_done',
    'bazaar_done',
  ];

  /// Overridable so tests can point at a temp directory under ffv.
  String dbFileName = 'innerforge.db';

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, dbFileName),
      version: 1,
      onCreate: _create,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
    );
    return _db!;
  }

  /// Test hook: use a throwaway DB instead of the app's real one.
  @visibleForTesting
  Future<void> openTestDb(String path) async {
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: _create,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
    );
  }

  @visibleForTesting
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> _create(Database d, int version) async {
    await d.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT 'wallet',
        opening_balance REAL NOT NULL DEFAULT 0,
        active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await d.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT 'category',
        color_hex TEXT NOT NULL DEFAULT '#5B8DEF',
        type TEXT NOT NULL DEFAULT 'expense',
        budget REAL,
        active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await d.execute('''
      CREATE TABLE txns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        date INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        account_id INTEGER NOT NULL,
        to_account_id INTEGER,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE RESTRICT,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
      )
    ''');
    await d.execute('CREATE INDEX idx_txns_date ON txns (date)');
    await d.execute('CREATE INDEX idx_txns_cat ON txns (category_id)');
    await d.execute('CREATE INDEX idx_txns_acc ON txns (account_id)');
    await d.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await _seedDefaults(d);
  }

  Future<void> _seedDefaults(Database d) async {
    const accounts = [
      ('Cash', 'cash', 0, 0),
      ('Bank', 'bank', 0, 1),
      ('Card', 'card', 0, 2),
    ];
    for (final a in accounts) {
      await d.insert('accounts', {
        'name': a.$1,
        'icon': a.$2,
        'opening_balance': a.$3,
        'sort_order': a.$4,
      });
    }

    const expenseCats = [
      ('Food', 'food', '#F2994A'),
      ('Transport', 'transport', '#2D9CDB'),
      ('Shopping', 'shopping', '#BB6BD9'),
      ('Bills', 'bills', '#EB5757'),
      ('Health', 'health', '#27AE60'),
      ('Fun', 'fun', '#F2C94C'),
      ('Rent', 'home', '#6FCF97'),
      ('Other', 'category', '#828282'),
    ];
    const incomeCats = [
      ('Salary', 'salary', '#27AE60'),
      ('Business', 'business', '#2D9CDB'),
      ('Gift', 'gift', '#BB6BD9'),
      ('Other income', 'category', '#828282'),
    ];
    const transferCat = [('Transfer', 'transfer', '#828282')];

    var order = 0;
    for (final c in [...expenseCats, ...incomeCats, ...transferCat]) {
      final type = order < expenseCats.length
          ? 'expense'
          : order < expenseCats.length + incomeCats.length
              ? 'income'
              : 'transfer';
      await d.insert('categories', {
        'name': c.$1,
        'icon': c.$2,
        'color_hex': c.$3,
        'type': type,
        'sort_order': order,
      });
      order++;
    }

    await d.insert('settings', {
      'key': 'currency_symbol',
      'value': '₹',
    });
    await d.insert('settings', {'key': 'decimals', 'value': '2'});
    await d.insert('settings', {'key': 'theme_index', 'value': '0'});
    await d.insert('settings', {'key': 'passcode_enabled', 'value': '0'});
    await d.insert('settings', {'key': 'passcode_hash', 'value': ''});
    await d.insert('settings', {'key': 'pin_salt', 'value': ''});
    await d.insert('settings', {'key': 'first_day_of_week', 'value': '1'});
    await d.insert('settings', {'key': 'seed_done', 'value': '1'});
    await d.insert('settings', {'key': 'bazaar_done', 'value': '0'});
  }

  // ---------------------------------------------------------------- accounts

  Future<List<Account>> getAccounts({bool onlyActive = false}) async {
    final d = await db;
    final rows = await d.query(
      'accounts',
      where: onlyActive ? 'active = 1' : null,
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(Account.fromMap).toList();
  }

  Future<int> insertAccount(Account a) async {
    final d = await db;
    return d.insert('accounts', a.toMap());
  }

  Future<void> updateAccount(Account a) async {
    final d = await db;
    await d.update('accounts', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
  }

  /// Deletes only when the account has no transactions, otherwise deactivates.
  Future<bool> deleteOrDeactivateAccount(int id) async {
    final d = await db;
    final used = Sqflite.firstIntValue(await d.rawQuery(
          'SELECT COUNT(*) FROM txns WHERE account_id = ? OR to_account_id = ?',
          [id, id],
        )) ??
        0;
    if (used > 0) {
      await d.update('accounts', {'active': 0}, where: 'id = ?', whereArgs: [id]);
      return false;
    }
    await d.delete('accounts', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  // -------------------------------------------------------------- categories

  Future<List<TxCategory>> getCategories({
    TxnType? type,
    bool onlyActive = false,
  }) async {
    final d = await db;
    final where = <String>[];
    final args = <Object?>[];
    if (type != null) {
      where.add('type = ?');
      args.add(txnTypeToString(type));
    }
    if (onlyActive) where.add('active = 1');
    final rows = await d.query(
      'categories',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(TxCategory.fromMap).toList();
  }

  Future<int> insertCategory(TxCategory c) async {
    final d = await db;
    return d.insert('categories', c.toMap());
  }

  Future<void> updateCategory(TxCategory c) async {
    final d = await db;
    await d.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<bool> deleteOrDeactivateCategory(int id) async {
    final d = await db;
    final used = Sqflite.firstIntValue(await d.rawQuery(
          'SELECT COUNT(*) FROM txns WHERE category_id = ?',
          [id],
        )) ??
        0;
    if (used > 0) {
      await d.update('categories', {'active': 0}, where: 'id = ?', whereArgs: [id]);
      return false;
    }
    await d.delete('categories', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  // -------------------------------------------------------------- txns

  Future<int> insertTxn(Txn t) async {
    final d = await db;
    return d.insert('txns', t.toMap());
  }

  Future<void> updateTxn(Txn t) async {
    final d = await db;
    await d.update('txns', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }

  Future<void> deleteTxn(int id) async {
    final d = await db;
    await d.delete('txns', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Txn>> getTxns({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? categoryId,
    TxnType? type,
    String? search,
    int? limit,
  }) async {
    final d = await db;
    final where = <String>[];
    final args = <Object?>[];
    if (from != null) {
      where.add('date >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where.add('date <= ?');
      args.add(to.millisecondsSinceEpoch);
    }
    if (accountId != null) {
      where.add('(account_id = ? OR to_account_id = ?)');
      args.addAll([accountId, accountId]);
    }
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    if (type != null) {
      where.add('type = ?');
      args.add(txnTypeToString(type));
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('note LIKE ?');
      args.add('%${search.trim()}%');
    }
    final rows = await d.query(
      'txns',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC, id DESC',
      limit: limit,
    );
    return rows.map(Txn.fromMap).toList();
  }

  // -------------------------------------------------------------- balances

  /// Balance per account = opening balance + income - expense ± transfers.
  Future<Map<int, double>> accountBalances({DateTime? upto}) async {
    final d = await db;
    final accounts = await getAccounts();
    final uptoMs = upto?.millisecondsSinceEpoch;
    final result = <int, double>{
      for (final a in accounts) a.id!: a.openingBalance,
    };

    final rows = await d.query(
      'txns',
      where: uptoMs == null ? null : 'date <= ?',
      whereArgs: uptoMs == null ? null : [uptoMs],
    );

    for (final row in rows) {
      final t = Txn.fromMap(row);
      switch (t.type) {
        case TxnType.income:
          result[t.accountId] = (result[t.accountId] ?? 0) + t.amount;
          break;
        case TxnType.expense:
          result[t.accountId] = (result[t.accountId] ?? 0) - t.amount;
          break;
        case TxnType.transfer:
          result[t.accountId] = (result[t.accountId] ?? 0) - t.amount;
          if (t.toAccountId != null) {
            result[t.toAccountId!] =
                (result[t.toAccountId!] ?? 0) + t.amount;
          }
          break;
      }
    }
    return result;
  }

  Future<double> totalBalance() async {
    final b = await accountBalances();
    return b.values.fold<double>(0, (a, c) => a + c);
  }

  /// Income & expense totals inside [from, to].
  Future<({double income, double expense})> periodTotals(
    DateTime from,
    DateTime to,
  ) async {
    final d = await db;
    final rows = await d.rawQuery(
      '''
      SELECT type, SUM(amount) AS total FROM txns
      WHERE date >= ? AND date <= ? AND type IN ('income', 'expense')
      GROUP BY type
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    var income = 0.0;
    var expense = 0.0;
    for (final r in rows) {
      if (r['type'] == 'income') {
        income = (r['total'] as num?)?.toDouble() ?? 0;
      } else if (r['type'] == 'expense') {
        expense = (r['total'] as num?)?.toDouble() ?? 0;
      }
    }
    return (income: income, expense: expense);
  }

  /// Spent per category inside a date range. Keyed by category id.
  Future<Map<int, double>> spentPerCategory(DateTime from, DateTime to) async {
    final d = await db;
    final rows = await d.rawQuery(
      '''
      SELECT category_id, SUM(amount) AS total FROM txns
      WHERE type = 'expense' AND date >= ? AND date <= ?
      GROUP BY category_id
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return {
      for (final r in rows)
        r['category_id'] as int: (r['total'] as num).toDouble(),
    };
  }

  /// Monthly income/expense series for the last [months] months.
  Future<List<({DateTime month, double income, double expense})>>
      monthlySeries(int months) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - (months - 1), 1);
    final d = await db;
    final rows = await d.rawQuery(
      '''
      SELECT strftime('%Y-%m', date / 1000, 'unixepoch', 'localtime') AS ym,
             type, SUM(amount) AS total
      FROM txns
      WHERE date >= ? AND type IN ('income', 'expense')
      GROUP BY ym, type
      ''',
      [start.millisecondsSinceEpoch],
    );

    final bucket = <String, ({double income, double expense})>{};
    for (final r in rows) {
      final key = r['ym'] as String;
      final cur = bucket[key] ?? (income: 0.0, expense: 0.0);
      if (r['type'] == 'income') {
        bucket[key] = (
          income: cur.income + (r['total'] as num).toDouble(),
          expense: cur.expense,
        );
      } else {
        bucket[key] = (
          income: cur.income,
          expense: cur.expense + (r['total'] as num).toDouble(),
        );
      }
    }

    final out = <({DateTime month, double income, double expense})>[];
    for (var i = months - 1; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      final key = '${m.year.toString().padLeft(4, '0')}-'
          '${m.month.toString().padLeft(2, '0')}';
      final v = bucket[key] ?? (income: 0.0, expense: 0.0);
      out.add((month: m, income: v.income, expense: v.expense));
    }
    return out;
  }

  /// Daily totals for a single month — used by the calendar heat view.
  Future<Map<int, ({double income, double expense})>> dailyTotals(
    DateTime month,
  ) async {
    final d = await db;
    final from = DateTime(month.year, month.month, 1);
    final to = DateTime(month.year, month.month + 1, 1)
        .subtract(const Duration(milliseconds: 1));
    final rows = await d.rawQuery(
      '''
      SELECT strftime('%d', date / 1000, 'unixepoch', 'localtime') AS dd,
             type, SUM(amount) AS total
      FROM txns
      WHERE date BETWEEN ? AND ? AND type IN ('income', 'expense')
      GROUP BY dd, type
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    final out = <int, ({double income, double expense})>{};
    for (final r in rows) {
      final day = int.parse(r['dd'] as String);
      final cur = out[day] ?? (income: 0.0, expense: 0.0);
      final v = (r['total'] as num).toDouble();
      out[day] = r['type'] == 'income'
          ? (income: cur.income + v, expense: cur.expense)
          : (income: cur.income, expense: cur.expense + v);
    }
    return out;
  }

  // -------------------------------------------------------------- settings

  Future<AppSettings> getSettings() async {
    final d = await db;
    final rows = await d.query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};

    return AppSettings(
      currencySymbol: map['currency_symbol'] ?? '₹',
      decimals: int.tryParse(map['decimals'] ?? '2') ?? 2,
      themeIndex: int.tryParse(map['theme_index'] ?? '0') ?? 0,
      passcodeEnabled: map['passcode_enabled'] == '1',
      passcodeHash: map['passcode_hash'] ?? '',
      pinSalt: map['pin_salt'] ?? '',
      firstDayOfWeek: int.tryParse(map['first_day_of_week'] ?? '1') ?? 1,
      seedDone: map['seed_done'] == '1',
      bazaarDone: map['bazaar_done'] == '1',
    );
  }

  Future<void> setSetting(String key, String value) async {
    assert(_settingsKeys.contains(key), 'Unknown settings key: $key');
    final d = await db;
    await d.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // -------------------------------------------------------------- passcode

  String hashPin(String pin, String salt) {
    return sha256.convert(utf8.encode('$salt::$pin')).toString();
  }

  String newSalt() {
    return DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  }

  // -------------------------------------------------------------- backup

  /// Writes a portable JSON snapshot and returns its path.
  Future<File> exportBackup() async {
    final payload = <String, Object?>{
      'app': 'InnerForge Money',
      'schema': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'accounts': (await getAccounts()).map((a) => a.toMap()).toList(),
      'categories': (await getCategories()).map((c) => c.toMap()).toList(),
      'txns': (await getTxns()).map((t) => t.toMap()).toList(),
    };
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'innerforge-backup-$stamp.json'));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    return file;
  }

  /// Restores from a JSON snapshot produced by [exportBackup].
  /// Wipes existing rows first. Returns counts of restored rows.
  Future<({int accounts, int categories, int txns})> restoreBackup(
    String jsonString,
  ) async {
    final data = jsonDecode(jsonString) as Map<String, Object?>;
    if (data['app'] != 'InnerForge Money' && data['app'] != 'MyMoney Pro') {
      throw const FormatException(
        'Yeh file InnerForge Money ka backup nahi lagta.',
      );
    }
    final accounts = (data['accounts'] as List?) ?? const [];
    final categories = (data['categories'] as List?) ?? const [];
    final txns = (data['txns'] as List?) ?? const [];

    final d = await db;
    await d.transaction((tx) async {
      await tx.delete('txns');
      await tx.delete('accounts');
      await tx.delete('categories');

      // Original ids are preserved: transactions reference accounts and
      // categories by id, so reassigning them would orphan every record.
      for (final raw in accounts) {
        await tx.insert('accounts', Map<String, Object?>.from(raw as Map));
      }
      for (final raw in categories) {
        await tx.insert('categories', Map<String, Object?>.from(raw as Map));
      }
      for (final raw in txns) {
        await tx.insert('txns', Map<String, Object?>.from(raw as Map));
      }
    });

    return (
      accounts: accounts.length,
      categories: categories.length,
      txns: txns.length,
    );
  }

  /// CSV export of all transactions, for spreadsheet users.
  Future<String> exportCsv({
    required Map<int, String> accountNames,
    required Map<int, String> categoryNames,
  }) async {
    final rows = await getTxns();
    final buf = StringBuffer('date,type,amount,category,account,note\n');
    for (final t in rows) {
      final note = t.note.replaceAll('"', '""');
      buf.writeln(
        '${t.date.toIso8601String().split('T').first},'
        '${t.type.name},'
        '${t.amount},'
        '"${categoryNames[t.categoryId] ?? ''}",'
        '"${accountNames[t.accountId] ?? ''}",'
        '"$note"',
      );
    }
    return buf.toString();
  }

  Future<void> wipeAll() async {
    final d = await db;
    await d.transaction((tx) async {
      await tx.delete('txns');
      await tx.delete('accounts');
      await tx.delete('categories');
    });
  }
}
