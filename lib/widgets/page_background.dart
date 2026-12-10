import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// App-wide texture kept behind every route and screen.
class ForgePageBackground extends StatelessWidget {
  const ForgePageBackground({
    super.key,
    required this.isDark,
    required this.child,
  });

  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = isDark ? ForgeColors.dark : ForgeColors.light;
    final wash = isDark
        ? colors.canvas.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.82);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/backgrounds/innerforge_wave_background.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            alignment: Alignment.center,
          ),
        ),
        Positioned.fill(child: ColoredBox(color: wash)),
        Positioned.fill(child: child),
      ],
    );
  }
}
