import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

const forgeLoadingTransitionDuration = Duration(milliseconds: 1400);
const forgeLoadingFadeDuration = Duration(milliseconds: 220);

/// Shared loader for startup, tab changes, and page routes.
class StartupLoadingScreen extends StatefulWidget {
  const StartupLoadingScreen({super.key});

  @override
  State<StartupLoadingScreen> createState() => _StartupLoadingScreenState();
}

class _StartupLoadingScreenState extends State<StartupLoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _fadeIn = AnimationController(
    vsync: this,
    duration: forgeLoadingFadeDuration,
  )..forward();

  late final AnimationController _ambience = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat(reverse: true);

  late final AnimationController _beam = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6200),
  )..repeat();

  @override
  void dispose() {
    _fadeIn.dispose();
    _ambience.dispose();
    _beam.dispose();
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
        body: FadeTransition(
          opacity: CurvedAnimation(
            parent: _fadeIn,
            curve: Curves.easeOutCubic,
          ),
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _ambience,
                  builder: (context, child) => Transform.scale(
                    scale: 1.025 + _ambience.value * 0.02,
                    child: child,
                  ),
                  child: Image.asset(
                    'assets/backgrounds/innerforge_wave_background.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x7006080B),
                        Color(0x3D06080B),
                        Color(0xA806080B),
                      ],
                      stops: [0, 0.48, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _ambience,
                  builder: (context, _) {
                    final breath = Curves.easeInOutCubic.transform(
                      _ambience.value,
                    );
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.08),
                          radius: 0.78,
                          colors: [
                            colors.accent.withValues(
                              alpha: 0.035 + breath * 0.045,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Semantics(
                      label: 'Loading InnerForge Money',
                      liveRegion: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/brand/innerforge_mark.png',
                            width: 112,
                            height: 86,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            semanticLabel: 'InnerForge Money logo',
                          ),
                          const SizedBox(height: 25),
                          Text(
                            'INNERFORGE',
                            style: TextStyle(
                              color: colors.headerText,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'MONEY MANAGER',
                            style: TextStyle(
                              color: colors.headerText.withValues(alpha: 0.66),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.35,
                            ),
                          ),
                          const SizedBox(height: 34),
                          Text(
                            'Preparing your dashboard',
                            style: TextStyle(
                              color: colors.headerText.withValues(alpha: 0.84),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.25,
                            ),
                          ),
                          const SizedBox(height: 15),
                          ExcludeSemantics(
                            child: SizedBox(
                              width: 128,
                              height: 12,
                              child: AnimatedBuilder(
                                animation: _beam,
                                builder: (context, _) => CustomPaint(
                                  painter: _ForgeBeamPainter(
                                    progress: Curves.easeInOutCubic.transform(
                                      _beam.value,
                                    ),
                                    color: colors.accent,
                                    highlight: colors.headerText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

/// A slow red beam with a silver tip; no circular spinner or grey track.
class _ForgeBeamPainter extends CustomPainter {
  const _ForgeBeamPainter({
    required this.progress,
    required this.color,
    required this.highlight,
  });

  final double progress;
  final Color color;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final beamWidth = size.width * 0.28;
    final beamStart = (size.width + beamWidth) * progress - beamWidth;
    final visibleStart = beamStart.clamp(0.0, size.width).toDouble();
    final visibleEnd = (beamStart + beamWidth)
        .clamp(0.0, size.width)
        .toDouble();
    if (visibleEnd <= visibleStart) return;

    final centerY = size.height / 2;
    final start = Offset(visibleStart, centerY);
    final end = Offset(visibleEnd, centerY);
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color.withValues(alpha: 0.48)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..isAntiAlias = true,
    );
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    final tip = beamStart + beamWidth;
    if (tip > 0 && tip < size.width) {
      canvas.drawLine(
        Offset((tip - 4).clamp(0.0, size.width).toDouble(), centerY),
        Offset(tip, centerY),
        Paint()
          ..color = highlight
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ForgeBeamPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.highlight != highlight;
}
