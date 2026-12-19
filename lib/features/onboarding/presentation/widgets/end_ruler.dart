import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../bloc/onboarding_state.dart';

/// Dates in the words the Dates screen and its start sheet use (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3 and 5b): the app's year
/// rule ([AppDates.weekday]: a date outside [today]'s year shows its
/// year), and with [nb] the spaces inside each phrase are non-breaking, so
/// a line breaks only between phrases.
abstract final class DateWords {
  static const String _nbsp = ' ';

  /// [text] with its spaces made non-breaking.
  static String nb(String text) => text.replaceAll(' ', _nbsp);

  /// "Mon 4 Jan", or "Mon 4 Jan 2027" outside [today]'s year.
  static String day(DateTime d, DateTime today, {bool nb = true}) {
    final text = AppDates.weekday(d, now: today);
    return nb ? DateWords.nb(text) : text;
  }

  /// "31 days" / "1 day".
  static String days(int n, {bool nb = true}) {
    final text = L10n.current.onboardingDays(n);
    return nb ? DateWords.nb(text) : text;
  }

  /// The end and the length: "Mon 4 Jan 2027, 31 days" (the knob's value
  /// and the flag, 5c).
  static String endValue(
    DateTime end,
    int n,
    DateTime today, {
    bool nb = true,
  }) =>
      L10n.current.onboardingEndValue(day(end, today, nb: nb), days(n, nb: nb));

  /// "Sat 5 Dec to Mon 4 Jan 2027, 31 days".
  static String range(
    DateTime start,
    DateTime end,
    DateTime today, {
    bool nb = true,
  }) => L10n.current.onboardingRange(
    day(start, today, nb: nb),
    endValue(end, calendarDaysBetween(start, end) + 1, today, nb: nb),
  );
}

/// The end of the budget as a ruler you drag (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3 item 4 and "The
/// ruler's rules"): a flag with the end date, the track (a tick a day,
/// longer at whole weeks and at each 1st, the tangerine line from the start
/// to the knob, the ring at today), the knob, and the month labels.
///
/// * Day i's boundary sits at x = i × ([width] − the padding) /
///   [daysInView]; the knob sits at [days]. [daysInView] is a view only:
///   changing it moves the knob and never the end. An end past the view
///   waits at the edge as an arrow, and the flag keeps its date.
/// * Horizontal drags only, 1:1 under the finger, with a catch at month
///   ends and at whole weeks (when a week is at least 14 px), and a rubber
///   band past the ends ([onPastEnd] once per drag at the end of a shorter
///   view). Every whole day crossed calls [onChanged]; a release settles.
/// * Haptics while dragging: a tick a day, a click at a catch, one edge
///   feel entering the rubber band; [nudge] is felt as a refusal.
/// * Keys on the knob: arrows ±1 day, Page Up/Down ±7 ([onStep]), Home the
///   shortest and End the longest ([onJump]).
/// * The knob is a slider for screen readers ("End date", "Mon 4 Jan,
///   31 days"), keyed `datesEndKnob`.
/// * [playEntrance]: the line stretches from today to the end (300 ms
///   after 140 ms), stopped by a drag. Motion is instant under reduced
///   motion, except the limit nudge and the catch pulse, which don't run.
///
/// The parent owns the length and the view: it writes [onChanged] to the
/// bloc and passes the result back as [days]; [nudge] runs the limit shake.
class EndRuler extends StatefulWidget {
  /// The ruler's whole width, padding included (the parent knows it, so
  /// the ruler needs no `LayoutBuilder` and keeps its intrinsic height).
  final double width;
  final DateTime start;
  final DateTime today;

  /// The length, both ends counted.
  final int days;

  /// The shortest length from [start] (see
  /// `OnboardingState.shortestDaysOn`).
  final int minDays;

  /// Days in view: one of [scales].
  final int daysInView;
  final bool playEntrance;

  /// A drag or a tap crossed to a new length.
  final ValueChanged<int> onChanged;

  /// A drag or a tap ended.
  final VoidCallback? onDragEnd;

  /// A key or a screen-reader action asks for ± days.
  final ValueChanged<int> onStep;

  /// Home or End: go to this length.
  final ValueChanged<int> onJump;

  /// A drag ran past the end of a shorter view (once per drag).
  final VoidCallback? onPastEnd;

  const EndRuler({
    super.key,
    required this.width,
    required this.start,
    required this.today,
    required this.days,
    required this.minDays,
    required this.daysInView,
    required this.onChanged,
    required this.onStep,
    required this.onJump,
    this.onDragEnd,
    this.onPastEnd,
    this.playEntrance = false,
  });

  /// Days in view: six weeks, fourteen weeks, a year and a bit; the
  /// parent picks the one that fits the length ([scaleFor]).
  static const List<int> scales = [42, 98, 380];

  /// The view that fits [days].
  static int scaleFor(int days) {
    for (var i = 0; i < scales.length; i++) {
      if (days <= scales[i] - 1) return i;
    }
    return scales.length - 1;
  }

  static const int maxDays = OnboardingState.longestDays;

  /// Space before and after the track.
  static const double padStart = 10;
  static const double padEnd = 16;

  /// The ruler's height at [scaler]: flag, gap, track, gap, labels.
  static double heightFor(TextScaler scaler) =>
      scaler.scale(_flagHeight) +
      _flagGap +
      _trackHeight +
      _labelGap +
      scaler.scale(_labelRow);

  static const double _flagHeight = 34;
  static const double _flagGap = 6;
  static const double _trackHeight = 68;
  static const double _labelGap = 4;
  static const double _labelRow = 20;

  @override
  State<EndRuler> createState() => EndRulerState();
}

/// The entrance waits this long (no token).
const Duration _entranceDelay = Duration(milliseconds: 140);

/// A month label hides this fast (no token).
const double _labelHideMs = 60;

/// The limit nudge (no token).
const Duration _nudgeDuration = Duration(milliseconds: 200);

/// One label on the ruler.
class _Label {
  /// The day boundary it marks (0 = the start).
  final int day;
  final TextPainter text;

  /// The same month with its year, for when January hides (N17).
  final TextPainter? withYear;
  final bool isStart;
  final bool isToday;
  final bool isJanuary;

  _Label({
    required this.day,
    required this.text,
    this.withYear,
    this.isStart = false,
    this.isToday = false,
    this.isJanuary = false,
  });
}

class EndRulerState extends State<EndRuler> with TickerProviderStateMixin {
  late final AnimationController _move;
  void Function(double t)? _frame;
  VoidCallback? _onDone;

  late final Ticker _fx;
  Duration _fxLast = Duration.zero;

  final FocusNode _focus = FocusNode(debugLabel: 'end ruler knob');
  bool _focused = false;

  bool _ready = false;
  double _knobX = 0;

  /// The next settle glides (a picked end, see [glideNext]).
  bool _glide = false;
  late double _win = widget.daysInView.toDouble();

  // Dragging.
  bool _dragging = false;
  int? _dragN;
  double _dragX = 0;
  double _dragOff = 0;
  int? _dragSnap;
  bool _hinted = false;

  /// The drag is in the rubber band past a limit (felt once on the way in).
  bool _banded = false;

  // Implicit effects.
  double _dayAlpha = 1;
  double _weekAlpha = 1;
  double _grip = 0;
  bool _gripHeld = false;
  double _catchT = 1;
  final Map<int, double> _labelAlpha = {};

  /// Labels shown, by index, with whether each carries its year.
  Map<int, bool> _shown = const {};

  List<_Label> _labels = const [];
  Set<int> _monthEnds = const {};

  /// 0 day, 1 week, 2 month (a 1st), by boundary index.
  List<int> _kinds = const [];

  @override
  void initState() {
    super.initState();
    _move = AnimationController(vsync: this)
      ..addListener(() {
        _frame?.call(_move.value);
        _changed();
      })
      ..addStatusListener((s) {
        if (s != AnimationStatus.completed) return;
        final done = _onDone;
        _frame = null;
        _onDone = null;
        done?.call();
        _changed();
      });
    _fx = createTicker(_onFx);
    _focus.addListener(_onFocus);
    FocusManager.instance.addHighlightModeListener(_onHighlight);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _buildLabels();
    if (!_ready) {
      _ready = true;
      _snap();
      _settleFx();
      if (widget.playEntrance && !AppMotion.isReduced(context)) _entrance();
    } else {
      _shown = _visibleAt(_win);
      _kickFx();
    }
  }

  @override
  void didUpdateWidget(EndRuler oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    final startMoved =
        !DateUtils.isSameDay(old.start, widget.start) ||
        !DateUtils.isSameDay(old.today, widget.today);
    if (startMoved) {
      _buildLabels();
      _dragN = null;
      _move.stop();
      _frame = null;
      _snap();
      _kickFx();
      return;
    }
    if (old.width != widget.width) {
      _snap();
      _kickFx();
      return;
    }
    if (_dragging) return;
    if (old.days != widget.days && widget.days == _dragN) {
      // The drag's last length has arrived: its settle is already running,
      // unless the view widens with it (let go at the edge).
      _dragN = null;
      if (old.daysInView == widget.daysInView) return;
    }
    if (widget.days != _dragN) _dragN = null;
    if (old.days != widget.days ||
        old.daysInView != widget.daysInView ||
        old.minDays != widget.minDays) {
      _settle();
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlight);
    _focus.dispose();
    _move.dispose();
    _fx.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- values

  double get _trackW => widget.width - EndRuler.padStart - EndRuler.padEnd;
  double get _px => _trackW / _win;
  int get _n => _dragN ?? widget.days;
  int get _past => math.max(0, calendarDaysBetween(widget.start, widget.today));
  DateTime _endOf(int n) => widget.start.addDays(n - 1);

  bool _isCatch(int n) =>
      _monthEnds.contains(n) || (_px * 7 >= 14 && n % 7 == 0);

  /// The knob's resting x for the current length and view.
  double get _restX => _n * _px;

  /// Test hooks.
  @visibleForTesting
  double get debugKnobX => _knobX;
  @visibleForTesting
  double get debugPxPerDay => _px;

  // ---------------------------------------------------------------- labels

  void _buildLabels() {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final fg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final base = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.2,
      letterSpacing: 0,
    );
    TextPainter tp(String text, Color color) => TextPainter(
      text: TextSpan(
        text: text,
        style: base.copyWith(color: color),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();

    final start = widget.start;
    final labels = <_Label>[
      _Label(
        day: 0,
        text: tp(DateWords.nb(AppDates.day(start, now: widget.today)), fg),
        isStart: true,
      ),
    ];
    if (_past > 0) {
      labels.add(
        _Label(
          day: _past,
          text: tp(L10n.current.commonToday, fg),
          isToday: true,
        ),
      );
    }
    final ends = <int>{};
    final kinds = <int>[0];
    final total = EndRuler.scales.last + 2;
    for (var i = 1; i <= total; i++) {
      final day = start.addDays(i);
      if (day.day == 1) {
        ends.add(i);
        kinds.add(2);
        final jan = day.month == 1;
        final short = AppDates.month(day);
        final year = DateWords.nb(AppDates.month(day, withYear: true));
        labels.add(
          _Label(
            day: i,
            text: tp(jan ? year : short, muted),
            withYear: jan ? null : tp(year, muted),
            isJanuary: jan,
          ),
        );
      } else {
        kinds.add(i % 7 == 0 ? 1 : 0);
      }
    }
    _labels = labels;
    _monthEnds = ends;
    _kinds = kinds;
  }

  /// The labels that fit at [win] days in view: the start always, then
  /// Today, then the months, none closer than 10 px or past the end. When
  /// January hides, the next month shown carries the year (N17).
  Map<int, bool> _visibleAt(double win) {
    final p = _trackW / win;
    final placed = <(double, double)>[];
    final shown = <int, bool>{};
    bool fits(double x, double w) {
      if (x + w > _trackW + 16) return false;
      for (final (a, b) in placed) {
        if (x < b + 10 && x + w + 10 > a) return false;
      }
      return true;
    }

    for (final (k, l) in _labels.indexed) {
      if (l.isStart) {
        placed.add((-10, -10 + l.text.width));
        shown[k] = false;
      }
    }
    for (final (k, l) in _labels.indexed) {
      if (!l.isToday) continue;
      final startEnd = placed.isEmpty ? -999.0 : placed.first.$2;
      final x = math.max(startEnd + 10, l.day * p - l.text.width / 2);
      if (fits(x, l.text.width)) {
        placed.add((x, x + l.text.width));
        shown[k] = false;
      }
    }
    var carry = false;
    for (final (k, l) in _labels.indexed) {
      if (l.isStart || l.isToday) continue;
      final useYear = carry && l.withYear != null;
      final w = (useYear ? l.withYear! : l.text).width;
      final x = l.day * p + 4;
      if (fits(x, w)) {
        placed.add((x, x + w));
        shown[k] = useYear;
        carry = false;
      } else if (l.isJanuary) {
        carry = true;
      }
    }
    return shown;
  }

  double _labelX(_Label l, int k) {
    if (l.isStart) return -10;
    if (l.isToday) {
      final startW = _labels.first.text.width;
      return math.max(-10 + startW + 10, l.day * _px - l.text.width / 2);
    }
    return l.day * _px + 4;
  }

  // ---------------------------------------------------------------- motion

  /// Puts everything at rest at once.
  void _snap() {
    _win = widget.daysInView.toDouble();
    _knobX = _restX;
    _shown = _visibleAt(_win);
  }

  void _run(
    Duration duration,
    Curve curve,
    void Function(double t) frame, {
    VoidCallback? onDone,
  }) {
    _move.stop();
    _frame = (v) => frame(curve.transform(v));
    _onDone = onDone;
    _move.duration = duration;
    _move.forward(from: 0);
  }

  void _entrance() {
    final x1 = _restX;
    final x0 = math.min(x1, _past * _px);
    _knobX = x0;
    final total = _entranceDelay + AppMotion.emphasized;
    _run(
      total,
      Interval(
        _entranceDelay.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppMotion.lineOut,
      ),
      (t) => _knobX = x0 + (_restX - x0) * t,
    );
  }

  /// The next change of [EndRuler.days] glides there: 200 ms ease-out,
  /// view and all (a picked end moves the knob, the line and the flag
  /// together). Instant under reduced motion.
  void glideNext() => _glide = true;

  /// Moves the knob to its day, and the view to [EndRuler.daysInView],
  /// on one in-out curve: 160 ms, or 240 ms when the view changes (a
  /// glide: 200 ms ease-out).
  void _settle() {
    final w0 = _win;
    final w1 = widget.daysInView.toDouble();
    final x0 = _knobX;
    final changing = w0 != w1;
    final glide = _glide;
    _glide = false;
    if (AppMotion.isReduced(context)) {
      _move.stop();
      _frame = null;
      _snap();
      _kickFx();
      setState(() {});
      return;
    }
    if (changing) {
      // Labels that collide at either end stay hidden mid-move.
      final a = _visibleAt(w0);
      final b = _visibleAt(w1);
      _shown = {
        for (final e in b.entries)
          if (a.containsKey(e.key)) e.key: e.value,
      };
    }
    _run(
      glide
          ? AppMotion.standard
          : changing
          ? AppMotion.medium
          : AppMotion.crossFade,
      glide ? AppMotion.lineOut : AppMotion.lineInOut,
      (t) {
        _win = w0 + (w1 - w0) * t;
        _knobX = x0 + (_n * (_trackW / _win) - x0) * t;
      },
      onDone: () {
        _win = w1;
        _knobX = _restX;
        _shown = _visibleAt(w1);
      },
    );
  }

  /// The limit shake: ±8 px out and back ([dir] 1 past the end, −1 before
  /// the start). None under reduced motion.
  void nudge(int dir) {
    AppHaptics.reject();
    if (AppMotion.isReduced(context)) return;
    final x0 = _restX;
    _run(
      _nudgeDuration,
      Curves.linear,
      (t) => _knobX = x0 + dir * 8 * math.sin(math.pi * t),
      onDone: () => _knobX = _restX,
    );
  }

  void _changed() {
    if (!mounted) return;
    _kickFx();
    setState(() {});
  }

  // ---------------------------------------------------------------- effects

  double get _dayTarget => _px >= 4 ? 1 : 0;
  double get _weekTarget => _px * 7 >= 6 ? 1 : 0;

  void _settleFx() {
    _dayAlpha = _dayTarget;
    _weekAlpha = _weekTarget;
    _grip = _gripHeld ? 1 : 0;
    for (var k = 0; k < _labels.length; k++) {
      _labelAlpha[k] = _shown.containsKey(k) ? 1 : 0;
    }
  }

  bool get _fxSettled {
    if (_dayAlpha != _dayTarget || _weekAlpha != _weekTarget) return false;
    if (_grip != (_gripHeld ? 1 : 0) || _catchT < 1) return false;
    for (var k = 0; k < _labels.length; k++) {
      if ((_labelAlpha[k] ?? 0) != (_shown.containsKey(k) ? 1 : 0)) {
        return false;
      }
    }
    return true;
  }

  void _kickFx() {
    if (!mounted || _fxSettled) return;
    if (AppMotion.isReduced(context)) {
      _settleFx();
      _catchT = 1;
      return;
    }
    if (!_fx.isActive) {
      _fxLast = Duration.zero;
      _fx.start();
    }
  }

  static double _toward(double v, double to, double step) =>
      v < to ? math.min(to, v + step) : math.max(to, v - step);

  void _onFx(Duration elapsed) {
    final dt = (elapsed - _fxLast).inMicroseconds / 1000.0;
    _fxLast = elapsed;
    final cross = AppMotion.crossFade.inMilliseconds.toDouble();
    final micro = AppMotion.micro.inMilliseconds.toDouble();
    _dayAlpha = _toward(_dayAlpha, _dayTarget, dt / cross);
    _weekAlpha = _toward(_weekAlpha, _weekTarget, dt / cross);
    _grip = _toward(_grip, _gripHeld ? 1 : 0, dt / micro);
    if (_catchT < 1) _catchT = math.min(1, _catchT + dt / cross);
    for (var k = 0; k < _labels.length; k++) {
      final to = _shown.containsKey(k) ? 1.0 : 0.0;
      final v = _labelAlpha[k] ?? 0;
      _labelAlpha[k] = _toward(v, to, dt / (to > v ? micro : _labelHideMs));
    }
    if (_fxSettled) _fx.stop();
    setState(() {});
  }

  void _onFocus() {
    if (_focus.hasFocus != _focused) setState(() => _focused = _focus.hasFocus);
  }

  void _onHighlight(FocusHighlightMode _) {
    if (mounted && _focused) setState(() {});
  }

  // ---------------------------------------------------------------- input

  double get _trackTop =>
      MediaQuery.textScalerOf(context).scale(EndRuler._flagHeight) +
      EndRuler._flagGap;

  bool _onTrack(Offset local) {
    final top = _trackTop;
    return local.dy >= top - 2 && local.dy <= top + EndRuler._trackHeight;
  }

  void _grab(Offset local) {
    _move.stop();
    _frame = null;
    _onDone = null;
    final x = local.dx - EndRuler.padStart;
    final kx = math.min(_knobX, _trackW);
    final onKnob = (x - kx).abs() <= 24;
    _dragging = true;
    _dragOff = onKnob ? kx - x : 0;
    _dragX = x;
    _dragSnap = _isCatch(_n) ? _n : null;
    _hinted = false;
    _banded = false;
    _gripHeld = true;
    // Focus follows the finger for the keys (no ring in touch mode).
    if (onKnob) _focus.requestFocus();
    if (!onKnob) _apply();
    _changed();
  }

  void _release() {
    if (!_dragging) return;
    _dragging = false;
    _gripHeld = false;
    if (_dragN == widget.days) _dragN = null;
    widget.onDragEnd?.call();
    _settle();
    _changed();
  }

  void _apply() {
    final p = _px;
    final x = _dragX + _dragOff;
    final minN = widget.minDays;
    final top = math.max(minN, math.min(EndRuler.maxDays, _win.floor()));
    final xmin = minN * p;
    final xmax = top * p;
    int n;
    double kx;
    if (x < xmin) {
      n = minN;
      kx = xmin - math.min(28, (xmin - x) * 0.25);
    } else if (x > xmax) {
      n = top;
      kx = xmax + math.min(28, (x - xmax) * 0.25);
      if (!_hinted && widget.daysInView < EndRuler.scales.last) {
        _hinted = true;
        widget.onPastEnd?.call();
      }
    } else {
      n = (x / p).round();
      kx = x;
      final reach = math.max(6, p * 0.45);
      final from = ((x - reach) / p).floor();
      final to = ((x + reach) / p).ceil();
      for (var c = from; c <= to; c++) {
        if (c >= minN &&
            c <= EndRuler.maxDays &&
            _isCatch(c) &&
            (c * p - x).abs() <= reach) {
          n = c;
          kx = c * p;
          break;
        }
      }
    }
    final caught = _isCatch(n) && (kx - n * p).abs() < 0.5 ? n : null;
    if (caught != null && caught != _dragSnap) _catchT = 0;
    final banded = x < xmin || x > xmax;
    final changed = n != _n;
    // Felt under the finger: a catch clicks, any other day ticks, and the
    // rubber band at a limit is felt once on the way in.
    if (banded && !_banded) {
      AppHaptics.edge();
    } else if (caught != null && caught != _dragSnap) {
      AppHaptics.selection();
    } else if (changed) {
      AppHaptics.tick();
    }
    _banded = banded;
    _dragSnap = caught;
    _knobX = kx;
    _dragN = n;
    if (changed) widget.onChanged(n);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final step = switch (key) {
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowUp => 1,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowDown => -1,
      LogicalKeyboardKey.pageUp => 7,
      LogicalKeyboardKey.pageDown => -7,
      _ => 0,
    };
    if (step != 0) {
      widget.onStep(step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      widget.onJump(widget.minDays);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      widget.onJump(EndRuler.maxDays);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final scaler = MediaQuery.textScalerOf(context);
    final fg = theme.colorScheme.onSurface;
    final bg = theme.scaffoldBackgroundColor;
    final n = _n;
    final end = _endOf(n);
    final today = widget.today;

    // The flag: the date and the length, or only the date when that
    // doesn't fit the room the flag may take.
    final flagStyle = (theme.textTheme.bodyMedium ?? const TextStyle())
        .copyWith(
          color: bg,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: 0,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    TextPainter flagText(String text) => TextPainter(
      text: TextSpan(text: text, style: flagStyle),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    var flag = flagText(DateWords.endValue(end, n, today));
    if (flag.width + 24 > _trackW + 24) {
      flag = flagText(DateWords.day(end, today));
    }

    final trackTop = _trackTop;
    final drawnX = math.min(_knobX, _trackW);
    final ringFuture = widget.start.isAfter(today);

    final picture = _RulerPicture(
      trackW: _trackW,
      trackTop: trackTop,
      flagHeight: scaler.scale(EndRuler._flagHeight),
      labelTop: trackTop + EndRuler._trackHeight + EndRuler._labelGap,
      px: _px,
      knobX: _knobX,
      pastX: _past * _px,
      past: _past > 0,
      hollowRing: ringFuture,
      kinds: _kinds,
      dayAlpha: _dayAlpha,
      weekAlpha: _weekAlpha,
      grip: AppMotion.lineOut.transform(_grip),
      focusRing:
          _focused &&
          FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
      flag: flag,
      flagScale: _catchT < 1
          ? 1 +
                0.06 *
                    (1 - (2 * AppMotion.lineOut.transform(_catchT) - 1).abs())
          : 1,
      labels: [
        for (final (k, l) in _labels.indexed)
          if ((_labelAlpha[k] ?? 0) > 0)
            (
              (_shown[k] ?? false) && l.withYear != null ? l.withYear! : l.text,
              _labelX(l, k),
              _labelAlpha[k]!,
            ),
      ],
      fg: fg,
      bg: bg,
      brand: line.brand,
      track: line.track,
      focus: line.focus,
    );

    final value = DateWords.endValue(end, n, today, nb: false);
    String valueAt(int m) => DateWords.endValue(_endOf(m), m, today, nb: false);

    return SizedBox(
      width: widget.width,
      height: EndRuler.heightFor(scaler),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (d) {
          if (_onTrack(d.localPosition)) _grab(d.localPosition);
        },
        onHorizontalDragUpdate: (d) {
          if (!_dragging) return;
          _dragX = d.localPosition.dx - EndRuler.padStart;
          _apply();
          _changed();
        },
        onHorizontalDragEnd: (_) => _release(),
        onHorizontalDragCancel: _release,
        onTapUp: (d) {
          if (!_onTrack(d.localPosition)) return;
          _grab(d.localPosition);
          _release();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _RulerPainter(picture)),
            ),
            Positioned(
              left: EndRuler.padStart + drawnX - 24,
              top: trackTop - 2,
              width: 48,
              height: 64,
              child: Focus(
                focusNode: _focus,
                onKeyEvent: _onKey,
                child: Semantics(
                  key: const Key('datesEndKnob'),
                  slider: true,
                  label: L10n.current.onboardingEndDate,
                  value: value,
                  increasedValue: valueAt(math.min(n + 1, EndRuler.maxDays)),
                  decreasedValue: valueAt(math.max(n - 1, widget.minDays)),
                  onIncrease: () => widget.onStep(1),
                  onDecrease: () => widget.onStep(-1),
                  // Opaque, so a finger on the knob lands on it.
                  child: const ColoredBox(
                    color: Colors.transparent,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the painter draws, in the ruler's own coordinates (the track starts
/// at [EndRuler.padStart]).
class _RulerPicture {
  final double trackW;
  final double trackTop;
  final double flagHeight;
  final double labelTop;
  final double px;
  final double knobX;
  final double pastX;
  final bool past;
  final bool hollowRing;
  final List<int> kinds;
  final double dayAlpha;
  final double weekAlpha;
  final double grip;
  final bool focusRing;
  final TextPainter flag;
  final double flagScale;
  final List<(TextPainter, double, double)> labels;
  final Color fg;
  final Color bg;
  final Color brand;
  final Color track;
  final Color focus;

  const _RulerPicture({
    required this.trackW,
    required this.trackTop,
    required this.flagHeight,
    required this.labelTop,
    required this.px,
    required this.knobX,
    required this.pastX,
    required this.past,
    required this.hollowRing,
    required this.kinds,
    required this.dayAlpha,
    required this.weekAlpha,
    required this.grip,
    required this.focusRing,
    required this.flag,
    required this.flagScale,
    required this.labels,
    required this.fg,
    required this.bg,
    required this.brand,
    required this.track,
    required this.focus,
  });
}

class _RulerPainter extends CustomPainter {
  final _RulerPicture f;

  _RulerPainter(this.f);

  static const List<double> _tickLength = [10, 17, 27];
  static const List<double> _tickStroke = [1.25, 1.75, 2];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(EndRuler.padStart, 0);
    final w = f.trackW;
    final x = math.min(f.knobX, w);
    final beyond = f.knobX > w + 0.5;
    final inFrom = math.min(x, f.pastX);
    final top = f.trackTop;
    final mid = top + 30;

    // Ticks: ahead in `track` at .55, fading over the last 24 px; inside
    // the budget in `fg`.
    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var i = 1; i < f.kinds.length; i++) {
      final xi = i * f.px;
      if (xi > w) break;
      final kind = f.kinds[i];
      final alpha = switch (kind) {
        0 => f.dayAlpha,
        1 => f.weekAlpha,
        _ => 1.0,
      };
      if (alpha <= 0) continue;
      final inside = xi >= inFrom - 0.01 && xi <= x + 0.01;
      final fade = inside ? 1.0 : ((w - xi) / 24).clamp(0.0, 1.0) * 0.55;
      if (fade <= 0) continue;
      tick
        ..strokeWidth = _tickStroke[kind]
        ..color = (inside ? f.fg : f.track).withValues(
          alpha: (inside ? f.fg.a : f.track.a) * fade * alpha,
        );
      canvas.drawLine(
        Offset(xi, top + 34),
        Offset(xi, top + 33 + _tickLength[kind]),
        tick,
      );
    }

    // The line, and the days already gone over it.
    final fill = Paint();
    if (x > 0) {
      canvas.drawRRect(
        RRect.fromLTRBR(0, top + 28, x, top + 32, const Radius.circular(2)),
        fill..color = f.brand,
      );
    }
    if (inFrom > 0) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          0,
          top + 28,
          inFrom,
          top + 32,
          const Radius.circular(2),
        ),
        fill..color = f.track,
      );
    }
    if (f.past) {
      canvas.drawCircle(Offset(0, mid), 4, fill..color = f.track);
    }

    // The ring at today (hollow before the start).
    final ring = Offset(f.pastX, mid);
    canvas.drawCircle(ring, 12, fill..color = f.bg);
    if (f.hollowRing) {
      canvas.drawCircle(ring, 10, fill..color = f.fg);
      canvas.drawCircle(ring, 7, fill..color = f.bg);
    } else {
      canvas.drawCircle(ring, 10, fill..color = f.brand);
      canvas.drawCircle(ring, 5, fill..color = f.fg);
    }

    // The knob: a grip, an arrow when the end lies past this view.
    canvas.save();
    canvas.translate(x, mid);
    canvas.scale(1 + 0.12 * f.grip, 1 + 0.06 * f.grip);
    final grip = beyond
        ? RRect.fromLTRBAndCorners(
            -6,
            -22,
            6,
            22,
            topLeft: const Radius.circular(6),
            bottomLeft: const Radius.circular(6),
            topRight: const Radius.circular(3),
            bottomRight: const Radius.circular(3),
          )
        : RRect.fromLTRBR(-6, -22, 6, 22, const Radius.circular(6));
    canvas.drawRRect(grip.inflate(2), fill..color = f.bg);
    canvas.drawRRect(grip, fill..color = f.fg);
    if (f.focusRing) {
      canvas.drawRRect(
        grip.inflate(3.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = f.focus,
      );
    }
    canvas.restore();
    if (beyond) {
      canvas.drawPath(
        Path()
          ..moveTo(x + 7, mid - 7)
          ..lineTo(x + 15, mid)
          ..lineTo(x + 7, mid + 7)
          ..close(),
        fill..color = f.fg,
      );
    }

    // The flag follows the knob, kept inside the track.
    final fw = f.flag.width + 24;
    final fx = (x - fw / 2)
        .clamp(-10.0, math.max(-10.0, w - fw + 14))
        .toDouble();
    final flagRect = RRect.fromLTRBR(
      fx,
      0,
      fx + fw,
      f.flagHeight,
      Radius.circular(f.flagHeight / 2),
    );
    canvas.save();
    if (f.flagScale != 1) {
      final c = flagRect.center;
      canvas.translate(c.dx, c.dy);
      canvas.scale(f.flagScale);
      canvas.translate(-c.dx, -c.dy);
    }
    canvas.drawRRect(flagRect, fill..color = f.fg);
    f.flag.paint(canvas, Offset(fx + 12, (f.flagHeight - f.flag.height) / 2));
    canvas.restore();

    // Month labels.
    for (final (text, lx, alpha) in f.labels) {
      final at = Offset(lx, f.labelTop);
      if (alpha >= 1) {
        text.paint(canvas, at);
      } else {
        canvas.saveLayer(
          Rect.fromLTWH(
            lx - 2,
            f.labelTop - 2,
            text.width + 4,
            text.height + 4,
          ),
          Paint()..color = Color.fromRGBO(0, 0, 0, alpha),
        );
        text.paint(canvas, at);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RulerPainter oldDelegate) => true;
}
