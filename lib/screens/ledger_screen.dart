import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../widgets/common.dart';
import '../widgets/txn_tile.dart';
import 'txn_editor.dart';

/// Full transaction history with search, type filter and account filter.
class LedgerScreen extends StatefulWidget {
  final int? accountId;
  final int? categoryId;
  final String? title;
  final TxnType? fixedType;

  const LedgerScreen({
    super.key,
    this.accountId,
    this.categoryId,
    this.title,
    this.fixedType,
  });

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final _searchController = TextEditingController();
  List<Txn> _txns = const [];
  TxnType? _typeFilter;
  int? _accountFilter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _accountFilter = widget.accountId;
    _typeFilter = widget.fixedType;
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final app = context.read<AppState>();
    final results = await app.filterTxns(
      accountId: _accountFilter,
      categoryId: widget.categoryId,
      type: widget.fixedType ?? _typeFilter,
      search: _searchController.text,
    );
    if (!mounted) return;
    setState(() {
      _txns = results;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final isExpenseView = widget.fixedType == TxnType.expense;

    var income = 0.0;
    var expense = 0.0;
    for (final t in _txns) {
      if (t.type == TxnType.income) income += t.amount;
      if (t.type == TxnType.expense) expense += t.amount;
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'Records')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Search notes or amounts',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _load();
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                if (widget.fixedType == null) ...[
                  _FilterChip(
                    label: 'All',
                    selected: _typeFilter == null,
                    onTap: () {
                      setState(() => _typeFilter = null);
                      _load();
                    },
                  ),
                  _FilterChip(
                    label: 'Expenses',
                    selected: _typeFilter == TxnType.expense,
                    onTap: () {
                      setState(() => _typeFilter = TxnType.expense);
                      _load();
                    },
                  ),
                  _FilterChip(
                    label: 'Income',
                    selected: _typeFilter == TxnType.income,
                    onTap: () {
                      setState(() => _typeFilter = TxnType.income);
                      _load();
                    },
                  ),
                  _FilterChip(
                    label: 'Transfers',
                    selected: _typeFilter == TxnType.transfer,
                    onTap: () {
                      setState(() => _typeFilter = TxnType.transfer);
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                ],
                for (final a in app.activeAccounts)
                  _FilterChip(
                    label: a.name,
                    selected: _accountFilter == a.id,
                    onTap: () {
                      setState(() => _accountFilter =
                          _accountFilter == a.id ? null : a.id);
                      _load();
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              children: [
                Text(
                  '${_txns.length} ${isExpenseView ? 'expenses' : 'records'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const Spacer(),
                Text(
                  isExpenseView
                      ? 'Total ${app.fmt(expense)}'
                      : '-${app.fmt(expense)}   +${app.fmt(income)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _txns.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Nothing here',
                        message: 'No records match the current filters.',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        children: [
                          TxnDayGroups(
                            txns: _txns,
                            onTapTxn: (t) async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TxnEditorScreen(existing: t),
                                ),
                              );
                              _load();
                            },
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? scheme.onPrimaryContainer : null,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
