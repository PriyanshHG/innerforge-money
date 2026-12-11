import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme/theme.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';
import '../widgets/month_switcher.dart';
import 'txn_editor.dart';

/// Budget planner: set a monthly cap per expense category and watch progress.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  DateTime _month = DateTime.now();
  Map<int, double> _spent = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final spent = await app.spentForMonth(_month);
    if (!mounted) return;
    setState(() => _spent = spent);
  }

  Future<void> _addExpense(TxCategory category) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TxnEditorScreen(
          initialType: TxnType.expense,
          initialCategoryId: category.id,
        ),
      ),
    );
    await _load();
  }

  Future<void> _editBudget(TxCategory c) async {
    final app = context.read<AppState>();
    final controller = TextEditingController(
      text: c.budget?.toString() ?? '',
    );
    final value = await showDialog<double?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Budget for ${c.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                prefixText: app.currency,
                hintText: 'Monthly limit',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Leave empty to remove the budget.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final raw = controller.text.trim();
              Navigator.pop(ctx, raw.isEmpty
                  ? -1.0
                  : double.tryParse(raw.replaceAll(',', '.')));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value == null) return;
    if (value == -1) {
      await app.saveCategory(c.copyWith(clearBudget: true));
    } else if (value > 0) {
      await app.saveCategory(c.copyWith(budget: value));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final expenseCats =
        app.activeCategories.where((c) => c.type == TxnType.expense).toList();

    final withBudget = expenseCats.where((c) => (c.budget ?? 0) > 0).toList();
    final totalBudget =
        withBudget.fold<double>(0, (sum, c) => sum + (c.budget ?? 0));
    final totalSpent =
        withBudget.fold<double>(0, (sum, c) => sum + (_spent[c.id] ?? 0));
    final remaining = totalBudget - totalSpent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget planner'),
        actions: [
          IconButton(
            tooltip: 'Add budget',
            onPressed: () async {
              final target = expenseCats.firstWhere(
                (c) => (c.budget ?? 0) <= 0,
                orElse: () => expenseCats.first,
              );
              await _editBudget(target);
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          MonthSwitcher(
            month: _month,
            onChanged: (m) {
              setState(() => _month = m);
              _load();
            },
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: theme.colorScheme.primary.withValues(alpha: 0.09),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remaining for selected month',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  app.fmt(remaining),
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: remaining < 0
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                BudgetBar(
                  value: totalBudget <= 0 ? 0 : totalSpent / totalBudget,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  '${app.fmt(totalSpent)} spent of ${app.fmt(totalBudget)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Categories'),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < expenseCats.length; i++) ...[
                  _BudgetCategoryRow(
                    category: expenseCats[i],
                    spent: _spent[expenseCats[i].id] ?? 0,
                    app: app,
                    onEdit: () => _editBudget(expenseCats[i]),
                    onTap: () => _addExpense(expenseCats[i]),
                  ),
                  if (i != expenseCats.length - 1) const Divider(height: 18),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Tip: tap a category name to set or clear its monthly cap.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCategoryRow extends StatelessWidget {
  final TxCategory category;
  final double spent;
  final AppState app;
  final VoidCallback onEdit;
  final VoidCallback onTap;

  const _BudgetCategoryRow({
    required this.category,
    required this.spent,
    required this.app,
    required this.onEdit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budget = category.budget ?? 0;
    final hasBudget = budget > 0;
    final ratio = hasBudget ? spent / budget : 0.0;
    final over = hasBudget && ratio > 1;
    final color = hasBudget
        ? (over
            ? theme.colorScheme.error
            : ratio > 0.85
                ? ForgeColors.of(context).warning
                : colorFromHex(category.colorHex))
        : colorFromHex(category.colorHex);

    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Row(
              children: [
                TintedIcon(
                  icon: iconForKey(category.icon),
                  color: color,
                  size: 38,
                  iconSize: 19,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasBudget
                            ? '${app.fmt(spent)} of ${app.fmt(budget)}'
                            : '${app.fmt(spent)} · no budget set',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onTap,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Add expense here',
                  icon: Icon(Icons.add_circle_outline,
                      size: 20,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.45)),
                ),
              ],
            ),
            if (hasBudget) ...[
              const SizedBox(height: 6),
              BudgetBar(value: ratio, color: color),
            ],
          ],
        ),
      ),
    );
  }
}
