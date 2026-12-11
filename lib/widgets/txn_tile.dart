import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../utils/format.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';

/// One row in a transaction list. Handles expense, income and transfer so the
/// same widget can be reused on Home, Ledger, day view and account detail.
class TxnTile extends StatelessWidget {
  final Txn txn;
  final VoidCallback? onTap;
  final bool showDate;

  const TxnTile({
    super.key,
    required this.txn,
    this.onTap,
    this.showDate = false,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final category = app.categoryById(txn.categoryId);
    final account = app.accountById(txn.accountId);
    final toAccount = app.accountById(txn.toAccountId);

    final isTransfer = txn.type == TxnType.transfer;
    final color = isTransfer
        ? theme.colorScheme.onSurface.withValues(alpha: 0.6)
        : colorFromHex(category?.colorHex ?? '#828282');
    final icon = isTransfer
        ? Icons.swap_horiz
        : iconForKey(category?.icon ?? 'category');

    final String amountText;
    final Color amountColor;
    switch (txn.type) {
      case TxnType.income:
        amountText = '+${app.fmt(txn.amount)}';
        amountColor = theme.colorScheme.secondary;
        break;
      case TxnType.expense:
        amountText = '-${app.fmt(txn.amount)}';
        amountColor = theme.colorScheme.onSurface;
        break;
      case TxnType.transfer:
        amountText = app.fmt(txn.amount);
        amountColor = theme.colorScheme.onSurface.withValues(alpha: 0.7);
        break;
    }

    final title = isTransfer
        ? '${account?.name ?? '?'} → ${toAccount?.name ?? '?'}'
        : (category?.name ?? 'Uncategorised');

    final subtitleParts = <String>[
      if (!isTransfer) account?.name ?? '',
      if (txn.note.trim().isNotEmpty) txn.note.trim(),
      if (showDate) dayLabel(txn.date),
    ];

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      onTap: onTap,
      leading: TintedIcon(icon: icon, color: color),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: subtitleParts.where((s) => s.isNotEmpty).isEmpty
          ? null
          : Text(
              subtitleParts.where((s) => s.isNotEmpty).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
      trailing: Text(
        amountText,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: amountColor,
        ),
      ),
    );
  }
}

/// Groups transactions by day with a sticky-ish header and daily totals.
class TxnDayGroups extends StatelessWidget {
  final List<Txn> txns;
  final ValueChanged<Txn>? onTapTxn;

  const TxnDayGroups({super.key, required this.txns, this.onTapTxn});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);

    final groups = <DateTime, List<Txn>>{};
    for (final t in txns) {
      final key = startOfDay(t.date);
      groups.putIfAbsent(key, () => []).add(t);
    }
    final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    if (keys.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (final day in keys) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
            child: Row(
              children: [
                Text(
                  dayLabel(day),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const Spacer(),
                Text(
                  _daySummary(app, groups[day]!),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < groups[day]!.length; i++) ...[
                  TxnTile(
                    txn: groups[day]![i],
                    onTap: onTapTxn == null
                        ? null
                        : () => onTapTxn!(groups[day]![i]),
                  ),
                  if (i != groups[day]!.length - 1)
                    const Divider(height: 1, indent: 54),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _daySummary(AppState app, List<Txn> items) {
    var income = 0.0;
    var expense = 0.0;
    for (final t in items) {
      if (t.type == TxnType.income) income += t.amount;
      if (t.type == TxnType.expense) expense += t.amount;
    }
    final parts = <String>[];
    if (income > 0) parts.add('+${app.fmt(income)}');
    if (expense > 0) parts.add('-${app.fmt(expense)}');
    return parts.join('  ');
  }
}
