import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../utils/format.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';
import '../widgets/month_switcher.dart';
import 'ledger_screen.dart';

/// Analysis: monthly flow chart, category donut, category ranking and a
/// calendar breakdown for any given month.
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  DateTime _calendarMonth = DateTime.now();
  Map<int, ({double income, double expense})> _calendar = const {};
  Map<int, double> _spent = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final cal = await app.calendarTotals(_calendarMonth);
    final spent = await app.spentThisMonth();
    if (!mounted) return;
    setState(() {
      _calendar = cal;
      _spent = spent;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final series = app.monthlySeries;

    final totalIncome = series.fold<double>(0, (s, m) => s + m.income);
    final totalExpense = series.fold<double>(0, (s, m) => s + m.expense);
    final avgExpense = series.isEmpty ? 0.0 : totalExpense / series.length;

    final expenseCats =
        app.activeCategories.where((c) => c.type == TxnType.expense).toList();
    final spentList = expenseCats
        .map((c) => (category: c, amount: _spent[c.id] ?? 0.0))
        .where((e) => e.amount > 0)
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final spentTotal =
        spentList.fold<double>(0, (s, e) => s + e.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Analysis')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          _RangePicker(
            value: app.range,
            onChanged: (r) => app.setRange(r),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Income',
                  value: app.fmt(totalIncome),
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                  label: 'Expense',
                  value: app.fmt(totalExpense),
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                  label: 'Avg / mo',
                  value: app.fmt(avgExpense),
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Monthly flow'),
          SurfaceCard(
            padding: const EdgeInsets.fromLTRB(8, 18, 16, 8),
            child: SizedBox(
              height: 210,
              child: series.every((m) => m.income == 0 && m.expense == 0)
                  ? const Center(
                      child: Text('No data yet — add a few records'),
                    )
                  : BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: _maxY(series),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: _gridStep(series),
                          getDrawingHorizontalLine: (v) => FlLine(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.06),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 42,
                              interval: _gridStep(series),
                              getTitlesWidget: (v, meta) => Text(
                                v == 0 ? '' : compactMoney(v, symbol: ''),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 26,
                              getTitlesWidget: (v, meta) {
                                final i = v.toInt();
                                if (i < 0 || i >= series.length) {
                                  return const SizedBox.shrink();
                                }
                                final month = series[i].month;
                                final isLongRange = series.length > 12;
                                if (isLongRange && month.month != 1) {
                                  return const SizedBox.shrink();
                                }
                                final label = isLongRange
                                    ? month.year.toString()
                                    : monthShort(month);
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < series.length; i++)
                            BarChartGroupData(
                              x: i,
                              barsSpace: 3,
                              barRods: [
                                BarChartRodData(
                                  toY: series[i].income,
                                  width: series.length > 8 ? 6 : 9,
                                  color: theme.colorScheme.secondary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                BarChartRodData(
                                  toY: series[i].expense,
                                  width: series.length > 8 ? 6 : 9,
                                  color: theme.colorScheme.error,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendDot(color: theme.colorScheme.secondary, label: 'Income'),
              const SizedBox(width: 16),
              _LegendDot(color: theme.colorScheme.error, label: 'Expense'),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Spending by category · this month'),
          SurfaceCard(
            child: spentList.isEmpty
                ? const SizedBox(
                    height: 120,
                    child: Center(child: Text('No expenses this month')),
                  )
                : Column(
                    children: [
                      SizedBox(
                        height: 190,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 52,
                            sections: [
                              for (final e in spentList)
                                PieChartSectionData(
                                  value: e.amount,
                                  color: colorFromHex(e.category.colorHex),
                                  radius: 26,
                                  showTitle: false,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final e in spentList.take(6))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: colorFromHex(e.category.colorHex),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  e.category.name,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Text(
                                '${(e.amount / (spentTotal == 0 ? 1 : spentTotal) * 100).toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                app.fmt(e.amount),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LedgerScreen(
                                title: 'Expenses',
                              ),
                            ),
                          ),
                          child: const Text('View records'),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Calendar'),
          MonthSwitcher(
            month: _calendarMonth,
            onChanged: (m) {
              setState(() => _calendarMonth = m);
              _load();
            },
          ),
          _CalendarHeat(
            month: _calendarMonth,
            data: _calendar,
            firstDayOfWeek: app.settings.firstDayOfWeek,
            currency: app.currency,
          ),
        ],
      ),
    );
  }

  double _maxY(List<({DateTime month, double income, double expense})> s) {
    var m = 0.0;
    for (final e in s) {
      if (e.income > m) m = e.income;
      if (e.expense > m) m = e.expense;
    }
    return m == 0 ? 100 : m * 1.18;
  }

  double _gridStep(List<({DateTime month, double income, double expense})> s) {
    final max = _maxY(s);
    return max / 4;
  }
}

class _RangePicker extends StatelessWidget {
  final AnalysisRange value;
  final ValueChanged<AnalysisRange> onChanged;

  const _RangePicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final r in AnalysisRange.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: value == r
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    analysisRangeLabel(r),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: value == r
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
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
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(
              fontSize: 11.5,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            )),
      ],
    );
  }
}

/// Month grid where each day is tinted by spend intensity. Tap a day to see
/// that day's records.
class _CalendarHeat extends StatelessWidget {
  final DateTime month;
  final Map<int, ({double income, double expense})> data;
  final int firstDayOfWeek;
  final String currency;

  const _CalendarHeat({
    required this.month,
    required this.data,
    required this.firstDayOfWeek,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1=Mon
    final leading = (firstWeekday - firstDayOfWeek) % 7;

    var maxSpend = 0.0;
    for (final v in data.values) {
      if (v.expense > maxSpend) maxSpend = v.expense;
    }

    final weekdayLabels = firstDayOfWeek == 1
        ? ['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              for (final l in weekdayLabels)
                Expanded(
                  child: Text(
                    l,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leading + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              if (index < leading) return const SizedBox.shrink();
              final day = index - leading + 1;
              final entry = data[day];
              final intensity = (maxSpend == 0 || entry == null)
                  ? 0.0
                  : (entry.expense / maxSpend).clamp(0.0, 1.0);
              final hasIncome = (entry?.income ?? 0) > 0;
              final isToday = DateTime.now().year == month.year &&
                  DateTime.now().month == month.month &&
                  DateTime.now().day == day;

              return InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _DayRecordsScreen(
                        day: DateTime(month.year, month.month, day),
                      ),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: intensity == 0
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.03)
                        : theme.colorScheme.error
                            .withValues(alpha: 0.12 + intensity * 0.55),
                    borderRadius: BorderRadius.circular(9),
                    border: isToday
                        ? Border.all(color: theme.colorScheme.primary, width: 1.6)
                        : null,
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                intensity > 0.5 ? FontWeight.w700 : FontWeight.w500,
                            color: intensity > 0.55
                                ? Colors.white
                                : theme.colorScheme.onSurface
                                    .withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      if (hasIncome)
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Light',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
              const SizedBox(width: 6),
              for (final a in [0.15, 0.3, 0.45, 0.6, 0.75])
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withValues(alpha: a),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              const SizedBox(width: 3),
              Text(
                'Heavy',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayRecordsScreen extends StatefulWidget {
  final DateTime day;

  const _DayRecordsScreen({required this.day});

  @override
  State<_DayRecordsScreen> createState() => _DayRecordsScreenState();
}

class _DayRecordsScreenState extends State<_DayRecordsScreen> {
  List<Txn> _txns = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final result = await app.txnsForDay(widget.day);
    if (!mounted) return;
    setState(() => _txns = result);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    var income = 0.0;
    var expense = 0.0;
    for (final t in _txns) {
      if (t.type == TxnType.income) income += t.amount;
      if (t.type == TxnType.expense) expense += t.amount;
    }

    return Scaffold(
      appBar: AppBar(title: Text(dayLabel(widget.day))),
      body: _txns.isEmpty
          ? const EmptyState(
              icon: Icons.event_busy,
              title: 'No records',
              message: 'Nothing was recorded on this day.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'Income',
                        value: app.fmt(income),
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        label: 'Expense',
                        value: app.fmt(expense),
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final t in _txns)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SurfaceCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: TintedIcon(
                          icon: iconForKey(
                            app.categoryById(t.categoryId)?.icon ?? 'category',
                          ),
                          color: colorFromHex(
                            app.categoryById(t.categoryId)?.colorHex ?? '#828282',
                          ),
                        ),
                        title: Text(
                          app.categoryById(t.categoryId)?.name ?? 'Record',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: t.note.isEmpty
                            ? Text(timeLabel(t.date))
                            : Text('${timeLabel(t.date)} · ${t.note}'),
                        trailing: Text(
                          _dayAmountText(t, app),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _dayAmountColor(t, theme),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

String _dayAmountText(Txn txn, AppState app) {
  switch (txn.type) {
    case TxnType.income:
      return '+${app.fmt(txn.amount)}';
    case TxnType.expense:
      return '-${app.fmt(txn.amount)}';
    case TxnType.transfer:
      return app.fmt(txn.amount);
  }
}

Color? _dayAmountColor(Txn txn, ThemeData theme) {
  switch (txn.type) {
    case TxnType.income:
      return theme.colorScheme.secondary;
    case TxnType.expense:
      return null;
    case TxnType.transfer:
      return theme.colorScheme.onSurface.withValues(alpha: 0.7);
  }
}
