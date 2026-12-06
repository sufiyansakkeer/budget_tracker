import 'package:flutter/foundation.dart';

/// A moment on both of the lock's clocks: the wall clock and a running clock
/// the user can't set.
typedef ClockMark = ({DateTime wall, Duration running});

/// Marks the time the app hands the screen to a system UI it opened itself:
/// a file picker, the save dialog, the share sheet, the camera.
///
/// The app lock re-locks when the app leaves the foreground. Those system
/// screens take the foreground too, so without this every backup, export,
/// import or receipt photo ended on the lock screen, and its result message
/// was hidden behind it. While a session runs the lock gate does not lock;
/// a session longer than [maxDuration] locks on return as usual, so leaving
/// a picker open is never a way around the lock.
///
/// It also times the lock's grace period ([mark], [outlasted]). Time is the
/// longer of two clocks: the wall clock, which keeps counting while the
/// phone sleeps but can be set back in system settings, and a running
/// clock, which can't be set but may pause while the phone sleeps. A wall
/// clock that went backwards counts as too long, so setting the clock back
/// never opens the app.
abstract final class SystemUiSession {
  static int _depth = 0;
  static ClockMark? _startedAt;

  /// The wall clock; tests replace it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  static final Stopwatch _running = Stopwatch()..start();

  /// A clock the user can't set: time since the app started.
  @visibleForTesting
  static Duration Function() elapsed = _realElapsed;

  static Duration _realElapsed() => _running.elapsed;

  /// The longest a session holds the lock off.
  static const Duration maxDuration = Duration(minutes: 5);

  /// The current moment, for timing a trip away or a skipped lock.
  static ClockMark mark() => (wall: clock(), running: elapsed());

  /// Whether at least [limit] has passed since [since], or the wall clock
  /// was set back since then.
  static bool outlasted(ClockMark since, Duration limit) {
    final wall = clock().difference(since.wall);
    if (wall.isNegative) return true;
    final running = elapsed() - since.running;
    return wall >= limit || running >= limit;
  }

  /// Whether an app-opened system UI is showing, within [maxDuration].
  static bool get isActive {
    final started = _startedAt;
    if (_depth == 0 || started == null) return false;
    return !outlasted(started, maxDuration);
  }

  /// Runs [action], which opens a system UI, as a session.
  static Future<T> run<T>(Future<T> Function() action) async {
    if (_depth++ == 0) _startedAt = mark();
    try {
      return await action();
    } finally {
      if (--_depth == 0) _startedAt = null;
    }
  }

  /// Ends every session and restores the running clock (tests).
  @visibleForTesting
  static void reset() {
    _depth = 0;
    _startedAt = null;
    elapsed = _realElapsed;
  }
}
