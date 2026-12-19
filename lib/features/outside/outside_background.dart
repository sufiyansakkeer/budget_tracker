/// The one Dart entry for recording from outside the app, and the
/// `@pragma('vm:entry-point')` functions native code starts.
///
/// ```dart
/// final outcome = await recordFromOutside(request); // OutsideRequest
/// await undoFromOutside(OutsideUndo(...));
/// ```
///
/// Every caller uses these, whichever engine it runs in (IMPLEMENT.md
/// §2.1): the home_widget worker (Android widget buttons, notification rows
/// and typed New; the iOS widget intent), the notification isolate (iOS
/// actions), Monivo's outside window, and the app itself (iOS quick
/// actions and controls). Each request:
/// 1. is handed to the app when it is alive (`OutsidePortClient`, 2 s), and
///    the app saves through its own path;
/// 2. otherwise is written alone: this engine opens the database
///    ([initOutsideDependencies]), runs `RecordFromOutsideUseCase`, then
///    refreshes every surface (`OutsideSurfaces.refresh`).
///
/// Entry points here: [homeWidgetCallbackDispatcher] (home_widget's
/// interactivity callback, registered by `main()`). P3 adds `outsideMain`
/// and P6 `notificationBackgroundHandler` beside it, both calling
/// [ensureOutsideReady] first.
library;

import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/di/injection.dart' show getIt;
import 'data/outside_port.dart';
import 'data/outside_widget_redraw.dart'; // outside: P1
import 'domain/outside_request.dart';
import 'domain/record_from_outside_usecase.dart';
import 'outside_injection.dart';
import 'outside_strings.dart';
import 'outside_surfaces.dart';
import 'notification/android_today.dart'; // outside: P7

/// The App Group the iOS widget, controls and app share.
const String outsideAppGroupId = 'group.com.sufiyan.monivo';

/// home_widget's background callback: a widget button (Android broadcast
/// through `HomeWidgetBackgroundWorker`; iOS 17 `RecordAgainIntent`).
/// Routes `monivo://record`, `monivo://undo` and `monivo://typed`;
/// anything else is ignored.
@pragma('vm:entry-point')
Future<void> homeWidgetCallbackDispatcher(Uri? uri) async {
  // outside: P7 ── an Android today post's row, Undo, typed New or
  // category (`monivo://today?action=…`), or the end of its Undo.
  if (AndroidTodayUris.handles(uri)) return AndroidTodayUris.run(uri!);
  // end outside: P7
  switch (OutsideUris.hostOf(uri)) {
    case OutsideUris.record:
      final request = OutsideRequest.fromUri(uri);
      if (request == null) {
        developer.log('[Outside] Unreadable record URI: $uri', name: 'Outside');
        await OutsideReplies.send(
          uri,
          const OutsideOutcome(OutsideStatus.failed),
        );
        return;
      }
      // outside: P2 ── a tap whose native caller has given up is refused.
      if (OutsideReplies.isExpired(uri)) {
        developer.log('[Outside] Late record refused: $uri', name: 'Outside');
        await OutsideReplies.send(
          uri,
          const OutsideOutcome(OutsideStatus.failed),
        );
        return;
      }
      final outcome = await recordFromOutside(request);
      developer.log(
        '[Outside] ${request.source.name}: $outcome',
        name: 'Outside',
      );
      await OutsideReplies.send(uri, outcome);
    case OutsideUris.undo:
      final undo = OutsideUndo.fromUri(uri);
      if (undo == null) {
        await OutsideReplies.send(
          uri,
          const OutsideOutcome(OutsideStatus.failed),
        );
        return;
      }
      final outcome = await undoFromOutside(undo);
      developer.log(
        '[Outside] ${undo.source.name} undo: $outcome',
        name: 'Outside',
      );
      await OutsideReplies.send(uri, outcome);
    case OutsideUris.typed:
      // A typed notification reply: the parser and its handler land in P6.
      developer.log(
        '[Outside] Typed replies are not read yet',
        name: 'Outside',
      );
    default:
      return;
  }
  // outside: P1 ── the Android widget redrew at the tap; it redraws again
  // now that the reply it asked for is stored.
  await OutsideWidgetRedraw.afterReply(uri);
}

// ── outside: P2 ─────────────────────────────────────────────────────────
/// What a native caller learns about its request, for callers that wait
/// for the answer (iOS 17's `RecordAgainIntent`; Android's widget redraws
/// at the tap and doesn't ask).
///
/// The caller adds two query parameters to the URI it sends:
/// - `reply=<token>`: the outcome is stored as JSON
///   (`{status, ok, id, after}`) under `monivo_outside_reply.<token>` in
///   the shared store (the iOS App Group), which the caller reads once
///   `HomeWidgetBackgroundWorker.run` returns and then removes;
/// - `until=<epoch ms>`: when the caller stops waiting. A record that
///   arrives later (home_widget queues a tap until its background engine is
///   up, which on a cold launch can be after the intent gave up) is refused,
///   so a tap the widget already showed as failed never saves behind the
///   person's back.
abstract final class OutsideReplies {
  /// The shared-store key prefix the caller reads.
  static const String keyPrefix = 'monivo_outside_reply.';

  /// Stores a reply; replaced in tests.
  @visibleForTesting
  static Future<void> Function(String key, String json) save = _save;

  /// The clock [isExpired] reads; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// True when [uri] carries an `until` that has passed.
  static bool isExpired(Uri? uri) {
    final until = int.tryParse(uri?.queryParameters['until'] ?? '');
    if (until == null) return false;
    return clock().millisecondsSinceEpoch > until;
  }

  /// Stores [outcome] for the caller of [uri], when it asked for a reply.
  /// Never throws.
  static Future<void> send(Uri? uri, OutsideOutcome outcome) async {
    final token = uri?.queryParameters['reply'];
    if (token == null || token.isEmpty) return;
    try {
      await save(
        '$keyPrefix$token',
        jsonEncode({...outcome.toMap(), 'ok': outcome.ok}),
      );
    } catch (e) {
      developer.log('[Outside] Could not store the reply: $e', name: 'Outside');
    }
  }

  static Future<void> _save(String key, String json) async {
    // The App Group is process-wide on iOS (the app set it), but this engine
    // may be the first to ask.
    await HomeWidget.setAppGroupId(outsideAppGroupId);
    await HomeWidget.saveWidgetData<String>(key, json);
  }
}
// ── end outside: P2 ─────────────────────────────────────────────────────

/// Records [request]: handed to the app when it is alive, else written
/// alone. Never throws.
Future<OutsideOutcome> recordFromOutside(OutsideRequest request) =>
    OutsideRecorder.instance.record(request);

/// Takes back what a surface recorded. Never throws.
Future<OutsideOutcome> undoFromOutside(OutsideUndo undo) =>
    OutsideRecorder.instance.undo(undo);

/// Prepares an engine that isn't the app: the binding, the Dart side of
/// the plugins, the App Group, the slim graph and the app's language
/// (`OutsideStrings.prepare`, re-read on every call). Once per isolate; safe to
/// call from the app too (it then does nothing new).
Future<void> ensureOutsideReady() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    await HomeWidget.setAppGroupId(outsideAppGroupId);
  } catch (e) {
    developer.log('[Outside] Could not set the App Group: $e', name: 'Outside');
  }
  await initOutsideDependencies();
  // l10n: no screen sets the language here; the stored one does.
  await OutsideStrings.prepare();
}

/// Hands a request to the app, or writes it alone.
class OutsideRecorder {
  final OutsidePortClient _client;
  final Future<OutsideOutcome> Function(String op, Map<String, Object?> map)
  _writeAlone;

  OutsideRecorder({
    OutsidePortClient? client,
    Future<OutsideOutcome> Function(String op, Map<String, Object?> map)?
    writeAlone,
  }) : _client = client ?? OutsidePortClient(),
       _writeAlone = writeAlone ?? _writeHere;

  /// The recorder every entry uses; replaced in tests.
  @visibleForTesting
  static OutsideRecorder instance = OutsideRecorder();

  Future<OutsideOutcome> record(OutsideRequest request) =>
      _run(OutsidePort.record, request.toMap());

  Future<OutsideOutcome> undo(OutsideUndo undo) =>
      _run(OutsidePort.undo, undo.toMap());

  Future<OutsideOutcome> _run(String op, Map<String, Object?> map) async {
    try {
      final reply = await _client.send(op, map);
      if (reply != null) return OutsideOutcome.fromMap(reply);
      return await _writeAlone(op, map);
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] $op failed',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      return const OutsideOutcome(OutsideStatus.failed);
    }
  }

  /// No app to hand off to: this engine saves, then refreshes every
  /// surface (also after a refusal or failure, so a surface that redrew at
  /// the tap goes back).
  static Future<OutsideOutcome> _writeHere(
    String op,
    Map<String, Object?> map,
  ) async {
    await ensureOutsideReady();
    final useCase = getIt<RecordFromOutsideUseCase>();
    final OutsideOutcome outcome;
    switch (op) {
      case OutsidePort.record:
        final request = OutsideRequest.fromMap(map);
        outcome = request == null
            ? const OutsideOutcome(OutsideStatus.failed)
            : await useCase.record(request);
      case OutsidePort.undo:
        final undo = OutsideUndo.fromMap(map);
        outcome = undo == null
            ? const OutsideOutcome(OutsideStatus.failed)
            : await useCase.undo(undo);
      default:
        outcome = const OutsideOutcome(OutsideStatus.failed);
    }
    await getIt<OutsideSurfaces>().refresh(reason: 'outside $op');
    return outcome;
  }
}
