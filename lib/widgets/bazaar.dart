import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Small square tile for a primary money action.
class QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color tint;
  final VoidCallback onTap;

  const QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: tint),
              ),
              const SizedBox(height: 11),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: colors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Themed search entry point placed inside the home hero.
class HeaderSearchBar extends StatelessWidget {
  final String hint;
  final VoidCallback? onTap;

  const HeaderSearchBar({
    super.key,
    this.hint = 'Search transactions, notes…',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return Material(
      color: colors.headerChip,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : colors.hairline,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 20, color: colors.inkSoft),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(fontSize: 13.5, color: colors.inkSoft),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.arrow_forward_rounded,
                  size: 18, color: colors.inkSoft.withValues(alpha: 0.75)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact summary stat used in the home hero.
class StatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const StatPill({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: colors.headerChip,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : colors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 0.45,
                    fontWeight: FontWeight.w700,
                    color: colors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
                color: colors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal account chip showing the balance for one wallet.
class AccountChip extends StatelessWidget {
  final IconData icon;
  final String name;
  final String balance;
  final bool negative;
  final VoidCallback? onTap;

  const AccountChip({
    super.key,
    required this.icon,
    required this.name,
    required this.balance,
    this.negative = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 140,
          padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.hairline),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 25,
                    height: 25,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 14, color: colors.accent),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  balance,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: negative ? colors.danger : colors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Category shortcut for quick expense entry.
class CategoryShortcut extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const CategoryShortcut({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 66,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, size: 23, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section title row with a compact trailing action.
class StripHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const StripHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: colors.ink,
              ),
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    Text(
                      action!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.accent,
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 16, color: colors.accent),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom sheet used on first run so the user picks which wallets they track.
class AccountPickerSheet extends StatefulWidget {
  final ValueChanged<List<String>> onDone;

  const AccountPickerSheet({super.key, required this.onDone});

  static const presets = <({String name, String icon, IconData material})>[
    (name: 'Cash', icon: 'cash', material: Icons.payments_outlined),
    (name: 'Bank', icon: 'bank', material: Icons.account_balance_outlined),
    (name: 'Card', icon: 'card', material: Icons.credit_card),
    (name: 'UPI', icon: 'phone', material: Icons.smartphone_outlined),
    (name: 'Savings', icon: 'savings', material: Icons.savings_outlined),
  ];

  @override
  State<AccountPickerSheet> createState() => _AccountPickerSheetState();
}

class _AccountPickerSheetState extends State<AccountPickerSheet> {
  final _selected = <String>{'Cash', 'Bank'};

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Where does your money live?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pick the accounts you want to track. You can add more later.',
                style: TextStyle(fontSize: 12.5, color: colors.inkSoft),
              ),
              const SizedBox(height: 18),
              for (final preset in AccountPickerSheet.presets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() {
                      if (_selected.contains(preset.name)) {
                        _selected.remove(preset.name);
                      } else {
                        _selected.add(preset.name);
                      }
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selected.contains(preset.name)
                              ? colors.accent
                              : colors.hairline,
                          width: _selected.contains(preset.name) ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: colors.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(preset.material,
                                size: 18, color: colors.accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              preset.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: colors.ink,
                              ),
                            ),
                          ),
                          Icon(
                            _selected.contains(preset.name)
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 20,
                            color: _selected.contains(preset.name)
                                ? colors.accent
                                : colors.hairline,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => widget.onDone(_selected.toList()),
                child: Text('Start with ${_selected.length} account'
                    '${_selected.length == 1 ? '' : 's'}'),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
