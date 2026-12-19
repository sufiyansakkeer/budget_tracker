/// Keeps every surface outside the app current: one refresh after every
/// save, undo, budget, bill, Pay later, day, palette and lock change.
///
/// ```dart
/// await surfaces.refresh(reason: 'expense change');
/// ```
///
/// In the app's main isolate `OutsideRefreshListener` drives it from the
/// refresh buses; in an engine that wrote alone, the caller runs it after
/// the save. Each refresh, in order:
/// 1. reads one [OutsideSnapshot] (`GetOutsideSnapshotUseCase`);
/// 2. stores the `monivo_outside` payload ([OutsidePayload]) and the
///    widget's v3 payload, then redraws the widgets (`HomeWidgetService`);
/// 3. hands the snapshot to each [OutsideSurfaceSink] from [outsideSinks]
///    (the notification re-post, the shortcuts, the iOS controls reload).
///
/// Refreshes run one after another, so an older one never overwrites a
/// newer one.
library;

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ui' show PlatformDispatcher;

import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/home_widget_service.dart';
import 'data/outside_channel.dart';
import 'data/outside_payload.dart';
import 'domain/get_outside_snapshot_usecase.dart';
import 'domain/outside_snapshot.dart';
import 'outside_strings.dart';
// outside: P6
import 'notification/summaries_refresh.dart';
import 'notification/today_notification.dart';
// outside: P4
import 'data/shortcut_items.dart';

/// A surface that redraws from the snapshot itself (not from the shared
/// payload): the notification, the shortcuts, the iOS controls.
abstract interface class OutsideSurfaceSink {
  /// For the log.
  String get name;

  /// Brings the surface in line with [snapshot]. Errors are logged and
  /// never stop the other surfaces.
  Future<void> publish(OutsideSnapshot snapshot);
}

/// Every engine's sinks, in the order they run. The phases that add a
/// surface add it here (P2: iOS controls reload; P4: shortcuts; P6: the
/// notification re-post), so the app and a background engine refresh the
/// same surfaces.
List<OutsideSurfaceSink> outsideSinks() => [
  // outside: P2
  ControlsReloadSink(),
  // outside: P6 – the today notification, re-posted when it shows.
  if (GetIt.instance.isRegistered<TodayNotification>())
    TodayNotificationSink(GetIt.instance<TodayNotification>()),
  // outside: P6 – an engine that saved alone (not the app, whose bloc
  // re-schedules): the mornings and evening summaries get fresh figures.
  if (GetIt.instance.isRegistered<SummariesRefresh>())
    SummariesRefreshSink(GetIt.instance<SummariesRefresh>()),
  // outside: P4 – the app icon's shortcuts (and the pinned usuals).
  ShortcutsSink.fromDI(),
];

/// The app's text scale, for engines that have no screen of their own.
abstract final class OutsideTextScale {
  static const String key = 'outside.textScale';

  /// What the app last saw; 1 when it never ran.
  static double read(SharedPreferences prefs) => prefs.getDouble(key) ?? 1;

  /// The main isolate's: the platform's text scale, remembered for the
  /// background engines.
  static double current(SharedPreferences prefs) {
    final scale = PlatformDispatcher.instance.textScaleFactor;
    if (prefs.getDouble(key) != scale) unawaited(prefs.setDouble(key, scale));
    return scale;
  }
}

class OutsideSurfaces {
  final GetOutsideSnapshotUseCase _snapshot;

  /// The app's one widget service (its updates queue).
  final HomeWidgetService widget;
  final double Function() _textScale;
  final List<OutsideSurfaceSink> Function() _sinks;
  final DateTime Function() _clock;

  /// Sets the language the surfaces speak before each refresh; by default
  /// the stored one where no screen sets it ([OutsideStrings.prepare]).
  final Future<void> Function() _prepareStrings;

  Future<void> _queue = Future<void>.value();

  OutsideSurfaces({
    required GetOutsideSnapshotUseCase snapshot,
    required this.widget,
    double Function()? textScale,
    List<OutsideSurfaceSink> Function()? sinks,
    DateTime Function()? clock,
    Future<void> Function()? prepareStrings,
  }) : _snapshot = snapshot,
       _prepareStrings = prepareStrings ?? OutsideStrings.prepare,
       _textScale = textScale ?? (() => 1),
       _sinks = sinks ?? outsideSinks,
       _clock = clock ?? DateTime.now;

  /// Brings every outside surface up to date. Never throws.
  Future<void> refresh({String reason = ''}) {
    final next = _queue.then((_) => _refresh(reason));
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _refresh(String reason) async {
    final now = _clock();
    developer.log('[Outside] Refresh: $reason', name: 'Outside');
    try {
      await _prepareStrings();
    } catch (_) {
      // The words stay in the language they were.
    }
    OutsideSnapshot? snapshot;
    String payload;
    try {
      snapshot = await _snapshot(now: now, textScale: _scale());
      payload = OutsidePayload.encode(
        OutsidePayload.build(snapshot, palette: await widget.currentPalette()),
      );
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] Could not build the outside payload',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      payload = OutsidePayload.encode(
        OutsidePayload.unavailable(
          now: now,
          palette: await widget.currentPalette(),
        ),
      );
    }
    await widget.saveOutsidePayload(payload);
    await widget.updateWidgetData(referenceDate: now);

    if (snapshot == null) return;
    for (final sink in _sinks()) {
      try {
        await sink.publish(snapshot);
      } catch (error, stackTrace) {
        developer.log(
          '[Outside] ${sink.name} could not refresh',
          name: 'Outside',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  double _scale() {
    try {
      return _textScale();
    } catch (_) {
      return 1;
    }
  }
}
