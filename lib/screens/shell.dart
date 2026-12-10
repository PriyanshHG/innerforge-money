import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state.dart';
import '../theme/theme.dart';
import '../widgets/bazaar.dart';
import 'accounts_screen.dart';
import 'analysis_screen.dart';
import 'budget_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'txn_editor.dart';

/// Bottom-nav container: Home, Analysis, Budget, Accounts, Settings.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  /// Tabs are built the first time they are opened, so a cold start runs one
  /// set of queries instead of five.
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskAccounts());
  }

  /// First run only: ask which wallets the user actually tracks, the way a
  /// grocery app asks for your delivery location on open.
  Future<void> _maybeAskAccounts() async {
    final app = context.read<AppState>();
    if (app.settings.bazaarDone) return;
    if (!mounted) return;

    final selection = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
    BudgetScreen(),
    AccountsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _pages.length; i++)
            _visited.contains(i) ? _pages[i] : const SizedBox.shrink(),
        ],
      ),
      // HomeScreen already owns its branded add button; showing a second
      // shell-level FAB there makes the two buttons overlap on small screens.
      floatingActionButton: _index == 0 || _index == 4
          ? null
          : FloatingActionButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TxnEditorScreen()),
              ),
              tooltip: 'Add record',
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: isBazaar(context) ? Brand.hairline : Colors.transparent,
            ),
          ),
        ),
        child: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() {
          _index = i;
          _visited.add(i);
        }),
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
