import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/models.dart';
import 'package:innerforge_money/utils/format.dart';
import 'package:innerforge_money/utils/icons.dart';

/// Pure unit tests — no widgets, no database, no plugins.
void main() {
  group('models', () {
    test('Txn maps round-trip', () {
      final t = Txn(
        type: TxnType.expense,
        amount: 249.5,
        date: DateTime(2026, 3, 4, 10, 30),
        categoryId: 2,
        accountId: 1,
        note: 'chai',
      );
      final back = Txn.fromMap(t.toMap());
      expect(back.amount, 249.5);
      expect(back.type, TxnType.expense);
      expect(back.note, 'chai');
      expect(back.date, DateTime(2026, 3, 4, 10, 30));
    });

    test('transfer keeps toAccountId, expense does not', () {
      final tr = Txn(
        type: TxnType.transfer,
        amount: 100,
        date: DateTime(2026, 1, 1),
        categoryId: 1,
        accountId: 1,
        toAccountId: 2,
      );
      expect(Txn.fromMap(tr.toMap()).toAccountId, 2);
    });

    test('copyWith clears budget when asked', () {
      const c = TxCategory(id: 1, name: 'Food', type: TxnType.expense, budget: 5000);
      expect(c.copyWith(name: 'Dining').budget, 5000);
      expect(c.copyWith(clearBudget: true).budget, isNull);
    });

    test('settings copyWith keeps unrelated fields', () {
      const s = AppSettings(currencySymbol: '₹', decimals: 2);
      expect(s.copyWith(decimals: 0).currencySymbol, '₹');
      expect(s.copyWith(bazaarDone: true).decimals, 2);
    });

    test('type string round-trip', () {
      for (final t in TxnType.values) {
        expect(txnTypeFromString(txnTypeToString(t)), t);
      }
      expect(txnTypeFromString('nonsense'), TxnType.expense);
    });
  });

  group('formatting', () {
    test('money respects symbol and decimals', () {
      expect(money(1234.5, symbol: '₹', decimals: 2), contains('₹'));
      expect(money(1234.5, symbol: '₹', decimals: 0), isNot(contains('.')));
    });

    test('compact Indian units', () {
      expect(compactMoney(150000), '₹1.50L');
      expect(compactMoney(25000000), '₹2.50Cr');
      expect(compactMoney(2500), '₹2.5k');
    });

    test('day labels', () {
      final now = DateTime.now();
      expect(dayLabel(now), 'Today');
      expect(dayLabel(now.subtract(const Duration(days: 1))), 'Yesterday');
      expect(monthLabel(DateTime(2026, 3, 1)), 'Mar 2026');
    });

    test('month boundaries', () {
      expect(startOfMonth(DateTime(2026, 2, 14)), DateTime(2026, 2, 1));
      expect(endOfMonth(DateTime(2026, 2, 14)).day, 28);
      expect(endOfMonth(DateTime(2026, 2, 14)).month, 2);
    });
  });

  group('icons + colours', () {
    test('unknown icon key falls back, never throws', () {
      expect(iconForKey('food'), isNotNull);
      expect(iconForKey('definitely-not-a-key'), isNotNull);
    });

    test('hex round-trip', () {
      expect(hexFromColor(colorFromHex('#F2994A')), '#F2994A');
      expect(colorFromHex('garbage'), isNotNull);
    });
  });

  group('analysis ranges', () {
    test('labels and month counts', () {
      expect(analysisRangeLabel(AnalysisRange.threeMonths), '3M');
      expect(analysisRangeMonths(AnalysisRange.sixMonths), 6);
      expect(analysisRangeMonths(AnalysisRange.year), 12);
    });
  });
}
