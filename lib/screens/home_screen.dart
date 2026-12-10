import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'accounts_screen.dart';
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
    final colors = ForgeColors.of(context);
    final income = _totals?.income ?? 0;
    final expense = _totals?.expense ?? 0;
    final saved = income - expense;

    final budgetItems = <({TxCategory category, double spent, double budget})>[];
    for (final category in app.activeCategories) {
      final budget = category.budget ?? 0;
      if (budget <= 0) continue;
      budgetItems.add((
        category: category,
        spent: _spent[category.id] ?? 0,
        budget: budget,
      ));
    }
    budgetItems.sort(
      (a, b) => (b.spent / b.budget).compareTo(a.spent / a.budget),
    );

    final shortcuts = app.activeCategories
        .where((category) => category.type == TxnType.expense)
        .take(8)
        .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: colors.surface,
        systemNavigationBarIconBrightness:
            colors.isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.canvas,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HomeBackdropPainter(colors),
                ),
              ),
            ),
            RefreshIndicator(
              color: colors.accent,
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _Header(
                      app: app,
                      month: _month,
                      saved: saved,
                      income: income,
                      expense: expense,
                      onSearch: _search,
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 110),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        StripHeader(
                          title: 'Your accounts',
                          action: 'Manage',
                          onAction: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AccountsScreen(),
                            ),
                          ),
                        ),
                        _AccountStrip(app: app),
                        const StripHeader(title: 'Quick actions'),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: QuickActionTile(
                                  icon: Icons.north_east,
                                  label: 'Expense',
                                  subtitle: 'Money out',
                                  tint: colors.danger,
                                  onTap: () => _openEditor(),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: QuickActionTile(
                                  icon: Icons.south_west,
                                  label: 'Income',
                                  subtitle: 'Money in',
                                  tint: colors.success,
                                  onTap: () => _openEditor(type: TxnType.income),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: QuickActionTile(
                                  icon: Icons.swap_horiz,
                                  label: 'Transfer',
                                  subtitle: 'Between',
                                  tint: colors.transfer,
                                  onTap: () => _openEditor(type: TxnType.transfer),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (shortcuts.isNotEmpty) ...[
                          const StripHeader(title: 'Quick add by category'),
                          SizedBox(
                            height: 84,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              itemCount: shortcuts.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 2),
                              itemBuilder: (context, index) {
                                final category = shortcuts[index];
                                return CategoryShortcut(
                                  icon: iconForKey(category.icon),
                                  label: category.name,
                                  color: colorFromHex(category.colorHex),
                                  onTap: () => _openEditor(),
                                );
                              },
                            ),
                          ),
                        ],
                        _MonthStrip(
                          app: app,
                          month: _month,
                          saved: saved,
                          onMonthChanged: (month) {
                            setState(() => _month = month);
                            _load();
                          },
                        ),
                        if (budgetItems.isNotEmpty) ...[
                          StripHeader(
                            title: 'Budgets running',
                            action: 'Manage',
                            onAction: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const BudgetScreen(),
                              ),
                            ),
                          ),
                          _BudgetCards(items: budgetItems, app: app),
                        ],
                        StripHeader(
                          title: 'Recent activity',
                          action: 'See all',
                          onAction: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LedgerScreen(),
                            ),
                          ),
                        ),
                        if (_recent.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: colors.hairline),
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
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: colors.hairline),
                              ),
                              child: Column(
                                children: [
                                  for (var index = 0; index < _recent.length; index++) ...[
                                    TxnTile(
                                      txn: _recent[index],
                                      onTap: () => _openEditor(txn: _recent[index]),
                                    ),
                                    if (index != _recent.length - 1)
                                      const Divider(height: 1, indent: 54),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          icon: const Icon(Icons.add, size: 20),
          label: const Text(
            'Add expense',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Home backdrop: a quiet red contour motif that adds depth without competing
// with the account and transaction cards.
// ---------------------------------------------------------------------------

class _HomeBackdropPainter extends CustomPainter {
  const _HomeBackdropPainter(this.colors);

  final ForgeColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final center = Offset(size.width * 1.08, size.height * 0.42);
    final isDark = colors.isDark;

    canvas.drawCircle(
      center,
      size.width * 0.34,
      Paint()
        ..color = colors.accent.withValues(alpha: isDark ? 0.07 : 0.045),
    );

    final contourPaint = Paint()
      ..color = colors.accent.withValues(alpha: isDark ? 0.15 : 0.075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final radius in [0.19, 0.26, 0.33]) {
      canvas.drawCircle(center, size.width * radius, contourPaint);
    }

    final dotPaint = Paint()
      ..color = colors.accent.withValues(alpha: isDark ? 0.20 : 0.10);
    for (var row = 0; row < 4; row++) {
      for (var column = 0; column < 4; column++) {
        canvas.drawCircle(
          Offset(size.width - 24 - column * 13, size.height * 0.60 + row * 13),
          1.2,
          dotPaint,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HomeBackdropPainter oldDelegate) =>
      oldDelegate.colors.isDark != colors.isDark ||
      oldDelegate.colors.accent != colors.accent;
}

// ---------------------------------------------------------------------------
// Home hero: red-black identity, monthly status, search and summary cards
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  final AppState app;
  final DateTime month;
  final double saved;
  final double income;
  final double expense;
  final VoidCallback onSearch;

  const _Header({
    required this.app,
    required this.month,
    required this.saved,
    required this.income,
    required this.expense,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    final statusColor = saved < 0 ? colors.danger : colors.success;
    final statusLabel = saved > 0
        ? 'SAVING'
        : saved < 0
            ? 'OVER INCOME'
            : 'ON TRACK';
    final statusIcon = saved > 0
        ? Icons.savings_outlined
        : saved < 0
            ? Icons.trending_down_rounded
            : Icons.check_circle_outline_rounded;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.headerStart, colors.headerEnd],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: colors.headerEnd.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Transform.scale(
                      // Enlarge only the artwork; keep the existing badge fixed.
                      scale: 1.6,
                      child: Image.asset(
                        'assets/brand/innerforge_mark.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        semanticLabel: 'InnerForge Money logo',
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'INNERFORGE',
                          style: TextStyle(
                            color: colors.headerText,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.25,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'MONEY MANAGER',
                          style: TextStyle(
                            color: colors.headerText.withValues(alpha: 0.62),
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.65,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 5),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.55,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 19),
              Text(
                '${monthLabel(month).toUpperCase()} · MONTHLY SNAPSHOT',
                style: TextStyle(
                  color: colors.headerText.withValues(alpha: 0.62),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.85,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Money, in focus.',
                style: TextStyle(
                  color: colors.headerText,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 15),
              HeaderSearchBar(onTap: onSearch),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatPill(
                      label: 'Income',
                      value: app.fmt(income),
                      icon: Icons.south_west_rounded,
                      color: colors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatPill(
                      label: 'Spent',
                      value: app.fmt(expense),
                      icon: Icons.north_east_rounded,
                      color: colors.danger,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatPill(
                      label: 'Balance',
                      value: app.fmt(app.totalBalance),
                      icon: Icons.account_balance_wallet_outlined,
                      color: colors.accent,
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
  final double saved;
  final ValueChanged<DateTime> onMonthChanged;

  const _MonthStrip({
    required this.app,
    required this.month,
    required this.saved,
    required this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    final statusColor = saved >= 0 ? colors.success : colors.danger;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: colors.hairline),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_month_outlined,
                    size: 17, color: colors.accent),
                const SizedBox(width: 8),
                Text(
                  monthLabel(month),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colors.ink,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    saved >= 0
                        ? 'Saved ${app.fmt(saved)}'
                        : 'Over by ${app.fmt(saved.abs())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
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
    final colors = ForgeColors.of(context);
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
              ? colors.danger
              : ratio > 0.85
                  ? colors.warning
                  : colors.success;
          return Container(
            width: 174,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: over
                    ? colors.danger.withValues(alpha: 0.45)
                    : colors.hairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(iconForKey(item.category.icon),
                          size: 15, color: color),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        item.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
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
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: colors.hairline,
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
