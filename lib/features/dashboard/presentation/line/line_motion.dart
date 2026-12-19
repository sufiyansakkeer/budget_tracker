import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/widgets/change_motion.dart';
import 'line_copy.dart';
import 'line_direction.dart';
import 'line_geometry.dart';
import 'line_row.dart';
import 'platform_painter.dart';

/// What happens to one keyed mark between two states of the row.
enum PieceChange { enters, moves, leaves }

/// One keyed mark's move (spec §5 demo 1, FLIP): from its old rect to its
/// new one. [fromOpacity] is below 1 only when a change arrives while the
/// mark was still fading.
@immutable
class PieceTween {
  final String key;
  final double fromX;
  final double fromW;
  final double toX;
  final double toW;
  final PieceChange change;
  final double fromOpacity;

  /// Draws a notch at its left edge (every piece after the first).
  final bool notch;
  final bool isDraft;

  const PieceTween({
    required this.key,
    required this.fromX,
    required this.fromW,
    required this.toX,
    required this.toW,
    required this.change,
    this.fromOpacity = 1,
    this.notch = false,
    this.isDraft = false,
  });

  @override
  String toString() =>
      'PieceTween($key ${change.name}: $fromX+$fromW → $toX+$toW)';
}

/// One keyed mark as drawn: a piece, the rest, the ring (width 0), the
/// overrun, the bracket or the share line.
@immutable
class FrameMark {
  final String key;
  final double x;
  final double w;
  final double opacity;

  /// The notch at the mark's left edge, and how strongly it is drawn.
  final bool notch;
  final double notchOpacity;
  final bool isDraft;

  const FrameMark({
    required this.key,
    required this.x,
    required this.w,
    this.opacity = 1,
    this.notch = false,
    this.notchOpacity = 1,
    this.isDraft = false,
  });

  @override
  bool operator ==(Object other) =>
      other is FrameMark &&
      other.key == key &&
      other.x == x &&
      other.w == w &&
      other.opacity == opacity &&
      other.notch == notch &&
      other.notchOpacity == notchOpacity &&
      other.isDraft == isDraft;

  @override
  int get hashCode =>
      Object.hash(key, x, w, opacity, notch, notchOpacity, isDraft);

  @override
  String toString() => 'FrameMark($key $x+$w, $opacity)';
}

/// The platform's marks at one moment: what [PlatformPainter] draws.
@immutable
class LineFrame {
  /// Today's pieces: staying and arriving ones in order, then leaving ones
  /// (drawn last, fading where they were).
  final List<FrameMark> pieces;
  final FrameMark? rest;
  final FrameMark? ring;
  final FrameMark? overrun;

  /// The crossed ring at the overrun's end fades in as the overrun grows.
  final double crossOpacity;
  final FrameMark? bracket;

  /// The overspend line under the days.
  final FrameMark? share;

  /// The buffer stop on Home's map, which moves when the row goes over
  /// (width 0); null elsewhere, where it never moves.
  final FrameMark? stop;

  /// The midnight step of the platform's marks (0 → one day → 0).
  final double platformShift;

  const LineFrame({
    required this.pieces,
    this.rest,
    this.ring,
    this.overrun,
    this.crossOpacity = 1,
    this.bracket,
    this.share,
    this.stop,
    this.platformShift = 0,
  });

  /// [g] at rest.
  factory LineFrame.of(LineGeometry g) =>
      _frameOf(LineMotion.marksOf(g), crossOpacity: 1, platformShift: 0);

  static LineFrame _frameOf(
    List<FrameMark> marks, {
    required double crossOpacity,
    required double platformShift,
  }) {
    FrameMark? find(String k) {
      for (final m in marks) {
        if (m.key == k) return m;
      }
      return null;
    }

    return LineFrame(
      pieces: [
        for (final m in marks)
          if (!LineMotion._special.contains(m.key)) m,
      ],
      rest: find(LineMotion.restKey),
      ring: find(LineMotion.ringKey),
      overrun: find(LineMotion.overrunKey),
      crossOpacity: crossOpacity,
      bracket: find(LineMotion.bracketKey),
      share: find(LineMotion.shareKey),
      stop: find(LineMotion.stopKey),
      platformShift: platformShift,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LineFrame &&
      _listEquals(other.pieces, pieces) &&
      other.rest == rest &&
      other.ring == ring &&
      other.overrun == overrun &&
      other.crossOpacity == crossOpacity &&
      other.bracket == bracket &&
      other.share == share &&
      other.stop == stop &&
      other.platformShift == platformShift;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(pieces),
    rest,
    ring,
    overrun,
    crossOpacity,
    bracket,
    share,
    stop,
    platformShift,
  );

  @override
  String toString() => 'LineFrame($pieces, rest $rest, ring $ring)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The midnight step (spec §5 demo 7): the days move one day nearer as one
/// layer. The new line is drawn with its own geometry; at the start of the
/// step it is mapped onto the old one (each calendar day where it was), so
/// nothing jumps when the line then fits its remaining days to the row.
@immutable
class DayStep {
  /// Where the days start (the end of today), which the mapping keeps.
  final double dayStart;
  final double fromPxPerDay;
  final double toPxPerDay;

  /// The stops of the day that has just become today: they fade out with
  /// its tick as it slips under the platform's end.
  final StopMark? slipping;

  const DayStep({
    required this.dayStart,
    required this.fromPxPerDay,
    required this.toPxPerDay,
    this.slipping,
  });

  /// How far the day layer moves over the step: one old day to the left.
  double get shift => -fromPxPerDay;

  /// The step's progress at [ms], eased in-out.
  static double progress(double ms) =>
      AppMotion.lineInOut.transform(_unit(ms / LineMotion.dayStepMs));

  /// The offset to add to the new line's [x] at [ms]: +one old day (plus
  /// the old spacing) at the start, 0 at the end.
  double offset(double x, double ms) {
    final p = progress(ms);
    final scale = _lerp(fromPxPerDay / toPxPerDay, 1, p);
    final mapped = dayStart + fromPxPerDay * (1 - p) + (x - dayStart) * scale;
    return mapped - x;
  }

  /// The tick of the day that has just become today slips under the
  /// platform's end: it fades out over 200 ms after 80 ms, on [lineIn].
  static double slippingTickOpacity(double ms) =>
      1 -
      AppMotion.lineIn.transform(
        _unit((ms - LineMotion.tickOutDelayMs) / LineMotion.tickOutMs),
      );
}

/// One digit column of the midnight roll.
@immutable
class DigitRoll {
  /// Index in the figure string.
  final int index;
  final String from;
  final String to;
  final int delayMs;

  const DigitRoll(this.index, this.from, this.to, this.delayMs);
}

/// The row's motion, as pure functions (spec §5 demos 1 and 7): the keyed
/// diff between two geometries, the frames between them, the midnight day
/// step and the figure's digit roll. Only transforms and opacity change;
/// colours switch at once.
abstract final class LineMotion {
  static const String restKey = 'rest';
  static const String ringKey = 'ring';
  static const String overrunKey = 'overrun';
  static const String draftKey = 'draft';

  /// Internal marks that follow the same rules but are not "pieces".
  static const String bracketKey = '_bracket';
  static const String shareKey = '_share';

  /// Home's map: the buffer stop, which comes in when the row goes over.
  static const String stopKey = '_stop';

  static const Set<String> _special = {
    restKey,
    ringKey,
    overrunKey,
    bracketKey,
    shareKey,
    stopKey,
  };

  /// Pieces, the rest, the ring and the overrun move and stretch over
  /// 200 ms on [AppMotion.lineOut]; a new ring fades in over the same.
  static const Duration move = Duration(milliseconds: 200);
  static const double moveMs = 200;

  /// Leaving marks fade out where they were over 160 ms on
  /// [AppMotion.lineIn]; new notches fade in over 160 ms.
  static const double fadeMs = 160;

  /// Words cross-fade over 160 ms.
  static const Duration words = Duration(milliseconds: 160);

  /// The midnight step: 280 ms on [AppMotion.lineInOut].
  static const double dayStepMs = 280;
  static const double tickOutMs = 200;
  static const double tickOutDelayMs = 80;

  /// The platform's marks peak at 45 % of the step.
  static const double stepPeak = 0.45;

  /// Each changed digit rolls for 220 ms, 20 ms after the one to its right,
  /// the whole roll never past [rollMaxMs]: with many changed digits the
  /// gap shrinks instead (6 digits: 16 ms apart).
  static const Duration rollDigit = Duration(milliseconds: 220);
  static const int rollStepMs = 20;
  static const int rollMaxMs = 300;

  /// The whole-figure roll, for a figure whose length changes ("₹2,200" →
  /// "₹350"), where no digit has a column to roll in: the old figure leaves
  /// upward ([rollWholeOut] on [AppMotion.lineIn]) as the new one rises in
  /// ([rollWholeIn] on [AppMotion.lineOut], [rollWholeDelay] later), both
  /// clipped to the figure's own box.
  static const Duration rollWholeOut = Duration(milliseconds: 90);
  static const Duration rollWholeIn = Duration(milliseconds: 160);
  static const Duration rollWholeDelay = Duration(milliseconds: 40);

  /// How long the whole-figure roll takes: 200 ms.
  static Duration get rollWholeLength => rollWholeDelay + rollWholeIn;

  /// The day-close dwell, so the closed day is seen (stays with reduced
  /// motion, shorter).
  static const Duration closeDwell = Duration(milliseconds: 700);
  static const Duration closeDwellReduced = Duration(milliseconds: 400);

  /// The longest the closed day waits for the new day's figures before
  /// whatever arrives is shown at once.
  static const Duration closeHoldCap = Duration(seconds: 2);

  /// The ring's centre fills over 200 ms at day close.
  static const Duration closeFill = Duration(milliseconds: 200);

  /// The row's keyed marks at rest: pieces (by expense id, the draft as
  /// [draftKey]), then [restKey], [ringKey], [overrunKey], the bracket and
  /// the share line. The buffer stop never moves and is not a mark, except
  /// on Home's map ([stopKey]).
  static List<FrameMark> marksOf(LineGeometry g) {
    final marks = <FrameMark>[
      for (final (i, p) in g.pieces.indexed)
        FrameMark(
          key: p.expenseId ?? draftKey,
          x: p.x,
          w: p.width,
          notch: i > 0,
          isDraft: p.isDraft,
        ),
    ];
    if (g.restStart < g.platformWidth - 1e-9) {
      marks.add(
        FrameMark(
          key: restKey,
          x: g.restStart,
          w: g.platformWidth - g.restStart,
        ),
      );
    }
    if (g.ringX != null) {
      marks.add(FrameMark(key: ringKey, x: g.ringX!, w: 0));
    }
    final over = g.overrun;
    if (over != null) {
      marks.add(
        FrameMark(
          key: overrunKey,
          x: over.start,
          w: math.max(over.width, PlatformPainter.minVisible),
        ),
      );
      marks.add(
        FrameMark(
          key: bracketKey,
          x: over.start,
          w: math.max(over.width, PlatformPainter.minVisible),
        ),
      );
    } else if (g.restStart < g.platformWidth - 1e-9) {
      // On Home's map the bracket runs on to the row's end, as the budget's
      // money map does.
      final end = g.isMap ? g.rowWidth : g.platformWidth;
      marks.add(
        FrameMark(key: bracketKey, x: g.restStart, w: end - g.restStart),
      );
    }
    if (g.isMap) marks.add(FrameMark(key: stopKey, x: g.stopX, w: 0));
    if (g.daysAfterToday > 0 && g.overrun != null && g.strip != null) {
      final from = g.xOfDay(1) - 3;
      marks.add(FrameMark(key: shareKey, x: from, w: g.rowWidth - from));
    }
    return marks;
  }

  /// The keyed changes from [from] to [to]: pieces by expense id, then
  /// the rest, the ring and the overrun (the buffer stop never moves).
  static List<PieceTween> diff(LineGeometry from, LineGeometry to) => [
    for (final t in diffMarks(marksOf(from), marksOf(to)))
      if (t.key != bracketKey && t.key != shareKey && t.key != stopKey) t,
  ];

  /// The keyed changes between two sets of marks; [from] may be a moment of
  /// a running transition (marks part-grown or part-faded).
  static List<PieceTween> diffMarks(List<FrameMark> from, List<FrameMark> to) {
    final before = {for (final m in from) m.key: m};
    final after = {for (final m in to) m.key};
    return [
      for (final m in to)
        if (before[m.key] case final b?)
          PieceTween(
            key: m.key,
            fromX: b.x,
            fromW: b.w,
            toX: m.x,
            toW: m.w,
            change: PieceChange.moves,
            fromOpacity: b.opacity,
            notch: m.notch,
            isDraft: m.isDraft,
          )
        else
          PieceTween(
            key: m.key,
            fromX: m.x,
            fromW: 0,
            toX: m.x,
            toW: m.w,
            change: PieceChange.enters,
            notch: m.notch,
            isDraft: m.isDraft,
          ),
      for (final b in from)
        if (!after.contains(b.key) && b.opacity > 0)
          PieceTween(
            key: b.key,
            fromX: b.x,
            fromW: b.w,
            toX: b.x,
            toW: b.w,
            change: PieceChange.leaves,
            fromOpacity: b.opacity,
            notch: b.notch && b.notchOpacity > 0,
            isDraft: b.isDraft,
          ),
    ];
  }

  /// The midnight step when [to] is the day after [from] in the same
  /// period on the same row; null otherwise (the days then simply swap).
  static DayStep? dayStep(LineGeometry from, LineGeometry to) {
    if (from.rowWidth != to.rowWidth) return null;
    if (calendarDaysBetween(from.today, to.today) != 1) return null;
    if (to.daysAfterToday < 1 || from.daysAfterToday != to.daysAfterToday + 1) {
      return null;
    }
    if (from.pxPerDay <= 0 || to.pxPerDay <= 0) return null;
    return DayStep(
      dayStart: to.dayStart,
      fromPxPerDay: from.pxPerDay,
      toPxPerDay: to.pxPerDay,
      slipping: from.stopMarks.where((m) => m.dayIndex == 1).firstOrNull,
    );
  }

  /// The digit roll from [from] to [to] (spec §5 demo 7): each changed
  /// digit, rightmost first, [rollStepMs] apart within [rollMaxMs]. Null (an instant swap) when the
  /// figures differ in length or in anything but digits, or are the same.
  static List<DigitRoll>? rollPlan(String from, String to) {
    if (from == to || from.length != to.length) return null;
    bool digit(String c) {
      final u = c.codeUnitAt(0);
      return u >= 0x30 && u <= 0x39;
    }

    final changed = <int>[];
    for (var i = 0; i < to.length; i++) {
      final a = from[i];
      final b = to[i];
      if (digit(a) != digit(b)) return null;
      if (a == b) continue;
      if (!digit(a)) return null;
      changed.add(i);
    }
    if (changed.isEmpty) return null;
    final ordered = changed.reversed.toList();
    final room = rollMaxMs - rollDigit.inMilliseconds;
    final step = ordered.length < 2
        ? 0
        : math.min(rollStepMs, room ~/ (ordered.length - 1));
    return [
      for (final (k, i) in ordered.indexed)
        DigitRoll(i, from[i], to[i], k * step),
    ];
  }

  /// Whether [from] → [to] rolls as a whole figure: both are figures (they
  /// hold a digit) and their lengths differ, so [rollPlan] has no columns.
  /// Same-length changes are [rollPlan]'s (or an instant swap) as before.
  static bool rollsWhole(String from, String to) {
    if (from == to || from.length == to.length) return false;
    bool figure(String s) => s.codeUnits.any((u) => u >= 0x30 && u <= 0x39);
    return figure(from) && figure(to);
  }

  /// How long [plan] takes.
  static Duration rollLength(List<DigitRoll> plan) => Duration(
    milliseconds:
        rollDigit.inMilliseconds +
        (plan.isEmpty ? 0 : plan.map((r) => r.delayMs).reduce(math.max)),
  );
}

double _unit(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _lerp(double a, double b, double t) => a + (b - a) * t;

/// How a new overrun arrives and an old one leaves.
///
/// Home: with every other mark (it grows over the same 200 ms, and on the
/// map swells once as it grows). The Add sheet's preview, where the key
/// that crosses today's amount is the moment (the spec): the stop comes in
/// first, the overrun grows out of it [delayMs] later and swells once to
/// 1.4× its height and back over [swellMs]; going back under, it shrinks
/// into the stop as it fades.
@immutable
class OverrunMotion {
  final double delayMs;

  /// The swell's own length; null: it rides the 200 ms growth.
  final double? swellMs;

  /// A leaving overrun shrinks to its start as it fades.
  final bool shrinksBack;

  const OverrunMotion({
    this.delayMs = 0,
    this.swellMs,
    this.shrinksBack = false,
  });

  /// Home's row and map.
  static const home = OverrunMotion();

  /// How long a new overrun takes to arrive and swell.
  Duration get length => Duration(
    milliseconds:
        (delayMs + math.max(LineMotion.moveMs, swellMs ?? LineMotion.moveMs))
            .round(),
  );

  /// The Add sheet's preview: 60 ms after the stop, a 240 ms swell; the
  /// whole move within 300 ms.
  static const crossing = OverrunMotion(
    delayMs: 60,
    swellMs: 240,
    shrinksBack: true,
  );
}

/// One change of the row in flight: the keyed tweens from where the marks
/// were to the new geometry, and (at midnight) the day step.
class LineTransition {
  final List<PieceTween> tweens;
  final DayStep? step;

  /// How far into [step] this transition starts: a change that arrives
  /// mid-step keeps the step going from where it was.
  final double stepStartMs;

  final OverrunMotion overrun;

  LineTransition._(this.tweens, this.step, this.stepStartMs, this.overrun);

  /// From [from] (a geometry's marks, or a moment of a running transition)
  /// to [to]; [stepStartMs] continues a step already under way.
  factory LineTransition.between(
    List<FrameMark> from,
    LineGeometry to, {
    DayStep? step,
    double stepStartMs = 0,
    OverrunMotion overrun = OverrunMotion.home,
  }) => LineTransition._(
    LineMotion.diffMarks(from, LineMotion.marksOf(to)),
    step,
    step == null ? 0 : stepStartMs,
    overrun,
  );

  /// Milliseconds into the step at [ms] into this transition.
  double stepMs(double ms) => ms + stepStartMs;

  bool get _overrunEnters => tweens.any(
    (t) => t.key == LineMotion.overrunKey && t.change == PieceChange.enters,
  );

  /// 200 ms, or what is left of the 280 ms day step if longer, or the
  /// overrun's delayed growth and swell ([OverrunMotion]).
  Duration get length {
    var ms = LineMotion.moveMs;
    if (step != null) {
      ms = math.max(ms, LineMotion.dayStepMs - stepStartMs);
    }
    if (_overrunEnters) {
      ms = math.max(ms, overrun.length.inMilliseconds.toDouble());
    }
    return Duration(milliseconds: ms.round());
  }

  double get lengthMs => length.inMilliseconds.toDouble();

  FrameMark? _at(PieceTween t, double ms) {
    final isOverrun = t.key == LineMotion.overrunKey;
    if (isOverrun && t.change == PieceChange.enters) {
      // It grows out of the stop once the stop has started in.
      final grow = AppMotion.lineOut.transform(
        _unit((ms - overrun.delayMs) / LineMotion.moveMs),
      );
      return FrameMark(key: t.key, x: t.toX, w: t.toW * grow);
    }
    if (isOverrun && t.change == PieceChange.leaves && overrun.shrinksBack) {
      final p = AppMotion.lineIn.transform(_unit(ms / LineMotion.fadeMs));
      final o = t.fromOpacity * (1 - p);
      if (o <= 0) return null;
      return FrameMark(
        key: t.key,
        x: t.fromX,
        w: t.fromW * (1 - p),
        opacity: o,
      );
    }
    final move = AppMotion.lineOut.transform(_unit(ms / LineMotion.moveMs));
    switch (t.change) {
      case PieceChange.moves:
        final o = _lerp(t.fromOpacity, 1, move);
        return FrameMark(
          key: t.key,
          x: _lerp(t.fromX, t.toX, move),
          w: _lerp(t.fromW, t.toW, move),
          opacity: o,
          notch: t.notch,
          notchOpacity: o,
          isDraft: t.isDraft,
        );
      case PieceChange.enters:
        if (t.key == LineMotion.ringKey) {
          // A new ring fades in where it belongs.
          return FrameMark(key: t.key, x: t.toX, w: 0, opacity: move);
        }
        if (t.key == LineMotion.bracketKey || t.key == LineMotion.shareKey) {
          // The bracket and the share line fade in.
          return FrameMark(key: t.key, x: t.toX, w: t.toW, opacity: move);
        }
        // A new piece grows from its left edge; its notch fades in.
        return FrameMark(
          key: t.key,
          x: t.toX,
          w: t.toW * move,
          notch: t.notch,
          notchOpacity: AppMotion.lineOut.transform(
            _unit(ms / LineMotion.fadeMs),
          ),
          isDraft: t.isDraft,
        );
      case PieceChange.leaves:
        final o =
            t.fromOpacity *
            (1 - AppMotion.lineIn.transform(_unit(ms / LineMotion.fadeMs)));
        if (o <= 0) return null;
        return FrameMark(
          key: t.key,
          x: t.fromX,
          w: t.fromW,
          opacity: o,
          notch: t.notch,
          notchOpacity: o,
          isDraft: t.isDraft,
        );
    }
  }

  /// Every mark at [ms], arriving and staying ones first, leaving last.
  List<FrameMark> marksAt(double ms) => [
    for (final t in tweens)
      if (_at(t, ms) case final m?) m,
  ];

  /// What the painter draws at [ms].
  LineFrame frameAt(double ms) {
    final marks = marksAt(ms);
    final over = tweens.where((t) => t.key == LineMotion.overrunKey);
    final swellMs = overrun.swellMs;
    final cross = over.isEmpty
        ? 1.0
        : switch (over.first.change) {
            // The swell's progress: linear, as the painter's sine eases it.
            PieceChange.enters when swellMs != null => _unit(
              (ms - overrun.delayMs) / swellMs,
            ),
            PieceChange.enters => AppMotion.lineOut.transform(
              _unit(ms / LineMotion.moveMs),
            ),
            _ =>
              marks
                      .where((m) => m.key == LineMotion.overrunKey)
                      .firstOrNull
                      ?.opacity ??
                  0,
          };
    var shift = 0.0;
    final s = step;
    if (s != null) {
      final p = DayStep.progress(stepMs(ms));
      const peak = LineMotion.stepPeak;
      shift = s.fromPxPerDay * (p < peak ? p / peak : (1 - p) / (1 - peak));
      if (shift.abs() < 1e-9) shift = 0;
    }
    return LineFrame._frameOf(marks, crossOpacity: cross, platformShift: shift);
  }
}

/// What [PlatformPainter] and the row's labels read at paint time: the
/// transition in flight (if any) and the day-close fill, driven by one
/// controller each. Repaints through [repaint] without rebuilding.
class LinePlayback {
  final AnimationController move;
  final AnimationController close;
  late final Listenable repaint = Listenable.merge([move, close]);
  LineTransition? transition;

  LinePlayback({required this.move, required this.close});

  /// Milliseconds into the running transition.
  double get ms => (transition?.lengthMs ?? 0) * move.value;

  bool get running => transition != null && move.value < 1;

  /// The day step in flight, if any.
  DayStep? get step => running ? transition!.step : null;

  /// Milliseconds into the day step in flight.
  double get stepMs => transition?.stepMs(ms) ?? 0;

  /// The marks to draw for [g], the target.
  LineFrame frameFor(LineGeometry g) =>
      running ? transition!.frameAt(ms) : LineFrame.of(g);

  /// The offset of the day at the new line's [x] (midnight only).
  double dayOffset(double x) => step?.offset(x, stepMs) ?? 0;

  /// How far the ring's centre has filled at day close (0–1, opacity on
  /// [AppMotion.lineOut]).
  double get closedFill => AppMotion.lineOut.transform(close.value);
}

/// [LineRow] with its motion (spec §5 demos 1 and 7): when [geometry]
/// changes, the platform's keyed marks move from where they are to where
/// they belong, at paint time, with one controller; at midnight the days
/// step one day nearer. A change in the middle of a move starts from the
/// marks as drawn. With reduced motion the row jumps to its end state.
class AnimatedLineRow extends StatefulWidget {
  final LineGeometry geometry;
  final LineCopy copy;
  final ValueChanged<String>? onExpense;
  final ValueChanged<StopMark>? onStops;

  /// The day has closed: the ring's centre fills and the bracket's words
  /// say "Closed ₹568.18 under".
  final bool closing;

  /// See [LineRow.shapesOnly].
  final bool shapesOnly;

  /// Held back while yesterday's close is on screen at the first look of a
  /// new day (the spec's "closed at midnight"): nothing is drawn. When it
  /// turns false the platform grows in from its start (each piece from its
  /// left edge, the ring and bracket fading in, 200 ms on
  /// [AppMotion.lineOut]); with reduced motion it is there at once.
  final bool held;

  const AnimatedLineRow({
    super.key,
    required this.geometry,
    required this.copy,
    this.onExpense,
    this.onStops,
    this.closing = false,
    this.shapesOnly = false,
    this.held = false,
  });

  @override
  State<AnimatedLineRow> createState() => _AnimatedLineRowState();
}

class _AnimatedLineRowState extends State<AnimatedLineRow>
    with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: LineMotion.move,
    value: 1,
  );
  late final AnimationController _close = AnimationController(
    vsync: this,
    duration: LineMotion.closeFill,
    value: widget.closing ? 1 : 0,
  );
  late final LinePlayback _playback = LinePlayback(move: _move, close: _close);

  @override
  void initState() {
    super.initState();
    if (widget.held) _hold();
  }

  /// Nothing drawn yet: every mark waits to enter from nothing.
  void _hold() {
    _playback.transition = LineTransition.between(const [], widget.geometry);
    _move.value = 0;
  }

  @override
  void didUpdateWidget(AnimatedLineRow old) {
    super.didUpdateWidget(old);
    final reduced = AppMotion.isReduced(context);
    if (widget.held) {
      if (!old.held || old.geometry != widget.geometry) _hold();
    } else if (old.held) {
      // Yesterday has gone: today's platform grows in from its start.
      if (reduced) {
        _playback.transition = null;
        _move.value = 1;
      } else {
        final t = LineTransition.between(const [], widget.geometry);
        _playback.transition = t;
        _move.duration = t.length;
        _move.forward(from: 0);
      }
    } else if (old.geometry != widget.geometry) {
      _retarget(old.geometry, widget.geometry, reduced: reduced);
    }
    if (old.closing != widget.closing) {
      if (reduced) {
        _close.value = widget.closing ? 1 : 0;
      } else if (widget.closing) {
        _close.forward();
      } else {
        // Leaving the close: the next day's refill takes over at once.
        _close.value = 0;
      }
    }
  }

  void _retarget(LineGeometry from, LineGeometry to, {required bool reduced}) {
    if (reduced || from.rowWidth != to.rowWidth || from.isMap != to.isMap) {
      _playback.transition = null;
      _move.value = 1;
      return;
    }
    final running = _playback.running ? _playback.transition : null;
    final marks = running?.marksAt(_playback.ms) ?? LineMotion.marksOf(from);
    var step = LineMotion.dayStep(from, to);
    var stepStart = 0.0;
    // A change mid-step (an expense saved just after midnight) keeps the
    // days and labels going from their mid-step place; no jump.
    final current = running?.step;
    if (step == null && current != null) {
      final at = running!.stepMs(_playback.ms);
      if (at < LineMotion.dayStepMs &&
          from.daysAfterToday == to.daysAfterToday &&
          from.pxPerDay == to.pxPerDay &&
          from.dayStart == to.dayStart) {
        step = current;
        stepStart = at;
      }
    }
    final t = LineTransition.between(
      marks,
      to,
      step: step,
      stepStartMs: stepStart,
    );
    _playback.transition = t;
    _move.duration = t.length;
    if (!MotionHold.active) {
      _move.forward(from: 0);
      return;
    }
    // Something is leaving in front (the Add sheet's drop): show the old
    // marks until it has gone, then move.
    _move.value = 0;
    MotionHold.after(() {
      if (mounted && identical(_playback.transition, t)) {
        _move.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _move.dispose();
    _close.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LineRow(
    geometry: widget.geometry,
    copy: widget.copy,
    onExpense: widget.onExpense,
    onStops: widget.onStops,
    playback: _playback,
    closing: widget.closing,
    shapesOnly: widget.shapesOnly,
  );
}

/// Moves a label that belongs to the day at [x] with the midnight step,
/// as a paint-time translation.
class DayShifted extends StatelessWidget {
  final LinePlayback? playback;
  final double x;
  final Widget child;

  const DayShifted({
    super.key,
    required this.playback,
    required this.x,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = playback;
    if (p == null) return child;
    final direction = Directionality.of(context);
    return PaintShift(
      animation: p.move,
      offset: (_) => Offset(directionalDx(p.dayOffset(x), direction), 0),
      child: child,
    );
  }
}
