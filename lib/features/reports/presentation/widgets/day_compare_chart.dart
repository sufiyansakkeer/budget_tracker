part of 'day_by_day_chart.dart';

/// One budget's days on a chart two budgets share ([DayCompareChart]).
@immutable
class DayLine {
  /// The budget's id: the line keeps its place on the chart by it.
  final String id;

  /// What names the line while it stands behind: "November", "December so
  /// far".
  final String name;

  /// Day 1 first.
  final List<DayFigures> days;

  const DayLine({required this.id, required this.name, required this.days});

  bool get hasToday => days.any((d) => d.isToday);

  @override
  bool operator ==(Object other) =>
      other is DayLine &&
      other.id == id &&
      other.name == name &&
      listEquals(other.days, days);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(days));
}

/// Day by day for two budgets on one day axis, day 1 on day 1: [shown] in
/// front as [DayByDay] draws it, [behind] a grey line with its name.
///
/// Choosing the other budget swaps the two in place: the one chosen draws
/// itself in front (240 ms, its stops landing as the line reaches them)
/// while the other steps back to grey (80 ms), and the thick line moves to
/// the chosen budget's amounts. One controller, at paint time. A change
/// mid-move goes on from what is drawn: a line still drawing itself runs
/// back the way it came. With reduced motion the chart changes at once.
class DayCompareChart extends StatefulWidget {
  final DayLine shown;

  /// Null while its days are read: the axis already leaves room for it.
  final DayLine? behind;

  /// How many days the axis has: the longer budget's.
  final int dayCount;
  final String currency;

  /// Whether the days are also listed below, as the label says.
  final bool listedBelow;

  const DayCompareChart({
    super.key,
    required this.shown,
    required this.behind,
    required this.dayCount,
    required this.currency,
    this.listedBelow = true,
  });

  /// The layer that draws both lines.
  static const Key linesKey = ValueKey('dayCompareLines');

  /// The grey line's name on the plot.
  static Key nameKey(String id) => ValueKey('dayCompareName_$id');

  @override
  State<DayCompareChart> createState() => _DayCompareChartState();
}

/// What the lines' layer draws now, for tests.
@visibleForTesting
abstract interface class DayCompareView {
  /// How far line [id] is drawn in front (0 – 1 of its days), and how
  /// strongly; (0, 0) when it isn't there.
  (double reach, double opacity) frontOf(String id);

  /// How strongly line [id] is drawn in grey.
  double greyOf(String id);

  /// The grey line's colour, and the chosen line's.
  (Color grey, Color chosen) get lineColors;

  /// The thick line's amounts, day 1 first, as far as it reaches.
  List<double> get amounts;
}

/// A value on its way: from [from] to [to] over [ms], [delay] after the
/// move began (negative when it had begun before).
@immutable
class _Phase {
  final double from;
  final double to;
  final double delay;
  final double ms;
  final Curve curve;

  const _Phase(
    this.from,
    this.to, {
    this.delay = 0,
    required this.ms,
    this.curve = Curves.linear,
  });

  const _Phase.still(double value)
    : from = value,
      to = value,
      delay = 0,
      ms = 0,
      curve = Curves.linear;

  double at(double t) {
    if (from == to || t >= delay + ms) return to;
    if (t <= delay) return from;
    return from + (to - from) * curve.transform((t - delay) / ms);
  }

  /// This phase for a move that begins at [now] of this one.
  _Phase since(double now) => now >= delay + ms
      ? _Phase.still(to)
      : _Phase(from, to, delay: delay - now, ms: ms, curve: curve);

  /// On to [to] from where it is at [now]; a phase already going there
  /// just goes on.
  _Phase go(
    double now,
    double to, {
    double delay = 0,
    required double ms,
    Curve curve = Curves.linear,
  }) => to == this.to
      ? since(now)
      : _Phase(at(now), to, delay: delay, ms: ms, curve: curve);
}

/// A line's points, each a height on the chart (money ÷ the top of the
/// scale, 0 – 1), on their way from [from] to [to]. Moving heights rather
/// than money and scale apart keeps every frame between the two.
@immutable
class _Heights {
  final List<double> from;
  final List<double> to;

  /// 0 – 1 of the way. As today's own stop moves to a new scale.
  final _Phase moved;

  const _Heights(this.from, this.to, this.moved);

  const _Heights.still(List<double> values)
    : this(values, values, const _Phase.still(1));

  int get count => math.max(from.length, to.length);

  /// Day [i]'s height at [t]. A day only one end has keeps that end's.
  double at(int i, double t) {
    final a = i < from.length ? from[i] : to[i];
    final b = i < to.length ? to[i] : from[i];
    return a + (b - a) * moved.at(t);
  }

  List<double> _allAt(double t) => [for (var i = 0; i < count; i++) at(i, t)];

  /// On to [next] from what is drawn at [now].
  _Heights go(double now, List<double> next) => listEquals(next, to)
      ? _Heights(from, to, moved.since(now))
      : _Heights(
          _allAt(now),
          next,
          const _Phase(0, 1, ms: 200, curve: AppMotion.lineOut),
        );

  /// Kept as drawn at [now].
  _Heights stay(double now) => _Heights.still(_allAt(now));
}

/// One line's part in a move: in front (its [reach], strength and stops)
/// and behind (its grey copy and its name).
@immutable
class _LineMove {
  static const double _drawMs = 240;
  static const Curve _draw = Cubic(0.35, 0.1, 0.4, 1);

  /// The stops land 40 ms in, the last 170 ms after the first, 180 ms each.
  static const double _popDelay = 40;
  static const double _popSpread = 170;
  static const double _popMs = 180;

  /// When every part of a move is over.
  static const double totalMs = _popDelay + _popSpread + _popMs;

  final DayLine line;

  /// The top of the scale [line] is on or going to; a line that is leaving
  /// keeps its own.
  final double max;
  final _Heights heights;
  final _Phase front;
  final _Phase reach;
  final _Phase stops;
  final _Phase grey;
  final _Phase name;

  /// When the stops past [popPast] began to land; null once they have.
  final double? popFrom;
  final double popPast;

  const _LineMove({
    required this.line,
    required this.max,
    required this.heights,
    this.front = const _Phase.still(0),
    this.reach = const _Phase.still(0),
    this.stops = const _Phase.still(0),
    this.grey = const _Phase.still(0),
    this.name = const _Phase.still(0),
    this.popFrom,
    this.popPast = 0,
  });

  /// [line] about to arrive, on its final scale.
  _LineMove.arriving(DayLine line, double max)
    : this(
        line: line,
        max: max,
        heights: _Heights.still(_heightsOf(line, max)),
      );

  /// [line] at rest, in front or behind.
  factory _LineMove.rest(DayLine line, double max, {required bool front}) {
    final f = _Phase.still(front ? 1 : 0);
    final b = _Phase.still(front ? 0 : 1);
    return _LineMove(
      line: line,
      max: max,
      heights: _Heights.still(_heightsOf(line, max)),
      front: f,
      reach: f,
      stops: f,
      grey: b,
      name: b,
    );
  }

  static List<double> _heightsOf(DayLine line, double max) => [
    for (final d in line.days) d.spent / max,
  ];

  /// [line]'s latest figures on the scale up to [max], from what is drawn
  /// at [now].
  _LineMove onScale(DayLine line, double max, double now) =>
      _with(line, max, heights.go(now, _heightsOf(line, max)));

  /// New figures on the same scale: the move goes on, to them.
  _LineMove withFigures(DayLine line) => _with(
    line,
    max,
    _Heights(heights.from, _heightsOf(line, max), heights.moved),
  );

  _LineMove _with(DayLine line, double max, _Heights heights) => _LineMove(
    line: line,
    max: max,
    heights: heights,
    front: front,
    reach: reach,
    stops: stops,
    grey: grey,
    name: name,
    popFrom: popFrom,
    popPast: popPast,
  );

  /// The chosen line: it draws itself from where it had got to.
  _LineMove toFront(double now) {
    final pop = popFrom;
    if (front.to == 1) {
      return _LineMove(
        line: line,
        max: max,
        heights: heights,
        front: front.since(now),
        reach: reach.since(now),
        stops: stops.since(now),
        grey: grey.since(now),
        name: name.since(now),
        popFrom: pop == null ? null : pop - now,
        popPast: popPast,
      );
    }
    final there = front.at(now) > 0.05;
    final from = there ? reach.at(now) : 0.0;
    return _LineMove(
      line: line,
      max: max,
      heights: heights,
      front: there ? front.go(now, 1, ms: 80) : const _Phase.still(1),
      reach: from < 1
          ? _Phase(from, 1, ms: _drawMs, curve: _draw)
          : const _Phase.still(1),
      stops: there ? stops.go(now, 1, ms: 80) : const _Phase.still(1),
      // Its grey copy waits until the line has passed over most of it.
      grey: grey.go(now, 0, delay: 170, ms: 80),
      name: name.go(now, 0, ms: 60),
      popFrom: from < 1 ? 0 : null,
      popPast: from,
    );
  }

  /// The line stepping back; still being drawn, it runs back.
  _LineMove toBack(double now) {
    final from = reach.at(now);
    final drawing = from < 1;
    return _LineMove(
      line: line,
      max: max,
      heights: heights,
      front: front.go(now, 0, ms: drawing ? 60 : 80),
      reach: drawing
          ? reach.go(now, 0, ms: 140, curve: AppMotion.lineInOut)
          : const _Phase.still(1),
      stops: stops.go(now, 0, ms: drawing ? 60 : 45),
      grey: grey.go(now, 1, ms: 80),
      name: name.go(now, 1, delay: 40, ms: 120, curve: AppMotion.lineOut),
      popFrom: popFrom == null ? null : popFrom! - now,
      popPast: popPast,
    );
  }

  /// A third budget took its place.
  _LineMove toGone(double now) => _LineMove(
    line: line,
    max: max,
    heights: heights.stay(now),
    front: front.go(now, 0, ms: 80),
    reach: _Phase.still(reach.at(now)),
    stops: stops.go(now, 0, ms: 45),
    grey: grey.go(now, 0, ms: 80),
    name: name.go(now, 0, ms: 60),
  );

  bool seenAt(double t) => front.at(t) > 0 || grey.at(t) > 0;

  /// The size and strength of the stop [at] (0 – 1) along the line.
  (double scale, double opacity) stopAt(double at, double t) {
    final strength = stops.at(t);
    final began = popFrom;
    if (began == null || at <= popPast) return (1, strength);
    final k = ((t - began - _popDelay - at * _popSpread) / _popMs).clamp(
      0.0,
      1.0,
    );
    if (k <= 0) return (0, 0);
    final e = AppMotion.lineOut.transform(k);
    // Past its size and back: 0.3 → 1.15 → 1.
    return e < 0.6
        ? (0.3 + 0.85 * e / 0.6, strength * e / 0.6)
        : (1.15 - 0.15 * (e - 0.6) / 0.4, strength);
  }
}

/// The whole chart's move: the lines from the back to the front, the thick
/// line and the axis.
@immutable
class _ChartMove {
  final List<_LineMove> lines;

  /// The thick line: each day's amount, and how many days (less one) it
  /// runs.
  final _Heights amounts;
  final _Phase amountsEnd;

  /// The top of the scale moved to, and the axis's days less one.
  final double max;
  final _Phase span;

  const _ChartMove({
    required this.lines,
    required this.amounts,
    required this.amountsEnd,
    required this.max,
    required this.span,
  });

  factory _ChartMove.rest(
    DayLine shown,
    DayLine? behind, {
    required double max,
    required int dayCount,
  }) {
    return _ChartMove(
      lines: [
        if (behind != null) _LineMove.rest(behind, max, front: false),
        _LineMove.rest(shown, max, front: true),
      ],
      amounts: _Heights.still(_amountsOf(shown, max)),
      amountsEnd: _Phase.still(shown.days.length - 1),
      max: max,
      span: _Phase.still(dayCount - 1),
    );
  }

  static List<double> _amountsOf(DayLine line, double max) => [
    for (final d in line.days) d.shownTarget / max,
  ];

  /// The first drawing: the shown line draws itself, the other fades in.
  factory _ChartMove.opening(
    DayLine shown,
    DayLine? behind, {
    required double max,
    required int dayCount,
  }) {
    final rest = _ChartMove.rest(shown, behind, max: max, dayCount: dayCount);
    return _ChartMove(
      lines: [
        if (behind != null) _LineMove.arriving(behind, max).toBack(0),
        _LineMove.arriving(shown, max).toFront(0),
      ],
      amounts: rest.amounts,
      amountsEnd: _Phase(
        0,
        rest.amountsEnd.to,
        ms: _LineMove._drawMs,
        curve: _LineMove._draw,
      ),
      max: max,
      span: rest.span,
    );
  }

  /// On to [shown] in front of [behind], from what is drawn at [now]. A
  /// line that wasn't there is on the final scale from its first frame.
  _ChartMove to(
    DayLine shown,
    DayLine? behind, {
    required double now,
    required double max,
    required int dayCount,
  }) {
    _LineMove was(DayLine line) =>
        lines
            .where((l) => l.line.id == line.id && l.seenAt(now))
            .firstOrNull
            ?.onScale(line, max, now) ??
        _LineMove.arriving(line, max);
    return _ChartMove(
      lines: [
        for (final l in lines)
          if (l.line.id != shown.id && l.line.id != behind?.id && l.seenAt(now))
            l.toGone(now),
        if (behind != null) was(behind).toBack(now),
        was(shown).toFront(now),
      ],
      amounts: amounts.go(now, _amountsOf(shown, max)),
      amountsEnd: amountsEnd.go(
        now,
        shown.days.length - 1,
        ms: 240,
        curve: AppMotion.lineInOut,
      ),
      max: max,
      span: span.go(now, dayCount - 1, ms: 200, curve: AppMotion.lineOut),
    );
  }

  /// The same move with new figures for the same budgets.
  _ChartMove withFigures(DayLine shown, DayLine? behind) => _ChartMove(
    lines: [
      for (final l in lines)
        if (l.line.id == shown.id)
          l.withFigures(shown)
        else if (l.line.id == behind?.id)
          l.withFigures(behind!)
        else
          l,
    ],
    amounts: _Heights(amounts.from, _amountsOf(shown, max), amounts.moved),
    amountsEnd: _Phase(
      amountsEnd.from,
      shown.days.length - 1,
      delay: amountsEnd.delay,
      ms: amountsEnd.ms,
      curve: amountsEnd.curve,
    ),
    max: max,
    span: span,
  );
}

/// An opacity read from the move at the clock's time.
class _MoveOpacity extends Animation<double>
    with AnimationWithParentMixin<double> {
  @override
  final Animation<double> parent;
  final double Function(double ms) read;

  _MoveOpacity(this.parent, this.read);

  @override
  double get value => read(parent.value * _LineMove.totalMs).clamp(0.0, 1.0);
}

class _DayCompareChartState extends State<DayCompareChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _LineMove.totalMs.round()),
    value: 1,
  )..addStatusListener(_onStatus);

  late _ChartMove _move;
  bool _started = false;

  static double _topOf(DayCompareChart w) => DayByDayScale.niceMax(
    [
      ...w.shown.days,
      ...?w.behind?.days,
    ].fold(0, (m, d) => math.max(m, math.max(d.spent, d.shownTarget))),
  );

  double get _now => _c.value * _LineMove.totalMs;

  _ChartMove _rest() => _ChartMove.rest(
    widget.shown,
    widget.behind,
    max: _topOf(widget),
    dayCount: widget.dayCount,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.isReduced(context)) {
      _move = _rest();
      return;
    }
    _move = _ChartMove.opening(
      widget.shown,
      widget.behind,
      max: _topOf(widget),
      dayCount: widget.dayCount,
    );
    _c.forward(from: 0);
  }

  @override
  void didUpdateWidget(DayCompareChart old) {
    super.didUpdateWidget(old);
    if (AppMotion.isReduced(context)) {
      _c.value = 1;
      _move = _rest();
      return;
    }
    final top = _topOf(widget);
    if (old.shown.id == widget.shown.id &&
        old.behind?.id == widget.behind?.id &&
        old.dayCount == widget.dayCount &&
        _topOf(old) == top) {
      if (old.shown != widget.shown || old.behind != widget.behind) {
        _move = _move.withFigures(widget.shown, widget.behind);
      }
      return;
    }
    _move = _move.to(
      widget.shown,
      widget.behind,
      now: _now,
      max: top,
      dayCount: widget.dayCount,
    );
    _c.forward(from: 0);
  }

  /// Once over, what has gone leaves the tree.
  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _move = _rest());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _ChartColors.of(context);
    final shown = widget.shown;
    final behind = widget.behind;
    final large = AppSizes.isLargeText(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final labelStyle = DayByDayScale.labelStyle(colors.muted);
    final max = _topOf(widget);
    final moneyLabels = [
      for (final v in [0.0, max / 2, max])
        AppMoney.format(v, currency: widget.currency),
    ];
    final widestLabel = moneyLabels
        .map((t) => DayByDayScale.labelWidth(t, labelStyle))
        .fold<double>(0, math.max);
    final finished = [
      for (final d in shown.days)
        if (!d.isToday) d,
    ];
    return _ChartFrame(
      colors: colors,
      label: ReportCopy.compareLabel(
        overDays: [
          for (final d in finished)
            if (d.over) d.date,
        ],
        underDays: finished.where((d) => !d.over).length,
        todayInProgress: shown.hasToday,
        behind: behind?.name,
        listedBelow: widget.listedBelow,
      ),
      // The thick line is named here rather than at its end, which a
      // running budget's reaches in the middle of the other line.
      legend: _Legend(
        colors: colors,
        showToday: shown.hasToday,
        full: true,
        behind: large ? behind?.name : null,
      ),
      plot: (context, width) {
        final scale = width / DayByDayScale.width;
        final start = DayByDayScale.plotStart(
          widestLabel: widestLabel,
          scale: scale,
        );
        final stops = DayByDayScale.stops(
          count: widget.dayCount,
          scale: scale,
          start: start,
        );
        _GridPainter grid({required bool labels}) => _GridPainter(
          start: start,
          dayCount: widget.dayCount,
          moneyLabels: labels ? moneyLabels : null,
          axisLabel: ReportCopy.dayOfBudget,
          color: colors.hair,
          labelStyle: labelStyle,
          rtl: rtl,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: grid(labels: false)),
            // A new scale or axis: its words cross-fade, the lines move.
            FadeSwap(
              swapKey: (max, widget.dayCount, widget.currency),
              child: CustomPaint(
                size: Size.infinite,
                painter: grid(labels: true),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                key: DayCompareChart.linesKey,
                painter: _DayComparePainter(
                  move: _move,
                  clock: _c,
                  start: start,
                  stops: stops,
                  colors: colors,
                  rtl: rtl,
                ),
              ),
            ),
            for (final l in _move.lines)
              if (l.line.hasToday && (l.front.from > 0 || l.front.to > 0))
                FadeTransition(
                  key: ValueKey('dayCompareToday_${l.line.id}'),
                  opacity: _MoveOpacity(_c, (t) => l.stopAt(1, t).$2),
                  child: _TodayLayer(
                    days: l.line.days,
                    axisDays: widget.dayCount,
                    max: l.max,
                    start: start,
                    stops: stops,
                    colors: colors,
                    rtl: rtl,
                  ),
                ),
            if (!large)
              for (final l in _move.lines)
                if (l.name.from > 0 || l.name.to > 0)
                  _LineName(
                    key: DayCompareChart.nameKey(l.line.id),
                    line: l.line,
                    other: l.line.id == shown.id ? behind : shown,
                    opacity: _MoveOpacity(_c, l.name.at),
                    dayCount: widget.dayCount,
                    max: l.max,
                    start: start,
                    scale: scale,
                    clearance: stops.reach + 2,
                    colors: colors,
                  ),
          ],
        );
      },
    );
  }
}

/// The gridlines, or with [moneyLabels] the words around the plot: money,
/// day numbers from 1, the axis's name.
class _GridPainter extends CustomPainter {
  final double start;
  final int dayCount;
  final List<String>? moneyLabels;
  final String axisLabel;
  final Color color;
  final TextStyle labelStyle;
  final bool rtl;

  const _GridPainter({
    required this.start,
    required this.dayCount,
    required this.moneyLabels,
    required this.axisLabel,
    required this.color,
    required this.labelStyle,
    required this.rtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / DayByDayScale.width;
    double mx(double x) => rtl ? size.width - x : x;
    double y(int k) =>
        DayByDayScale.bottom -
        k * (DayByDayScale.bottom - DayByDayScale.top) / 2;
    final money = moneyLabels;
    if (money == null) {
      final grid = Paint()
        ..color = color
        ..strokeWidth = 1;
      for (var k = 0; k < 3; k++) {
        canvas.drawLine(
          Offset(mx((start - 10) * s), y(k) * s),
          Offset(mx(size.width), y(k) * s),
          grid,
        );
      }
      return;
    }
    void text(String t, Offset at, {bool center = false, bool words = false}) =>
        _chartText(
          canvas,
          t,
          at,
          style: labelStyle,
          rtl: rtl,
          center: center,
          words: words,
        );
    for (var k = 0; k < 3; k++) {
      text(money[k], Offset(mx(0), (y(k) + 4) * s));
    }
    final step = DayByDayScale.labelStep(dayCount, start: start);
    for (var i = 0; i < dayCount; i++) {
      final last = i == dayCount - 1;
      if (!last && (i % step != 0 || dayCount - 1 - i < step)) continue;
      text(
        '${i + 1}',
        Offset(
          mx(DayByDayScale.x(i, dayCount, start: start) * s),
          (DayByDayScale.height - 20) * s,
        ),
        center: true,
      );
    }
    text(
      axisLabel,
      Offset(mx((start - 10) * s), (DayByDayScale.height - 1) * s),
      words: true,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.start != start ||
      old.dayCount != dayCount ||
      !listEquals(old.moneyLabels, moneyLabels) ||
      old.axisLabel != axisLabel ||
      old.color != color ||
      old.labelStyle != labelStyle ||
      old.rtl != rtl;
}

/// The thick line, then each budget's line, grey behind and [_ChartColors.front]
/// in front with its stops, all read from [move] at [clock]'s time. Today's
/// stop is [_TodayStopPainter]'s.
class _DayComparePainter extends CustomPainter implements DayCompareView {
  final _ChartMove move;
  final Animation<double> clock;
  final double start;
  final StopSizes stops;
  final _ChartColors colors;
  final bool rtl;

  _DayComparePainter({
    required this.move,
    required this.clock,
    required this.start,
    required this.stops,
    required this.colors,
    required this.rtl,
  }) : super(repaint: clock);

  double get _t => clock.value * _LineMove.totalMs;

  _LineMove? _line(String id) =>
      move.lines.where((l) => l.line.id == id).firstOrNull;

  @override
  (double, double) frontOf(String id) {
    final l = _line(id);
    return l == null ? (0, 0) : (l.reach.at(_t), l.front.at(_t));
  }

  @override
  double greyOf(String id) => _line(id)?.grey.at(_t) ?? 0;

  @override
  (Color, Color) get lineColors => (colors.behind, colors.front);

  @override
  List<double> get amounts => [
    for (var i = 0; i <= move.amountsEnd.at(_t).round(); i++)
      move.amounts.at(i, _t) * move.max,
  ];

  static Color _faded(Color c, double opacity) =>
      opacity >= 1 ? c : c.withValues(alpha: c.a * opacity);

  /// The line through [count] points as far as [end] (a point's index and
  /// a part of the way to the next).
  static Path _pathTo(double end, int count, Offset Function(int i) at) {
    final first = at(0);
    final path = Path()..moveTo(first.dx, first.dy);
    final whole = math.min(end.floor(), count - 1);
    for (var i = 1; i <= whole; i++) {
      final p = at(i);
      path.lineTo(p.dx, p.dy);
    }
    if (whole < count - 1 && end > whole) {
      final p = Offset.lerp(at(whole), at(whole + 1), end - whole)!;
      path.lineTo(p.dx, p.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = _t;
    final s = size.width / DayByDayScale.width;
    final step = (DayByDayScale.x1 - start) / math.max(1, move.span.at(t));
    // Nothing moving leaves the plot; at rest there is nothing to clip. A
    // stop on the edge, at its largest, is still whole.
    if (clock.value < 1) {
      final margin = stops.reach * 1.15 + 1;
      final left = start * s;
      final right = DayByDayScale.x1 * s;
      canvas.clipRect(
        Rect.fromLTRB(
          (rtl ? size.width - right : left) - margin,
          DayByDayScale.top * s - margin,
          (rtl ? size.width - left : right) + margin,
          DayByDayScale.bottom * s + margin,
        ),
      );
    }
    Offset at(int i, double height) {
      final x = (start + i * step) * s;
      return Offset(
        rtl ? size.width - x : x,
        (DayByDayScale.bottom -
                height * (DayByDayScale.bottom - DayByDayScale.top)) *
            s,
      );
    }

    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * s
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(
      _pathTo(
        move.amountsEnd.at(t),
        move.amounts.count,
        (i) => at(i, move.amounts.at(i, t)),
      ),
      stroke(colors.brand, colors.targetWidth)..strokeCap = StrokeCap.round,
    );

    for (final l in move.lines) {
      final days = l.line.days;
      final grey = l.grey.at(t);
      if (grey <= 0) continue;
      canvas.drawPath(
        _pathTo(days.length - 1, days.length, (i) => at(i, l.heights.at(i, t))),
        stroke(_faded(colors.behind, grey), 2),
      );
    }

    for (final l in move.lines) {
      final front = l.front.at(t);
      if (front <= 0) continue;
      final days = l.line.days;
      // Today, still in progress, has its own layer.
      final count = days.last.isToday ? days.length - 1 : days.length;
      final last = math.max(1, days.length - 1);
      final end = l.reach.at(t) * last;
      if (count > 1 && end > 0) {
        canvas.drawPath(
          _pathTo(
            math.min(end, count - 1),
            count,
            (i) => at(i, l.heights.at(i, t)),
          ),
          stroke(_faded(colors.front, front), 2.5),
        );
      }
      for (var i = 0; i < count; i++) {
        final (size, strength) = l.stopAt(i / last, t);
        if (strength <= 0) continue;
        final c = at(i, l.heights.at(i, t));
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..scale(size);
        _DayByDayPainter._stop(
          canvas,
          Offset.zero,
          days[i].over,
          stops,
          colors,
          opacity: strength,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_DayComparePainter old) =>
      !identical(old.move, move) ||
      old.start != start ||
      old.stops != stops ||
      old.colors != colors ||
      old.rtl != rtl;
}

/// The grey line's name: just past its end when it stops part of the way,
/// else at the plot's end, in the nearest place clear of both lines. A
/// `surface` plate behind it, as the chart's other labels have.
class _LineName extends StatelessWidget {
  final DayLine line;
  final DayLine? other;
  final Animation<double> opacity;
  final int dayCount;
  final double max;
  final double start;
  final double scale;

  /// How far the words keep from a line.
  final double clearance;
  final _ChartColors colors;

  const _LineName({
    super.key,
    required this.line,
    required this.other,
    required this.opacity,
    required this.dayCount,
    required this.max,
    required this.start,
    required this.scale,
    required this.clearance,
    required this.colors,
  });

  static const double _h = 17;
  static const double _pad = 3;

  double _x(int i) => DayByDayScale.x(i, dayCount, start: start) * scale;
  double _y(double v) => DayByDayScale.y(v, max) * scale;

  /// The (top, bottom) of each stretch of [values]' line between [a] and
  /// [b].
  Iterable<(double, double)> _stretches(
    List<double> values,
    double a,
    double b,
  ) sync* {
    for (var i = 1; i < values.length; i++) {
      final x0 = _x(i - 1);
      final x1 = _x(i);
      if (x1 < a || x0 > b) continue;
      final y0 = _y(values[i - 1]);
      final y1 = _y(values[i]);
      double at(double x) =>
          y0 + (y1 - y0) * ((x - x0) / (x1 - x0)).clamp(0.0, 1.0);
      final p = at(a);
      final q = at(b);
      yield (math.min(p, q), math.max(p, q));
    }
  }

  @override
  Widget build(BuildContext context) {
    // As measured: no spacing from the text around it.
    final style = DayByDayScale.labelStyle(
      colors.muted,
    ).copyWith(letterSpacing: 0);
    final width = math.min(
      DayByDayScale.labelWidth(line.name, style) + 2 * _pad,
      // A long name stops before the money labels.
      (DayByDayScale.x1 - start) * scale * 0.7,
    );
    final end = _x(line.days.length - 1);
    final edge = DayByDayScale.x1 * scale;
    final past = end + 6;
    final beside = past + width <= edge;
    final left = beside ? past : edge - width;
    final lastY = _y(line.days.last.spent);
    final wanted = beside ? lastY - _h / 2 : lastY + clearance;
    final o = other;
    final lines = [
      if (!beside)
        ..._stretches([for (final d in line.days) d.spent], left, left + width),
      if (o != null) ...[
        ..._stretches([for (final d in o.days) d.spent], left, left + width),
        ..._stretches(
          [for (final d in o.days) d.shownTarget],
          left,
          left + width,
        ),
      ],
    ];
    final floor = DayByDayScale.bottom * scale - _h;
    var top = wanted.clamp(0.0, floor);
    var best = double.negativeInfinity;
    for (var y = 0.0; y <= floor; y += 2) {
      var room = clearance;
      for (final (a, b) in lines) {
        room = math.min(room, math.max(a - (y + _h), y - b));
      }
      // Clear first, then near the line it names.
      final score = room * 1000 - (y - wanted).abs();
      if (score > best) {
        best = score;
        top = y;
      }
    }
    return PositionedDirectional(
      top: top,
      start: left,
      width: width,
      height: _h,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _pad,
                vertical: 1,
              ),
              child: Text(
                line.name,
                style: style,
                textScaler: TextScaler.noScaling,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
