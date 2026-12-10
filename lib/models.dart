// Core data models for InnerForge Money.
// All models are plain Dart — no code generation needed.

enum TxnType { expense, income, transfer }

TxnType txnTypeFromString(String s) {
  switch (s) {
    case 'income':
      return TxnType.income;
    case 'transfer':
      return TxnType.transfer;
    default:
      return TxnType.expense;
  }
}

String txnTypeToString(TxnType t) => t.name;

class Account {
  final int? id;
  final String name;
  final String icon; // material icon key, resolved in utils/icons.dart
  final double openingBalance;
  final bool active;
  final int sortOrder;

  const Account({
    this.id,
    required this.name,
    this.icon = 'wallet',
    this.openingBalance = 0,
    this.active = true,
    this.sortOrder = 0,
  });

  Account copyWith({
    int? id,
    String? name,
    String? icon,
    double? openingBalance,
    bool? active,
    int? sortOrder,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      openingBalance: openingBalance ?? this.openingBalance,
      active: active ?? this.active,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon': icon,
        'opening_balance': openingBalance,
        'active': active ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory Account.fromMap(Map<String, Object?> m) => Account(
        id: m['id'] as int?,
        name: m['name'] as String,
        icon: (m['icon'] as String?) ?? 'wallet',
        openingBalance: (m['opening_balance'] as num?)?.toDouble() ?? 0,
        active: (m['active'] as int? ?? 1) == 1,
        sortOrder: m['sort_order'] as int? ?? 0,
      );
}

class TxCategory {
  final int? id;
  final String name;
  final String icon;
  final String colorHex;
  final TxnType type;
  final double? budget; // monthly budget, null = no budget
  final bool active;
  final int sortOrder;

  const TxCategory({
    this.id,
    required this.name,
    this.icon = 'category',
    this.colorHex = '#5B8DEF',
    required this.type,
    this.budget,
    this.active = true,
    this.sortOrder = 0,
  });

  TxCategory copyWith({
    int? id,
    String? name,
    String? icon,
    String? colorHex,
    TxnType? type,
    double? budget,
    bool clearBudget = false,
    bool? active,
    int? sortOrder,
  }) {
    return TxCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      type: type ?? this.type,
      budget: clearBudget ? null : (budget ?? this.budget),
      active: active ?? this.active,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon': icon,
        'color_hex': colorHex,
        'type': txnTypeToString(type),
        'budget': budget,
        'active': active ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory TxCategory.fromMap(Map<String, Object?> m) => TxCategory(
        id: m['id'] as int?,
        name: m['name'] as String,
        icon: (m['icon'] as String?) ?? 'category',
        colorHex: (m['color_hex'] as String?) ?? '#5B8DEF',
        type: txnTypeFromString((m['type'] as String?) ?? 'expense'),
        budget: (m['budget'] as num?)?.toDouble(),
        active: (m['active'] as int? ?? 1) == 1,
        sortOrder: m['sort_order'] as int? ?? 0,
      );
}

class Txn {
  final int? id;
  final TxnType type;
  final double amount;
  final DateTime date;
  final int categoryId;
  final int accountId;
  final int? toAccountId; // used only for transfers
  final String note;

  const Txn({
    this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.categoryId,
    required this.accountId,
    this.toAccountId,
    this.note = '',
  });

  Txn copyWith({
    int? id,
    TxnType? type,
    double? amount,
    DateTime? date,
    int? categoryId,
    int? accountId,
    int? toAccountId,
    String? note,
  }) {
    return Txn(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'type': txnTypeToString(type),
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'category_id': categoryId,
        'account_id': accountId,
        'to_account_id': toAccountId,
        'note': note,
      };

  factory Txn.fromMap(Map<String, Object?> m) => Txn(
        id: m['id'] as int?,
        type: txnTypeFromString((m['type'] as String?) ?? 'expense'),
        amount: (m['amount'] as num).toDouble(),
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        categoryId: m['category_id'] as int,
        accountId: m['account_id'] as int,
        toAccountId: m['to_account_id'] as int?,
        note: (m['note'] as String?) ?? '',
      );
}

class AppSettings {
  final String currencySymbol;
  final int decimals;
  // Older releases stored palette IDs; 5 and 6 were dark. Keep them mapped
  // for existing installs.
  final int themeIndex;
  bool get isDarkMode => themeIndex == 5 || themeIndex == 6;
  final bool passcodeEnabled;
  final String passcodeHash; // sha256 of pin + salt
  final String pinSalt;
  final int firstDayOfWeek;
  final bool seedDone;
  final bool bazaarDone;

  const AppSettings({
    this.currencySymbol = '₹',
    this.decimals = 2,
    this.themeIndex = 0,
    this.passcodeEnabled = false,
    this.passcodeHash = '',
    this.pinSalt = '',
    this.firstDayOfWeek = 1,
    this.seedDone = false,
    this.bazaarDone = false,
  });

  AppSettings copyWith({
    String? currencySymbol,
    int? decimals,
    int? themeIndex,
    bool? passcodeEnabled,
    String? passcodeHash,
    String? pinSalt,
    int? firstDayOfWeek,
    bool? seedDone,
    bool? bazaarDone,
  }) {
    return AppSettings(
      currencySymbol: currencySymbol ?? this.currencySymbol,
      decimals: decimals ?? this.decimals,
      themeIndex: themeIndex ?? this.themeIndex,
      passcodeEnabled: passcodeEnabled ?? this.passcodeEnabled,
      passcodeHash: passcodeHash ?? this.passcodeHash,
      pinSalt: pinSalt ?? this.pinSalt,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      seedDone: seedDone ?? this.seedDone,
      bazaarDone: bazaarDone ?? this.bazaarDone,
    );
  }
}

/// Period selector used across the Analysis screen.
enum AnalysisRange { threeMonths, sixMonths, year, all }

String analysisRangeLabel(AnalysisRange r) {
  switch (r) {
    case AnalysisRange.threeMonths:
      return '3M';
    case AnalysisRange.sixMonths:
      return '6M';
    case AnalysisRange.year:
      return '1Y';
    case AnalysisRange.all:
      return 'All';
  }
}

int analysisRangeMonths(AnalysisRange r) {
  switch (r) {
    case AnalysisRange.threeMonths:
      return 3;
    case AnalysisRange.sixMonths:
      return 6;
    case AnalysisRange.year:
      return 12;
    case AnalysisRange.all:
      return 120;
  }
}
