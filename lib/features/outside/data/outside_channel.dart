import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../domain/outside_snapshot.dart';
import '../outside_surfaces.dart';

/// Monivo's own platform channel for the outside surfaces,
/// `monivo/outside`. The native side lands with the phases that need it
/// (P2 iOS: background task, launch action, controls reload, shortcuts;
/// P4 Android: shortcuts); until then every call answers as "nothing".
abstract final class OutsideChannel {
  static const MethodChannel channel = MethodChannel('monivo/outside');

  /// The app was started in the background to run a widget intent (iOS
  /// 17's `ForegroundContinuableIntent` runs the normal `main()` with no
  /// UI). False when the native side doesn't say (Android, or before P2).
  static Future<bool> isBackgroundLaunch() async {
    try {
      return await channel.invokeMethod<bool>('isBackgroundLaunch') ?? false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      debugPrint('[error] Asking whether this is a background launch: $e');
      return false;
    }
  }

  // ── outside: P2 ── the rest of the iOS side (ios/Runner/OutsideChannel.swift).
  // Android answers none of these until P4 adds its shortcuts; each call
  // then does nothing.

  /// Asks iOS 18 to redraw Monivo's Control Center controls (P5) from the
  /// payload. Nothing before iOS 18.
  static Future<void> reloadControls() => _call<void>('reloadControls');

  /// Asks iOS for time to finish work after the app leaves the screen
  /// (`UIApplication.beginBackgroundTask`), e.g. a save from a
  /// notification action. Returns the task's id for [endBackgroundTask],
  /// or null when none was given.
  static Future<int?> beginBackgroundTask([String name = 'monivo.outside']) =>
      _call<int>('beginBackgroundTask', {'name': name});

  /// Ends a task [beginBackgroundTask] started. Safe to call with null.
  static Future<void> endBackgroundTask(int? id) async {
    if (id == null) return;
    await _call<void>('endBackgroundTask', {'id': id});
  }

  /// What a surface asked the app to open with (an iOS quick action or
  /// control writes it to the App Group, then opens the app), taken once:
  /// the second call returns null.
  static Future<String?> takeLaunchAction() =>
      _call<String>('takeLaunchAction');

  /// Replaces the app icon's quick actions (iOS `shortcutItems`). Each item
  /// is `{type, title, subtitle?, icon?, uri?}`: `icon` is an SF Symbol
  /// name, `uri` travels in the item's `userInfo`.
  static Future<void> setShortcuts(List<Map<String, Object?>> items) =>
      _call<void>('setShortcuts', {'items': items});

  static Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } catch (e) {
      debugPrint('[error] monivo/outside $method: $e');
      return null;
    }
  }
}

/// Fan-out step 5 on iOS: the Control Center controls redraw from the
/// payload the refresh just stored. Android's tile reads the payload each
/// time the shade opens, so it needs nothing.
class ControlsReloadSink implements OutsideSurfaceSink {
  final TargetPlatform Function() _platform;
  final Future<void> Function() _reload;

  ControlsReloadSink({
    TargetPlatform Function()? platform,
    Future<void> Function()? reload,
  }) : _platform = platform ?? (() => defaultTargetPlatform),
       _reload = reload ?? OutsideChannel.reloadControls;

  @override
  String get name => 'iOS controls';

  @override
  Future<void> publish(OutsideSnapshot snapshot) async {
    if (_platform() != TargetPlatform.iOS) return;
    await _reload();
  }
}
// ── end outside: P2 ──

/// Completes once the app is in the foreground (now, if it already is).
///
/// A background launch waits here before the lock gate, the splash and the
/// first frame, so they show only when the person opens the app.
Future<void> untilForeground() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  if (binding.lifecycleState == AppLifecycleState.resumed) {
    return Future<void>.value();
  }
  final done = Completer<void>();
  late final AppLifecycleListener listener;
  listener = AppLifecycleListener(
    binding: binding,
    onStateChange: (state) {
      if (state != AppLifecycleState.resumed || done.isCompleted) return;
      done.complete();
      listener.dispose();
    },
  );
  return done.future;
}
