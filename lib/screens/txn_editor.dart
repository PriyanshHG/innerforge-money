import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../utils/format.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';

/// Add or edit a single record. Works for expenses, income and transfers.
class TxnEditorScreen extends StatefulWidget {
  final Txn? existing;
  final TxnType initialType;
  final int? initialCategoryId;

  const TxnEditorScreen({
    super.key,
    this.existing,
    this.initialType = TxnType.expense,
    this.initialCategoryId,
  });

  @override
  State<TxnEditorScreen> createState() => _TxnEditorScreenState();
}

class _TxnEditorScreenState extends State<TxnEditorScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TxnType _type;
  int? _categoryId;
  int? _accountId;
  int? _toAccountId;
  late DateTime _date;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    _type = t?.type ?? widget.initialType;
    _date = t?.date ?? DateTime.now();
    _categoryId = t?.categoryId ?? widget.initialCategoryId;
    _accountId = t?.accountId;
    _toAccountId = t?.toAccountId;
    if (t != null) {
      _amountController.text = _trimZeros(t.amount);
      _noteController.text = t.note;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureDefaults());
  }

  String _trimZeros(double v) {
    final text = v.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  void _ensureDefaults() {
    final app = context.read<AppState>();
    if (_accountId == null && app.activeAccounts.isNotEmpty) {
      _accountId = app.activeAccounts.first.id;
    }
    if (_type != TxnType.transfer && _categoryId == null) {
      final cats = app.categoriesOf(_type).where((c) => c.active).toList();
      if (cats.isNotEmpty) _categoryId = cats.first.id;
    }
    if (_type == TxnType.transfer && _toAccountId == null) {
      final others = app.activeAccounts
          .where((a) => a.id != _accountId)
          .toList();
      if (others.isNotEmpty) _toAccountId = others.first.id;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    final app = context.read<AppState>();
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      _toast('Enter an amount greater than zero');
      return;
    }
    if (_accountId == null) {
      _toast('Pick an account first');
      return;
    }
    if (_type == TxnType.transfer) {
      if (_toAccountId == null || _toAccountId == _accountId) {
        _toast('Pick two different accounts for a transfer');
        return;
      }
    } else if (_categoryId == null) {
      _toast('Pick a category');
      return;
    }

    setState(() => _saving = true);
    final categoryId = _type == TxnType.transfer
        ? (app.categories
                .firstWhere(
                  (c) => c.type == TxnType.transfer,
                  orElse: () => app.categories.first,
                )
                .id ??
            0)
        : _categoryId!;

    final txn = Txn(
      id: widget.existing?.id,
      type: _type,
      amount: amount,
      date: _date,
      categoryId: categoryId,
      accountId: _accountId!,
      toAccountId: _type == TxnType.transfer ? _toAccountId : null,
      note: _noteController.text.trim(),
    );
    await app.saveTxn(txn);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final app = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete record?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.removeTxn(widget.existing!.id!);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final categories =
        app.categories.where((c) => c.active && c.type == _type).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit record' : 'New record'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<TxnType>(
            segments: const [
              ButtonSegment(
                value: TxnType.expense,
                label: Text('Expense'),
                icon: Icon(Icons.north_east, size: 16),
              ),
              ButtonSegment(
                value: TxnType.income,
                label: Text('Income'),
                icon: Icon(Icons.south_west, size: 16),
              ),
              ButtonSegment(
                value: TxnType.transfer,
                label: Text('Transfer'),
                icon: Icon(Icons.swap_horiz, size: 16),
              ),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (s) {
              setState(() {
                _type = s.first;
                _categoryId = null;
                if (_type == TxnType.transfer) _toAccountId = null;
              });
              _ensureDefaults();
            },
          ),
          const SizedBox(height: 18),
          SurfaceCard(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AMOUNT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      app.currency,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _amountController,
                        autofocus: !_isEditing,
                        maxLines: 1,
                        textAlignVertical: TextAlignVertical.center,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9.,]'),
                          ),
                        ],
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                        decoration: const InputDecoration(
                          filled: false,
                          hintText: '0',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_type != TxnType.transfer) ...[
            SectionHeader(title: 'Category'),
            if (categories.isEmpty)
              SurfaceCard(
                child: Text(
                  'No categories for this type yet. Add one in Settings → Categories.',
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories)
                    _CategoryChip(
                      category: c,
                      selected: c.id == _categoryId,
                      onTap: () => setState(() => _categoryId = c.id),
                    ),
                ],
              ),
            const SizedBox(height: 18),
          ],
          SectionHeader(title: _type == TxnType.transfer ? 'From account' : 'Account'),
          _DropdownCard<int>(
            value: _accountId,
            icon: Icons.account_balance_wallet_outlined,
            items: app.activeAccounts
                .map((a) => DropdownMenuItem(
                      value: a.id,
                      child: Text(a.name),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _accountId = v),
          ),
          if (_type == TxnType.transfer) ...[
            const SizedBox(height: 12),
            SectionHeader(title: 'To account'),
            _DropdownCard<int>(
              value: _toAccountId,
              icon: Icons.arrow_forward,
              items: app.activeAccounts
                  .where((a) => a.id != _accountId)
                  .map((a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(a.name),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _toAccountId = v),
            ),
          ],
          const SizedBox(height: 18),
          SectionHeader(title: 'Date'),
          SurfaceCard(
            onTap: _pickDate,
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                const SizedBox(width: 12),
                Text(
                  '${dayLabel(_date)} · ${timeLabel(_date)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(title: 'Note (optional)'),
          TextField(
            controller: _noteController,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'e.g. Lunch with team',
            ),
          ),
          const SizedBox(height: 26),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(_isEditing ? 'Save changes' : 'Add record'),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final TxCategory category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = colorFromHex(category.colorHex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : theme.cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconForKey(category.icon), size: 16, color: color),
            const SizedBox(width: 8),
            Text(
              category.name,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownCard<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final IconData icon;

  const _DropdownCard({
    required this.value,
    required this.items,
    required this.onChanged,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                items: items,
                onChanged: onChanged,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
