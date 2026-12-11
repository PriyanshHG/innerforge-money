import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/passcode_screen.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme/theme.dart';
import 'widgets/loading_route_observer.dart';
import 'widgets/page_background.dart';
import 'widgets/startup_loading_screen.dart';

final _pageLoadingObserver = LoadingRouteObserver();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const InnerForgeApp(),
    ),
  );
}

class InnerForgeApp extends StatelessWidget {
  const InnerForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = context.select<AppState, bool>(
      (s) => s.settings.isDarkMode,
    );

    return MaterialApp(
      title: 'InnerForge Money',
      debugShowCheckedModeBanner: false,
      theme: buildAppearanceTheme(isDark: false),
      darkTheme: buildAppearanceTheme(isDark: true),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      navigatorObservers: [_pageLoadingObserver],
      builder: (_, child) => ForgePageBackground(
        isDark: isDarkMode,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const LockGate(),
    );
  }
}

/// Shows the PIN screen when a passcode is enabled, otherwise the app shell.
class LockGate extends StatefulWidget {
  const LockGate({super.key});

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  bool _unlocked = false;
  bool _startupDelayComplete = false;
  Timer? _startupTimer;

  @override
  void initState() {
    super.initState();
    _startupTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _startupDelayComplete = true);
    });
  }

  @override
  void dispose() {
    _startupTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    if (app.loading || !_startupDelayComplete) {
      return const StartupLoadingScreen();
    }

    if (app.settings.passcodeEnabled && !_unlocked) {
      return LockScreen(onUnlocked: () => setState(() => _unlocked = true));
    }

    return const AppShell();
  }
}
