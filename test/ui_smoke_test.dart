import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/models.dart';
import 'package:innerforge_money/theme/theme.dart';
import 'package:innerforge_money/utils/format.dart';
import 'package:innerforge_money/utils/icons.dart';
import 'package:innerforge_money/widgets/common.dart';
import 'package:innerforge_money/widgets/loading_route_observer.dart';
import 'package:innerforge_money/widgets/month_switcher.dart';
import 'package:innerforge_money/widgets/page_background.dart';
import 'package:innerforge_money/widgets/startup_loading_screen.dart';

/// Light-weight widget checks: no database, no provider, so this compiles
/// quickly and runs anywhere. Proves the presentation layer builds and lays
/// out correctly in both appearances.
void main() {
  Widget wrap(Widget child, {int theme = 0}) => MaterialApp(
        theme: buildTheme(theme),
        home: Scaffold(body: child),
      );

  testWidgets('light and dark appearances build red-and-black schemes',
      (tester) async {
    for (final index in [0, 5, 6]) {
      await tester.pumpWidget(wrap(const Text('ok'), theme: index));
      await tester.pumpAndSettle();
      expect(find.text('ok'), findsOneWidget);
      final theme = Theme.of(tester.element(find.text('ok')));
      final colors = ForgeColors.of(tester.element(find.text('ok')));
      expect(theme.brightness, index == 0 ? Brightness.light : Brightness.dark);
      expect(theme.colorScheme.primary, colors.accent);
      expect(colors.headerStart, isNot(colors.canvas));
    }
  });

  testWidgets('startup loader shows InnerForge branding and progress',
      (tester) async {
    for (final theme in [0, 5]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(theme),
          home: const StartupLoadingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 180));

      expect(find.text('INNERFORGE'), findsOneWidget);
      expect(find.text('MONEY MANAGER'), findsOneWidget);
      expect(find.text('Preparing your dashboard'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(CustomPaint), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/backgrounds/innerforge_wave_background.png',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('route loader holds through the full transition', (tester) async {
    final observer = LoadingRouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: Center(
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Back'),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open page'),
              ),
            ),
          ),
        ),
      ),
    );

    for (var visit = 0; visit < 2; visit++) {
      await tester.tap(find.text('Open page'));
      await tester.pump();
      expect(find.text('Preparing your dashboard'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.text('Preparing your dashboard'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Preparing your dashboard'), findsNothing);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('shared image background renders in light and dark modes',
      (tester) async {
    for (final theme in [0, 5]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(theme),
          home: ForgePageBackground(
            isDark: theme != 0,
            child: const Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(child: Text('page content')),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('page content'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('SurfaceCard, TintedIcon and BudgetBar lay out', (tester) async {
    await tester.pumpWidget(wrap(
      Column(
        children: [
          const SurfaceCard(child: Text('card body')),
          const TintedIcon(icon: Icons.restaurant, color: Color(0xFFF2994A)),
          BudgetBar(value: 0.42, color: const Color(0xFF4C5FD5)),
          BudgetBar(value: 3.4, color: const Color(0xFFEB5757)),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('card body'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('EmptyState renders title, message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(wrap(
      EmptyState(
        icon: Icons.receipt_long,
        title: 'No records this month',
        message: 'Tap + to add your first expense.',
        action: FilledButton(
          onPressed: () => tapped = true,
          child: const Text('Add record'),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No records this month'), findsOneWidget);
    await tester.tap(find.text('Add record'));
    expect(tapped, isTrue);
  });

  testWidgets('MonthSwitcher moves back freely but not past this month',
      (tester) async {
    final now = DateTime.now();
    DateTime? changed;
    await tester.pumpWidget(wrap(
      MonthSwitcher(month: now, onChanged: (m) => changed = m),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_left));
    expect(changed, isNotNull);
    expect(changed!.month, DateTime(now.year, now.month - 1, 1).month);

    changed = null;
    await tester.tap(find.byIcon(Icons.chevron_right));
    expect(changed, isNull);
  });

  testWidgets('SectionHeader shows its action and fires it', (tester) async {
    var fired = false;
    await tester.pumpWidget(wrap(
      SectionHeader(
        title: 'Budget watch',
        actionLabel: 'Manage',
        onAction: () => fired = true,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Budget watch'), findsOneWidget);
    await tester.tap(find.text('Manage'));
    expect(fired, isTrue);
  });

  test('icon + colour helpers are total (never throw on bad input)', () {
    expect(iconForKey('food'), Icons.restaurant_outlined);
    expect(iconForKey('not-a-real-key'), Icons.label_outline);
    expect(colorFromHex('#F2994A'), const Color(0xFFF2994A));
    expect(colorFromHex('garbage'), isA<Color>());
    expect(hexFromColor(const Color(0xFF4C5FD5)), '#4C5FD5');
    expect(iconKeys, isNotEmpty);
  });

  test('money helpers format Indian-style and compact values', () {
    expect(money(1234.5, symbol: '₹', decimals: 2), contains('₹'));
    expect(money(-50, symbol: '₹', decimals: 0), contains('50'));
    expect(compactMoney(150000), '₹1.50L');
    expect(compactMoney(25000000), '₹2.50Cr');
    expect(compactMoney(2500), '₹2.5k');
  });

  test('date labels collapse to Today / Yesterday', () {
    final now = DateTime.now();
    expect(dayLabel(now), 'Today');
    expect(dayLabel(now.subtract(const Duration(days: 1))), 'Yesterday');
    expect(monthLabel(DateTime(2026, 3, 1)), 'Mar 2026');
    expect(startOfMonth(DateTime(2026, 3, 17)), DateTime(2026, 3, 1));
  });

  test('legacy appearance indexes keep existing light or dark behavior', () {
    expect(AppSettings(themeIndex: 0).isDarkMode, isFalse);
    expect(AppSettings(themeIndex: 4).isDarkMode, isFalse);
    expect(AppSettings(themeIndex: 5).isDarkMode, isTrue);
    expect(AppSettings(themeIndex: 6).isDarkMode, isTrue);
  });

  test('model copyWith keeps or overrides the right fields', () {
    const cat = TxCategory(
      id: 1,
      name: 'Food',
      type: TxnType.expense,
      budget: 5000,
    );
    expect(cat.copyWith(name: 'Dining').budget, 5000);
    expect(cat.copyWith(clearBudget: true).budget, isNull);

    const acc = Account(id: 2, name: 'Cash', openingBalance: 100);
    expect(acc.copyWith(openingBalance: 250).name, 'Cash');
    expect(acc.toMap()['opening_balance'], 100);
  });
}
