import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// Branded loading screen shown while local settings and records are loaded.
class StartupLoadingScreen extends StatefulWidget {
  const StartupLoadingScreen({super.key});

  @override
  State<StartupLoadingScreen> createState() => _StartupLoadingScreenState();
}

class _StartupLoadingScreenState extends State<StartupLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: colors.headerStart,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: colors.headerStart,
        body: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: Stack(
                children: [
                  Positioned(
                    top: -118,
                    right: -92,
                    child: _BackdropRing(
                      size: 300,
                      color: colors.accent.withValues(alpha: 0.09),
                    ),
                  ),
                  Positioned(
                    bottom: -156,
                    left: -120,
                    child: _BackdropRing(
                      size: 340,
                      color: colors.accent.withValues(alpha: 0.06),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        label: 'Loading InnerForge Money',
                        liveRegion: true,
                        child: SizedBox(
                          width: 132,
                          height: 132,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 116,
                                height: 116,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.12),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colors.accent,
                                  ),
                                ),
                              ),
                              AnimatedBuilder(
                                animation: _pulse,
                                child: Image.asset(
                                  'assets/brand/innerforge_mark.png',
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.medium,
                                  semanticLabel: 'InnerForge Money logo',
                                ),
                                builder: (context, child) {
                                  final progress = Curves.easeInOutSine
                                      .transform(_pulse.value);
                                  return Transform.scale(
                                    scale: 0.96 + progress * 0.08,
                                    child: Container(
                                      width: 82,
                                      height: 82,
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(25),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: colors.accent.withValues(
                                              alpha: 0.12 + progress * 0.14,
                                            ),
                                            blurRadius: 22 + progress * 12,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                      child: child,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'INNERFORGE',
                        style: TextStyle(
                          color: colors.headerText,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'MONEY MANAGER',
                        style: TextStyle(
                          color: colors.headerText.withValues(alpha: 0.58),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.35,
                        ),
                      ),
                      const SizedBox(height: 38),
                      Text(
                        'Preparing your dashboard',
                        style: TextStyle(
                          color: colors.headerText.withValues(alpha: 0.68),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackdropRing extends StatelessWidget {
  const _BackdropRing({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.2),
        ),
      ),
    );
  }
}
