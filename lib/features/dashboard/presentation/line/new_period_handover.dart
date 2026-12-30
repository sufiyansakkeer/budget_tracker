import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/services/period_ending.dart';
import 'home_ending.dart';
import 'line_direction.dart';
import 'line_row_layout.dart';
import 'line_stop.dart';

/// A period started from Home, waiting for Home to show it: what ended,
/// and the two beats the start ends on (`confirm()` and the snackbar),
/// held until the handover lands them.
class HandoverRequest {
  HandoverRequest._({
    required this.budgetId,
    required this.endedName,
    required this.endedStart,
    required this.endedEnd,
    required VoidCallback onConfirm,
    required VoidCallback onNotice,
  }) : _confirm = onConfirm,
       _notice = onNotice;

  /// The period that started.
  final String budgetId;

  /// The period that ended, drawn as time before it.
  final String endedName;
  final DateTime? endedStart;
  final DateTime? endedEnd;

  VoidCallback? _confirm;
  VoidCallback? _notice;

  /// `confirm()`, once.
  void confirm() {
    final c = _confirm;
    _confirm = null;
    c?.call();
  }

  /// The snackbar, once.
  void notice() {
    final n = _notice;
    _notice = null;
    n?.call();
  }

  /// Both beats, at once (no motion, or Home never showed the period).
  void land() {
    confirm();
    notice();
  }

  bool get landed => _confirm == null && _notice == null;
}

/// The start of a new period on Home (the spec's "one line, handed over").
/// A start that returns to Home [request]s it once its save has returned;
/// Home [take]s it when it first shows the new period and plays the
/// handover ([NewPeriodHandoverHost]), which lands the start's
/// `confirm()` and snackbar as the platform settles. When Home doesn't
/// show the period within [wait] they land at once, so nothing is lost.
abstract final class NewPeriodHandover {
  /// How long a start waits for Home to show it.
  static const Duration wait = Duration(milliseconds: 1500);

  static HandoverRequest? _pending;
  static Timer? _expiry;

  /// The start of [budgetId] waits for Home; [onConfirm] and [onNotice]
  /// run when the handover reaches them. A request still waiting lands at
  /// once.
  ///
  /// The handover draws the new period from its first day under today's
  /// ring, so only a period that [start]s on [today] waits for it; one
  /// that began earlier lands both beats at once.
  static void request({
    required String budgetId,
    required String endedName,
    DateTime? endedStart,
    DateTime? endedEnd,
    required DateTime start,
    required DateTime today,
    required VoidCallback onConfirm,
    required VoidCallback onNotice,
  }) {
    _pending?.land();
    _pending = null;
    _expiry?.cancel();
    _expiry = null;
    if (start.dateOnly != today.dateOnly) {
      onConfirm();
      onNotice();
      return;
    }
    final r = HandoverRequest._(
      budgetId: budgetId,
      endedName: endedName,
      endedStart: endedStart,
      endedEnd: endedEnd,
      onConfirm: onConfirm,
      onNotice: onNotice,
    );
    _pending = r;
    _expiry = Timer(wait, () {
      if (!identical(_pending, r)) return;
      _pending = null;
      _expiry = null;
      r.land();
    });
  }

  /// The request for [budgetId], if one waits; Home plays it.
  static HandoverRequest? take(String budgetId) {
    final r = _pending;
    if (r == null || r.budgetId != budgetId) return null;
    _pending = null;
    _expiry?.cancel();
    _expiry = null;
    return r;
  }

  /// Whether a request waits (tests).
  @visibleForTesting
  static bool get waiting => _pending != null;

  /// Lands any request and forgets it (tests).
  @visibleForTesting
  static void reset() {
    _expiry?.cancel();
    _expiry = null;
    final r = _pending;
    _pending = null;
    r?.land();
  }
}

/// The handover's beats, in ms from the first frame Home shows the new
/// period (the save has returned). Every movement is 300 ms or less.
abstract final class HandoverTimeline {
  /// November pans and December's line grows.
  static const double t1 = 60;
  static const double pan = 300;

  /// The title turns to the new period, with a light haptic.
  static const double title = t1 + 60;

  /// The hold after the line has landed ([MotionHold]'s 150 ms).
  static const double hold = 150;

  /// Day 1 widens into today's platform.
  static const double t2 = t1 + pan + hold;
  static const double widen = 300;

  /// The platform has settled: `confirm()`.
  static const double t3 = t2 + widen;

  /// The snackbar rises.
  static const double notice = t3 + 120;

  /// The ended period's row has arrived.
  static const double total = t3 + 260;

  /// Reduced motion: the strip at rest, handed over, then Home at once.
  static const double reducedDwell = 400;
}

/// One handover in flight: the controller every part reads at paint time,
/// and what the strip draws.
class HandoverPlayback {
  HandoverPlayback._({
    required this.controller,
    required this.reduced,
    required this.strip,
    required this.endedName,
  });

  final AnimationController controller;
  final bool reduced;
  final HandoverStrip strip;
  final String endedName;

  /// The title has turned to the new period.
  final ValueNotifier<bool> titleTurned = ValueNotifier(false);

  final Map<(double, double, Curve), CurvedAnimation> _parts = {};

  double get _totalMs =>
      reduced ? HandoverTimeline.reducedDwell : HandoverTimeline.total;

  /// Milliseconds into the handover.
  double get ms => controller.value * _totalMs;

  bool get done => controller.value >= 1;

  /// 0–1 through [length] ms from [from]; with reduced motion, a step at
  /// the dwell's end.
  Animation<double> part(double from, double length, Curve curve) {
    if (reduced) return _parts.putIfAbsent((0, 0, curve), _dwellStep);
    return _parts.putIfAbsent(
      (from, length, curve),
      () => CurvedAnimation(
        parent: controller,
        curve: Interval(
          (from / _totalMs).clamp(0.0, 1.0),
          ((from + length) / _totalMs).clamp(0.0, 1.0),
          curve: curve,
        ),
      ),
    );
  }

  CurvedAnimation _dwellStep() =>
      CurvedAnimation(parent: controller, curve: const Threshold(1));

  /// The figure rises 6 dp with the widening platform.
  Animation<double> get figure => part(
    HandoverTimeline.t2 + 40,
    AppMotion.move.inMilliseconds.toDouble(),
    AppMotion.lineOut,
  );

  /// The status follows the figure.
  Animation<double> get status =>
      part(HandoverTimeline.t2 + 80, 160, AppMotion.lineOut);

  /// Today's platform shows from the widening's start.
  Animation<double> get platform =>
      part(HandoverTimeline.t2, 1, AppMotion.lineOut);

  /// Day 1 widening into the platform (0 → 1).
  Animation<double> get widening =>
      part(HandoverTimeline.t2, HandoverTimeline.widen, AppMotion.lineInOut);

  /// The bracket's words, as the platform settles.
  Animation<double> get words =>
      part(HandoverTimeline.t3 - 40, 160, AppMotion.lineOut);

  /// The ended period's row, as the platform lands.
  Animation<double> get foldRow =>
      part(HandoverTimeline.t3 + 40, 160, AppMotion.lineOut);

  void dispose() {
    for (final p in _parts.values) {
      p.dispose();
    }
    titleTurned.dispose();
  }
}

/// Plays the handover over Home when it first shows the period a start
/// asked for ([NewPeriodHandover]), and gives its parts the playback
/// ([HandoverScope]). The parts that don't travel (the caption, Spent
/// today, Coming up) are there from the first frame.
///
/// The sequence (spec §5's tokens; transform and opacity only): November,
/// drawn as time at December's scale, pans left (300 ms, lineInOut) as
/// December's line grows from its start ring (300 ms, lineOut) and its
/// stops drop 4 dp into place, 30 ms apart (160 ms); the title turns to
/// December (160 ms) with a light haptic. A 150 ms hold, then day 1 widens
/// into today's platform, rising 18 dp into place (300 ms, lineInOut),
/// while the other days and November leave (200 ms, lineIn); the figure
/// rises 6 dp with its status. As it settles: the bracket's words,
/// `confirm()`, the ended period's row, and the snackbar. Any tap goes to
/// the end at once. Reduced motion: the strip at rest, handed over, for
/// 400 ms, then Home at once (`confirm()` at the start).
class NewPeriodHandoverHost extends StatefulWidget {
  /// The period that started (Home's active budget); null while its
  /// figures can't be worked out (nothing plays).
  final SafeToSpendEntity? entity;

  /// Its line's stops after today ([DashboardLoaded.lineStops]).
  final List<LineStop> stops;
  final Widget child;

  const NewPeriodHandoverHost({
    super.key,
    required this.entity,
    required this.stops,
    required this.child,
  });

  @override
  State<NewPeriodHandoverHost> createState() => _NewPeriodHandoverHostState();
}

class _NewPeriodHandoverHostState extends State<NewPeriodHandoverHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  HandoverPlayback? _play;
  HandoverRequest? _request;
  bool _listening = false;
  bool _turned = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // Reduced motion is the spec's own dwell, so its length is kept.
    _c = AnimationController(
      vsync: this,
      value: 1,
      animationBehavior: AnimationBehavior.preserve,
    )..addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _claim();
  }

  @override
  void didUpdateWidget(NewPeriodHandoverHost old) {
    super.didUpdateWidget(old);
    if (old.entity?.budgetId != widget.entity?.budgetId) _claim();
  }

  /// Takes the request for the shown period once Home is on screen (a
  /// covered Home waits: its tickers are off until the page above leaves).
  void _claim() {
    final onScreen = TickerMode.of(context);
    final e = widget.entity;
    if (_play != null || !onScreen || e == null) return;
    final r = NewPeriodHandover.take(e.budgetId);
    if (r == null) return;
    final reduced = AppMotion.isReduced(context);
    _request = r;
    _play = HandoverPlayback._(
      controller: _c,
      reduced: reduced,
      strip: HandoverStrip.of(r, e, widget.stops, EndingStore.read()),
      endedName: r.endedName,
    );
    if (reduced) {
      // Reduced motion keeps the story as a dwell: confirm() now, the
      // strip handed over for 400 ms, then Home at once.
      r.confirm();
      _turned = true;
      _play!.titleTurned.value = true;
      _c.duration = Duration(
        milliseconds: HandoverTimeline.reducedDwell.round(),
      );
    } else {
      _c.duration = Duration(milliseconds: HandoverTimeline.total.round());
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
      _listening = true;
    }
    _c.forward(from: 0);
  }

  void _onTick() {
    final p = _play;
    final r = _request;
    if (p == null || r == null) return;
    final ms = p.ms;
    if (!_turned && ms >= HandoverTimeline.title) {
      _turned = true;
      p.titleTurned.value = true;
      AppHaptics.selection();
    }
    if (ms >= (p.reduced ? 0 : HandoverTimeline.t3)) r.confirm();
    if (ms >=
        (p.reduced ? HandoverTimeline.reducedDwell : HandoverTimeline.notice)) {
      r.notice();
    }
    if (_c.value >= 1) {
      _stopListening();
      // At rest: Home's parts stop listening to the handover.
      if (!_done && mounted) setState(() => _done = true);
    }
  }

  /// Any tap: the handover goes to its end at once (input is never held).
  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent && _c.isAnimating) _c.value = 1;
  }

  void _stopListening() {
    if (!_listening) return;
    _listening = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    _stopListening();
    // Left mid-handover: its beats still land, after this frame.
    final r = _request;
    if (r != null && !r.landed) Timer.run(r.land);
    _c.dispose();
    _play?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HandoverScope(playback: _done ? null : _play, child: widget.child);
}

/// Hands the handover in flight to the parts of Home that take part in it.
class HandoverScope extends InheritedWidget {
  final HandoverPlayback? playback;

  const HandoverScope({super.key, this.playback, required super.child});

  static HandoverPlayback? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HandoverScope>()?.playback;

  @override
  bool updateShouldNotify(HandoverScope old) => old.playback != playback;
}

/// Home's title during the handover: the ended period's name until the
/// new line starts, then a 160 ms cross-fade to the new one. Outside a
/// handover it is [builder] with [name] as it is.
class HandoverTitle extends StatelessWidget {
  final String name;
  final Widget Function(String name) builder;

  const HandoverTitle({super.key, required this.name, required this.builder});

  @override
  Widget build(BuildContext context) {
    final p = HandoverScope.of(context);
    // One tree with or without a handover, so the title bar keeps its
    // state when one starts or ends.
    return ValueListenableBuilder<bool>(
      valueListenable: p?.titleTurned ?? const _Turned(),
      builder: (context, turned, _) => FadeSwap(
        swapKey: turned,
        child: builder(turned || p == null ? name : p.endedName),
      ),
    );
  }
}

/// No handover: the title has always turned.
class _Turned implements ValueListenable<bool> {
  const _Turned();

  @override
  bool get value => true;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// What a part of Home waits for in the handover.
enum HandoverPart { figure, status, foldRow }

/// A part of Home that arrives in the handover: it fades in (the figure
/// rising 6 dp, the ended period's row coming in 6 dp from the start).
/// Outside a handover it is [child] as it is (the same tree, so nothing
/// remounts when one starts).
class HandoverReveal extends StatelessWidget {
  final HandoverPart part;
  final Widget child;

  const HandoverReveal({super.key, required this.part, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = HandoverScope.of(context);
    final Animation<double> a = p == null
        ? kAlwaysCompleteAnimation
        : switch (part) {
            HandoverPart.figure => p.figure,
            HandoverPart.status => p.status,
            HandoverPart.foldRow => p.foldRow,
          };
    final reduced = p?.reduced ?? true;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return FadeTransition(
      opacity: a,
      child: PaintShift(
        animation: a,
        offset: (_) {
          if (reduced) return Offset.zero;
          final rest = 1 - a.value;
          return switch (part) {
            HandoverPart.figure => Offset(0, 6 * rest),
            HandoverPart.status => Offset.zero,
            HandoverPart.foldRow => Offset((rtl ? 6 : -6) * rest, 0),
          };
        },
        child: child,
      ),
    );
  }
}

/// Today's map in the handover: hidden until day 1 widens into it from
/// the strip (scaled from its start edge, rising 18 dp), with the strip
/// drawn over it ([HandoverStripPainter]). Outside a handover it is
/// [child] as it is.
class HandoverLine extends StatelessWidget {
  /// The row's width.
  final double width;
  final Widget child;

  const HandoverLine({super.key, required this.width, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = HandoverScope.of(context);
    final shown = p == null ? kAlwaysCompleteAnimation : p.platform;
    final w = p?.widening;
    final s = p?.strip.at(width);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    double scale() {
      if (s == null || w == null || p!.reduced) return 1;
      final k = s.dayOneScale;
      return k + (1 - k) * w.value;
    }

    final row = FadeTransition(
      opacity: shown,
      child: PaintShift(
        animation: w ?? kAlwaysCompleteAnimation,
        offset: (_) {
          if (s == null || w == null || p!.reduced) return Offset.zero;
          final o = Offset(s.x0, HandoverStrip.drop.toDouble()) * (1 - w.value);
          if (!rtl) return o;
          // Right to left it widens from the right edge: PaintShift
          // stretches from the left, so the stretch is moved back.
          return Offset(width * (1 - scale()) - o.dx, o.dy);
        },
        scaleX: scale,
        child: child,
      ),
    );
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        row,
        if (p != null && !p.done)
          Positioned(
            left: 0,
            right: 0,
            top:
                RowLayout.mapAbove +
                HandoverStrip.drop -
                HandoverStripPainter.above,
            height: HandoverStripPainter.heightFor(
              MediaQuery.textScalerOf(context),
            ),
            child: IgnorePointer(
              child: ExcludeSemantics(
                // The strip repaints on its own layer while it moves.
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: const Key('handoverStrip'),
                    painter: HandoverStripPainter(
                      playback: p,
                      line: context.line,
                      ink: theme.colorScheme.onSurface,
                      muted: theme.colorScheme.onSurfaceVariant,
                      ground: theme.scaffoldBackgroundColor,
                      scaler: MediaQuery.textScalerOf(context),
                      direction: Directionality.of(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The two periods drawn as one line, at one scale: the ended one's last
/// days, its end mark and the shape of how it ended above it, then the new
/// one from its start ring to its end mark with its stops.
class HandoverStrip {
  HandoverStrip._({
    required this.x0,
    required this.endX,
    required this.pxPerDay,
    required this.platformWidth,
    required this.endedSpan,
    required this.verdict,
    required this.stops,
    required this.endedLabel,
    required this.startLabel,
    required this.endLabel,
  });

  /// The strip sits this far below today's platform, which it rises into.
  static const int drop = 18;

  /// The new period's start ring's centre and its end mark's centre.
  final double x0;
  final double endX;
  final double pxPerDay;

  /// Today's platform's width (the map's stop).
  final double platformWidth;

  /// The ended period's line, end to end (dp).
  final double endedSpan;

  /// How the ended period ended (its shape above its end); null when not
  /// known.
  final EndingVerdict? verdict;

  /// The new period's stops: (x, kind), in day order.
  final List<(double, LineStopKind)> stops;

  final String endedLabel;
  final String startLabel;
  final String endLabel;

  /// The ended period's end mark, just before the new start ring.
  double get endedX => x0 - 15;

  /// How far the ended period starts to the right (its whole line in view),
  /// then pans to its place.
  double get pan => endedSpan + 8;

  double get dayOneScale =>
      platformWidth <= 0 ? 1 : (pxPerDay / platformWidth).clamp(0.01, 1.0);

  /// Built for a [width]-wide row once Home has laid it out; see
  /// [HandoverStripPainter].
  static HandoverStrip of(
    HandoverRequest r,
    SafeToSpendEntity e,
    List<LineStop> stops,
    EndingRecord? record, {
    double width = 320,
  }) {
    const x0 = 74.0;
    final endX = width - 3;
    final days = math.max(1, calendarDaysBetween(e.startDate, e.endDate));
    final ppd = (endX - x0) / days;
    final start = r.endedStart;
    final end = r.endedEnd ?? record?.end ?? e.startDate.addDays(-1);
    final endedDays = start == null
        ? days
        : math.max(1, calendarDaysBetween(start, end));
    final verdict = record != null && record.name == r.endedName
        ? record.verdict
        : null;
    final today = e.today.dateOnly;
    return HandoverStrip._(
      x0: x0,
      endX: endX,
      pxPerDay: ppd,
      platformWidth: width - 3,
      endedSpan: endedDays * ppd,
      verdict: verdict,
      stops: [
        for (final s in stops)
          if (s.kind != LineStopKind.end &&
              !s.day.dateOnly.isBefore(today) &&
              !s.day.dateOnly.isAfter(e.endDate.dateOnly))
            (x0 + calendarDaysBetween(today, s.day) * ppd, s.kind),
      ],
      endedLabel: AppDates.dayMonth(end),
      startLabel: AppDates.weekdayMonth(e.startDate),
      endLabel: AppDates.weekdayMonth(e.endDate),
    );
  }

  /// The same strip for [width] (the row Home actually lays out).
  HandoverStrip at(double width) {
    if ((width - 3 - platformWidth).abs() < 0.5) return this;
    final endX = width - 3;
    final days = (this.endX - x0) / pxPerDay;
    final ppd = (endX - x0) / days;
    final k = ppd / pxPerDay;
    return HandoverStrip._(
      x0: x0,
      endX: endX,
      pxPerDay: ppd,
      platformWidth: width - 3,
      endedSpan: endedSpan * k,
      verdict: verdict,
      stops: [for (final (x, kind) in stops) (x0 + (x - x0) * k, kind)],
      endedLabel: endedLabel,
      startLabel: startLabel,
      endLabel: endLabel,
    );
  }
}

/// Paints [HandoverStrip] at the handover's moment, at paint time (no
/// build per frame): the ended period panning in, the new line growing,
/// its stops dropping in, then both leaving as day 1 widens.
class HandoverStripPainter extends CustomPainter {
  final HandoverPlayback playback;
  final LineTokens line;
  final Color ink;
  final Color muted;
  final Color ground;
  final TextScaler scaler;
  final TextDirection direction;

  HandoverStripPainter({
    required this.playback,
    required this.line,
    required this.ink,
    required this.muted,
    required this.ground,
    required this.scaler,
    required this.direction,
  }) : super(repaint: playback.controller);

  /// Room above the line's row for the branches and the ended ring.
  static const double above = 24;

  /// The line's row (26 dp, its centre at 13).
  static const double row = 26;
  static const double _y = above + 13;

  static double heightFor(TextScaler scaler) =>
      above + row + 6 + scaler.scale(13) * 1.4 + 2;

  double _p(double ms, double from, double length, Curve curve) {
    if (playback.reduced) return 1;
    return curve.transform(((ms - from) / length).clamp(0.0, 1.0));
  }

  Paint _fill(Color c, double o) => Paint()
    ..color = c.withValues(alpha: c.a * o.clamp(0.0, 1.0))
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    final ms = playback.ms;
    final s = playback.strip.at(size.width);
    final reduced = playback.reduced;
    const t1 = HandoverTimeline.t1;
    const t2 = HandoverTimeline.t2;

    // Both leave as day 1 widens (200 ms, lineIn): the new days to the
    // end side, the ended period to the start side.
    final leave = reduced ? 0.0 : _p(ms, t2, 200, AppMotion.lineIn);
    final stay = 1 - leave;

    canvas.save();
    // The ended period's line runs off the start edge.
    canvas.clipRect(Rect.fromLTRB(0, -8, size.width + 2, size.height + 8));

    // ── The ended period: pans in from the end side (300 ms, lineInOut).
    final pan = _p(ms, t1, HandoverTimeline.pan, AppMotion.lineInOut);
    final nx = s.pan * (1 - pan) - 40 * leave;
    final no = stay;
    if (no > 0) {
      final end = s.endedX + nx;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(end - s.endedSpan, _y - 3, end - 3, _y + 3),
          const Radius.circular(3),
        ),
        _fill(muted, no),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(end - 3, _y - 11, 6, 22),
          const Radius.circular(3),
        ),
        _fill(ink, no),
      );
      _verdict(canvas, Offset(end, _y - 25), no);
    }

    // ── The new period: its line grows from its start ring (300 ms,
    // lineOut, 60 ms behind), its stops drop 4 dp in, 30 ms apart.
    final dx = 140 * leave;
    final grow = _p(ms, t1 + 60, HandoverTimeline.pan, AppMotion.lineOut);
    if (stay > 0) {
      final lineEnd = s.x0 + (s.endX - s.x0) * grow;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(s.x0 + dx, _y - 3, lineEnd + dx, _y + 3),
          topRight: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        _fill(line.brand, stay),
      );
      for (final (i, (x, kind)) in s.stops.indexed) {
        final a = _p(
          ms,
          t1 + 140 + math.min(i, 4) * 30,
          160,
          AppMotion.lineOut,
        );
        if (a <= 0) continue;
        _stop(canvas, x + dx, kind, -4 * (1 - a), a * stay);
      }
      final endIn = _p(ms, t1 + 240, 120, AppMotion.lineOut);
      final e = Rect.fromLTWH(s.endX - 3 + dx, _y - 11, 6, 22);
      canvas.drawRRect(
        RRect.fromRectAndRadius(e.inflate(3), const Radius.circular(6)),
        _fill(ground, endIn * stay),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(e, const Radius.circular(3)),
        _fill(ink, endIn * stay),
      );
      // The dates under it.
      final labels = reduced
          ? 1.0
          : _p(ms, t1 + 180, 160, AppMotion.lineOut) *
                (1 - _p(ms, t2, 120, AppMotion.lineIn));
      if (labels > 0) _labels(canvas, size, s, labels);
    }

    // ── The start ring: it grows in with the line (200 ms), then rides the
    // platform's start edge as day 1 widens, fading over the last 40 %, so
    // a round ring is seen while the platform's own ring is still narrow.
    final ringIn = _p(ms, t1 + 60, 200, AppMotion.lineOut);
    final w = reduced
        ? 0.0
        : _p(ms, t2, HandoverTimeline.widen, AppMotion.lineInOut);
    final ringFade = reduced ? 1.0 : 1 - ((w - 0.6) / 0.4).clamp(0.0, 1.0);
    if (ringIn > 0 && ringFade > 0) {
      final cx = s.x0 * (1 - w);
      final cy = _y - HandoverStrip.drop * w;
      final scale = 0.6 + 0.4 * ringIn;
      final r = 10 * scale;
      final o = ringIn * ringFade;
      canvas.drawCircle(Offset(cx, cy), r, _fill(ground, o));
      canvas.drawCircle(
        Offset(cx, cy),
        r - 2 * scale,
        Paint()
          ..color = line.brand.withValues(alpha: line.brand.a * o)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * scale
          ..isAntiAlias = true,
      );
    }
    canvas.restore();
  }

  /// How the ended period ended, above its end mark.
  void _verdict(Canvas canvas, Offset c, double o) {
    final v = playback.strip.verdict;
    if (v == null) return;
    const side = 16.0;
    canvas.save();
    canvas.translate(c.dx - side / 2, c.dy - side / 2);
    if (o < 1) {
      canvas.saveLayer(
        const Rect.fromLTWH(-2, -2, side + 4, side + 4),
        Paint()..color = Color.fromRGBO(0, 0, 0, o),
      );
    }
    if (v == EndingVerdict.under ||
        v == EndingVerdict.left ||
        v == EndingVerdict.short ||
        v == EndingVerdict.savingsShort) {
      // The closed ring.
      const centre = Offset(side / 2, side / 2);
      canvas.drawCircle(centre, side / 2, _fill(line.brand, 1));
      canvas.drawCircle(centre, side / 2 * 0.57, _fill(line.spent, 1));
    } else {
      MoneyShapePainter(
        kind: v == EndingVerdict.over
            ? MoneyShapeKind.over
            : MoneyShapeKind.save,
        line: line,
        ground: ground,
        ink: ink,
        muted: muted,
        solidKept: false,
      ).paint(canvas, const Size.square(side));
    }
    if (o < 1) canvas.restore();
    canvas.restore();
  }

  /// A stop on the new line (the line's grammar, as [PeriodLine] draws it).
  void _stop(Canvas canvas, double x, LineStopKind kind, double dy, double o) {
    switch (kind) {
      case LineStopKind.bill || LineStopKind.loan:
        final r = Rect.fromCenter(
          center: Offset(x, _y + dy),
          width: 14,
          height: 14,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(6)),
          _fill(ground, o),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(3)),
          _fill(line.bills, o),
        );
        if (kind == LineStopKind.loan) {
          canvas.drawRect(r.deflate(4), _fill(ground, o));
        }
      case LineStopKind.tab:
        canvas.drawCircle(Offset(x, _y + dy), 10, _fill(ground, o));
        canvas.drawCircle(
          Offset(x, _y + dy),
          5.5,
          Paint()
            ..color = muted.withValues(alpha: muted.a * o)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..isAntiAlias = true,
        );
      case LineStopKind.notLinked:
        final sq = Rect.fromCenter(
          center: Offset(x, _y - 20 + dy),
          width: 12,
          height: 12,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(sq, const Radius.circular(3)),
          _fill(ground, o),
        );
        _dashed(
          canvas,
          Path()
            ..addRRect(RRect.fromRectAndRadius(sq, const Radius.circular(3))),
          o,
        );
        _dashed(
          canvas,
          Path()
            ..moveTo(x, _y - 14 + dy)
            ..lineTo(x, _y - 3),
          o,
        );
      case LineStopKind.end:
        break;
    }
  }

  void _dashed(Canvas canvas, Path path, double o) {
    final paint = Paint()
      ..color = muted.withValues(alpha: muted.a * o)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..isAntiAlias = true;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 6) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 3, metric.length)),
          paint,
        );
      }
    }
  }

  /// "30 Nov", "Tue 1 Dec" and "Wed 30 Dec" under the line; at large text
  /// only the start and the end.
  void _labels(Canvas canvas, Size size, HandoverStrip s, double o) {
    final big = scaler.scale(1) >= 1.5;
    final bold = LineType.meta.copyWith(
      fontWeight: FontWeight.w700,
      color: ink.withValues(alpha: ink.a * o),
    );
    final quiet = bold.copyWith(
      fontWeight: FontWeight.w600,
      color: muted.withValues(alpha: muted.a * o),
    );
    TextPainter text(String t, TextStyle style) => TextPainter(
      text: TextSpan(text: t, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    // The canvas is mirrored right to left (paintInDirection); words are
    // painted unmirrored, each at its mirrored place.
    final rtl = direction == TextDirection.rtl;
    if (rtl) {
      canvas.save();
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    void put(TextPainter t, double x, double y) =>
        t.paint(canvas, Offset(rtl ? size.width - x - t.width : x, y));
    const top = above + row + 6;
    final end = text(s.endLabel, quiet);
    put(end, size.width - end.width, top);
    final start = text(s.startLabel, bold);
    final startX = big ? 0.0 : math.max(0.0, s.x0 - 10);
    if (startX + start.width + 8 < size.width - end.width) {
      put(start, startX, top);
    }
    if (!big) {
      final ended = text(s.endedLabel, quiet);
      if (ended.width + 8 < startX) put(ended, 0, top);
      ended.dispose();
    }
    start.dispose();
    end.dispose();
    if (rtl) canvas.restore();
  }

  @override
  bool shouldRepaint(HandoverStripPainter old) =>
      old.playback != playback ||
      old.line != line ||
      old.ink != ink ||
      old.muted != muted ||
      old.ground != ground ||
      old.scaler != scaler ||
      old.direction != direction;
}
