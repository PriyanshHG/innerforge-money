import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/data/db.dart';
import 'package:innerforge_money/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Runs the real SQLite layer through FFI.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  final db = Db.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('innerforge_test');
    await db.close();
    await db.openTestDb('${tmp.path}/test.db');
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  test('seeds 3 accounts and 13 categories', () async {
    expect(await db.getAccounts(), hasLength(3));
    final cats = await db.getCategories();
    expect(cats.where((c) => c.type == TxnType.expense), hasLength(8));
    expect(cats.where((c) => c.type == TxnType.income), hasLength(4));
    expect(cats.where((c) => c.type == TxnType.transfer), hasLength(1));
  });

  test('balance = opening + income - expense', () async {
    final accs = await db.getAccounts();
    final cash = accs.firstWhere((a) => a.name == 'Cash');
    await db.updateAccount(cash.copyWith(openingBalance: 1000));
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    final salary = cats.firstWhere((c) => c.name == 'Salary');

    await db.insertTxn(Txn(
        type: TxnType.expense, amount: 250, date: DateTime.now(),
        categoryId: food.id!, accountId: cash.id!));
    await db.insertTxn(Txn(
        type: TxnType.income, amount: 500, date: DateTime.now(),
        categoryId: salary.id!, accountId: cash.id!));

    expect((await db.accountBalances())[cash.id], 1250);
  });

  test('transfer moves money but is not income/expense', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final tc = cats.firstWhere((c) => c.type == TxnType.transfer);
    await db.insertTxn(Txn(
        type: TxnType.transfer, amount: 700, date: DateTime.now(),
        categoryId: tc.id!, accountId: accs[0].id!, toAccountId: accs[1].id));

    final b = await db.accountBalances();
    expect(b[accs[0].id], -700);
    expect(b[accs[1].id], 700);
    expect(await db.totalBalance(), 0);

    final t = await db.periodTotals(
        DateTime.now().subtract(const Duration(days: 1)),
        DateTime.now().add(const Duration(days: 1)));
    expect(t.income, 0);
    expect(t.expense, 0);
  });

  test('daily calendar totals do not treat transfers as expenses', () async {
    final accounts = await db.getAccounts();
    final categories = await db.getCategories();
    final food = categories.firstWhere((c) => c.name == 'Food');
    final salary = categories.firstWhere((c) => c.name == 'Salary');
    final transfer = categories.firstWhere((c) => c.type == TxnType.transfer);
    final now = DateTime.now();
    final transactionDate = DateTime(now.year, now.month, 15, 12);

    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 125,
      date: transactionDate,
      categoryId: food.id!,
      accountId: accounts[0].id!,
    ));
    await db.insertTxn(Txn(
      type: TxnType.income,
      amount: 600,
      date: transactionDate,
      categoryId: salary.id!,
      accountId: accounts[0].id!,
    ));
    await db.insertTxn(Txn(
      type: TxnType.transfer,
      amount: 300,
      date: transactionDate,
      categoryId: transfer.id!,
      accountId: accounts[0].id!,
      toAccountId: accounts[1].id!,
    ));

    final daily = await db.dailyTotals(transactionDate);
    expect(daily[15]?.income, 600);
    expect(daily[15]?.expense, 125);

    final period = await db.periodTotals(
      DateTime(now.year, now.month, 1),
      DateTime(now.year, now.month + 1, 1)
          .subtract(const Duration(milliseconds: 1)),
    );
    expect(period.income, 600);
    expect(period.expense, 125);

    final monthly = await db.monthlySeries(1);
    expect(monthly.single.income, 600);
    expect(monthly.single.expense, 125);
  });

  test('budget spend counts expenses only', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    final salary = cats.firstWhere((c) => c.name == 'Salary');
    final transfer = cats.firstWhere((c) => c.type == TxnType.transfer);
    final now = DateTime.now();
    await db.insertTxn(Txn(type: TxnType.expense, amount: 400, date: now,
        categoryId: food.id!, accountId: accs.first.id!));
    await db.insertTxn(Txn(type: TxnType.income, amount: 9000, date: now,
        categoryId: salary.id!, accountId: accs.first.id!));
    await db.insertTxn(Txn(
      type: TxnType.transfer,
      amount: 1200,
      date: now,
      categoryId: transfer.id!,
      accountId: accs[0].id!,
      toAccountId: accs[1].id!,
    ));

    final spent = await db.spentPerCategory(
        DateTime(now.year, now.month, 1),
        DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1)));
    expect(spent[food.id], 400);
    expect(spent[salary.id], isNull);
  });

  test('filters by type, account, category and note', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    final fun = cats.firstWhere((c) => c.name == 'Fun');
    final now = DateTime.now();
    await db.insertTxn(Txn(type: TxnType.expense, amount: 100, date: now,
        categoryId: food.id!, accountId: accs[0].id!, note: 'chai with arjun'));
    await db.insertTxn(Txn(type: TxnType.expense, amount: 200, date: now,
        categoryId: fun.id!, accountId: accs[1].id!, note: 'movie'));

    expect(await db.getTxns(type: TxnType.expense), hasLength(2));
    expect(await db.getTxns(accountId: accs[1].id), hasLength(1));
    expect(await db.getTxns(categoryId: food.id), hasLength(1));
    expect(await db.getTxns(search: 'arjun'), hasLength(1));
    expect(await db.getTxns(search: 'zzz'), isEmpty);
  });

  test('monthly series fills empty months', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final salary = cats.firstWhere((c) => c.name == 'Salary');
    final now = DateTime.now();
    await db.insertTxn(Txn(type: TxnType.income, amount: 5000,
        date: DateTime(now.year, now.month, 5),
        categoryId: salary.id!, accountId: accs.first.id!));

    final series = await db.monthlySeries(6);
    expect(series, hasLength(6));
    expect(series.last.income, 5000);
  });

  test('backup export -> restore preserves ids and records', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    await db.insertTxn(Txn(type: TxnType.expense, amount: 321.5,
        date: DateTime.now(), categoryId: food.id!, accountId: accs.first.id!,
        note: 'round trip'));

    final json = jsonEncode({
      'app': 'InnerForge Money',
      'schema': 1,
      'accounts': (await db.getAccounts()).map((a) => a.toMap()).toList(),
      'categories': (await db.getCategories()).map((c) => c.toMap()).toList(),
      'txns': (await db.getTxns()).map((t) => t.toMap()).toList(),
    });

    final counts = await db.restoreBackup(json);
    expect(counts.txns, 1);
    final after = await db.getTxns();
    expect(after.single.amount, 321.5);
    expect(after.single.note, 'round trip');
    expect(await db.getAccounts(), hasLength(3));
  });

  test('restore rejects a foreign file', () async {
    expect(() => db.restoreBackup('{"app":"Nope"}'),
        throwsA(isA<FormatException>()));
  });

  test('csv escapes quotes', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    await db.insertTxn(Txn(type: TxnType.expense, amount: 99, date: DateTime.now(),
        categoryId: food.id!, accountId: accs.first.id!, note: 'say "hi"'));
    final csv = await db.exportCsv(
      accountNames: {for (final a in accs) a.id!: a.name},
      categoryNames: {for (final c in cats) c.id!: c.name},
    );
    expect(csv.split('\n').first, 'date,type,amount,category,account,note');
    expect(csv, contains('""hi""'));
  });

  test('deleting a used account archives it', () async {
    final accs = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    await db.insertTxn(Txn(type: TxnType.expense, amount: 50, date: DateTime.now(),
        categoryId: food.id!, accountId: accs.first.id!));

    expect(await db.deleteOrDeactivateAccount(accs.first.id!), isFalse);
    final after = await db.getAccounts();
    expect(after.first.active, isFalse);
    expect(await db.getTxns(), hasLength(1));
  });

  test('account used only as a transfer destination is archived', () async {
    final accounts = await db.getAccounts();
    final transferCategory = (await db.getCategories())
        .firstWhere((category) => category.type == TxnType.transfer);
    await db.insertTxn(Txn(
      type: TxnType.transfer,
      amount: 700,
      date: DateTime.now(),
      categoryId: transferCategory.id!,
      accountId: accounts[0].id!,
      toAccountId: accounts[1].id!,
    ));

    expect(await db.deleteOrDeactivateAccount(accounts[1].id!), isFalse);
    final archived = (await db.getAccounts())
        .firstWhere((account) => account.id == accounts[1].id);
    expect(archived.active, isFalse);
    expect((await db.accountBalances())[accounts[1].id], 700);
    expect(await db.totalBalance(), 0);
    expect(await db.getTxns(accountId: accounts[1].id), hasLength(1));
  });

  test('passcode hash is salted and deterministic', () async {
    final salt = db.newSalt();
    final h = db.hashPin('4821', salt);
    expect(h, db.hashPin('4821', salt));
    expect(h == db.hashPin('1234', salt), isFalse);
    expect(db.hashPin('4821', 'other'), isNot(h));
  });
}
