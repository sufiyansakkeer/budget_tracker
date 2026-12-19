/// outside: P5 — the iOS 18 Control Center control's way into the app.
///
/// `OpenQuickAddIntent` (ios/Runner/OpenQuickAddIntent.swift) runs when the
/// control is tapped: it writes what to open to the App Group under
/// [ControlLaunch.key] (`quickAdd?at=<ms>`, or `today?at=<ms>` when no
/// budget runs today), and iOS opens Monivo. The app takes it once, at a
/// cold start (before the first frame, so the router opens there) and on
/// every return to the app, and opens Quick add over Today (or Today) the
/// way the widget's + does, through Monivo's lock when App lock is on.
///
/// Its own key, not `monivo/outside.takeLaunchAction`'s, so a quick action
/// (P4) and the control never take each other's request. An action older
/// than [ControlLaunch.freshFor] is dropped: a tap the app never saw must
/// not open Quick add hours later.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../../../core/biometric/app_lock_bloc.dart';
import '../../../core/biometric/app_lock_state.dart';
import '../../../core/di/injection.dart';
import '../../../core/router/app_router.dart';
import '../../widgets/home_widget_service.dart';

class ControlLaunch {
  /// The App Group key the intent writes (`OpenQuickAddIntent.launchKey`).
  static const String key = 'monivo_control_launch';

  /// How long a tap's request stays good.
  static const Duration freshFor = Duration(minutes: 2);

  /// The intent can finish just after the app comes back: one more look.
  static const Duration retryAfter = Duration(milliseconds: 600);

  final Future<String?> Function() _read;
  final Future<void> Function() _clear;
  final DateTime Function() _clock;
  final bool Function() _unlocked;
  final void Function(String route) _open;
  final void Function(String route) _setPending;

  ControlLaunch({
    Future<String?> Function()? read,
    Future<void> Function()? clear,
    DateTime Function()? clock,
    bool Function()? unlocked,
    void Function(String route)? open,
    void Function(String route)? setPending,
  }) : _read = read ?? _readStore,
       _clear = clear ?? _clearStore,
       _clock = clock ?? DateTime.now,
       _unlocked = unlocked ?? _appUnlocked,
       _open = open ?? AppRouter.openFromWidget,
       _setPending = setPending ?? setPendingWidgetRoute;

  AppLifecycleListener? _listener;

  /// The route [action] asks for, or null when it is unknown or stale.
  static String? routeFor(String? action, DateTime now) {
    if (action == null || action.isEmpty) return null;
    final uri = Uri.tryParse(action);
    if (uri == null) return null;
    final at = int.tryParse(uri.queryParameters['at'] ?? '');
    if (at == null) return null;
    final age = now.difference(DateTime.fromMillisecondsSinceEpoch(at));
    // A clock set back counts as old, never as new.
    if (age.isNegative && age.abs() > const Duration(seconds: 5)) return null;
    if (age > freshFor) return null;
    return switch (uri.path) {
      'quickAdd' => widgetAddExpensePath,
      'today' => AppRouter.homePath,
      _ => null,
    };
  }

  /// Takes the waiting request, once; null when there is none.
  Future<String?> _take() async {
    final action = await _read();
    if (action == null) return null;
    await _clear();
    final route = routeFor(action, _clock());
    if (route == null) {
      developer.log(
        '[Outside] Control request dropped: $action',
        name: 'Outside',
      );
    }
    return route;
  }

  /// A cold start: the router's first redirect opens the route.
  Future<void> takeAtStart() async {
    final route = await _take();
    if (route != null) _setPending(route);
  }

  /// Back in the app: open it now, or after Monivo's lock.
  Future<void> takeOnResume() async {
    var route = await _take();
    if (route == null) {
      await Future<void>.delayed(retryAfter);
      route = await _take();
    }
    if (route == null) return;
    if (!_unlocked()) {
      // The lock screen opens it once unlocked (BiometricGateScreen).
      _setPending(route);
      return;
    }
    _open(route);
  }

  /// Takes requests on every return to the app.
  void listen() {
    _listener ??= AppLifecycleListener(
      onResume: () => unawaited(takeOnResume()),
    );
  }

  void dispose() {
    _listener?.dispose();
    _listener = null;
  }

  /// iOS only: the control is iOS 18's.
  static Future<ControlLaunch?> start() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return null;
    final launch = ControlLaunch();
    await launch.takeAtStart();
    return launch..listen();
  }

  static Future<String?> _readStore() async {
    try {
      return await HomeWidget.getWidgetData<String>(key);
    } catch (e) {
      developer.log(
        '[Outside] Reading the control request: $e',
        name: 'Outside',
      );
      return null;
    }
  }

  static Future<void> _clearStore() async {
    try {
      await HomeWidget.saveWidgetData<String>(key, null);
    } catch (e) {
      developer.log(
        '[Outside] Clearing the control request: $e',
        name: 'Outside',
      );
    }
  }

  static bool _appUnlocked() =>
      !getIt.isRegistered<AppLockBloc>() ||
      getIt<AppLockBloc>().state.status == AppLockStatus.unlocked;
}
