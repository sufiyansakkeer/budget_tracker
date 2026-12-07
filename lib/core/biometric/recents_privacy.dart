import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keeps the app's figures out of the recent-apps screen while App lock is
/// on.
///
/// * Android 13 and later: the recents thumbnail is turned off
///   (`setRecentsScreenshotEnabled`); screenshots still work.
/// * Android 12 and earlier: the window is marked secure (`FLAG_SECURE`),
///   which also blocks screenshots and screen recording of Monivo while the
///   lock is on. It is the only way to hide the thumbnail there.
/// * iOS: when the app stops being active (the app switcher, Control
///   Center), a cover showing the launch screen goes over it, so the
///   switcher's card and its snapshot show no figures. Not while an unlock
///   prompt is up: Face ID makes the app inactive too, and the lock screen
///   under the prompt shows nothing private.
class RecentsPrivacy {
  const RecentsPrivacy();

  static const MethodChannel _channel = MethodChannel('monivo/privacy');

  /// The last setting sent, so repeated state changes send nothing.
  static ({bool protect, bool authenticating})? _sent;

  /// Turns the protection on or off. [authenticating]: an unlock prompt is
  /// up. Never throws: without the platform side (tests, desktop) the app
  /// simply runs unprotected.
  Future<void> update({
    required bool protect,
    required bool authenticating,
  }) async {
    final next = (protect: protect, authenticating: authenticating);
    if (_sent == next) return;
    _sent = next;
    try {
      await _channel.invokeMethod<void>('setRecentsProtected', {
        'protect': protect,
        'authenticating': authenticating,
      });
    } on MissingPluginException {
      // No platform side here.
    } on FlutterError {
      // No binding yet (a unit test of the lock alone).
    } catch (e) {
      _sent = null;
      debugPrint('[error] Protecting the recents thumbnail: $e');
    }
  }

  /// Forgets what was sent; tests start each case from nothing.
  @visibleForTesting
  static void resetForTest() => _sent = null;
}
