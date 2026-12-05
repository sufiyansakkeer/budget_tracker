import 'package:shared_preferences/shared_preferences.dart';

/// Which version of the launch animation plays.
///
/// * [full]: the first open of the local day. The icon opens, closes,
///   today's share comes out, then the icon steps back and Today settles
///   (1.126 s).
/// * [short]: every other cold start. The icon steps back and Today settles
///   (0.526 s).
/// * [reduced]: reduced motion, or the app lock is on. The launch frame
///   cross-fades to the app, with nothing moving (0.31 s).
enum SplashVersion { full, short, reduced }

/// Chooses the launch animation. Pure, so it is tested without a device.
abstract final class SplashPlan {
  /// Before the first frame: [SplashVersion.full] once a day, else
  /// [SplashVersion.short]. A first launch (onboarding follows, there is no
  /// Today to settle) and a launch from the home-screen widget (the user
  /// came for a task) are always short.
  static SplashVersion choose({
    required DateTime now,
    required String? lastFullDay,
    required bool firstLaunch,
    required bool fromWidget,
  }) {
    if (firstLaunch || fromWidget) return SplashVersion.short;
    return lastFullDay == dayKey(now)
        ? SplashVersion.short
        : SplashVersion.full;
  }

  /// When it starts, once the lock check is done: reduced motion and the
  /// app lock both play [SplashVersion.reduced]. Under the lock the
  /// animation would be hidden by the gate, so the full version is kept for
  /// the next unlocked start that day.
  static SplashVersion atStart(
    SplashVersion planned, {
    required bool reducedMotion,
    required bool locked,
  }) {
    if (reducedMotion || locked) return SplashVersion.reduced;
    return planned;
  }

  /// The local day, `yyyy-MM-dd`.
  static String dayKey(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
}

/// The day the full version last played, in SharedPreferences.
abstract final class SplashDays {
  static const String key = 'splash.lastFullDay';

  static String? lastFull(SharedPreferences prefs) => prefs.getString(key);

  /// Written when the full version starts, so a crash mid-animation still
  /// counts the day as shown.
  static Future<void> recordFull(SharedPreferences prefs, DateTime now) =>
      prefs.setString(key, SplashPlan.dayKey(now));
}
