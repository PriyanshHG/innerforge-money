import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/reports.dart';
import '../state.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'accounts_screen.dart';
import 'categories_screen.dart';
import 'passcode_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          const SectionHeader(title: 'Personalise'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Currency & decimals'),
                  subtitle: Text(
                    '${app.settings.currencySymbol} · '
                    '${app.settings.decimals} decimal places',
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CurrencyScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Theme'),
                  subtitle: Text(kPalettes[app.settings.themeIndex].name),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ThemeScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.calendar_view_week_outlined),
                  title: const Text('Week starts on'),
                  subtitle: Text(
                    app.settings.firstDayOfWeek == 1 ? 'Monday' : 'Sunday',
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WeekStartScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Manage'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Accounts'),
                  subtitle: Text('${app.accounts.length} accounts'),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccountsScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.label_outline),
                  title: const Text('Categories'),
                  subtitle: Text('${app.categories.length} categories'),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Privacy & security'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: const Text('Passcode lock'),
                  subtitle: const Text('Ask for a PIN when the app opens'),
                  value: app.settings.passcodeEnabled,
                  onChanged: (v) async {
                    if (v) {
                      final pin = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) => const SetPasscodeScreen(),
                        ),
                      );
                      if (pin != null) await app.enablePasscode(pin);
                    } else {
                      final ok = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const ConfirmPasscodeScreen(),
                        ),
                      );
                      if (ok == true) await app.disablePasscode();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Data'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Backup to file'),
                  subtitle: const Text(
                    'JSON backup of accounts, categories & transactions',
                  ),
                  onTap: () => _exportBackup(context),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: const Text('Restore from backup'),
                  subtitle: const Text(
                    'Replaces current accounts, categories & transactions',
                  ),
                  onTap: () => _restoreBackup(context),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.cloud_done_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Android Auto Backup can restore app data after '
                          'reinstall when device backup is enabled.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Export CSV'),
                  subtitle: const Text('Open in Excel or Sheets'),
                  onTap: () => _exportCsv(context),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: const Text('PDF statement'),
                  subtitle: const Text('This month, print-ready'),
                  onTap: () => _exportPdf(context),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined,
                      color: theme.colorScheme.error),
                  title: Text(
                    'Erase all data',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  subtitle: const Text('Cannot be undone'),
                  onTap: () => _wipe(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Text(
                  'InnerForge Money',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Version 1.0.0 · no in-app sync',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 240,
                  child: Text(
                    'No app account, ads, or tracking. Android may include '
                    'app data in device backup if enabled in system settings.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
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

  Future<void> _exportBackup(BuildContext context) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await app.exportBackup();
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'InnerForge Money backup',
      );
      messenger.showSnackBar(
        SnackBar(content: Text('Backup saved: ${file.path.split('/').last}')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Backup failed: $e')));
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final csv = await app.exportCsv();
      final dir = Directory.systemTemp.createTempSync('innerforge');
      final file = File('${dir.path}/innerforge-records.csv');
      await file.writeAsString(csv);
      await Share.shareXFiles([XFile(file.path)], subject: 'InnerForge CSV');
      messenger.showSnackBar(const SnackBar(content: Text('CSV ready')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  Future<void> _exportPdf(BuildContext context) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = DateTime.now();
      final totals = await app.monthTotals(now);
      final txns = await app.filterTxns(
        from: startOfMonth(now),
        to: endOfMonth(now),
      );
      await Reports.shareMonthStatement(
        app: app,
        month: now,
        totals: totals,
        txns: txns,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('PDF failed: $e')));
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);

    final result = await FilePicker.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    try {
      final content = file.bytes != null
          ? String.fromCharCodes(file.bytes!)
          : await File(file.path!).readAsString();
      final counts = await app.restoreBackup(content);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Restored ${counts.txns} records, ${counts.accounts} accounts, '
            '${counts.categories} categories',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Restore failed: $e')));
    }
  }

  Future<void> _wipe(BuildContext context) async {
    final app = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Erase everything?'),
        content: const Text(
          'All accounts, categories and records will be deleted. Export a '
          'backup first if you might need them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.wipeAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All data erased')),
    );
  }
}

class CurrencyScreen extends StatelessWidget {
  const CurrencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final symbols = [...kCurrencies, app.settings.currencySymbol]
        .toSet()
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Currency')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SectionHeader(title: 'Symbol'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final s in symbols)
                GestureDetector(
                  onTap: () => app.setCurrency(s, app.settings.decimals),
                  child: Container(
                    width: 56,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: app.settings.currencySymbol == s
                          ? Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.16)
                          : Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(12),
                      border: app.settings.currencySymbol == s
                          ? Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 1.6)
                          : null,
                    ),
                    child: Text(s, style: const TextStyle(fontSize: 17)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Decimal places'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final d in [0, 1, 2, 3])
                  RadioListTile<int>(
                    value: d,
                    groupValue: app.settings.decimals,
                    title: Text(d == 0 ? 'None (₹1200)' : '$d (${
                        (1234.5678).toStringAsFixed(d)})'),
                    onChanged: (v) {
                      if (v != null) {
                        app.setCurrency(app.settings.currencySymbol, v);
                      }
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SurfaceCard(
            child: Row(
              children: [
                const Icon(Icons.visibility_outlined, size: 18),
                const SizedBox(width: 12),
                Text(
                  'Preview: ${app.fmt(1234.5)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Theme')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (var i = 0; i < kPalettes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                onTap: () => app.setTheme(i),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: kPalettes[i].seed,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        kPalettes[i].brightness == Brightness.dark
                            ? Icons.dark_mode
                            : Icons.light_mode,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        kPalettes[i].name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ),
                    if (app.settings.themeIndex == i)
                      Icon(Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class WeekStartScreen extends StatelessWidget {
  const WeekStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Week starts on')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                RadioListTile<int>(
                  value: 1,
                  groupValue: app.settings.firstDayOfWeek,
                  title: const Text('Monday'),
                  onChanged: (v) => app.setFirstDayOfWeek(1),
                ),
                RadioListTile<int>(
                  value: 7,
                  groupValue: app.settings.firstDayOfWeek,
                  title: const Text('Sunday'),
                  onChanged: (v) => app.setFirstDayOfWeek(7),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
