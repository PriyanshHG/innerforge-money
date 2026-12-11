import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/data/db.dart';
import 'package:innerforge_money/models.dart';
import 'package:innerforge_money/screens/analysis_screen.dart';
import 'package:innerforge_money/screens/shell.dart';
import 'package:innerforge_money/screens/txn_editor.dart';
import 'package:innerforge_money/state.dart';
import 'package:innerforge_money/theme/theme.dart';
import 'package:innerforge_money/widgets/bazaar.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Boots the real widget tree against a real SQLite file and drives the UI the
/// way a user would. `tester.runAsync` is used wherever real IO is involved.
void main() {
  late Directory tmp;
  late AppState state;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('innerforge_widget');
    await Db.instance.close();
    await Db.instance.openTestDb('${tmp.path}/test.db');
    state = AppState();
    await state.init();
  });

  tearDown(() async {
    await Db.instance.close();
    await tmp.delete(recursive: true);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: buildTheme(0), home: const AppShell()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('home shell renders the red-black header and empty month',
      (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);
      expect(find.text('INNERFORGE'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.startsWith(
                'assets/brand/',
              ),
        ),
        findsWidgets,
        reason: 'The home header should show the InnerForge brand artwork.',
      );
      expect(find.text('Money, in focus.'), findsOneWidget);
      expect(find.text('No records this month'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        find.byType(FloatingActionButton),
        findsOneWidget,
        reason: 'Home owns its add action; the shell must not add a duplicate.',
      );
    });
  });

  testWidgets('account picker action stays above the bottom system inset',
      (tester) async {
    const bottomInset = 32.0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(bottom: bottomInset),
            viewPadding: EdgeInsets.only(bottom: bottomInset),
          ),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AccountPickerSheet(onDone: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final screenHeight = tester.getSize(find.byType(Scaffold)).height;
    final buttonBottom = tester.getRect(find.byType(FilledButton)).bottom;
    expect(buttonBottom, lessThanOrEqualTo(screenHeight - bottomInset));
  });

  testWidgets('Expenses tab shows expense records with a daily total',
      (tester) async {
    await tester.runAsync(() async {
      await state.completeBazaarSetup();
      final accounts = state.activeAccounts;
      final categories = state.categories;
      final food = categories.firstWhere((c) => c.name == 'Food');
      final salary = categories.firstWhere((c) => c.name == 'Salary');
      final transfer = categories.firstWhere((c) => c.type == TxnType.transfer);
      final now = DateTime.now();

      await state.saveTxn(Txn(
        type: TxnType.expense,
        amount: 110,
        date: now,
        categoryId: food.id!,
        accountId: accounts[0].id!,
        note: 'rent payment',
      ));
      await state.saveTxn(Txn(
        type: TxnType.expense,
        amount: 15,
        date: now,
        categoryId: food.id!,
        accountId: accounts[0].id!,
        note: 'bus fare',
      ));
      await state.saveTxn(Txn(
        type: TxnType.income,
        amount: 200,
        date: now,
        categoryId: salary.id!,
        accountId: accounts[0].id!,
        note: 'payday',
      ));
      await state.saveTxn(Txn(
        type: TxnType.transfer,
        amount: 300,
        date: now,
        categoryId: transfer.id!,
        accountId: accounts[0].id!,
        toAccountId: accounts[1].id!,
        note: 'moving money',
      ));

      await pumpApp(tester);
      await tester.tap(find.text('Expenses').last);
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 1450));
      await tester.pump();

      expect(find.text('2 expenses'), findsOneWidget);
      expect(find.text('Total ₹125.00'), findsOneWidget);
      expect(find.text('-₹125.00'), findsOneWidget);
      expect(find.text('rent payment'), findsOneWidget);
      expect(find.text('bus fare'), findsOneWidget);
      expect(find.text('payday'), findsNothing);
      expect(find.text('moving money'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('every tab opens without throwing', (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);
      for (final label in [
        'Analysis',
        'Expenses',
        'Budget',
        'Accounts',
        'Settings',
      ]) {
        await tester.tap(find.text(label).last);
        await tester.pump();
        expect(find.text('Preparing your dashboard'), findsOneWidget);
        await Future<void>.delayed(const Duration(milliseconds: 950));
        await tester.pump();
        expect(find.text('Preparing your dashboard'), findsOneWidget);
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.text('Preparing your dashboard'), findsNothing);
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Version 1.0.0 · no in-app sync'), findsOneWidget);
    });
  });

  testWidgets('All analysis range uses sparse yearly axis labels',
      (tester) async {
    await tester.runAsync(() async {
      await state.completeBazaarSetup();
      final account = state.activeAccounts.first;
      final food = state.activeCategories.firstWhere(
        (category) => category.name == 'Food',
      );
      await state.saveTxn(Txn(
        type: TxnType.expense,
        amount: 17,
        date: DateTime.now(),
        categoryId: food.id!,
        accountId: account.id!,
      ));
      await state.setRange(AnalysisRange.all);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildTheme(0),
            home: const AnalysisScreen(),
          ),
        ),
      );
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();

      final yearLabels = find.byWidgetPredicate(
        (widget) =>
            widget is Text && RegExp(r'^\d{4}$').hasMatch(widget.data ?? ''),
      );
      expect(yearLabels, findsWidgets);
      expect(yearLabels.evaluate().length, lessThanOrEqualTo(11));
    });
  });

  testWidgets('daily record detail displays transfers without an expense sign',
      (tester) async {
    await tester.runAsync(() async {
      await state.completeBazaarSetup();
      final accounts = state.activeAccounts;
      final transferCategory = state.categories.firstWhere(
        (category) => category.type == TxnType.transfer,
      );
      final now = DateTime.now();
      await state.saveTxn(Txn(
        type: TxnType.transfer,
        amount: 300,
        date: DateTime(now.year, now.month, 15, 12),
        categoryId: transferCategory.id!,
        accountId: accounts[0].id!,
        toAccountId: accounts[1].id!,
      ));

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildTheme(0),
            home: const AnalysisScreen(),
          ),
        ),
      );
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();

      final dayCell = find.text('15').last;
      await tester.ensureVisible(dayCell);
      await tester.tap(dayCell);
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();

      expect(find.text('₹300.00'), findsOneWidget);
      expect(find.text('-₹300.00'), findsNothing);
      expect(find.text('+₹300.00'), findsNothing);
    });
  });

  testWidgets('budget planner follows its selected month', (tester) async {
    await tester.runAsync(() async {
      await state.completeBazaarSetup();
      final account = state.activeAccounts.first;
      final food = state.activeCategories.firstWhere(
        (category) => category.name == 'Food',
      );
      await state.saveCategory(food.copyWith(budget: 500));

      final now = DateTime.now();
      final previousMonth = DateTime(now.year, now.month - 1, 15, 12);
      final currentMonth = DateTime(now.year, now.month, 15, 12);
      await state.saveTxn(Txn(
        type: TxnType.expense,
        amount: 75,
        date: previousMonth,
        categoryId: food.id!,
        accountId: account.id!,
      ));
      await state.saveTxn(Txn(
        type: TxnType.expense,
        amount: 25,
        date: currentMonth,
        categoryId: food.id!,
        accountId: account.id!,
      ));

      await pumpApp(tester);
      await tester.tap(find.text('Budget').last);
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 1450));
      await tester.pump();
      expect(find.text('₹25.00 of ₹500.00'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous month').last);
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
      expect(find.text('₹75.00 of ₹500.00'), findsOneWidget);
    });
  });

  testWidgets('tabs are built lazily, not all at start', (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);
      // Settings has not been visited yet, so its footer must not exist.
      expect(find.text('Version 1.0.0 · no in-app sync'), findsNothing);
      await tester.tap(find.text('Settings').last);
      await tester.pump();
      expect(find.text('Preparing your dashboard'), findsOneWidget);
      await Future<void>.delayed(const Duration(milliseconds: 1450));
      await tester.pump();
      expect(find.text('Version 1.0.0 · no in-app sync'), findsOneWidget);
    });
  });

  testWidgets('add-record flow persists to the database and updates home',
      (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('New record'), findsOneWidget);
      final amountInput =
          tester.widget<TextField>(find.byType(TextField).first);
      expect(amountInput.decoration?.enabledBorder, InputBorder.none);
      expect(amountInput.decoration?.focusedBorder, InputBorder.none);

      await tester.enterText(find.byType(TextField).first, '249');
      await tester.pump();
      await tester.tap(find.text('Bills'));
      await tester.pump();

      await tester.tap(find.text('Add record'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await Future<void>.delayed(const Duration(milliseconds: 200));

      final stored = await Db.instance.getTxns();
      expect(stored, hasLength(1));
      expect(stored.single.amount, 249);
      expect(stored.single.type, TxnType.expense);
      expect(state.totalBalance, -249);
    });
  });

  testWidgets('a zero amount is rejected and nothing is written',
      (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.tap(find.text('Add record'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Enter an amount greater than zero'), findsOneWidget);
      expect(await Db.instance.getTxns(), isEmpty);
      expect(find.byType(TxnEditorScreen), findsOneWidget);
    });
  });

  testWidgets('income raises the balance and the month income stat',
      (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);
      final accounts = await Db.instance.getAccounts();
      final cats = await Db.instance.getCategories();
      final salary = cats.firstWhere((c) => c.name == 'Salary');

      await state.saveTxn(Txn(
        type: TxnType.income,
        amount: 5000,
        date: DateTime.now(),
        categoryId: salary.id!,
        accountId: accounts.first.id!,
        note: 'salary',
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(state.totalBalance, 5000);
      expect(find.textContaining('5,000'), findsWidgets);
    });
  });

  testWidgets('passcode gate: wrong pin rejected, right pin accepted',
      (tester) async {
    await tester.runAsync(() async {
      await state.enablePasscode('4821');
      expect(state.verifyPin('0000'), isFalse);
      expect(state.verifyPin('4821'), isTrue);
      await state.disablePasscode();
      expect(state.settings.passcodeEnabled, isFalse);
    });
  });

  testWidgets('settings offers a working light and dark appearance switch',
      (tester) async {
    await tester.runAsync(() async {
      await state.completeBazaarSetup();
      await pumpApp(tester);
      await tester.tap(find.text('Settings').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('Dark mode'), findsOneWidget);
      final appearanceTile = find.ancestor(
        of: find.text('Dark mode'),
        matching: find.byType(SwitchListTile),
      );
      expect(appearanceTile, findsOneWidget);
      await tester.tap(appearanceTile);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();

      expect(state.settings.isDarkMode, isTrue);
      expect((await Db.instance.getSettings()).isDarkMode, isTrue);
    });
  });

  testWidgets('appearance switch persists dark mode without touching data',
      (tester) async {
    await tester.runAsync(() async {
      await pumpApp(tester);
      await state.setCurrency('€', 0);
      final account = state.activeAccounts.first;
      final category = state.activeCategories.firstWhere(
        (item) => item.type == TxnType.expense,
      );
      await state.saveTxn(Txn(
        type: TxnType.expense,
        amount: 73.5,
        date: DateTime.now(),
        categoryId: category.id!,
        accountId: account.id!,
        note: 'keep when changing appearance',
      ));
      final accountIdsBefore =
          (await Db.instance.getAccounts()).map((account) => account.id).toList();
      final txnIdsBefore =
          (await Db.instance.getTxns()).map((txn) => txn.id).toList();

      await state.setDarkMode(true);
      await tester.pump();
      expect(state.settings.themeIndex, 5);
      expect(state.settings.isDarkMode, isTrue);
      expect(state.settings.currencySymbol, '€');
      expect(state.settings.decimals, 0);
      final persistedSettings = await Db.instance.getSettings();
      expect(persistedSettings.isDarkMode, isTrue);
      expect(
        (await Db.instance.getAccounts()).map((account) => account.id).toList(),
        accountIdsBefore,
      );
      expect(
        (await Db.instance.getTxns()).map((txn) => txn.id).toList(),
        txnIdsBefore,
      );

      await state.setDarkMode(false);
      await tester.pump();
      expect(state.settings.themeIndex, 0);
      expect(state.settings.isDarkMode, isFalse);
      expect(state.settings.currencySymbol, '€');
    });
  });
}
