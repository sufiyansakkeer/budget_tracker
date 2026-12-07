import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/events/refresh_bus.dart';
import '../bloc/dashboard_state.dart';
import 'line_motion.dart';

/// Day close and midnight on Home (spec §5 demo 7), driven by the real day
/// change, not a timer: when [RefreshBuses.day] fires (the
/// `DayChangeWatcher` saw the date move on), or a reload arrives whose
/// engine `today` is the next day, a day that stayed under closes first:
/// [builder] is told `closing` and keeps showing the day that ended, so the
/// ring fills and the bracket says "Closed ₹568.18 under". After a dwell
/// (at least 700 ms; 400 ms with reduced motion, so the moment is still
/// seen) the new day is shown as soon as it has landed and the row steps a
/// day along the line. The closed day never turns back to "left today"
/// while the reload is slow; after [LineMotion.closeHoldCap] whatever
/// arrives next is shown at once.
///
/// The close plays only for a midnight seen on screen: the day change has
/// to arrive within [onScreenMidnight] of midnight. The next morning (the
/// app resumed after a night away) the new day shows at once, never a
/// flash of yesterday's close.
///
/// A day that ended over, or with no figures, does not close; the new day
/// shows as soon as it arrives.
class HomeDayHold extends StatefulWidget {
  final DashboardLoaded state;

  /// The day bus to listen to; [RefreshBuses.day] unless a test gives one.
  final Stream<void>? dayChanges;
  final Widget Function(
    BuildContext context,
    DashboardLoaded shown,
    bool closing,
  )
  builder;

  const HomeDayHold({
    super.key,
    required this.state,
    required this.builder,
    this.dayChanges,
  });

  /// The device clock, only to tell whether Home already shows the day that
  /// has just begun when the day bus fires; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// How long after midnight a day change still counts as seen on screen
  /// (the day watcher fires just after midnight while the app is open).
  static const Duration onScreenMidnight = Duration(minutes: 2);

  /// The clock is within [onScreenMidnight] of today's start.
  static bool justAfterMidnight() {
    final now = clock();
    return now.difference(DateTime(now.year, now.month, now.day)) <
        onScreenMidnight;
  }

  @override
  State<HomeDayHold> createState() => _HomeDayHoldState();
}

class _HomeDayHoldState extends State<HomeDayHold> {
  late DashboardLoaded _shown = widget.state;
  DashboardLoaded? _pending;
  StreamSubscription<void>? _day;
  Timer? _dwell;
  Timer? _cap;

  /// The day on screen has closed and stays closed until the new day lands.
  bool _closing = false;

  /// The minimum dwell has passed.
  bool _dwelt = false;

  /// The cap has passed: whatever arrives next is shown.
  bool _capped = false;

  /// The engine day that has already closed, so it closes once.
  DateTime? _closedDay;

  @override
  void initState() {
    super.initState();
    _day = (widget.dayChanges ?? RefreshBuses.day.changes).listen(
      (_) => _close(),
    );
  }

  static DateTime? _todayOf(DashboardLoaded s) => s.activeSafeToSpend?.today;

  /// The day on screen closes under: it has figures and is not over.
  bool _canClose(DashboardLoaded s) {
    final e = s.activeSafeToSpend;
    if (e == null) return false;
    final today = _todayOf(s);
    return e.overToday <= 0 && today != null && _closedDay != today;
  }

  /// [s] is a day after the one that closed.
  bool _isNewDay(DashboardLoaded s) {
    final closed = _closedDay;
    final today = _todayOf(s);
    return closed != null &&
        today != null &&
        calendarDaysBetween(closed, today) >= 1;
  }

  /// The day bus fired: the day on screen closes, unless Home already shows
  /// the day that has just begun (another reload got there first).
  void _close() {
    if (!mounted || _closing || !_canClose(_shown)) return;
    if (!HomeDayHold.justAfterMidnight()) return;
    final shown = _todayOf(_shown)!;
    if (calendarDaysBetween(shown, HomeDayHold.clock()) <= 0) return;
    setState(_startClose);
  }

  void _startClose() {
    _closedDay = _todayOf(_shown);
    _closing = true;
    _dwelt = false;
    _capped = false;
    _dwell = Timer(
      AppMotion.isReduced(context)
          ? LineMotion.closeDwellReduced
          : LineMotion.closeDwell,
      _onDwelt,
    );
    _cap = Timer(LineMotion.closeHoldCap, _onCap);
  }

  /// The minimum dwell is over: the new day takes its place if it has
  /// arrived; otherwise the closed day stays until it does.
  void _onDwelt() {
    if (!mounted) return;
    _dwelt = true;
    final pending = _pending;
    if (pending != null && _isNewDay(pending)) setState(() => _finish(pending));
  }

  /// Held long enough: show what has arrived (if anything); from now on the
  /// next state shows as soon as it lands. The closed words never turn back
  /// to "left today" for the day that ended.
  void _onCap() {
    if (!mounted) return;
    _capped = true;
    final pending = _pending;
    if (pending != null) setState(() => _finish(pending));
  }

  void _finish(DashboardLoaded next) {
    _dwell?.cancel();
    _cap?.cancel();
    _dwell = null;
    _cap = null;
    _closing = false;
    _shown = next;
    _pending = null;
  }

  @override
  void didUpdateWidget(HomeDayHold old) {
    super.didUpdateWidget(old);
    final next = widget.state;
    if (identical(next, old.state)) return;
    if (_closing) {
      if (_capped || (_dwelt && _isNewDay(next))) {
        _finish(next);
      } else {
        _pending = next;
      }
      return;
    }
    final from = _todayOf(_shown);
    final to = _todayOf(next);
    final nextDay =
        from != null &&
        to != null &&
        calendarDaysBetween(from, to) == 1 &&
        _shown.activeBudgetId == next.activeBudgetId;
    if (nextDay && _canClose(_shown) && HomeDayHold.justAfterMidnight()) {
      // The reload came before (or without) the bus: close now.
      _pending = next;
      _startClose();
      return;
    }
    _shown = next;
  }

  @override
  void dispose() {
    _day?.cancel();
    _dwell?.cancel();
    _cap?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _shown, _closing);
}
