import 'dart:async';

import 'package:flutter/material.dart';

import 'startup_loading_screen.dart';

/// Briefly shows the branded loader whenever a full page route is opened.
class LoadingRouteObserver extends NavigatorObserver {
  LoadingRouteObserver({
    this.duration = const Duration(milliseconds: 900),
  });

  final Duration duration;
  OverlayEntry? _entry;
  Timer? _timer;
  int _generation = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute == null || route is! PageRoute<dynamic>) return;
    _showLoader();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (oldRoute != null && newRoute is PageRoute<dynamic>) {
      _showLoader();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (route is PageRoute<dynamic>) {
      _timer?.cancel();
      _timer = null;
      _generation++;
      _removeEntry();
    }
  }

  void _showLoader() {
    final overlay = navigator?.overlay;
    if (overlay == null) return;

    _timer?.cancel();
    _removeEntry();
    final generation = ++_generation;
    final entry = OverlayEntry(
      builder: (_) => const Positioned.fill(
        child: AbsorbPointer(child: StartupLoadingScreen()),
      ),
    );
    _entry = entry;
    overlay.insert(entry);

    _timer = Timer(duration, () {
      if (generation == _generation) _removeEntry();
    });
  }

  void _removeEntry() {
    final entry = _entry;
    _entry = null;
    if (entry == null) return;
    if (entry.mounted) entry.remove();
    entry.dispose();
  }
}
