import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:innerforge_money/theme/theme.dart';
// Brand lives in theme.dart; bazaar.dart re-exports the helpers we use below.
import 'package:innerforge_money/widgets/bazaar.dart';
import 'package:innerforge_money/widgets/common.dart';
import 'package:innerforge_money/widgets/month_switcher.dart';

/// Widget smoke tests. These only build self-contained widgets (no provider,
/// no database), so they are stable on CI. Layout assertions are kept loose
/// on purpose — CI font metrics differ from a real device.
void main() {
  Widget host(Widget child, {int themeIndex = 0, double width = 400}) => MaterialApp(
        theme: buildTheme(themeIndex),
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      );

  testWidgets('every theme builds', (tester) async {
    for (var i = 0; i < kPalettes.length; i++) {
      await tester.pumpWidget(host(const Text('ok'), themeIndex: i));
      await tester.pumpAndSettle();
      expect(find.text('ok'), findsOneWidget);
    }
  });

  testWidgets('bazaar theme advertises itself via ThemeExtension', (tester) async {
    await tester.pumpWidget(host(const Text('x'), themeIndex: 0));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.text('x'));
    expect(isBazaar(ctx), isTrue);

    await tester.pumpWidget(host(const Text('x'), themeIndex: 1));
    await tester.pumpAndSettle();
    expect(isBazaar(tester.element(find.text('x'))), isFalse);
  });

  testWidgets('SurfaceCard, TintedIcon, BudgetBar render', (tester) async {
    await tester.pumpWidget(host(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SurfaceCard(child: Text('card body')),
          const TintedIcon(icon: Icons.restaurant, color: Color(0xFFF2994A)),
          BudgetBar(value: 0.4, color: const Color(0xFF4C5FD5)),
          BudgetBar(value: 3.0, color: const Color(0xFFEB5757)),
        ],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('card body'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AccountChip lays out at strip height without overflow',
      (tester) async {
    await tester.pumpWidget(host(
      SizedBox(
        height: 84,
        child: Row(
          children: const [
            AccountChip(icon: Icons.payments_outlined, name: 'Cash',
                balance: '₹12,345'),
            AccountChip(icon: Icons.credit_card, name: 'Card',
                balance: '-₹2,340', negative: true),
          ],
        ),
      ),
      width: 340,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Cash'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuickActionTile fires its callback', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(
      QuickActionTile(
        icon: Icons.north_east,
        label: 'Expense',
        subtitle: 'Money out',
        tint: Brand.red,
        onTap: () => taps++,
      ),
      width: 140,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expense'));
    expect(taps, 1);
  });

  testWidgets('StripHeader action fires', (tester) async {
    var fired = false;
    await tester.pumpWidget(host(
      StripHeader(title: 'Your accounts', action: 'Manage',
          onAction: () => fired = true),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));
    expect(fired, isTrue);
  });

  testWidgets('MonthSwitcher goes back but not past this month', (tester) async {
    final now = DateTime.now();
    DateTime? changed;
    await tester.pumpWidget(host(
      MonthSwitcher(month: now, onChanged: (m) => changed = m),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_left));
    expect(changed, isNotNull);

    changed = null;
    await tester.tap(find.byIcon(Icons.chevron_right));
    expect(changed, isNull);
  });

  testWidgets('EmptyState renders and runs its action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(host(
      EmptyState(
        icon: Icons.receipt_long,
        title: 'No records this month',
        message: 'Tap + to add your first record.',
        action: FilledButton(
            onPressed: () => tapped = true, child: const Text('Add record')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No records this month'), findsOneWidget);
    await tester.tap(find.text('Add record'));
    expect(tapped, isTrue);
  });

  testWidgets('dark palettes really are dark', (tester) async {
    for (var i = 0; i < kPalettes.length; i++) {
      await tester.pumpWidget(host(const Text('x'), themeIndex: i));
      await tester.pumpAndSettle();
      final theme = Theme.of(tester.element(find.text('x')));
      expect(theme.brightness, kPalettes[i].brightness,
          reason: 'palette $i (${kPalettes[i].name}) brightness mismatch');
    }
  });
}
