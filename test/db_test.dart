import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/data/db.dart';
import 'package:innerforge_money/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// These tests run the real SQLite layer (via FFI) so the balance maths,
/// budgets, filters and backup round-trip are verified against a database,
/// not mocks.
void main() {
  late Directory tmp;
  final db = Db.instance;

  setUpAll(() async {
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

  test('seeds default accounts and categories exactly once', () async {
    final accounts = await db.getAccounts();
    final categories = await db.getCategories();
    expect(accounts.length, 3);
    expect(categories.where((c) => c.type == TxnType.expense).length, 8);
    expect(categories.where((c) => c.type == TxnType.income).length, 4);
    expect(categories.where((c) => c.type == TxnType.transfer).length, 1);
  });

  test('balance = opening + income - expense, per account', () async {
    final accounts = await db.getAccounts();
    final cash = accounts.firstWhere((a) => a.name == 'Cash');
    final bank = accounts.firstWhere((a) => a.name == 'Bank');
    await db.updateAccount(cash.copyWith(openingBalance: 1000));

    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    final salary = cats.firstWhere((c) => c.name == 'Salary');

    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 250,
      date: DateTime.now(),
      categoryId: food.id!,
      accountId: cash.id!,
    ));
    await db.insertTxn(Txn(
      type: TxnType.income,
      amount: 500,
      date: DateTime.now(),
      categoryId: salary.id!,
      accountId: cash.id!,
    ));

    final balances = await db.accountBalances();
    expect(balances[cash.id], 1250);
    expect(balances[bank.id], 0);
  });

  test('transfer moves money without changing income or expense totals',
      () async {
    final accounts = await db.getAccounts();
    final cash = accounts.firstWhere((a) => a.name == 'Cash');
    final bank = accounts.firstWhere((a) => a.name == 'Bank');
    final cats = await db.getCategories();
    final transferCat = cats.firstWhere((c) => c.type == TxnType.transfer);

    await db.insertTxn(Txn(
      type: TxnType.transfer,
      amount: 700,
      date: DateTime.now(),
      categoryId: transferCat.id!,
      accountId: cash.id!,
      toAccountId: bank.id,
    ));

    final balances = await db.accountBalances();
    expect(balances[cash.id], -700);
    expect(balances[bank.id], 700);

    final totals = await db.periodTotals(
      DateTime.now().subtract(const Duration(days: 1)),
      DateTime.now().add(const Duration(days: 1)),
    );
    expect(totals.income, 0);
    expect(totals.expense, 0);
  });

  test('budget spend only counts expenses, not income', () async {
    final accounts = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    final salary = cats.firstWhere((c) => c.name == 'Salary');
    final now = DateTime.now();

    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 400,
      date: now,
      categoryId: food.id!,
      accountId: accounts.first.id!,
    ));
    await db.insertTxn(Txn(
      type: TxnType.income,
      amount: 9000,
      date: now,
      categoryId: salary.id!,
      accountId: accounts.first.id!,
    ));

    final spent = await db.spentPerCategory(
      DateTime(now.year, now.month, 1),
      DateTime(now.year, now.month + 1, 1)
          .subtract(const Duration(milliseconds: 1)),
    );
    expect(spent[food.id], 400);
    expect(spent[salary.id], isNull);
  });

  test('filters: type, account, category and free-text note search', () async {
    final accounts = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    final fun = cats.firstWhere((c) => c.name == 'Fun');
    final now = DateTime.now();

    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 100,
      date: now,
      categoryId: food.id!,
      accountId: accounts.first.id!,
      note: 'chai with arjun',
    ));
    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 200,
      date: now,
      categoryId: fun.id!,
      accountId: accounts[1].id!,
      note: 'movie',
    ));

    expect((await db.getTxns(type: TxnType.expense)).length, 2);
    expect((await db.getTxns(accountId: accounts[1].id)).length, 1);
    expect((await db.getTxns(categoryId: food.id)).single.amount, 100);
    expect((await db.getTxns(search: 'arjun')).single.note, contains('chai'));
    expect((await db.getTxns(search: 'nothing')).length, 0);
  });

  test('monthly series buckets by month and fills empty months', () async {
    final accounts = await db.getAccounts();
    final cats = await db.getCategories();
    final salary = cats.firstWhere((c) => c.name == 'Salary');
    final now = DateTime.now();

    await db.insertTxn(Txn(
      type: TxnType.income,
      amount: 5000,
      date: DateTime(now.year, now.month, 5),
      categoryId: salary.id!,
      accountId: accounts.first.id!,
    ));

    final series = await db.monthlySeries(6);
    expect(series.length, 6);
    expect(series.last.income, 5000);
    expect(series.first.month.month, DateTime(now.year, now.month - 5).month);
  });

  test('backup export -> restore round-trips every record', () async {
    final accounts = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 321.5,
      date: DateTime.now(),
      categoryId: food.id!,
      accountId: accounts.first.id!,
      note: 'round trip',
    ));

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
    expect((await db.getAccounts()).length, 3);
  });

  test('restore rejects a foreign file', () async {
    expect(
      () => db.restoreBackup('{"app":"SomethingElse"}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('csv export escapes quotes and includes every column', () async {
    final accounts = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 99,
      date: DateTime.now(),
      categoryId: food.id!,
      accountId: accounts.first.id!,
      note: 'say "hi"',
    ));
    final csv = await db.exportCsv(
      accountNames: {for (final a in await db.getAccounts()) a.id!: a.name},
      categoryNames: {for (final c in await db.getCategories()) c.id!: c.name},
    );
    expect(csv.split('\n').first, 'date,type,amount,category,account,note');
    expect(csv, contains('""hi""'));
    expect(csv, contains('Food'));
  });

  test('deleting a used account archives instead of destroying history',
      () async {
    final accounts = await db.getAccounts();
    final cats = await db.getCategories();
    final food = cats.firstWhere((c) => c.name == 'Food');
    await db.insertTxn(Txn(
      type: TxnType.expense,
      amount: 50,
      date: DateTime.now(),
      categoryId: food.id!,
      accountId: accounts.first.id!,
    ));
    final removed = await db.deleteOrDeactivateAccount(accounts.first.id!);
    expect(removed, isFalse);
    final after = await db.getAccounts();
    expect(after.first.active, isFalse);
    expect(await db.getTxns(), hasLength(1));
  });

  test('passcode hash verifies the right pin only', () async {
    final salt = db.newSalt();
    final hash = db.hashPin('4821', salt);
    expect(hash, db.hashPin('4821', salt));
    expect(hash == db.hashPin('1234', salt), isFalse);
    expect(db.hashPin('4821', 'other-salt') == hash, isFalse);
  });
}
