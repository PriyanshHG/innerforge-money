import 'package:intl/intl.dart';

const List<String> kCurrencies = [
  '₹',
  '₨',
  '\$',
  '€',
  '£',
  '¥',
  '৳',
  '₦',
  '₱',
  '฿',
  'R\$',
  'A\$',
  'C\$',
  'CHF',
  'kr',
  'zł',
  '₺',
  '₪',
  '₩',
  'BAM',
];

String money(double value, {String symbol = '₹', int decimals = 2}) {
  final fmt = NumberFormat.currency(
    symbol: symbol,
    decimalDigits: decimals,
    locale: 'en_IN',
  );
  return fmt.format(value);
}

String compactMoney(double value, {String symbol = '₹'}) {
  final abs = value.abs();
  if (abs >= 10000000) {
    return '$symbol${(value / 10000000).toStringAsFixed(2)}Cr';
  }
  if (abs >= 100000) {
    return '$symbol${(value / 100000).toStringAsFixed(2)}L';
  }
  if (abs >= 1000) {
    return '$symbol${(value / 1000).toStringAsFixed(1)}k';
  }
  return '$symbol${value.toStringAsFixed(0)}';
}

String dayLabel(DateTime d) {
  final today = DateTime.now();
  final a = DateTime(d.year, d.month, d.day);
  final b = DateTime(today.year, today.month, today.day);
  final diff = b.difference(a).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff == -1) return 'Tomorrow';
  return DateFormat('d MMM yyyy').format(d);
}

String monthLabel(DateTime d) => DateFormat('MMM yyyy').format(d);

String monthShort(DateTime d) => DateFormat('MMM').format(d);

String timeLabel(DateTime d) => DateFormat('h:mm a').format(d);

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime endOfDay(DateTime d) =>
    DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

DateTime endOfMonth(DateTime d) =>
    DateTime(d.year, d.month + 1, 1).subtract(const Duration(milliseconds: 1));

String two(int n) => n.toString().padLeft(2, '0');
