/// The Android widget's second redraw after a tap (outside: P1).
///
/// ```dart
/// await OutsideWidgetRedraw.afterReply(uri); // after OutsideReplies.send
/// ```
///
/// The Android widget redraws at the tap, from the figures the payload
/// worked out for after it (`RecordAgainReceiver`), and keeps that overlay
/// for about 10 s. It can't read the database, so it asks for a reply the
/// way iOS does (`reply=<token>`, stored by `OutsideReplies.send` under
/// `monivo_outside_reply.<token>`) and needs one more redraw once the reply
/// is stored:
/// - a save that worked keeps its Undo, and the figures come from the
///   payload once it has been rewritten;
/// - anything else (failed, refused for another day, no budget) puts the
///   widget back with "Couldn’t record it. Try again."
///
/// The surfaces' own refresh can run before the reply is stored (an engine
/// that writes alone refreshes first), so it can't stand in for this one.
library;

import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../domain/outside_request.dart';

abstract final class OutsideWidgetRedraw {
  /// The Android widget's provider.
  static const String androidProvider =
      'com.example.monivo.HomeScreenWidgetProvider';

  /// Redraws the widgets; replaced in tests.
  @visibleForTesting
  static Future<void> Function() redraw = _redraw;

  /// Whether this platform's widget waits for a stored reply (Android; the
  /// iOS intent reads its reply and reloads by itself); replaced in tests.
  @visibleForTesting
  static bool Function() waitsForReply = _isAndroid;

  /// Redraws the widgets when [uri] is a widget tap that asked for a
  /// reply. Call it after the reply is stored. Never throws.
  static Future<void> afterReply(Uri? uri) async {
    final host = OutsideUris.hostOf(uri);
    if (host != OutsideUris.record && host != OutsideUris.undo) return;
    final q = uri!.queryParameters;
    final token = q['reply'];
    if (token == null || token.isEmpty) return;
    if (OutsideSource.parse(q['src']) != OutsideSource.widget) return;
    if (!waitsForReply()) return;
    try {
      await redraw();
    } catch (error) {
      developer.log(
        '[Outside] Could not redraw the widget after a reply: $error',
        name: 'Outside',
      );
    }
  }

  static bool _isAndroid() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> _redraw() async {
    await HomeWidget.updateWidget(qualifiedAndroidName: androidProvider);
  }
}
