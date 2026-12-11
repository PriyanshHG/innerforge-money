import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// Shown while local settings and records are loaded at app startup.
class StartupLoadingScreen extends StatelessWidget {
  const StartupLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ForgeColors.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: colors.canvas,
        systemNavigationBarIconBrightness:
            colors.isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: colors.headerStart.withValues(alpha: 0.62),
        body: SafeArea(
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
                      width: 104,
                      height: 80,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      semanticLabel: 'InnerForge Money logo',
                    ),
                    const SizedBox(height: 26),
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
                        color: colors.headerText.withValues(alpha: 0.62),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.35,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'Preparing your dashboard',
                      style: TextStyle(
                        color: colors.headerText.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.25,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: 104,
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: colors.accent,
                        backgroundColor:
                            colors.headerText.withValues(alpha: 0.16),
                        semanticsLabel: 'Preparing your dashboard',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
