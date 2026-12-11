import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';
import 'ledger_screen.dart';

/// Manage categories: name, icon, colour, type and the monthly budget cap.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TxnType _tab = TxnType.expense;

  Future<void> _edit(BuildContext context, {TxCategory? existing}) async {
    final app = context.read<AppState>();
    final hasTransactions = existing != null &&
        (await app.filterTxns(categoryId: existing.id, limit: 1)).isNotEmpty;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final budgetController = TextEditingController(
      text: existing?.budget?.toString() ?? '',
    );
    var icon = existing?.icon ?? 'category';
    var colorHex = existing?.colorHex ?? kCategoryColors.first;
    var type = existing?.type == TxnType.transfer
        ? _tab
        : (existing?.type ?? _tab);
    String? budgetError;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  existing == null ? 'New category' : 'Edit category',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Category name'),
                ),
                const SizedBox(height: 16),
                Text('Type', style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 8),
                SegmentedButton<TxnType>(
                  segments: const [
                    ButtonSegment(value: TxnType.expense, label: Text('Expense')),
                    ButtonSegment(value: TxnType.income, label: Text('Income')),
                  ],
                  selected: {type},
                  showSelectedIcon: false,
                  onSelectionChanged: hasTransactions
                      ? null
                      : (s) => setSheetState(() => type = s.first),
                ),
                if (hasTransactions) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Type is locked because this category has saved records.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 18),
                Text('Icon', style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 8),
                SizedBox(
                  height: 46,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final key in iconKeys)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setSheetState(() => icon = key),
                            child: Container(
                              width: 46,
                              decoration: BoxDecoration(
                                color: icon == key
                                    ? colorFromHex(colorHex)
                                        .withValues(alpha: 0.2)
                                    : Theme.of(ctx).cardTheme.color,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(iconForKey(key), size: 20),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Colour', style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final hex in kCategoryColors)
                      GestureDetector(
                        onTap: () => setSheetState(() => colorHex = hex),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: colorFromHex(hex),
                            shape: BoxShape.circle,
                            border: colorHex == hex
                                ? Border.all(
                                    color: Theme.of(ctx).colorScheme.onSurface,
                                    width: 2.4,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
                if (type == TxnType.expense) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: budgetController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) {
                      if (budgetError != null) {
                        setSheetState(() => budgetError = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Monthly budget (optional)',
                      prefixText: '${app.currency} ',
                      errorText: budgetError,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () {
                    final rawBudget = budgetController.text.trim();
                    final budget = rawBudget.isEmpty
                        ? null
                        : double.tryParse(rawBudget.replaceAll(',', '.'));
                    if (type == TxnType.expense &&
                        rawBudget.isNotEmpty &&
                        (budget == null || !budget.isFinite || budget <= 0)) {
                      setSheetState(() {
                        budgetError = 'Enter a budget greater than zero';
                      });
                      return;
                    }
                    Navigator.pop(ctx, true);
                  },
                  child: Text(existing == null ? 'Create' : 'Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved != true) return;
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    final budgetText = budgetController.text.trim();
    final parsedBudget = budgetText.isEmpty
        ? null
        : double.tryParse(budgetText.replaceAll(',', '.'));
    final budget = budgetText.isEmpty
        ? null
        : (parsedBudget ?? existing?.budget);
    await app.saveCategory(
      TxCategory(
        id: existing?.id,
        name: name,
        icon: icon,
        colorHex: colorHex,
        type: existing?.type == TxnType.transfer ? TxnType.transfer : type,
        budget: budget,
        sortOrder: existing?.sortOrder ?? app.categories.length,
        active: existing?.active ?? true,
      ),
    );
  }

  Future<void> _delete(BuildContext context, TxCategory c) async {
    final app = context.read<AppState>();
    if (c.type == TxnType.transfer) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The transfer category cannot be removed')),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${c.name}?'),
        content: const Text(
          'Categories with existing records are archived so nothing breaks.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final removed = await app.deleteCategory(c.id!);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(removed ? 'Deleted' : 'Archived')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final items =
        app.categories.where((c) => c.type == _tab).toList()
          ..sort((a, b) {
            if (a.active != b.active) return a.active ? -1 : 1;
            return a.sortOrder.compareTo(b.sortOrder);
          });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.add),
            tooltip: 'New category',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<TxnType>(
              segments: const [
                ButtonSegment(value: TxnType.expense, label: Text('Expenses')),
                ButtonSegment(value: TxnType.income, label: Text('Income')),
              ],
              selected: {_tab},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                for (final c in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SurfaceCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      onTap: () => _edit(context, existing: c),
                      child: Row(
                        children: [
                          TintedIcon(
                            icon: iconForKey(c.icon),
                            color: colorFromHex(c.colorHex),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                    color: c.active
                                        ? null
                                        : theme.colorScheme.onSurface
                                            .withValues(alpha: 0.45),
                                  ),
                                ),
                                if (c.budget != null)
                                  Text(
                                    'Budget ${app.fmt(c.budget!)} / month',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Records',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LedgerScreen(
                                  categoryId: c.id,
                                  title: c.name,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.receipt_long_outlined,
                                size: 19),
                          ),
                          IconButton(
                            tooltip: 'Remove',
                            onPressed: () => _delete(context, c),
                            icon: const Icon(Icons.delete_outline, size: 19),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
