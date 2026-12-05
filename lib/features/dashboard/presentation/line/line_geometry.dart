import '../../../../core/dates/calendar_dates.dart';
import 'line_stop.dart';

/// One piece of today's spending on the platform, clipped to the platform.
class PlatformPiece {
  /// Left edge, px from the row's left padding edge.
  final double x;
  final double width;

  /// The expense this piece stands for; `null` for the draft.
  final String? expenseId;

  /// The expense being added (Add's preview); always the last piece.
  final bool isDraft;

  const PlatformPiece({
    required this.x,
    required this.width,
    this.expenseId,
    this.isDraft = false,
  });

  @override
  bool operator ==(Object other) =>
      other is PlatformPiece &&
      other.x == x &&
      other.width == width &&
      other.expenseId == expenseId &&
      other.isDraft == isDraft;

  @override
  int get hashCode => Object.hash(x, width, expenseId, isDraft);

  @override
  String toString() =>
      'PlatformPiece(x: $x, width: $width, $expenseId${isDraft ? ', draft' : ''})';
}

/// The stops on one day of the line, at that day's x.
class StopMark {
  /// Days after today (1 = tomorrow).
  final int dayIndex;
  final double x;

  /// In the order `buildLineStops` gives: [LineStopKind] order.
  final List<LineStop> stops;

  const StopMark({
    required this.dayIndex,
    required this.x,
    required this.stops,
  });

  @override
  bool operator ==(Object other) =>
      other is StopMark &&
      other.dayIndex == dayIndex &&
      other.x == x &&
      _listEquals(other.stops, stops);

  @override
  int get hashCode => Object.hash(dayIndex, x, Object.hashAll(stops));
}

/// The ×10 share strip (spec §2.9): today's overspend cut into one piece
/// per day after today, drawn at [magnify] times the platform's scale.
class StripGeometry {
  /// One per day after today.
  final int pieces;
  final double pieceWidth;

  /// 10, 5, 2 or 1: the largest that keeps the strip inside `W − 24`.
  final int magnify;

  /// Even ×1 did not fit: the pieces split `W − 24` equally and are no
  /// longer to scale.
  final bool compressed;

  const StripGeometry({
    required this.pieces,
    required this.pieceWidth,
    required this.magnify,
    required this.compressed,
  });

  @override
  bool operator ==(Object other) =>
      other is StripGeometry &&
      other.pieces == pieces &&
      other.pieceWidth == pieceWidth &&
      other.magnify == magnify &&
      other.compressed == compressed;

  @override
  int get hashCode => Object.hash(pieces, pieceWidth, magnify, compressed);
}

/// Every coordinate on Home's row (spec §2), as a pure function of its
/// inputs. All x values are px from the row's left padding edge, in a row
/// [rowWidth] wide; the spec's numbers are the 320 px case.
///
/// Proportional positions (platform, pieces, ring, days, stops) scale with
/// the row. The small gaps between marks (3 px before the overrun, the 12 px
/// scale break 2 px before the days, the 24 px kept for the strip's "×10")
/// are fixed sizes and do not.
class LineGeometry {
  /// Share of the row the platform takes (spec `PFH` = 47.5 %).
  static const double platformShare = 0.475;

  /// Share of the row where the days start: 194 / 320.
  static const double dayStartShare = 0.60625;

  /// Gap between the buffer stop and the overrun.
  static const double overrunGap = 3;

  /// The scale break runs from `dayStart − 14` to `dayStart − 2`.
  static const double breakLead = 14;
  static const double breakTrail = 2;

  /// Space the overrun keeps clear of the scale break.
  static const double overrunClearance = 1;

  /// Room kept to the right of the share strip for its "×10" label.
  static const double stripLabelRoom = 24;

  /// Magnifications the strip tries, largest first.
  static const List<int> stripMagnifications = [10, 5, 2, 1];

  /// More notches than this and they turn 1 px wide (spec §2.2).
  static const int denseNotchCount = 6;

  /// Spending past safe by more than this is over (float-noise guard).
  static const double overEpsilon = 1e-6;

  /// Below this many px per day the day marks go weekly.
  static const double weeklyBelowPxPerDay = 3;

  /// Share of the row the platform takes in Add's preview (spec §2.11).
  static const double previewPlatformShare = 0.78;

  /// Add's overrun stops this far short of the row's right edge (spec
  /// §2.11: `22 % − 26 px` of room past the platform).
  static const double previewOverrunTrim = 26;

  /// Add's slashes sit this far in from the row's right edge.
  static const double previewBreakInset = 3;

  /// Width of the scale break's slashes.
  static const double breakWidth = 12;

  /// Home's map (spec §3.1): on track, today's amount runs to this far
  /// short of the row's right edge, where the buffer stop stands.
  static const double mapStopInset = 3;

  /// Home's map when over: today's amount takes 78 % of the row, and the
  /// overspend takes the room it leaves.
  static const double mapOverShare = 0.78;

  /// Home's map: the overspend stops this far short of the row's right
  /// edge.
  static const double mapOverrunTrim = 14;

  final double rowWidth;
  final int daysAfterToday;
  final DateTime today;

  /// Add's preview (spec §2.11): the platform alone, 78 % of the row, a
  /// thin stub running on to the right edge; no days, stops or strip.
  final bool isPreview;

  /// Home's map ([LineGeometry.map]): the platform is the whole row; no
  /// days are drawn.
  final bool isMap;

  final double platformWidth;
  final double pxPerRupee;
  final double dayStart;
  final double pxPerDay;
  final List<PlatformPiece> pieces;

  /// x of every notch: the start of each piece after the first that starts
  /// inside the platform.
  final List<double> notches;
  final double restStart;
  final double? ringX;
  final ({double start, double width, bool compressed})? overrun;
  final StripGeometry? strip;
  final List<StopMark> stopMarks;

  const LineGeometry._({
    required this.rowWidth,
    required this.daysAfterToday,
    required this.today,
    required this.platformWidth,
    required this.pxPerRupee,
    required this.dayStart,
    required this.pxPerDay,
    required this.pieces,
    required this.notches,
    required this.restStart,
    required this.ringX,
    required this.overrun,
    required this.strip,
    required this.stopMarks,
    this.isPreview = false,
    this.isMap = false,
  });

  /// [safe] is today's safe amount (the platform's length in money).
  /// [spentInOrder] is today's discretionary expenses, oldest first, as
  /// (expense id, amount). Amounts are expected to be positive; an entry of
  /// 0 or less is skipped (no piece, no notch). [draft] is the expense being added (0 = none).
  /// [daysAfterToday] is the days from today to the period end
  /// (`remainingDays − 1`); 0 on the last day. [stops] come from
  /// `buildLineStops`, already sorted by day then kind (kept as given).
  /// [shareOverspend] is false when the engine does not share today's
  /// overspend over the later days (`overTodayPerRemainingDay == null`):
  /// there is then no strip, and so no share line.
  factory LineGeometry({
    required double rowWidth,
    required double safe,
    required List<(String id, double amount)> spentInOrder,
    double draft = 0,
    required int daysAfterToday,
    required List<LineStop> stops,
    required DateTime today,
    bool shareOverspend = true,
  }) {
    // Exact fractions keep the 320 px case on whole pixels (152, 194).
    final platformWidth = rowWidth * 19 / 40;
    final dayStart = rowWidth * 97 / 160;
    final days = daysAfterToday < 0 ? 0 : daysAfterToday;
    final pxPerDay = days == 0 ? 0.0 : (rowWidth - dayStart) / days;
    final pxPerRupee = safe > 0 ? platformWidth / safe : 0.0;

    final (:pieces, :notches, :over, :isOver, :restStart) = _platform(
      safe: safe,
      spentInOrder: spentInOrder,
      draft: draft,
      platformWidth: platformWidth,
      pxPerRupee: pxPerRupee,
    );

    ({double start, double width, bool compressed})? overrun;
    StripGeometry? strip;
    if (isOver) {
      final start = platformWidth + overrunGap;
      final breakStart = dayStart - breakLead;
      final room = _atLeastZero(breakStart - start - overrunClearance);
      final toScale = over * pxPerRupee;
      overrun = safe > 0 && toScale <= room
          ? (start: start, width: toScale, compressed: false)
          : (start: start, width: room, compressed: true);

      if (days > 0 && shareOverspend) {
        final maxWidth = _atLeastZero(rowWidth - stripLabelRoom);
        final share = over / days;
        if (pxPerRupee > 0) {
          for (final magnify in stripMagnifications) {
            if (days * share * pxPerRupee * magnify <= maxWidth) {
              strip = StripGeometry(
                pieces: days,
                pieceWidth: share * pxPerRupee * magnify,
                magnify: magnify,
                compressed: false,
              );
              break;
            }
          }
        }
        strip ??= StripGeometry(
          pieces: days,
          pieceWidth: maxWidth / days,
          magnify: 1,
          compressed: true,
        );
      }
    }

    final stopMarks = _stopMarks(stops, today, days, dayStart, pxPerDay);

    return LineGeometry._(
      rowWidth: rowWidth,
      daysAfterToday: days,
      today: today,
      platformWidth: platformWidth,
      pxPerRupee: pxPerRupee,
      dayStart: dayStart,
      pxPerDay: pxPerDay,
      pieces: pieces,
      notches: notches,
      restStart: restStart,
      ringX: isOver ? null : restStart,
      overrun: overrun,
      strip: strip,
      stopMarks: stopMarks,
    );
  }

  /// Home's map (spec §3.1): today's amount drawn the way the budget's
  /// money map is. On track the platform runs to the row's end, the buffer
  /// stop at its right edge; over, the stop comes in to 78 % of the row
  /// and the overspend is drawn to scale after it, compressed when it
  /// doesn't fit. No days are drawn (Coming up names what's ahead), so
  /// there are no stop marks and no midnight day step; [daysAfterToday] is
  /// kept for the words. There is no ×10 strip: a sentence says how the
  /// overspend is shared. Inputs as for the main constructor.
  factory LineGeometry.map({
    required double rowWidth,
    required double safe,
    required List<(String id, double amount)> spentInOrder,
    required int daysAfterToday,
    required DateTime today,
  }) {
    final days = daysAfterToday < 0 ? 0 : daysAfterToday;
    final spent = [
      for (final (_, amount) in spentInOrder)
        if (amount > 0) amount,
    ].fold(0.0, (a, b) => a + b);
    final goesOver = spent - (safe > 0 ? safe : 0) > overEpsilon;
    final platformWidth = goesOver
        ? rowWidth * mapOverShare
        : _atLeastZero(rowWidth - mapStopInset);
    final pxPerRupee = safe > 0 ? platformWidth / safe : 0.0;
    final (:pieces, :notches, :over, :isOver, :restStart) = _platform(
      safe: safe,
      spentInOrder: spentInOrder,
      draft: 0,
      platformWidth: platformWidth,
      pxPerRupee: pxPerRupee,
    );

    ({double start, double width, bool compressed})? overrun;
    if (isOver) {
      final start = platformWidth + overrunGap;
      final room = _atLeastZero(rowWidth - start - mapOverrunTrim);
      final toScale = over * pxPerRupee;
      overrun = safe > 0 && toScale <= room
          ? (start: start, width: toScale, compressed: false)
          : (start: start, width: room, compressed: true);
    }

    return LineGeometry._(
      rowWidth: rowWidth,
      daysAfterToday: days,
      today: today,
      platformWidth: platformWidth,
      pxPerRupee: pxPerRupee,
      dayStart: rowWidth,
      pxPerDay: 0,
      pieces: pieces,
      notches: notches,
      restStart: restStart,
      ringX: isOver ? null : restStart,
      overrun: overrun,
      strip: null,
      stopMarks: const [],
      isMap: true,
    );
  }

  /// [stops] grouped by day (input is sorted by day, then kind), each day
  /// at its x; days outside 1…[days] are skipped.
  static List<StopMark> _stopMarks(
    List<LineStop> stops,
    DateTime today,
    int days,
    double dayStart,
    double pxPerDay,
  ) {
    final byDay = <int, List<LineStop>>{};
    for (final stop in stops) {
      final d = calendarDaysBetween(today, stop.day);
      if (d < 1 || d > days) continue;
      (byDay[d] ??= []).add(stop);
    }
    final dayIndexes = byDay.keys.toList()..sort();
    return List.unmodifiable([
      for (final d in dayIndexes)
        StopMark(
          dayIndex: d,
          x: dayStart + d * pxPerDay,
          stops: List.unmodifiable(byDay[d]!),
        ),
    ]);
  }

  /// Add's preview platform (spec §2.11), on its own scale: today's amount
  /// takes 78 % of [rowWidth], with [spentInOrder] (oldest first) and the
  /// [draft] last, outlined. Past the buffer stop a thin stub runs to the
  /// row's right edge, broken by slashes 3 px in from it. An overspend is
  /// drawn to scale after a 3 px gap, shortened to `22 % − 26 px` of the
  /// row so it always ends before the slashes ([overrun]'s `compressed`).
  factory LineGeometry.preview({
    required double rowWidth,
    required double safe,
    required List<(String id, double amount)> spentInOrder,
    double draft = 0,
    required DateTime today,
  }) {
    final platformWidth = rowWidth * previewPlatformShare;
    final pxPerRupee = safe > 0 ? platformWidth / safe : 0.0;
    final (:pieces, :notches, :over, :isOver, :restStart) = _platform(
      safe: safe,
      spentInOrder: spentInOrder,
      draft: draft,
      platformWidth: platformWidth,
      pxPerRupee: pxPerRupee,
    );

    ({double start, double width, bool compressed})? overrun;
    if (isOver) {
      final room = _atLeastZero(rowWidth - platformWidth - previewOverrunTrim);
      final toScale = over * pxPerRupee;
      overrun = safe > 0 && toScale <= room
          ? (
              start: platformWidth + overrunGap,
              width: toScale,
              compressed: false,
            )
          : (start: platformWidth + overrunGap, width: room, compressed: true);
    }

    return LineGeometry._(
      rowWidth: rowWidth,
      daysAfterToday: 0,
      today: today,
      platformWidth: platformWidth,
      pxPerRupee: pxPerRupee,
      dayStart: rowWidth,
      pxPerDay: 0,
      pieces: pieces,
      notches: notches,
      restStart: restStart,
      ringX: isOver ? null : restStart,
      overrun: overrun,
      strip: null,
      stopMarks: const [],
      isPreview: true,
    );
  }

  /// The platform's pieces in time order, the draft last, clipped at the
  /// buffer stop, with their notches, how far over, and where the rest
  /// starts.
  static ({
    List<PlatformPiece> pieces,
    List<double> notches,
    double over,
    bool isOver,
    double restStart,
  })
  _platform({
    required double safe,
    required List<(String id, double amount)> spentInOrder,
    required double draft,
    required double platformWidth,
    required double pxPerRupee,
  }) {
    final entries = <(String?, double, bool)>[
      for (final (id, amount) in spentInOrder)
        if (amount > 0) (id, amount, false),
      if (draft > 0) (null, draft, true),
    ];
    final pieces = <PlatformPiece>[];
    final notches = <double>[];
    var cum = 0.0;
    for (final (i, (id, amount, isDraft)) in entries.indexed) {
      final a0 = cum;
      final a1 = cum + amount;
      cum = a1;
      final inEnd = a1 < safe ? a1 : safe;
      if (i > 0 && a0 < safe) notches.add(a0 * pxPerRupee);
      if (inEnd > a0 + 1e-9) {
        pieces.add(
          PlatformPiece(
            x: a0 * pxPerRupee,
            width: (inEnd - a0) * pxPerRupee,
            expenseId: id,
            isDraft: isDraft,
          ),
        );
      }
    }

    // Over agrees with the engine: any overspend counts (₹0.003 included);
    // only float noise on an exact spend does not.
    final over = cum - (safe > 0 ? safe : 0);
    final isOver = over > overEpsilon;
    final restStart = isOver || cum >= safe
        ? platformWidth
        : (safe > 0 ? cum * pxPerRupee : 0.0);
    return (
      pieces: List<PlatformPiece>.unmodifiable(pieces),
      notches: List<double>.unmodifiable(notches),
      over: over,
      isOver: isOver,
      restStart: restStart,
    );
  }

  /// The buffer stop: the end of today's amount. Spending never moves it,
  /// except on Home's map, where going over brings it in.
  double get stopX => platformWidth;

  /// Left edge of the scale break's slashes.
  double get breakStart => breakEnd - breakWidth;

  /// Right edge of the scale break's slashes: 2 px before the days, or in
  /// Add's preview 3 px in from the row's right edge.
  double get breakEnd =>
      isPreview ? rowWidth - previewBreakInset : dayStart - breakTrail;

  /// Day marks go weekly when daily ones would crowd.
  bool get weeklyMarks => daysAfterToday > 0 && pxPerDay < weeklyBelowPxPerDay;

  /// 2 px cuts, or 1 px when there are more than six.
  double get notchWidth => notches.length > denseNotchCount ? 1 : 2;

  /// x of the day [daysFromToday] after today (0 = the end of today).
  double xOfDay(int daysFromToday) => dayStart + daysFromToday * pxPerDay;

  static double _atLeastZero(double v) => v < 0 ? 0 : v;

  /// Compared by value: the row is laid out again on every layout pass, and
  /// an equal geometry must neither repaint nor start a motion.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LineGeometry &&
          other.rowWidth == rowWidth &&
          other.daysAfterToday == daysAfterToday &&
          other.today == today &&
          other.isPreview == isPreview &&
          other.isMap == isMap &&
          other.platformWidth == platformWidth &&
          other.pxPerRupee == pxPerRupee &&
          other.dayStart == dayStart &&
          other.pxPerDay == pxPerDay &&
          _listEquals(other.pieces, pieces) &&
          _listEquals(other.notches, notches) &&
          other.restStart == restStart &&
          other.ringX == ringX &&
          other.overrun == overrun &&
          other.strip == strip &&
          _listEquals(other.stopMarks, stopMarks);

  @override
  int get hashCode => Object.hash(
    rowWidth,
    daysAfterToday,
    today,
    isPreview,
    isMap,
    platformWidth,
    pxPerRupee,
    dayStart,
    pxPerDay,
    Object.hashAll(pieces),
    Object.hashAll(notches),
    restStart,
    ringX,
    overrun,
    strip,
    Object.hashAll(stopMarks),
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
