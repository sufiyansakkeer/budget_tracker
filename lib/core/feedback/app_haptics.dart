import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/preference_keys.dart';

/// The app's haptic vocabulary. Each method has one meaning, so the same
/// feeling always says the same thing.
///
/// * Actions and edges only: choices, saves, refusals, thresholds, keys,
///   a ruler's days and a list reaching its end. Nothing while a list
///   scrolls, nothing on load or refresh.
/// * Android plays each through the system's own feedback constants
///   (`monivo/haptics`, see `MainActivity.kt`), newest first: Android 14
///   has distinct toggle, segment and threshold feels, Android 11 confirm
///   and reject, older phones the closest older ones. Elsewhere, and when
///   the channel is missing (tests), Flutter's [HapticFeedback] stands in.
/// * Off when the Vibration setting is off ([enabled]); the phone's own
///   touch-feedback setting is followed on top of it.
abstract final class AppHaptics {
  static const MethodChannel _channel = MethodChannel('monivo/haptics');

  /// The Vibration setting, read once at launch ([load]).
  static bool enabled = true;

  /// Whether the native channel answered; false after one miss.
  static bool _native = true;

  static DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);

  /// A choice changed: a tab, a chip, a period, a segment, a ruler's catch.
  static Future<void> selection() =>
      _play('selection', HapticFeedback.selectionClick);

  /// Something was committed: an expense saved, a bill paid.
  static Future<void> confirm() => _play('confirm', HapticFeedback.lightImpact);

  /// A gesture crossed a point of no return (swipe-to-delete threshold,
  /// hold to clear). At most once per gesture.
  static Future<void> threshold() =>
      _play('threshold', HapticFeedback.mediumImpact);

  /// A switch turned on or off.
  static Future<void> toggle(bool on) =>
      _play(on ? 'toggleOn' : 'toggleOff', HapticFeedback.selectionClick);

  /// The app said no: a refused key, a blocked Continue, a limit.
  static Future<void> reject() => _play('reject', HapticFeedback.heavyImpact);

  /// A pad key went down.
  static Future<void> key() => _play('key', HapticFeedback.selectionClick);

  /// A step of a continuous drag: a ruler's day. At most one every 40 ms.
  static Future<void> tick() {
    final now = DateTime.now();
    if (now.difference(_lastTick) < const Duration(milliseconds: 40)) {
      return Future.value();
    }
    _lastTick = now;
    return _play('tick', HapticFeedback.selectionClick);
  }

  /// A list the user is scrolling reached its end (once per scroll).
  static Future<void> edge() => _play('edge', HapticFeedback.lightImpact);

  /// Reads the Vibration setting.
  static void load(SharedPreferences prefs) {
    enabled = prefs.getBool(PreferenceKeys.hapticsEnabled) ?? true;
  }

  /// Saves the Vibration setting and applies it at once.
  static Future<void> save(SharedPreferences prefs, bool on) {
    enabled = on;
    return prefs.setBool(PreferenceKeys.hapticsEnabled, on);
  }

  static Future<void> _play(
    String kind,
    Future<void> Function() fallback,
  ) async {
    if (!enabled) return;
    if (_native && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod<void>('play', {'kind': kind});
        return;
      } on MissingPluginException {
        _native = false;
      } on PlatformException {
        return; // A haptic is never worth an error.
      }
    }
    await fallback();
  }

  /// Starts each test from the defaults.
  @visibleForTesting
  static void resetForTest() {
    enabled = true;
    _native = true;
    _lastTick = DateTime.fromMillisecondsSinceEpoch(0);
  }
}
