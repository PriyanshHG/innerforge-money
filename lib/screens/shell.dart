import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme/theme.dart';
import '../widgets/bazaar.dart';
import '../widgets/startup_loading_screen.dart';
import 'accounts_screen.dart';
import 'analysis_screen.dart';
import 'budget_screen.dart';
import 'home_screen.dart';
import 'ledger_screen.dart';
import 'settings_screen.dart';
import 'txn_editor.dart';

/// Bottom-nav container: Home, Analysis, Expenses, Budget, Accounts, Settings.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _showTabLoading = false;
  bool _fadeOutTabLoading = false;
  int _tabLoadGeneration = 0;

  void _selectTab(int index) {
    if (index == _index) return;
    final generation = ++_tabLoadGeneration;
    setState(() {
      _index = index;
      _visited.add(index);
      _showTabLoading = true;
      _fadeOutTabLoading = false;
    });
    Future<void>.delayed(
      forgeLoadingTransitionDuration - forgeLoadingFadeDuration,
      () {
        if (!mounted || generation != _tabLoadGeneration) return;
        setState(() => _fadeOutTabLoading = true);
        Future<void>.delayed(forgeLoadingFadeDuration, () {
          if (!mounted || generation != _tabLoadGeneration) return;
          setState(() => _showTabLoading = false);
        });
      },
    );
  }

  /// Tabs are built the first time they are opened, so a cold start runs one
  /// set of queries instead of loading every screen at once.
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskAccounts());
  }

  /// First run only: ask which financial accounts the user wants to track.
  Future<void> _maybeAskAccounts() async {
    final app = context.read<AppState>();
    if (app.settings.bazaarDone) return;
    if (!mounted) return;

    final selection = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ForgeColors.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => AccountPickerSheet(
        onDone: (chosen) => Navigator.pop(sheetContext, chosen),
      ),
    );
    if (selection == null) return;

    final existing = {for (final a in app.accounts) a.name: a};
    for (final preset in AccountPickerSheet.presets) {
      final wanted = selection.contains(preset.name);
      final account = existing[preset.name];
      if (wanted && account == null) {
        await app.saveAccount(
          Account(
            name: preset.name,
            icon: preset.icon,
            sortOrder: app.accounts.length,
          ),
        );
      } else if (wanted && !account!.active) {
        await app.saveAccount(account.copyWith(active: true));
      } else if (!wanted && account != null && account.active) {
        await app.deleteAccount(account.id!);
      }
    }
    await app.completeBazaarSetup();
  }

  static const _pages = [
    HomeScreen(),
    AnalysisScreen(),
    LedgerScreen(title: 'Expenses', fixedType: TxnType.expense),
    BudgetScreen(),
    AccountsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(
            index: _index,
            children: [
              for (var i = 0; i < _pages.length; i++)
                _visited.contains(i) ? _pages[i] : const SizedBox.shrink(),
            ],
          ),
          if (_showTabLoading)
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: _fadeOutTabLoading ? 0 : 1,
                duration: forgeLoadingFadeDuration,
                curve: Curves.easeInOutCubic,
                child: const AbsorbPointer(child: StartupLoadingScreen()),
              ),
            ),
        ],
      ),
      // HomeScreen already owns its branded add button; showing a second
      // shell-level FAB there makes the two buttons overlap on small screens.
      floatingActionButton:
          _showTabLoading || _index == 0 || _index == 5
              ? null
              : FloatingActionButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TxnEditorScreen()),
                  ),
                  tooltip: 'Add record',
                  child: const Icon(Icons.add),
                ),
      bottomNavigationBar: _showTabLoading
          ? null
          : Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.hairline)),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _selectTab,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.insights_outlined),
                    selectedIcon: Icon(Icons.insights),
                    label: 'Analysis',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long),
                    label: 'Expenses',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.savings_outlined),
                    selectedIcon: Icon(Icons.savings),
                    label: 'Budget',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.account_balance_wallet_outlined),
                    selectedIcon: Icon(Icons.account_balance_wallet),
                    label: 'Accounts',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: 'Settings',
                  ),
                ],
              ),
            ),
    );
  }
}
