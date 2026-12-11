import 'dart:io';

import 'package:flutter/foundation.dart';

import 'data/db.dart';
import 'models.dart';
import 'utils/format.dart';

export 'models.dart';

/// Single source of truth for the whole app. Screens read from here and
/// call the mutating methods; every mutation reloads the affected caches.
class AppState extends ChangeNotifier {
  AppState();

  final Db _db = Db.instance;

  bool _loading = true;
  bool get loading => _loading;

  AppSettings settings = const AppSettings();
  List<Account> accounts = const [];
  List<TxCategory> categories = const [];
  Map<int, double> balances = const {};
  List<Txn> recentTxns = const [];

  /// Range shown on the Analysis screen.
  AnalysisRange range = AnalysisRange.sixMonths;

  List<({DateTime month, double income, double expense})> monthlySeries = const [];

  double get totalBalance =>
      balances.values.fold<double>(0, (sum, v) => sum + v);

  List<Account> get activeAccounts =>
      accounts.where((a) => a.active).toList();

  List<TxCategory> get activeCategories =>
      categories.where((c) => c.active).toList();

  List<TxCategory> categoriesOf(TxnType type) =>
      categories.where((c) => c.type == type).toList();

  Account? accountById(int? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  TxCategory? categoryById(int? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  String get currency => settings.currencySymbol;

  String fmt(double v) =>
      money(v, symbol: settings.currencySymbol, decimals: settings.decimals);

  // ------------------------------------------------------------------ load

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    await _reloadAll();
    _loading = false;
    notifyListeners();
  }

  Future<void> _reloadAll() async {
    settings = await _db.getSettings();
    accounts = await _db.getAccounts();
    categories = await _db.getCategories();
    balances = await _db.accountBalances();
    recentTxns = await _db.getTxns(limit: 12);
    monthlySeries = await _db.monthlySeries(analysisRangeMonths(range));
  }

  Future<void> reload() async {
    await _reloadAll();
    notifyListeners();
  }

  Future<void> setRange(AnalysisRange r) async {
    range = r;
    monthlySeries = await _db.monthlySeries(analysisRangeMonths(r));
    notifyListeners();
  }

  // --------------------------------------------------------------- queries

  Future<List<Txn>> txnsForDay(DateTime day) {
    return _db.getTxns(from: startOfDay(day), to: endOfDay(day));
  }

  Future<({double income, double expense})> monthTotals(DateTime month) {
    return _db.periodTotals(startOfMonth(month), endOfMonth(month));
  }

  Future<Map<int, double>> spentForMonth(DateTime month) {
    return _db.spentPerCategory(startOfMonth(month), endOfMonth(month));
  }

  Future<Map<int, double>> spentThisMonth() => spentForMonth(DateTime.now());

  Future<Map<int, ({double income, double expense})>> calendarTotals(
          DateTime month) =>
      _db.dailyTotals(month);

  Future<List<({DateTime month, double income, double expense})>>
      seriesFor(AnalysisRange r) =>
      _db.monthlySeries(analysisRangeMonths(r));

  Future<List<Txn>> filterTxns({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? categoryId,
    TxnType? type,
    String? search,
    int? limit,
  }) =>
      _db.getTxns(
        from: from,
        to: to,
        accountId: accountId,
        categoryId: categoryId,
        type: type,
        search: search,
        limit: limit,
      );

  // --------------------------------------------------------------- mutate

  Future<void> saveTxn(Txn t) async {
    if (t.id == null) {
      await _db.insertTxn(t);
    } else {
      await _db.updateTxn(t);
    }
    await reload();
  }

  Future<void> removeTxn(int id) async {
    await _db.deleteTxn(id);
    await reload();
  }

  Future<void> saveAccount(Account a) async {
    if (a.id == null) {
      await _db.insertAccount(a);
    } else {
      await _db.updateAccount(a);
    }
    await reload();
  }

  Future<bool> deleteAccount(int id) async {
    final removed = await _db.deleteOrDeactivateAccount(id);
    await reload();
    return removed;
  }

  Future<void> saveCategory(TxCategory c) async {
    if (c.id == null) {
      await _db.insertCategory(c);
    } else {
      await _db.updateCategory(c);
    }
    await reload();
  }

  Future<bool> deleteCategory(int id) async {
    final removed = await _db.deleteOrDeactivateCategory(id);
    await reload();
    return removed;
  }

  // ------------------------------------------------------------ preferences

  Future<void> updateSettings(AppSettings next) async {
    if (next.currencySymbol != settings.currencySymbol) {
      await _db.setSetting('currency_symbol', next.currencySymbol);
    }
    if (next.decimals != settings.decimals) {
      await _db.setSetting('decimals', next.decimals.toString());
    }
    if (next.themeIndex != settings.themeIndex) {
      await _db.setSetting('theme_index', next.themeIndex.toString());
    }
    if (next.firstDayOfWeek != settings.firstDayOfWeek) {
      await _db.setSetting('first_day_of_week', next.firstDayOfWeek.toString());
    }
    await reload();
  }

  Future<void> setDarkMode(bool enabled) => updateSettings(
        settings.copyWith(themeIndex: enabled ? 5 : 0),
      );

  Future<void> setCurrency(String symbol, int decimals) => updateSettings(
        settings.copyWith(currencySymbol: symbol, decimals: decimals),
      );

  /// Marks the first-run "pick your accounts" step as done.
  Future<void> completeBazaarSetup() async {
    await _db.setSetting('bazaar_done', '1');
    await reload();
  }

  Future<void> setFirstDayOfWeek(int value) =>
      updateSettings(settings.copyWith(firstDayOfWeek: value));

  // -------------------------------------------------------------- passcode

  Future<void> enablePasscode(String pin) async {
    final salt = _db.newSalt();
    await _db.setSetting('pin_salt', salt);
    await _db.setSetting('passcode_hash', _db.hashPin(pin, salt));
    await _db.setSetting('passcode_enabled', '1');
    await reload();
  }

  Future<void> disablePasscode() async {
    await _db.setSetting('passcode_enabled', '0');
    await _db.setSetting('passcode_hash', '');
    await _db.setSetting('pin_salt', '');
    await reload();
  }

  bool verifyPin(String pin) {
    if (!settings.passcodeEnabled) return true;
    return _db.hashPin(pin, settings.pinSalt) == settings.passcodeHash;
  }

  // ---------------------------------------------------------------- backup

  Future<File> exportBackup() => _db.exportBackup();

  Future<String> exportCsv() {
    return _db.exportCsv(
      accountNames: {for (final a in accounts) a.id!: a.name},
      categoryNames: {for (final c in categories) c.id!: c.name},
    );
  }

  Future<({int accounts, int categories, int txns})> restoreBackup(
    String json,
  ) async {
    final result = await _db.restoreBackup(json);
    await reload();
    return result;
  }

  Future<void> wipeAll() async {
    await _db.wipeAll();
    await reload();
  }
}
