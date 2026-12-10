import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// True when the user picked the bazaar theme. Widgets use this to switch to
/// the denser, bordered, quick-commerce layout.
bool isBazaar(BuildContext context) =>
    Theme.of(context).extension<BazaarStyle>()?.enabled ?? false;

Color get kInk => Brand.ink;
Color get kInkSoft => Brand.inkSoft;
Color get kHairline => Brand.hairline;

/// Small square tile with a pastel icon block — the quick-commerce
/// "quick action" pattern.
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: tint),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: Brand.ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: Brand.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White rounded search field that sits inside the yellow header.
class HeaderSearchBar extends StatelessWidget {
  final String hint;
  final VoidCallback? onTap;
  final bool readOnly;

  const HeaderSearchBar({
    super.key,
    this.hint = 'Search expenses, notes…',
    this.onTap,
    this.readOnly = true,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Icon(Icons.search, size: 20, color: Brand.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Brand.inkSoft,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.mic_none, size: 19, color: Brand.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact stat used inside the header strip: label on top, value below.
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Brand.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: Brand.ink,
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 132,
          padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kHairline),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Brand.yellowSoft,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(icon, size: 14, color: Brand.ink),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Brand.ink,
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
                    color: negative ? Brand.red : Brand.ink,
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

/// Circular category shortcut, mirroring the grocery aisle chips.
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 62,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Brand.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section title row in the quick-commerce style: bold label, small action.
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: Brand.ink,
              ),
            ),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Row(
                children: [
                  Text(
                    action!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Brand.green,
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      size: 15, color: Brand.green),
                ],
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
              const Text(
                'Where does your money live?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: Brand.ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pick the accounts you want to track. You can add more later.',
                style: TextStyle(fontSize: 12.5, color: Brand.inkSoft),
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selected.contains(preset.name)
                              ? Brand.ink
                              : kHairline,
                          width: _selected.contains(preset.name) ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Brand.yellowSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(preset.material,
                                size: 18, color: Brand.ink),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              preset.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Brand.ink,
                              ),
                            ),
                          ),
                          Icon(
                            _selected.contains(preset.name)
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 20,
                            color: _selected.contains(preset.name)
                                ? Brand.green
                                : Brand.hairline,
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
