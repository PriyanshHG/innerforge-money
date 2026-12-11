import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../utils/icons.dart';
import '../widgets/common.dart';
import 'ledger_screen.dart';

/// Wallet / bank / card balances, one card per account.
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  Future<void> _editAccount(BuildContext context, {Account? existing}) async {
    final app = context.read<AppState>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    final openingController = TextEditingController(
      text: existing == null || existing.openingBalance == 0
          ? ''
          : existing.openingBalance.toString(),
    );
    var icon = existing?.icon ?? 'wallet';
    String? openingBalanceError;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'New account' : 'Edit account',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Account name'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final key in ['wallet', 'cash', 'bank', 'card',
                        'savings', 'phone', 'business'])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setSheetState(() => icon = key),
                          child: Container(
                            width: 44,
                            decoration: BoxDecoration(
                              color: icon == key
                                  ? Theme.of(ctx)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.18)
                                  : Theme.of(ctx).cardTheme.color,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              iconForKey(key),
                              size: 20,
                              color: icon == key
                                  ? Theme.of(ctx).colorScheme.primary
                                  : null,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: openingController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) {
                  if (openingBalanceError != null) {
                    setSheetState(() => openingBalanceError = null);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Opening balance',
                  prefixText: '${app.currency} ',
                  errorText: openingBalanceError,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Opening balance is the money already in this account before '
                'you started tracking here.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  final raw = openingController.text.trim();
                  final opening = raw.isEmpty
                      ? 0.0
                      : double.tryParse(raw.replaceAll(',', '.'));
                  if (opening == null || !opening.isFinite) {
                    setSheetState(() {
                      openingBalanceError = 'Enter a valid opening balance';
                    });
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                child: Text(existing == null ? 'Create account' : 'Save'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );

    if (saved != true) return;
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    final opening =
        double.tryParse(openingController.text.replaceAll(',', '.')) ?? 0;
    await app.saveAccount(
      Account(
        id: existing?.id,
        name: name,
        icon: icon,
        openingBalance: opening,
        sortOrder: existing?.sortOrder ?? app.accounts.length,
        active: existing?.active ?? true,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Account a) async {
    final app = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${a.name}?'),
        content: const Text(
          'If this account has records, it is archived instead of deleted so '
          'your history stays intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final removed = await app.deleteAccount(a.id!);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(removed ? 'Account deleted' : 'Account archived'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            onPressed: () => _editAccount(context),
            icon: const Icon(Icons.add),
            tooltip: 'New account',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: theme.colorScheme.primary.withValues(alpha: 0.09),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Combined balance',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  app.fmt(app.totalBalance),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'All accounts'),
          for (final a in app.accounts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                onTap: () => _editAccount(context, existing: a),
                child: Row(
                  children: [
                    TintedIcon(
                      icon: iconForKey(a.icon),
                      color: a.active
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface
                              .withValues(alpha: 0.4),
                      size: 44,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                a.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: a.active
                                      ? null
                                      : theme.colorScheme.onSurface
                                          .withValues(alpha: 0.45),
                                ),
                              ),
                              if (!a.active) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '· archived',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            app.fmt(app.balances[a.id] ?? 0),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: (app.balances[a.id] ?? 0) < 0
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Records',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LedgerScreen(
                            accountId: a.id,
                            title: a.name,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.receipt_long_outlined, size: 20),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: () => _confirmDelete(context, a),
                      icon: const Icon(Icons.delete_outline, size: 20),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
