import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A small month switcher: ‹ Jan 2026 ›
class MonthSwitcher extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  final bool allowFuture;

  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
    this.allowFuture = false,
  });

  bool get _canGoForward {
    if (allowFuture) return true;
    final now = DateTime.now();
    return month.year < now.year ||
        (month.year == now.year && month.month < now.month);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: () => onChanged(DateTime(month.year, month.month - 1, 1)),
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous month',
        ),
        SizedBox(
          width: 130,
          child: Text(
            DateFormat('MMMM yyyy').format(month),
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: _canGoForward
              ? () => onChanged(DateTime(month.year, month.month + 1, 1))
              : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Next month',
        ),
      ],
    );
  }
}
