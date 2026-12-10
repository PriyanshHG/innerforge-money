import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../utils/icons.dart';
import '../widgets/bazaar.dart';
import '../widgets/common.dart';
import '../widgets/month_switcher.dart';
import '../widgets/txn_tile.dart';
import 'budget_screen.dart';
import 'ledger_screen.dart';
import 'txn_editor.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _month = DateTime.now();
  ({double income, double expense})? _totals;
  Map<int, double> _spent = const {};
  List<Txn> _recent = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final totals = await app.monthTotals(_month);
    final spent = await app.spentThisMonth();
    final recent = await app.filterTxns(
      from: startOfMonth(_month),
      to: endOfMonth(_month),
      limit: 6,
    );
    if (!mounted) return;
    setState(() {
      _totals = totals;
      _spent = spent;
      _recent = recent;
    });
  }

  Future<void> _openEditor({Txn? txn, TxnType type = TxnType.expense}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TxnEditorScreen(existing: txn, initialType: type),
      ),
    );
    await _load();
  }

  Future<void> _search() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _QuickSearchPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final bazaar = isBazaar(context);
    final income = _totals?.income ?? 0;
    final expense = _totals?.expense ?? 0;
    final saved = income - expense;

    final budgetItems = <({TxCategory category, double spent, double budget})>[];
    for (final c in app.activeCategories) {
      final cap = c.budget ?? 0;
      if (cap <= 0) continue;
      final spent = _spent[c.id] ?? 0;
      budgetItems.add((category: c, spent: spent, budget: cap));
    }
    budgetItems.sort((a, b) =>
        (b.spent / b.budget).compareTo(a.spent / a.budget));

    final shortcuts = app.activeCategories
        .where((c) => c.type == TxnType.expense)
        .take(8)
        .toList();

    return Scaffold(
      backgroundColor:
          bazaar ? Brand.canvas : Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            if (bazaar)
              SliverToBoxAdapter(
                child: _Header(
                  app: app,
                  saved: saved,
                  income: income,
                  expense: expense,
                  onSearch: _search,
                ),
              )
            else
              SliverAppBar(
                centerTitle: true,
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/brand/innerforge_mark.png',
                      width: 34,
                      height: 24,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      semanticLabel: 'InnerForge logo',
                    ),
                    const SizedBox(width: 8),
                    const Text('InnerForge'),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Search',
                    onPressed: _search,
                    icon: const Icon(Icons.search),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                bazaar ? 0.0 : 16.0,
                bazaar ? 0.0 : 4.0,
                bazaar ? 0.0 : 16.0,
                110.0,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (bazaar) ...[
                    const StripHeader(
                      title: 'Your accounts',
                      action: 'Manage',
                    ),
                    _AccountStrip(app: app),
                    const StripHeader(title: 'Add money movement'),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: QuickActionTile(
                              icon: Icons.north_east,
                              label: 'Expense',
                              subtitle: 'Money out',
                              tint: Brand.red,
                              onTap: () => _openEditor(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: QuickActionTile(
                              icon: Icons.south_west,
                              label: 'Income',
                              subtitle: 'Money in',
                              tint: Brand.green,
                              onTap: () =>
                                  _openEditor(type: TxnType.income),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: QuickActionTile(
                              icon: Icons.swap_horiz,
                              label: 'Transfer',
                              subtitle: 'Between',
                              tint: const Color(0xFF1668E3),
                              onTap: () =>
                                  _openEditor(type: TxnType.transfer),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (shortcuts.isNotEmpty) ...[
                      const StripHeader(title: 'Quick add by category'),
                      SizedBox(
                        height: 82,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: shortcuts.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 2),
                          itemBuilder: (context, i) {
                            final c = shortcuts[i];
                            return CategoryShortcut(
                              icon: iconForKey(c.icon),
                              label: c.name,
                              color: colorFromHex(c.colorHex),
                              onTap: () => _openEditor(),
                            );
                          },
                        ),
                      ),
                    ],
                    _MonthStrip(
                      app: app,
                      month: _month,
                      income: income,
                      expense: expense,
                      saved: saved,
                      onMonthChanged: (m) {
                        setState(() => _month = m);
                        _load();
                      },
                    ),
                    if (budgetItems.isNotEmpty) ...[
                      StripHeader(
                        title: 'Budgets running',
                        action: 'Manage',
                        onAction: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const BudgetScreen()),
                        ),
                      ),
                      _BudgetCards(items: budgetItems, app: app),
                    ],
                    StripHeader(
                      title: 'Recent activity',
                      action: 'See all',
                      onAction: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const LedgerScreen()),
                      ),
                    ),
                    if (_recent.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kHairline),
                          ),
                          child: EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'No records this month',
                            message:
                                'Tap + to add your first expense or income.',
                            action: FilledButton(
                              onPressed: () => _openEditor(),
                              child: const Text('Add record'),
                            ),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kHairline),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < _recent.length; i++) ...[
                                TxnTile(
                                  txn: _recent[i],
                                  onTap: () => _openEditor(txn: _recent[i]),
                                ),
                                if (i != _recent.length - 1)
                                  const Divider(height: 1, indent: 54),
                              ],
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ] else ...[
                    _LegacyHome(
                      app: app,
                      month: _month,
                      income: income,
                      expense: expense,
                      saved: saved,
                      budgetItems: budgetItems,
                      recent: _recent,
                      onMonthChanged: (m) {
                        setState(() => _month = m);
                        _load();
                      },
                      onAdd: _openEditor,
                    ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: bazaar
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              backgroundColor: Brand.yellow,
              foregroundColor: Brand.ink,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: const Text(
                'Add expense',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            )
          : FloatingActionButton(
              onPressed: () => _openEditor(),
              child: const Icon(Icons.add),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bazaar header: yellow block with greeting, search and a stat strip
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  final AppState app;
  final double saved;
  final double income;
  final double expense;
  final VoidCallback onSearch;

  const _Header({
    required this.app,
    required this.saved,
    required this.income,
    required this.expense,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Brand.yellow,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 58,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/brand/innerforge_mark.png',
                          width: 62,
                          height: 42,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          semanticLabel: 'InnerForge Money logo',
                        ),
                        const SizedBox(height: 1),
                        const Text(
                          'INNERFORGE MONEY',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: Brand.ink,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.eco_outlined,
                              size: 13,
                              color: Brand.ink,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              saved >= 0 ? 'SAVING' : 'OVER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: saved >= 0 ? Brand.green : Brand.red,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(onTap: onSearch, child: const HeaderSearchBar()),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatPill(
                      label: 'Income',
                      value: app.fmt(income),
                      icon: Icons.south_west,
                      color: Brand.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatPill(
                      label: 'Spent',
                      value: app.fmt(expense),
                      icon: Icons.north_east,
                      color: Brand.red,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatPill(
                      label: 'Balance',
                      value: app.fmt(app.totalBalance),
                      icon: Icons.wallet_outlined,
                      color: Brand.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountStrip extends StatelessWidget {
  final AppState app;

  const _AccountStrip({required this.app});

  @override
  Widget build(BuildContext context) {
    final accounts = app.activeAccounts;
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: accounts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final a = accounts[i];
          final balance = app.balances[a.id] ?? 0;
          return AccountChip(
            icon: iconForKey(a.icon),
            name: a.name,
            balance: app.fmt(balance),
            negative: balance < 0,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LedgerScreen(accountId: a.id, title: a.name),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MonthStrip extends StatelessWidget {
  final AppState app;
  final DateTime month;
  final double income;
  final double expense;
  final double saved;
  final ValueChanged<DateTime> onMonthChanged;

  const _MonthStrip({
    required this.app,
    required this.month,
    required this.income,
    required this.expense,
    required this.saved,
    required this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kHairline),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 15, color: Brand.inkSoft),
                const SizedBox(width: 8),
                Text(
                  monthLabel(month),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Brand.ink,
                  ),
                ),
                const Spacer(),
                Text(
                  saved >= 0 ? 'Saved ${app.fmt(saved)}' : 'Over by ${app.fmt(saved.abs())}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: saved >= 0 ? Brand.green : Brand.red,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          MonthSwitcher(month: month, onChanged: onMonthChanged),
        ],
      ),
    );
  }
}

class _BudgetCards extends StatelessWidget {
  final List<({TxCategory category, double spent, double budget})> items;
  final AppState app;

  const _BudgetCards({required this.items, required this.app});

  @override
  Widget build(BuildContext context) {
    final visible = items.take(3).toList();
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final item = visible[i];
          final ratio = item.spent / item.budget;
          final over = ratio > 1;
          final color = over
              ? Brand.red
              : ratio > 0.85
                  ? const Color(0xFFB47B00)
                  : Brand.green;
          return Container(
            width: 168,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: over ? Brand.red.withValues(alpha: 0.5) : kHairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(iconForKey(item.category.icon),
                          size: 15, color: color),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Brand.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  '${app.fmt(item.spent)} / ${app.fmt(item.budget)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Brand.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: kHairline,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Original layout, kept for the other six themes
// ---------------------------------------------------------------------------

class _LegacyHome extends StatelessWidget {
  final AppState app;
  final DateTime month;
  final double income;
  final double expense;
  final double saved;
  final List<({TxCategory category, double spent, double budget})> budgetItems;
  final List<Txn> recent;
  final ValueChanged<DateTime> onMonthChanged;
  final void Function({Txn? txn, TxnType type}) onAdd;

  const _LegacyHome({
    required this.app,
    required this.month,
    required this.income,
    required this.expense,
    required this.saved,
    required this.budgetItems,
    required this.recent,
    required this.onMonthChanged,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        _BalanceHero(
          balance: app.totalBalance,
          accounts: app.activeAccounts
              .map((a) => (account: a, balance: app.balances[a.id] ?? 0))
              .toList(),
          currency: app.currency,
          decimals: app.settings.decimals,
        ),
        const SizedBox(height: 14),
        MonthSwitcher(month: month, onChanged: onMonthChanged),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Income',
                value: app.fmt(income),
                icon: Icons.south_west,
                color: const Color(0xFF27AE60),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Expense',
                value: app.fmt(expense),
                icon: Icons.north_east,
                color: scheme.error,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: saved >= 0 ? 'Saved' : 'Overspent',
                value: app.fmt(saved),
                icon: saved >= 0 ? Icons.savings_outlined : Icons.warning_amber,
                color: saved >= 0 ? scheme.primary : scheme.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        if (budgetItems.isNotEmpty) ...[
          SectionHeader(
            title: 'Budget watch',
            actionLabel: 'Manage',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BudgetScreen()),
            ),
          ),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              children: [
                for (var i = 0; i < budgetItems.take(3).length; i++) ...[
                  _LegacyBudgetRow(item: budgetItems[i], app: app),
                  if (i != budgetItems.take(3).length - 1)
                    const Divider(height: 20),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],
        SectionHeader(
          title: 'Recent',
          actionLabel: 'See all',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LedgerScreen()),
          ),
        ),
        if (recent.isEmpty)
          SurfaceCard(
            child: EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No records this month',
              message: 'Tap + to add your first expense or income.',
              action: FilledButton.tonal(
                onPressed: () => onAdd(),
                child: const Text('Add record'),
              ),
            ),
          )
        else
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < recent.length; i++) ...[
                  TxnTile(txn: recent[i], onTap: () => onAdd(txn: recent[i])),
                  if (i != recent.length - 1)
                    const Divider(height: 1, indent: 54),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _BalanceHero extends StatelessWidget {
  final double balance;
  final List<({Account account, double balance})> accounts;
  final String currency;
  final int decimals;

  const _BalanceHero({
    required this.balance,
    required this.accounts,
    required this.currency,
    required this.decimals,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.alphaBlend(
              scheme.primary.withValues(alpha: 0.65),
              scheme.tertiary,
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  size: 16, color: scheme.onPrimary.withValues(alpha: 0.85)),
              const SizedBox(width: 6),
              Text(
                'TOTAL BALANCE',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimary.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            money(balance, symbol: currency, decimals: decimals),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: scheme.onPrimary,
            ),
          ),
          const SizedBox(height: 16),
          if (accounts.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final a in accounts) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: scheme.onPrimary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        children: [
                          Icon(iconForKey(a.account.icon),
                              size: 14, color: scheme.onPrimary),
                          const SizedBox(width: 6),
                          Text(
                            '${a.account.name}  '
                            '${money(a.balance, symbol: currency, decimals: 0)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegacyBudgetRow extends StatelessWidget {
  final ({TxCategory category, double spent, double budget}) item;
  final AppState app;

  const _LegacyBudgetRow({required this.item, required this.app});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = item.budget <= 0 ? 0.0 : item.spent / item.budget;
    final over = ratio > 1;
    final color = over
        ? theme.colorScheme.error
        : ratio > 0.8
            ? const Color(0xFFF2994A)
            : colorFromHex(item.category.colorHex);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TintedIcon(
                icon: iconForKey(item.category.icon),
                color: color,
                size: 34,
                iconSize: 17,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.category.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
              Text(
                '${app.fmt(item.spent)} / ${app.fmt(item.budget)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: over
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          BudgetBar(value: ratio, color: color),
        ],
      ),
    );
  }
}

/// Global search across every record.
class _QuickSearchPage extends StatefulWidget {
  const _QuickSearchPage();

  @override
  State<_QuickSearchPage> createState() => _QuickSearchPageState();
}

class _QuickSearchPageState extends State<_QuickSearchPage> {
  final _controller = TextEditingController();
  List<Txn> _results = const [];
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    setState(() => _busy = true);
    final app = context.read<AppState>();
    final all = await app.filterTxns();
    final needle = q.toLowerCase().trim();
    final catNames = {
      for (final c in app.categories) c.id!: c.name.toLowerCase()
    };
    final results = needle.isEmpty
        ? <Txn>[]
        : all.where((t) {
            final catName = catNames[t.categoryId] ?? '';
            return t.note.toLowerCase().contains(needle) ||
                catName.contains(needle) ||
                t.amount.toString().contains(needle);
          }).toList();
    if (!mounted) return;
    setState(() {
      _results = results;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search notes, categories, amounts',
            border: InputBorder.none,
            filled: false,
            isDense: true,
          ),
          onChanged: _search,
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                _search('');
              },
            ),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              ? const EmptyState(
                  icon: Icons.search,
                  title: 'Search your records',
                  message: 'Type a note, category name or amount.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: _results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) => TxnTile(
                    txn: _results[i],
                    showDate: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            TxnEditorScreen(existing: _results[i]),
                      ),
                    ),
                  ),
                ),
    );
  }
}
