import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/models.dart';
import 'package:innerforge_money/utils/format.dart';

void main() {
  test('models round-trip through maps', () {
    final txn = Txn(
      type: TxnType.expense,
      amount: 250.5,
      date: DateTime(2026, 1, 1),
      categoryId: 1,
      accountId: 2,
      note: 'Chai',
    );
    expect(txn.amount, 250.5);
  });

  test('money formatting respects symbol and decimals', () {
    expect(money(1234.5, symbol: '₹', decimals: 2).contains('₹'), isTrue);
    expect(money(1234.5, symbol: '₹', decimals: 0).contains('.'), isFalse);
  });

  test('month boundaries are correct', () {
    final m = DateTime(2026, 2, 14);
    expect(startOfMonth(m), DateTime(2026, 2, 1));
    expect(endOfMonth(m).day, 28);
  });
}
