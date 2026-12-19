import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/day_result.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../l10n/l10n.dart';
import '../bloc/dashboard_state.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_list_row.dart';
import 'line_motion.dart';
import 'line_row_layout.dart';
import 'line_styles.dart';
import 'platform_painter.dart';
import 'the_sum.dart';
import 'line_direction.dart';

/// The day Home was last looked at, so the day close plays once, at the
/// first look of a new day (spec §5 demo 7, and the spec's "closed at
/// midnight"). One stored value, `yyyy-mm-dd|yyyy-mm-dd`: the day Home last
/// showed, and the day before that it had been looked at (empty when not
/// known), so the days in between are still named on a later look the
/// same day. Written as soon as a day is shown, as [SplashDays] does, so a
/// crash mid-motion still counts the day as seen.
abstract final class DayCloseStore {
  static const String key = 'home.dayClose.lastLook';

  /// Where the value lives; null (nothing plays) when the app's
  /// preferences aren't registered, as in widget tests that don't set
  /// them up.
  @visibleForTesting
  static SharedPreferences? Function() prefs = _registered;

  static SharedPreferences? _registered() =>
      getIt.isRegistered<SharedPreferences>()
      ? getIt<SharedPreferences>()
      : null;

  static bool get available => prefs() != null;

  /// The last day shown and the look before it; null when never written
  /// or unreadable.
  static ({DateTime day, DateTime? since})? read() {
    try {
      final raw = prefs()?.getString(key);
      if (raw == null) return null;
      final parts = raw.split('|');
      final day = DateTime.tryParse(parts.first);
      if (day == null) return null;
      final since = parts.length > 1 && parts[1].isNotEmpty
          ? DateTime.tryParse(parts[1])
          : null;
      return (day: day.dateOnly, since: since?.dateOnly);
    } catch (e) {
      debugPrint('[error] Reading the last day Home showed: $e');
      return null;
    }
  }

  static void write(DateTime day, DateTime? since) {
    final p = prefs();
    if (p == null) return;
    unawaited(
      p
          .setString(key, '${_key(day)}|${since == null ? '' : _key(since)}')
          .catchError((Object e) {
            // The close may play again at the next look; nothing is lost.
            debugPrint('[error] Saving the last day Home showed: $e');
            return false;
          }),
    );
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// What Home's first look of [day] shows of the days before it: the days
/// since [since] (the last day it was looked at) have closed. [play]: this
/// is the first look, so the close plays once.
class DayLook {
  final DateTime day;
  final DateTime? since;
  final bool play;

  const DayLook({required this.day, required this.since, this.play = false});

  /// Works out the look for [day] from the stored value, and stores [day]
  /// as seen. [closedOnScreen]: the day before closed on screen at
  /// midnight, so nothing plays again. Null when nothing can be stored.
  static DayLook? see(DateTime day, {bool closedOnScreen = false}) {
    if (!DayCloseStore.available) return null;
    final today = day.dateOnly;
    final stored = DayCloseStore.read();
    if (stored == null) {
      // Never looked before: nothing is known about the days before.
      DayCloseStore.write(today, null);
      return DayLook(day: today, since: null);
    }
    if (stored.day == today) {
      return DayLook(day: today, since: stored.since);
    }
    if (stored.day.isAfter(today)) {
      // The clock went back: start again from today.
      DayCloseStore.write(today, null);
      return DayLook(day: today, since: null);
    }
    DayCloseStore.write(today, stored.day);
    return DayLook(day: today, since: stored.day, play: !closedOnScreen);
  }

  @override
  bool operator ==(Object other) =>
      other is DayLook &&
      other.day == day &&
      other.since == since &&
      other.play == play;

  @override
  int get hashCode => Object.hash(day, since, play);
}

/// A day that has closed, as shown ([DayResult]): its target floored and
/// what was spent of it, from the engine's day targets.
class ClosedDay {
  final DateTime day;
  final double target;
  final double spent;

  /// [target] − [spent]: under when ≥ 0, over by its magnitude when < 0.
  final double difference;

  const ClosedDay({
    required this.day,
    required this.target,
    required this.spent,
    required this.difference,
  });

  bool get over => difference < 0;

  /// The days from [since] to the day before the active budget's today,
  /// newest first, each from its day target ([DashboardLoaded.dayTargets]);
  /// days before the period or without a target are left out.
  static List<ClosedDay> since(DashboardLoaded state, DateTime? since) {
    final e = state.activeSafeToSpend;
    if (e == null || since == null) return const [];
    final today = e.today.dateOnly;
    final out = <ClosedDay>[];
    for (
      var d = today.addDays(-1);
      !d.isBefore(since.dateOnly);
      d = d.addDays(-1)
    ) {
      final t = state.dayTargets[d];
      if (t == null) break;
      final r = DayResult.of(
        target: t.target,
        spent: t.spent,
        currency: e.currency,
      );
      out.add(
        ClosedDay(
          day: d,
          target: r.shownTarget,
          spent: t.spent,
          difference: r.difference,
        ),
      );
    }
    return out;
  }
}

/// The words of the day close at the first look (the spec's "closed at
/// midnight").
abstract final class DayCloseCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  /// Stands in for the figure while a sentence is split around it.
  static const String _slot = '\uFFFC';

  /// "Wed closed ₹568.18 under" as the words before the figure, the
  /// figure, and the words after it, so the figure can be set in bold
  /// wherever the language puts it.
  static (String, String, String) closedWords(ClosedDay d, String code) {
    final day = AppDates.weekdayShort(d.day);
    final sentence = d.over
        ? _t.closeDayOver(day, _slot)
        : _t.closeDayUnder(day, _slot);
    final at = sentence.indexOf(_slot);
    return (
      sentence.substring(0, at),
      result(d, code),
      sentence.substring(at + _slot.length),
    );
  }

  /// "₹568.18" under (what was left of a safe amount, with its decimals),
  /// "₹131.82" over.
  static String result(ClosedDay d, String code) => d.over
      ? LineCopy.amount(-d.difference, code)
      : LineCopy.safeFull(d.difference, code);

  /// "Yesterday closed ₹568.18 under".
  static String yesterday(ClosedDay d, String code) => d.over
      ? _t.closeYesterdayOver(result(d, code))
      : _t.closeYesterdayUnder(result(d, code));

  /// "So today is ₹27.05 more." ([delta]: today's shown target − yesterday's).
  static String change(double delta, String code) {
    if (delta == 0) return _t.closeTodaySame;
    final v = CurrencyFormatter.format(
      delta.abs(),
      code: code,
      decimalDigits: CurrencyFormatter.decimalDigitsFor(code),
    );
    return delta > 0 ? _t.closeTodayMore(v) : _t.closeTodayLess(v);
  }

  /// "Since you last looked, Sat 5 Dec".
  static String sinceTitle(DateTime since) =>
      _t.closeSince(AppDates.weekdayMonth(since));

  /// "Sat 5 Dec closed ₹119.23 under".
  static String dayTitle(ClosedDay d, String code) {
    final day = AppDates.weekdayMonth(d.day);
    return d.over
        ? _t.closeDayOver(day, result(d, code))
        : _t.closeDayUnder(day, result(d, code));
  }

  /// "₹640 of ₹759.23".
  static String daySub(ClosedDay d, String code) => _t.closeSpentOf(
    LineCopy.amount(d.spent, code),
    LineCopy.safeFull(d.target, code),
  );

  /// "Sun 6, Mon 7 and Tue 8 Dec" for [days], oldest first.
  static String quietTitle(List<DateTime> days) {
    final parts = <String>[];
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final monthEnds = i == days.length - 1 || days[i + 1].month != d.month;
      final weekday = AppDates.weekdayShort(d);
      parts.add(
        monthEnds
            ? _t.closeQuietDayMonth(weekday, '${d.day}', AppDates.month(d))
            : _t.closeQuietDay(weekday, '${d.day}'),
      );
    }
    if (parts.length == 1) return parts.single;
    return _t.homeListAnd(
      parts.sublist(0, parts.length - 1).join(_t.commonListSeparator),
      parts.last,
    );
  }

  static String quietSub(int days) => _t.closeQuietSub(days);

  static String get addForgotten => _t.closeAddForgotten;
  static String get goesNote => _t.closeGoesNote;

  /// Under the evening review's Done: what happens to the day.
  static String get reviewDone => _t.closeReviewDone;
}

/// What Home shows of the closed days at the first look: the [days]
/// (newest first) since [look]'s last look, today's change [delta] when
/// the only day is yesterday, and where their rows lead.
class DayLookView {
  final DayLook look;
  final List<ClosedDay> days;
  final double? delta;
  final String currency;

  /// The rows stay until today's first expense.
  final bool showRows;
  final VoidCallback onOpenDays;
  final ValueChanged<DateTime> onAddForgotten;

  const DayLookView({
    required this.look,
    required this.days,
    required this.delta,
    required this.currency,
    required this.showRows,
    required this.onOpenDays,
    required this.onAddForgotten,
  });

  /// Only yesterday closed since the last look: its platform is held, then
  /// shrinks into the Yesterday row.
  bool get onlyYesterday =>
      days.length == 1 && calendarDaysBetween(days.single.day, look.day) == 1;

  /// The close plays: the first look, with yesterday to close.
  bool get playsClose => look.play && onlyYesterday;
}

/// Today's row on Home with the days that closed under it (the spec's
/// "closed at midnight"). At the first look of a new day, yesterday's
/// platform is shown closed (ring filled, "Wed closed ₹568.18 under"; a day
/// over shows its overrun and "Wed closed ₹131.82 over") for the day
/// close's dwell, [LineMotion.closeDwell] (400 ms with reduced motion).
/// Then it shrinks at one uniform scale into the Yesterday row's small
/// platform (200 ms, [AppMotion.lineInOut], fading over its last 40 %) as
/// its words fade (120 ms, [AppMotion.lineIn]); today's platform grows from
/// its start and its words fade in (160 ms); the row fades in where the
/// platform lands (120 ms). Any tap finishes it. Reduced motion: the dwell,
/// then an instant swap.
///
/// After days away, the days since the last look are named instead, newest
/// first, fading in 30 ms apart (200 ms each).
class DayCloseLook extends StatefulWidget {
  final DayLookView view;

  /// Today's row; [held] while yesterday's close is on screen.
  final Widget Function(bool held) today;

  /// The width the rows are drawn at.
  final double width;

  const DayCloseLook({
    super.key,
    required this.view,
    required this.today,
    required this.width,
  });

  @override
  State<DayCloseLook> createState() => _DayCloseLookState();
}

class _DayCloseLookState extends State<DayCloseLook>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  final GlobalKey _platformKey = GlobalKey(debugLabel: 'closed platform');
  final GlobalKey _miniKey = GlobalKey(debugLabel: 'yesterday mini');

  /// The close is playing (or waiting for its first frame).
  bool _playing = false;
  bool _reduced = false;
  bool _started = false;
  Duration _hold = LineMotion.closeDwell;

  /// The move from the held platform to the row's small one.
  Offset _shift = Offset.zero;
  double _scale = 1;

  static const double _moveMs = 200;
  static const double _wordsMs = 120;
  static const double _todayMs = 160;
  static const double _rowDelayMs = 120;
  static const double _rowMs = 120;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.view.playsClose) {
      if (widget.view.look.play && widget.view.showRows) {
        // After days away: the rows fade in, 30 ms apart.
        _reduced = AppMotion.isReduced(context);
        if (!_reduced) {
          _c.duration = Duration(
            milliseconds: 200 + 30 * math.min(widget.view.days.length, 4),
          );
          _c.forward(from: 0);
        } else {
          _c.value = 1;
        }
      } else {
        _c.value = 1;
      }
      return;
    }
    _reduced = AppMotion.isReduced(context);
    _hold = _reduced ? LineMotion.closeDwellReduced : LineMotion.closeDwell;
    _playing = true;
    final end = _hold.inMilliseconds + (_reduced ? 1 : _rowDelayMs + _rowMs);
    _c.duration = Duration(milliseconds: end.round());
    _c.addStatusListener(_onStatus);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _c.forward(from: 0);
    // Measured once laid out: where the held platform lands.
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final from = _platformKey.currentContext?.findRenderObject();
    final to = _miniKey.currentContext?.findRenderObject();
    if (from is! RenderBox || to is! RenderBox) return;
    if (!from.hasSize || !to.hasSize || from.size.width <= 0) return;
    final a = from.localToGlobal(Offset.zero) & from.size;
    final b = to.localToGlobal(Offset.zero) & to.size;
    _shift = b.center - a.center;
    _scale = b.width / a.width;
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent && _playing) _finish();
  }

  /// Any tap: everything goes to its end state at once.
  void _finish() {
    if (!mounted) return;
    _c.value = 1;
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted || !_playing) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    setState(() => _playing = false);
  }

  @override
  void dispose() {
    if (_playing) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    }
    _c.dispose();
    super.dispose();
  }

  double get _ms => (_c.duration?.inMilliseconds ?? 0) * _c.value;

  /// 0–1 progress of a part that starts [delay] ms after the hold and lasts
  /// [length] ms; with reduced motion, a step at the hold's end.
  double _part(double delay, double length) {
    final hold = _hold.inMilliseconds.toDouble();
    if (_reduced) return _ms >= hold ? 1 : 0;
    return ((_ms - hold - delay) / length).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final rows = view.showRows && view.days.isNotEmpty;
    if (!_playing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.today(false),
          if (rows)
            view.onlyYesterday
                ? _YesterdayRow(view: view, miniKey: _miniKey)
                : _ClosedDays(view: view, reveal: _c, total: _c.duration),
        ],
      );
    }
    final yesterday = view.days.single;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final hold = _hold.inMilliseconds;
        final held = _ms < hold;
        final move = AppMotion.lineInOut.transform(_part(0, _moveMs));
        final raw = _part(0, _moveMs);
        // The platform stays opaque for 60 % of its move, then fades.
        final platformOpacity = _reduced
            ? 1 - raw
            : rows
            ? 1 - ((raw - 0.6) / 0.4).clamp(0.0, 1.0)
            : 1 - AppMotion.lineIn.transform(raw);
        final wordsOpacity = 1 - AppMotion.lineIn.transform(_part(0, _wordsMs));
        final todayOpacity = AppMotion.lineOut.transform(_part(0, _todayMs));
        final rowOpacity = AppMotion.lineOut.transform(
          _part(_rowDelayMs, _rowMs),
        );
        final scale = 1 + (_scale - 1) * (rows ? move : 0);
        final shift = rows ? _shift * move : Offset.zero;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Opacity(
                  opacity: held ? 0 : todayOpacity,
                  child: ExcludeSemantics(
                    excluding: held,
                    child: widget.today(held),
                  ),
                ),
                if (platformOpacity > 0 || wordsOpacity > 0)
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    width: widget.width,
                    child: IgnorePointer(
                      child: ClosedDayMap(
                        day: yesterday,
                        currency: view.currency,
                        width: widget.width,
                        platformKey: _platformKey,
                        platformOpacity: platformOpacity.clamp(0.0, 1.0),
                        wordsOpacity: wordsOpacity.clamp(0.0, 1.0),
                        transform: Matrix4.translationValues(
                          shift.dx,
                          shift.dy,
                          0,
                        )..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
                      ),
                    ),
                  ),
              ],
            ),
            if (rows)
              Opacity(
                opacity: rowOpacity,
                child: _YesterdayRow(view: view, miniKey: _miniKey),
              ),
          ],
        );
      },
    );
  }
}

/// Yesterday's platform, closed, as Home's map draws it at [width]: the
/// ring's centre filled with `spent` (over: the overrun past the stop, no
/// ring), then "[check-circle] Wed closed ₹568.18 under" ("[over] Wed
/// closed ₹131.82 over") under the bracket's start.
class ClosedDayMap extends StatefulWidget {
  final ClosedDay day;
  final String currency;
  final double width;
  final GlobalKey? platformKey;
  final double platformOpacity;
  final double wordsOpacity;

  /// Applied to the platform about its centre (the move into the row).
  final Matrix4? transform;

  /// When set, the day closes on screen: after this long the ring's centre
  /// fills (200 ms, as every day closes). Unset: shown closed.
  final Duration? closeAfter;

  /// When set, the words come in with it (the close's words).
  final Animation<double>? wordsReveal;

  const ClosedDayMap({
    super.key,
    required this.day,
    required this.currency,
    required this.width,
    this.platformKey,
    this.platformOpacity = 1,
    this.wordsOpacity = 1,
    this.transform,
    this.closeAfter,
    this.wordsReveal,
  });

  @override
  State<ClosedDayMap> createState() => _ClosedDayMapState();
}

class _ClosedDayMapState extends State<ClosedDayMap>
    with TickerProviderStateMixin {
  // At rest and closed: the ring's centre is filled.
  late final AnimationController _move = AnimationController(
    vsync: this,
    value: 1,
  );
  late final AnimationController _close = AnimationController(
    vsync: this,
    duration: AppMotion.move,
    value: 1,
  );
  late final LinePlayback _playback = LinePlayback(move: _move, close: _close);
  Timer? _closing;

  @override
  void initState() {
    super.initState();
    final after = widget.closeAfter;
    if (after == null) return;
    _close.value = 0;
    _closing = Timer(after, () {
      if (mounted) _close.forward();
    });
  }

  @override
  void dispose() {
    _closing?.cancel();
    _move.dispose();
    _close.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = widget.day;
    final code = widget.currency;
    final g = LineGeometry.map(
      rowWidth: widget.width,
      safe: d.target,
      spentInOrder: [if (d.spent > 0) ('closed', d.spent)],
      daysAfterToday: 0,
      today: d.day,
    );
    final styles = LineStyles.of(context).forMap;
    final big = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final frame = LineFrame.of(g);
    final startX = big
        ? 0.0
        : frame.bracket?.x ?? g.overrun?.start ?? g.restStart;
    final (before, figure, after) = DayCloseCopy.closedWords(d, code);
    final span = TextSpan(
      children: [
        TextSpan(
          text: before,
          style: d.over ? styles.overWords : styles.bracketWords,
        ),
        TextSpan(
          text: figure,
          style: d.over ? styles.overFigure : styles.bracketFigure,
        ),
        TextSpan(
          text: after,
          style: d.over ? styles.overWords : styles.bracketWords,
        ),
      ],
    );
    // Moved in so the words end before the row's end, as Home's map does.
    final painter = TextPainter(
      text: TextSpan(
        style: DefaultTextStyle.of(context).style,
        children: [span],
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(0.0, widget.width - 22));
    final room = widget.width - 2 - painter.width - 22;
    painter.dispose();
    final words = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 6, end: 6),
          child: d.over
              ? const MoneyShape(kind: MoneyShapeKind.over)
              : Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: styles.bracketWords.color,
                ),
        ),
        Flexible(
          child: Text.rich(
            span,
            semanticsLabel: CurrencyFormatter.speechLabel(span.toPlainText()),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: RowLayout.mapAbove),
        Opacity(
          opacity: widget.platformOpacity,
          child: Transform(
            transform: widget.transform ?? Matrix4.identity(),
            alignment: Alignment.center,
            child: SizedBox(
              key: widget.platformKey,
              width: widget.width,
              height: PlatformPainter.height,
              child: CustomPaint(
                painter: PlatformPainter(
                  geometry: g,
                  line: context.line,
                  ground: theme.scaffoldBackgroundColor,
                  ink: theme.colorScheme.onSurface,
                  muted: theme.colorScheme.onSurfaceVariant,
                  dark: theme.brightness == Brightness.dark,
                  playback: _playback,
                  direction: Directionality.of(context),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 1),
        Opacity(
          opacity: widget.wordsOpacity,
          child: FadeTransition(
            opacity: widget.wordsReveal ?? kAlwaysCompleteAnimation,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: startX.clamp(0.0, math.max(0.0, room)),
              ),
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: words,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A closed day drawn small (96 × 14): the spent piece, the tangerine rest
/// and the stop, with the ring where spending reached, its centre filled;
/// over, the overrun past the stop and the crossed ring.
class MiniDayPlatform extends StatelessWidget {
  final ClosedDay day;

  const MiniDayPlatform({super.key, required this.day});

  static const double width = 96;
  static const double height = 14;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _MiniPainter(
            day: day,
            line: context.line,
            ground: theme.scaffoldBackgroundColor,
            ink: theme.colorScheme.onSurface,
            muted: theme.colorScheme.onSurfaceVariant,
            dark: theme.brightness == Brightness.dark,
            direction: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

class _MiniPainter extends CustomPainter {
  final ClosedDay day;
  final LineTokens line;
  final Color ground;
  final Color ink;
  final Color muted;
  final bool dark;

  /// Right to left, the drawing is mirrored (paintInDirection).
  final TextDirection direction;
  const _MiniPainter({
    required this.day,
    required this.line,
    required this.ground,
    required this.ink,
    required this.muted,
    required this.dark,
    this.direction = TextDirection.ltr,
  });

  static const double _w = 84;

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    Paint fill(Color c) => Paint()..color = c;
    const top = 3.0;
    const bar = 8.0;
    if (day.over) {
      final k = day.target > 0 ? _w / day.target : 0.0;
      final o = math.min((day.spent - day.target) * k, 10.0).clamp(2.0, 10.0);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTWH(0, top, _w, bar),
          topLeft: const Radius.circular(4),
          bottomLeft: const Radius.circular(4),
        ),
        fill(line.spent),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(_w, 0, 3, 14),
          const Radius.circular(2),
        ),
        fill(ink),
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(_w + 5, top, o, bar),
          topRight: const Radius.circular(2),
          bottomRight: const Radius.circular(2),
        ),
        fill(line.over),
      );
      canvas.save();
      canvas.translate(_w + 5 + o, 0);
      MoneyShapePainter(
        kind: MoneyShapeKind.over,
        line: line,
        ground: ground,
        ink: ink,
        muted: muted,
        solidKept: !dark,
      ).paint(canvas, const Size.square(14));
      canvas.restore();
      return;
    }
    final k = day.target > 0 ? _w / day.target : 0.0;
    final s = (day.spent * k).clamp(0.0, _w);
    if (s > 0) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, top, s, bar),
          topLeft: const Radius.circular(4),
          bottomLeft: const Radius.circular(4),
        ),
        fill(line.spent),
      );
    }
    final restX = s > 0 ? s + 2 : 0.0;
    if (_w - restX > 0) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(restX, top, _w - restX, bar),
          topLeft: Radius.circular(s > 0 ? 0 : 4),
          bottomLeft: Radius.circular(s > 0 ? 0 : 4),
        ),
        fill(line.brand),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(_w + 2, 0, 3, 14),
        const Radius.circular(2),
      ),
      fill(ink),
    );
    // The ring where spending reached, closed: its centre filled.
    final c = Offset(s.clamp(7.0, _w), 7);
    canvas.drawCircle(c, 8, fill(ground));
    canvas.drawCircle(c, 7, fill(line.brand));
    canvas.drawCircle(c, 4, fill(line.spent));
  }

  @override
  bool shouldRepaint(_MiniPainter old) =>
      old.day != day ||
      old.line != line ||
      old.ground != ground ||
      old.ink != ink ||
      old.dark != dark ||
      old.direction != direction;
}

/// "Yesterday closed ₹568.18 under / So today is ₹27.05 more.", with
/// yesterday drawn small; it opens the day in Reports.
class _YesterdayRow extends StatelessWidget {
  final DayLookView view;
  final GlobalKey miniKey;

  const _YesterdayRow({required this.view, required this.miniKey});

  @override
  Widget build(BuildContext context) {
    final d = view.days.single;
    final code = view.currency;
    final title = DayCloseCopy.yesterday(d, code);
    final delta = view.delta;
    final sub = delta == null ? null : DayCloseCopy.change(delta, code);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: LineListRow(
        key: const Key('yesterdayRow'),
        semantics: CurrencyFormatter.forSpeech([title, ?sub].join('. ')),
        leading: KeyedSubtree(
          key: miniKey,
          child: MiniDayPlatform(day: d),
        ),
        leadingWidth: MiniDayPlatform.width,
        title: title,
        sub: sub,
        onTap: view.onOpenDays,
      ),
    );
  }
}

/// After days away: "Since you last looked, Sat 5 Dec", the days since,
/// newest first (days with nothing recorded together), a way to add what
/// was forgotten, and when the list goes.
class _ClosedDays extends StatefulWidget {
  final DayLookView view;
  final Animation<double> reveal;

  /// How long [reveal] runs (200 ms + 30 ms a day, up to four); null when
  /// it doesn't (the rows are at rest).
  final Duration? total;

  const _ClosedDays({
    required this.view,
    required this.reveal,
    required this.total,
  });

  /// Each row's fade, and the gap between their starts.
  static const int fadeMs = 200;
  static const int staggerMs = 30;

  /// Newest first; a run of days with nothing recorded is one row.
  static List<List<ClosedDay>> groupsOf(List<ClosedDay> days) {
    final groups = <List<ClosedDay>>[];
    for (final d in days) {
      final last = groups.isEmpty ? null : groups.last;
      final quiet = d.spent <= 0;
      if (quiet &&
          last != null &&
          last.last.spent <= 0 &&
          calendarDaysBetween(d.day, last.last.day) == 1) {
        last.add(d);
      } else {
        groups.add([d]);
      }
    }
    return groups;
  }

  @override
  State<_ClosedDays> createState() => _ClosedDaysState();
}

class _ClosedDaysState extends State<_ClosedDays> {
  /// One fade per row, then the link's: built once for the reveal and its
  /// length, and disposed with it.
  List<CurvedAnimation> _fades = const [];

  @override
  void initState() {
    super.initState();
    _build(_ClosedDays.groupsOf(widget.view.days).length + 1);
  }

  @override
  void didUpdateWidget(_ClosedDays old) {
    super.didUpdateWidget(old);
    final count = _ClosedDays.groupsOf(widget.view.days).length + 1;
    if (old.reveal != widget.reveal ||
        old.total != widget.total ||
        count != _fades.length) {
      _build(count);
    }
  }

  /// Row i starts 30 ms after the one above and fades for 200 ms, both
  /// measured on the reveal's real length; a row past what the reveal was
  /// sized for starts late enough to finish with it.
  void _build(int count) {
    _dispose();
    final total = widget.total?.inMilliseconds ?? 0;
    const fade = _ClosedDays.fadeMs;
    _fades = [
      for (var i = 0; i < count; i++)
        CurvedAnimation(
          parent: widget.reveal,
          curve: total <= fade
              ? AppMotion.lineOut
              : Interval(
                  math.min(i * _ClosedDays.staggerMs, total - fade) / total,
                  math.min(i * _ClosedDays.staggerMs + fade, total) / total,
                  curve: AppMotion.lineOut,
                ),
        ),
    ];
  }

  void _dispose() {
    for (final f in _fades) {
      f.dispose();
    }
  }

  @override
  void dispose() {
    _dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final code = view.currency;
    final since = view.look.since!;
    final groups = _ClosedDays.groupsOf(view.days);

    Widget fadeIn(int i, Widget child) =>
        FadeTransition(opacity: _fades[i], child: child);

    final rows = <Widget>[];
    for (final (i, g) in groups.indexed) {
      final newest = g.first;
      final String title;
      final String sub;
      if (newest.spent <= 0 && !newest.over) {
        final days = [for (final d in g.reversed) d.day];
        title = DayCloseCopy.quietTitle(days);
        sub = DayCloseCopy.quietSub(days.length);
      } else {
        title = DayCloseCopy.dayTitle(newest, code);
        sub = DayCloseCopy.daySub(newest, code);
      }
      rows.add(
        fadeIn(
          i,
          LineListRow(
            key: ValueKey('closedDay_${newest.day.toIso8601String()}'),
            semantics: CurrencyFormatter.forSpeech('$title. $sub'),
            leading: MiniDayPlatform(day: newest),
            leadingWidth: MiniDayPlatform.width,
            title: title,
            sub: sub,
            onTap: view.onOpenDays,
          ),
        ),
      );
    }

    return Column(
      key: const Key('closedDays'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 2),
          child: Semantics(
            header: true,
            child: Text(
              DayCloseCopy.sinceTitle(since),
              style: LineType.rowTitle.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        ...rows,
        fadeIn(
          rows.length,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineTextLink(
              key: const Key('addForgotten'),
              label: DayCloseCopy.addForgotten,
              onTap: () => view.onAddForgotten(view.days.first.day),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 34 * 14),
          child: Text(
            DayCloseCopy.goesNote,
            style: LineType.body.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}
