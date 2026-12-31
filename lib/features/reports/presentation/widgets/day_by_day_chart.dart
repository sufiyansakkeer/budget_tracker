import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/contrast.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/chart_reveal.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../core/widgets/recorded_note.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import 'day_by_day_table.dart';
import 'day_figures.dart';
import 'report_copy.dart';

part 'day_compare_chart.dart';

/// The chart's geometry at the spec's 320 × 188 reference (§3.4), which the
/// painter scales to its width: days run from x 62 to 308, money from y 146
/// (₹0) up to y 14 (the top of the scale).
abstract final class DayByDayScale {
  static const double width = 320;
  static const double height = 188;
  static const double x0 = 62;
  static const double x1 = 308;
  static const double top = 14;
  static const double bottom = 146;

  /// Day labels keep at least this far apart; denser days label every
  /// few, always including the last.
  static const double minLabelGap = 22;

  /// y = 146 − v × 132 ÷ [max].
  static double y(double v, double max) => bottom - v * (bottom - top) / max;

  /// Space between a money label's end and the gridline it names.
  static const double labelGap = 4;

  /// The x of day [index] of [count], evenly spaced from [start] (x 62
  /// unless the money labels need more room, see [plotStart]) to [x1].
  static double x(int index, int count, {double start = x0}) => count <= 1
      ? (start + x1) / 2
      : start + index * (x1 - start) / (count - 1);

  /// Where the days start. The money labels are drawn from x 0 at a fixed
  /// 13.5 dp and the gridlines begin 10 before the first day, so a wide
  /// label (a five-digit top, "₹12,000", on a 320 dp phone) moves the
  /// days right rather than run into the lines. [widestLabel] is in dp;
  /// [scale] is dp per reference unit.
  static double plotStart({
    required double widestLabel,
    required double scale,
  }) => math.max(x0, (widestLabel + labelGap) / scale + 10);

  /// The space between days at the reference.
  static double gap(int count, {double start = x0}) =>
      count <= 1 ? double.infinity : (x1 - start) / (count - 1);

  /// The stops' sizes in dp for [count] days at [scale] dp per reference
  /// unit. Up to 16 between days they are the spec's (r 6 / 7.5 / 6.5);
  /// closer, they shrink by gap ÷ 16, and never past half the space to the
  /// next day, so neighbours never overlap. Rings keep at least 2 dp so an
  /// over ring and its X, and today's dashes, stay readable.
  static StopSizes stops({
    required int count,
    required double scale,
    double start = x0,
  }) {
    final g = gap(count, start: start);
    final k = math.min(1.0, g / 16);
    final room = g.isFinite ? g * scale / 2 - 0.5 : double.infinity;
    double fit(double nominal, double ring) =>
        math.max(1.0, math.min(nominal * k * scale, room - ring / 2));
    final underRing = math.max(1.0, 2 * k * scale);
    final overRing = math.max(2.0, 3 * k * scale);
    final todayRing = math.max(2.0, 2.5 * k * scale);
    final over = fit(7.5, overRing);
    return StopSizes(
      under: fit(6, underRing),
      underRing: underRing,
      over: over,
      overRing: overRing,
      // The X spans ±3 of r 7.5 (spec §3.4), kept in proportion.
      cross: over * 0.4,
      crossStroke: math.max(1.2, 2.2 * k * scale),
      today: fit(6.5, todayRing),
      todayRing: todayRing,
      dash: math.max(1.5, 3 * k * scale),
    );
  }

  /// The top of the scale: twice a round half step at or above half of
  /// [largest] (₹1,180 → ₹1,200, gridlines at ₹0, ₹600 and ₹1,200).
  static double niceMax(double largest) {
    final half = math.max(largest, 0) / 2;
    if (half <= 0) return 2;
    final magnitude = math
        .pow(10, (math.log(half) / math.ln10).floor())
        .toDouble();
    final n = half / magnitude;
    const steps = [1.0, 1.2, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0];
    final step = steps.firstWhere((s) => s >= n - 1e-9, orElse: () => 10);
    return 2 * step * magnitude;
  }

  /// Label every [labelStep]-th day.
  static int labelStep(int count, {double start = x0}) {
    if (count <= 1) return 1;
    return math.max(1, (minLabelGap / gap(count, start: start)).ceil());
  }

  /// The fixed 13.5 dp chart label style in [color] (spec §1.3: the table
  /// below repeats every value in text that scales).
  static TextStyle labelStyle(Color color) => TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// The width of [text] in [style], unscaled by the text size.
  static double labelWidth(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// The stops' sizes in dp ([DayByDayScale.stops]): each radius, and the
/// width of its ring.
class StopSizes {
  final double under;
  final double underRing;
  final double over;
  final double overRing;

  /// Half the X's span, and its stroke.
  final double cross;
  final double crossStroke;
  final double today;
  final double todayRing;

  /// Today's ring dash and gap.
  final double dash;

  const StopSizes({
    required this.under,
    required this.underRing,
    required this.over,
    required this.overRing,
    required this.cross,
    required this.crossStroke,
    required this.today,
    required this.todayRing,
    required this.dash,
  });

  /// How far the largest stop reaches from its centre, rings included.
  double get reach => math.max(
    under + underRing / 2,
    math.max(over + overRing / 2, today + todayRing / 2),
  );

  /// How far a stop of this kind reaches from its centre.
  double reachOf({required bool over, bool today = false}) => today
      ? this.today + todayRing / 2
      : (over ? this.over + overRing / 2 : under + underRing / 2);

  @override
  bool operator ==(Object other) =>
      other is StopSizes &&
      other.under == under &&
      other.underRing == underRing &&
      other.over == over &&
      other.overRing == overRing &&
      other.cross == cross &&
      other.crossStroke == crossStroke &&
      other.today == today &&
      other.todayRing == todayRing &&
      other.dash == dash;

  @override
  int get hashCode => Object.hash(
    under,
    underRing,
    over,
    overRing,
    cross,
    crossStroke,
    today,
    todayRing,
    dash,
  );
}

/// Reports' "Day by day" (spec §3.4): a chart in the platform grammar, each
/// day's Safe Spending as the thick tangerine line and what was spent as
/// stops, then a table of the latest days, newest first, each day a small
/// platform that opens that day ("Show all" lists every one).
///
/// Today's stop and its dashed link to yesterday are a layer of their own
/// ([todayKey]) so a new expense can move just that stop (spec §5 demo 5).
class DayByDay extends StatelessWidget {
  /// The layer holding today's stop and its dashed link.
  static const Key todayKey = ValueKey('dayByDayToday');

  /// The plot (the scaled 320 × 188 drawing).
  static const Key plotKey = ValueKey('dayByDayPlot');

  /// Each day to show, oldest first.
  final List<DayTarget> days;

  /// The engine's today; the day that equals it is in progress. A day
  /// outside [days] (a period that has ended) means no day is.
  final DateTime? today;

  final String currency;

  /// The budget these days are; a recorded expense in another budget is
  /// not said here (null: any).
  final String? budgetId;

  /// How many of the latest days the table lists before "Show all"; null
  /// lists them all.
  final int? tableLimit;

  /// Opens a day from its table row.
  final ValueChanged<DateTime>? onOpenDay;

  const DayByDay({
    super.key,
    required this.days,
    required this.today,
    required this.currency,
    this.budgetId,
    this.tableLimit = 7,
    this.onOpenDay,
  });

  static bool _sameDay(DateTime a, DateTime? b) =>
      b != null && a.year == b.year && a.month == b.month && a.day == b.day;

  /// [days] as the chart and the table show them; the one that equals
  /// [today] is in progress.
  static List<DayFigures> figuresOf(
    List<DayTarget> days, {
    required DateTime? today,
    required String currency,
  }) => [
    for (final d in days)
      DayFigures.of(d, currency: currency, isToday: _sameDay(d.date, today)),
  ];

  @override
  Widget build(BuildContext context) {
    final figures = figuresOf(days, today: today, currency: currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChartCard(days: figures, currency: currency),
        DayByDayList(
          days: figures,
          currency: currency,
          budgetId: budgetId,
          tableLimit: tableLimit,
          onOpenDay: onOpenDay,
        ),
      ],
    );
  }
}

/// What [DayByDay] lists under its chart: the note for an expense just
/// recorded today, the table's key and the table.
class DayByDayList extends StatelessWidget {
  final List<DayFigures> days;
  final String currency;
  final String? budgetId;
  final int? tableLimit;
  final ValueChanged<DateTime>? onOpenDay;

  const DayByDayList({
    super.key,
    required this.days,
    required this.currency,
    this.budgetId,
    this.tableLimit = 7,
    this.onOpenDay,
  });

  @override
  Widget build(BuildContext context) {
    final inProgress = days.where((d) => d.isToday).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (inProgress != null) ...[
          // "Dinner out ₹700 recorded. Today is ₹131.82 over …" once an
          // added expense lands in today (spec §5 demo 5).
          RecordedNote(
            figure: inProgress.spent,
            margin: const EdgeInsets.only(top: 8),
            budgetId: budgetId,
            currency: currency,
            message: (r) => _note(r.title, r.amount, inProgress),
            reference: _note('Dinner', 250, inProgress),
          ),
        ],
        const SizedBox(height: 12),
        const DayByDayTableKey(),
        const SizedBox(height: 6),
        DayByDayTable(
          days: days,
          currency: currency,
          limit: tableLimit,
          onOpenDay: onOpenDay,
        ),
      ],
    );
  }

  /// The note for [title] [amount] landing in [today]'s figures.
  String _note(String title, double amount, DayFigures today) {
    final money = AppMoney.format(amount, currency: currency);
    return ReportCopy.recordedNote(
      what: title.trim().isEmpty ? money : '${title.trim()} $money',
      target: AppMoney.format(
        today.shownTarget,
        currency: currency,
        floored: true,
      ),
      over: today.over
          ? AppMoney.format(-today.difference, currency: currency)
          : null,
      left: today.over
          ? null
          : AppMoney.format(
              today.difference,
              currency: currency,
              floored: true,
            ),
    );
  }
}

/// The colours the chart is drawn in.
class _ChartColors {
  final Color brand;
  final Color spent;
  final Color over;

  /// The card (`surface`): fill inside rings.
  final Color surface;

  /// The 2 dp ring around an under stop: `surface`, dark `bg` (spec §3.4).
  final Color stopRing;
  final Color hair;
  final Color muted;

  /// The line of the budget behind: the quiet `track` tone, 3:1 on the card
  /// in every palette. Its name is `muted`, as text.
  final Color behind;

  /// The line in front: `spent` where it stands well clear of [behind], ink
  /// in the dark palettes whose `spent` is a mid tone like the grey.
  final Color front;
  final double targetWidth;

  const _ChartColors({
    required this.brand,
    required this.spent,
    required this.over,
    required this.surface,
    required this.stopRing,
    required this.hair,
    required this.muted,
    required this.behind,
    required this.front,
    required this.targetWidth,
  });

  factory _ChartColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    final surface = theme.cardTheme.color ?? theme.colorScheme.surface;
    return _ChartColors(
      brand: line.brand,
      spent: line.spent,
      over: line.over,
      surface: surface,
      stopRing: dark ? theme.scaffoldBackgroundColor : surface,
      hair: line.hair,
      muted: theme.colorScheme.onSurfaceVariant,
      behind: line.track,
      front:
          Contrast.ratio(line.spent, surface) >
              Contrast.ratio(line.track, surface) * 1.5
          ? line.spent
          : theme.colorScheme.onSurface,
      // 6 dp, dark 5 (spec §3.4).
      targetWidth: dark ? 5 : 6,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _ChartColors &&
      other.brand == brand &&
      other.spent == spent &&
      other.over == over &&
      other.surface == surface &&
      other.stopRing == stopRing &&
      other.hair == hair &&
      other.muted == muted &&
      other.behind == behind &&
      other.front == front &&
      other.targetWidth == targetWidth;

  @override
  int get hashCode => Object.hash(
    brand,
    spent,
    over,
    surface,
    stopRing,
    hair,
    muted,
    behind,
    front,
    targetWidth,
  );
}

/// The chart card: `surface`, radius 16, padding 12 / 8 / 10; dark adds a
/// 1 dp `hair` border instead of a shadow (spec §1.4).
class _ChartCard extends StatelessWidget {
  final List<DayFigures> days;
  final String currency;

  const _ChartCard({required this.days, required this.currency});

  @override
  Widget build(BuildContext context) {
    final colors = _ChartColors.of(context);
    final finished = [
      for (final d in days)
        if (!d.isToday) d,
    ];
    final hasToday = days.any((d) => d.isToday);
    // At large text the labels in the plot would cover its marks: they
    // move under it, into the full key (the spec).
    final large = AppSizes.isLargeText(context);
    final largest = days.fold<double>(
      0,
      (m, d) => math.max(m, math.max(d.spent, d.shownTarget)),
    );
    final max = DayByDayScale.niceMax(largest);
    // Which days are shown: a change is another period, not a new figure.
    final period = days.isEmpty ? null : (days.first.date, days.length);
    // Fixed 13.5 dp: the table below repeats every value in text that
    // scales (spec §1.3, §6).
    final labelStyle = DayByDayScale.labelStyle(colors.muted);
    final moneyLabels = [
      for (final v in [0.0, max / 2, max])
        AppMoney.format(v, currency: currency),
    ];
    final widestLabel = moneyLabels
        .map((t) => DayByDayScale.labelWidth(t, labelStyle))
        .fold<double>(0, math.max);

    // Time runs right to left in a right-to-left language: the painters
    // mirror their geometry, never their glyphs.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final label = ReportCopy.chartLabel(
      overDays: [
        for (final d in finished)
          if (d.over) d.date,
      ],
      underDays: finished.where((d) => !d.over).length,
      todayInProgress: hasToday,
    );

    return _ChartFrame(
      colors: colors,
      label: label,
      legend: _Legend(colors: colors, showToday: hasToday, full: large),
      plot: (context, width) {
        final scale = width / DayByDayScale.width;
        final start = DayByDayScale.plotStart(
          widestLabel: widestLabel,
          scale: scale,
        );
        final stops = DayByDayScale.stops(
          count: days.length,
          scale: scale,
          start: start,
        );
        final drawing = Stack(
          fit: StackFit.expand,
          children: [
            // A new scale (today's spending passing the
            // top) or another period cross-fades the axis and
            // bars over 160 ms instead of jumping; today's
            // stop moves on its own layer.
            FadeSwap(
              swapKey: (max, period),
              child: CustomPaint(
                painter: _DayByDayPainter(
                  days: days,
                  max: max,
                  start: start,
                  stops: stops,
                  moneyLabels: moneyLabels,
                  colors: colors,
                  labelStyle: labelStyle,
                  axisLabel: ReportCopy.dayAxis([for (final d in days) d.date]),
                  rtl: rtl,
                ),
              ),
            ),
            if (hasToday)
              // Another period: today's stop fades in with
              // the new days rather than appearing.
              FadeOnChange(
                changeKey: period,
                child: _TodayLayer(
                  days: days,
                  max: max,
                  start: start,
                  stops: stops,
                  colors: colors,
                  rtl: rtl,
                ),
              ),
          ],
        );
        // The drawing sweeps in from the start edge once a
        // visit (300 ms lineOut, the lines drawing as they
        // go); its two labels fade in after what they name
        // (200 ms). Reduced motion: drawn at once.
        return ChartReveal(
          builder: (context, t, revealing) => Stack(
            fit: StackFit.expand,
            children: [
              ClipRect(
                clipper: _SweepClipper(
                  t: t,
                  rtl: rtl,
                  from: (start - 10) * scale,
                ),
                child: drawing,
              ),
              if (!large)
                AnimatedOpacity(
                  opacity: revealing ? 0 : 1,
                  duration: AppMotion.standard,
                  curve: AppMotion.lineOut,
                  child: _PlotLabels(
                    days: days,
                    max: max,
                    scale: scale,
                    stops: stops,
                    colors: colors,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The card a chart sits in: `surface`, radius 16 (dark: a 1 dp `hair`
/// border), the drawing at 320 × 188 scaled to its width, said as one
/// image, and the legend under it.
class _ChartFrame extends StatelessWidget {
  final _ChartColors colors;
  final String label;
  final Widget Function(BuildContext context, double width) plot;
  final Widget legend;

  const _ChartFrame({
    required this.colors,
    required this.label,
    required this.plot,
    required this.legend,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: dark ? Border.all(color: colors.hair) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              image: true,
              label: label,
              child: ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (context, constraints) => AspectRatio(
                    key: DayByDay.plotKey,
                    aspectRatio: DayByDayScale.width / DayByDayScale.height,
                    child: plot(context, constraints.maxWidth),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: legend,
            ),
          ],
        ),
      ),
    );
  }
}

/// The legend. With the plot's own labels ([_PlotLabels]) it keeps the two
/// stop shapes, [dot] Under · [crossed ring] Over; at large text ([full])
/// the labels move here: [tangerine bar] That day’s Safe Spending · Under ·
/// Over · [dashed ring] Today, so far.
class _Legend extends StatelessWidget {
  final _ChartColors colors;
  final bool showToday;
  final bool full;

  /// The grey line's name, when the plot doesn't carry it.
  final String? behind;

  const _Legend({
    required this.colors,
    required this.showToday,
    required this.full,
    this.behind,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: theme.colorScheme.onSurface,
    );
    Widget item(Widget mark, String text) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: mark),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: style)),
        ],
      ),
    );
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (full)
          item(
            Container(
              width: 18,
              height: 6,
              decoration: BoxDecoration(
                color: colors.brand,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            ReportCopy.legendTarget,
          ),
        item(
          const MoneyShape(kind: MoneyShapeKind.spent, size: 12),
          ReportCopy.legendUnder,
        ),
        item(
          const MoneyShape(kind: MoneyShapeKind.over, size: 15),
          ReportCopy.legendOver,
        ),
        if (showToday && full)
          item(
            SizedBox.square(
              dimension: 13,
              child: CustomPaint(
                painter: _DashedRingPainter(color: colors.spent),
              ),
            ),
            ReportCopy.legendToday,
          ),
        if (behind case final name?)
          item(
            Container(
              width: 18,
              height: 2,
              decoration: BoxDecoration(
                color: colors.behind,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            name,
          ),
      ],
    );
  }
}

/// Reveals the drawing from the start edge: everything before the days
/// (the money labels) at once, then the plot as [t] runs 0 → 1.
class _SweepClipper extends CustomClipper<Rect> {
  final double t;
  final bool rtl;

  /// Where the days begin, in dp from the start edge.
  final double from;

  const _SweepClipper({required this.t, required this.rtl, required this.from});

  @override
  Rect getClip(Size size) {
    if (t >= 1) return Offset.zero & size;
    final shown = from + (size.width - from) * t;
    return rtl
        ? Rect.fromLTWH(size.width - shown, 0, shown, size.height)
        : Rect.fromLTWH(0, 0, shown, size.height);
  }

  @override
  bool shouldReclip(_SweepClipper old) =>
      old.t != t || old.rtl != rtl || old.from != from;
}

/// The chart's two hard-to-read marks, named where they are (the spec):
/// "That day’s amount" just above the end of the thick line, "Today, so
/// far" beside today's dashed stop. Both end at the plot's end. Each moves
/// to the other side of its mark when there's no room or it would meet the
/// other. A `surface` plate behind each keeps the lines from running
/// through the words. Fixed 13.5 dp like the chart's other labels; at
/// large text the legend carries them instead.
class _PlotLabels extends StatelessWidget {
  final List<DayFigures> days;
  final double max;
  final double scale;
  final StopSizes stops;
  final _ChartColors colors;

  const _PlotLabels({
    required this.days,
    required this.max,
    required this.scale,
    required this.stops,
    required this.colors,
  });

  static const double _h = 15;
  static const double _gap = 5;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    final ink = Theme.of(context).colorScheme.onSurface;
    final style = DayByDayScale.labelStyle(ink);
    final last = days.last;
    final today = days.where((d) => d.isToday).firstOrNull;
    final floor = DayByDayScale.bottom * scale;
    final lineHalf = colors.targetWidth / 2;
    final targetY = DayByDayScale.y(last.shownTarget, max) * scale;

    // Today's stop over its line: its label goes above it and the line's
    // label below the line, so the two never meet.
    final todayOver = today != null && today.spent > today.shownTarget;
    var targetTop = todayOver
        ? targetY + lineHalf + _gap
        : targetY - lineHalf - _gap - _h;
    if (targetTop < 0) targetTop = targetY + lineHalf + _gap;
    if (targetTop + _h > floor) targetTop = targetY - lineHalf - _gap - _h;

    double? todayTop;
    if (today != null) {
      final y = DayByDayScale.y(today.spent, max) * scale;
      final r = stops.reachOf(over: false, today: true);
      final below = y + r + _gap;
      final above = y - r - _gap - _h;
      todayTop = todayOver || below + _h > floor ? above : below;
      if (todayTop < 0) todayTop = below;
    }

    Widget label(String text, double top, Key key) => PositionedDirectional(
      key: key,
      top: top,
      end: 4 * scale,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          child: Text(text, style: style, maxLines: 1, softWrap: false),
        ),
      ),
    );

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          label(
            ReportCopy.thatDaysAmount,
            targetTop,
            const Key('dayByDayTargetLabel'),
          ),
          if (todayTop != null)
            label(
              ReportCopy.legendToday,
              todayTop,
              const Key('dayByDayTodayLabel'),
            ),
        ],
      ),
    );
  }
}

/// A 2 dp dashed ring, the legend's "Today, so far".
class _DashedRingPainter extends CustomPainter {
  final Color color;

  const _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    _dashedCircle(
      canvas,
      size.center(Offset.zero),
      size.shortestSide / 2 - 1,
      paint,
      3,
      2.4,
    );
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) => old.color != color;
}

/// Draws the chart at the 320 × 188 reference scaled to its width: the
/// gridlines and their money labels, each day's target as the thick
/// `brand` line, what was spent on finished days as the thin `spent` line
/// with a stop per day (under a filled circle, over a crossed ring), the
/// day numbers and the axis name. Today's stop is [_TodayStopPainter]'s.
///
/// Labels are a fixed 13.5 dp, not scaled with the drawing or the text
/// size: the table repeats every value.
class _DayByDayPainter extends CustomPainter {
  final List<DayFigures> days;
  final double max;

  /// Where the days start ([DayByDayScale.plotStart]).
  final double start;
  final StopSizes stops;

  /// The gridlines' labels: ₹0, half, the top.
  final List<String> moneyLabels;
  final _ChartColors colors;
  final TextStyle labelStyle;
  final String axisLabel;

  /// Right to left: the first day at the right, the labels at the right
  /// edge (the drawing mirrors; the words don't).
  final bool rtl;

  const _DayByDayPainter({
    required this.days,
    required this.max,
    required this.start,
    required this.stops,
    required this.moneyLabels,
    required this.colors,
    required this.labelStyle,
    required this.axisLabel,
    this.rtl = false,
  });

  /// What this layer draws from [days]: every finished day, and only
  /// today's target (today's stop is the other layer's), so spending today
  /// repaints that layer alone.
  static List<Object> _drawn(List<DayFigures> days) => [
    for (final d in days) d.isToday ? (d.date, d.shownTarget) : d,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / DayByDayScale.width;
    final count = days.length;
    // An x from the start edge, mirrored right to left.
    double mx(double x) => rtl ? size.width - x : x;
    Offset at(int i, double v) => Offset(
      mx(DayByDayScale.x(i, count, start: start) * s),
      DayByDayScale.y(v, max) * s,
    );

    // Gridlines and their labels: ₹0, half, the top.
    final grid = Paint()
      ..color = colors.hair
      ..strokeWidth = 1;
    final values = [0.0, max / 2, max];
    for (var k = 0; k < values.length; k++) {
      final y = DayByDayScale.y(values[k], max) * s;
      canvas.drawLine(
        Offset(mx((start - 10) * s), y),
        Offset(mx(size.width), y),
        grid,
      );
      _text(
        canvas,
        moneyLabels[k],
        Offset(mx(0), (DayByDayScale.y(values[k], max) + 4) * s),
      );
    }
    if (count == 0) return;

    // Each day's target: the thick line, round caps and joins.
    final target = Paint()
      ..color = colors.brand
      ..style = PaintingStyle.stroke
      ..strokeWidth = colors.targetWidth * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (count == 1) {
      final p = at(0, days.single.shownTarget);
      canvas.drawLine(p.translate(-8 * s, 0), p.translate(8 * s, 0), target);
    } else {
      final path = Path();
      for (var i = 0; i < count; i++) {
        final p = at(i, days[i].shownTarget);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, target);
    }

    // What was spent on the finished days.
    final finished = [
      for (var i = 0; i < count; i++)
        if (!days[i].isToday) i,
    ];
    if (finished.length > 1) {
      final spentLine = Paint()
        ..color = colors.front
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * s
        ..strokeJoin = StrokeJoin.round;
      final path = Path();
      for (var k = 0; k < finished.length; k++) {
        final p = at(finished[k], days[finished[k]].spent);
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, spentLine);
    }

    for (final i in finished) {
      _stop(canvas, at(i, days[i].spent), days[i].over, stops, colors);
    }

    // Day numbers, then the axis name.
    final step = DayByDayScale.labelStep(count, start: start);
    for (var i = 0; i < count; i++) {
      // Every step-th day, and always the last; a stepped label too close
      // to the last one gives way to it.
      final last = i == count - 1;
      if (!last && (i % step != 0 || count - 1 - i < step)) continue;
      _text(
        canvas,
        '${days[i].date.day}',
        Offset(
          mx(DayByDayScale.x(i, count, start: start) * s),
          (DayByDayScale.height - 20) * s,
        ),
        center: true,
      );
    }
    _text(
      canvas,
      axisLabel,
      Offset(mx((start - 10) * s), (DayByDayScale.height - 1) * s),
      words: true,
    );
  }

  /// A stop at [stops]' sizes: under a filled `spent` circle with a ring,
  /// over a `surface` circle with an `over` ring and an X.
  static void _stop(
    Canvas canvas,
    Offset c,
    bool over,
    StopSizes stops,
    _ChartColors colors, {
    double opacity = 1,
  }) {
    Color faded(Color color) =>
        opacity >= 1 ? color : color.withValues(alpha: color.a * opacity);
    if (over) {
      canvas.drawCircle(c, stops.over, Paint()..color = faded(colors.surface));
      canvas.drawCircle(
        c,
        stops.over,
        Paint()
          ..color = faded(colors.over)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stops.overRing,
      );
      final cross = Paint()
        ..color = faded(colors.over)
        ..strokeWidth = stops.crossStroke
        ..strokeCap = StrokeCap.round;
      final x = stops.cross;
      canvas.drawLine(c.translate(-x, -x), c.translate(x, x), cross);
      canvas.drawLine(c.translate(x, -x), c.translate(-x, x), cross);
    } else {
      canvas.drawCircle(c, stops.under, Paint()..color = faded(colors.spent));
      canvas.drawCircle(
        c,
        stops.under,
        Paint()
          ..color = faded(colors.stopRing)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stops.underRing,
      );
    }
  }

  /// [_chartText] in the chart's label style.
  void _text(
    Canvas canvas,
    String text,
    Offset baseline, {
    bool center = false,
    bool words = false,
  }) => _chartText(
    canvas,
    text,
    baseline,
    style: labelStyle,
    rtl: rtl,
    center: center,
    words: words,
  );

  @override
  bool shouldRepaint(_DayByDayPainter old) =>
      !listEquals(_drawn(old.days), _drawn(days)) ||
      old.max != max ||
      old.start != start ||
      old.stops != stops ||
      !listEquals(old.moneyLabels, moneyLabels) ||
      old.colors != colors ||
      old.labelStyle != labelStyle ||
      old.axisLabel != axisLabel ||
      old.rtl != rtl;
}

/// [text] with its baseline at [baseline] (as SVG text sits), starting
/// at its x (ending there, right to left) or centred on it. Figures are
/// laid out left to right in every language; [words] follow the reading
/// direction.
void _chartText(
  Canvas canvas,
  String text,
  Offset baseline, {
  required TextStyle style,
  required bool rtl,
  bool center = false,
  bool words = false,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: rtl && words ? TextDirection.rtl : TextDirection.ltr,
    textScaler: TextScaler.noScaling,
  )..layout();
  final ascent = painter.computeDistanceToActualBaseline(
    TextBaseline.alphabetic,
  );
  painter.paint(
    canvas,
    Offset(
      center
          ? baseline.dx - painter.width / 2
          : (rtl ? baseline.dx - painter.width : baseline.dx),
      baseline.dy - ascent,
    ),
  );
  painter.dispose();
}

/// What today's layer draws now, for tests.
@visibleForTesting
abstract interface class TodayStopView {
  /// Where today's stop is drawn now, in dp from the plot's top.
  double drawnCenterY(Size size);

  /// Where it is going.
  double targetCenterY(Size size);

  /// The old link's and the new link's opacity now.
  (double, double) get linkOpacities;
}

/// Today's layer (spec §5 demo 5): when today's spending changes, the stop
/// moves from its old height to its new one (200 ms on [AppMotion.lineOut])
/// and takes the `over` stroke at once; its dashed link to yesterday
/// cross-fades from the old copy to the new (160 ms). One controller, at
/// paint time. A change in the days themselves (a new day, another
/// period) or reduced motion jumps.
class _TodayLayer extends StatefulWidget {
  final List<DayFigures> days;

  /// How many days the axis has when it runs past [days].
  final int? axisDays;
  final double max;
  final double start;
  final StopSizes stops;
  final _ChartColors colors;
  final bool rtl;

  const _TodayLayer({
    required this.days,
    this.axisDays,
    required this.max,
    required this.start,
    required this.stops,
    required this.colors,
    this.rtl = false,
  });

  @override
  State<_TodayLayer> createState() => _TodayLayerState();
}

class _TodayLayerState extends State<_TodayLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _TodayStopPainter.move,
    value: 1,
  );

  /// The layer as it was when the change began; null at rest.
  ({List<DayFigures> days, double max, double centreSpent})? _from;

  @override
  void didUpdateWidget(_TodayLayer old) {
    super.didUpdateWidget(old);
    if (listEquals(old.days, widget.days) && old.max == widget.max) return;
    final i = widget.days.indexWhere((d) => d.isToday);
    final sameDays =
        i >= 0 &&
        old.days.length == widget.days.length &&
        old.days[i].isToday &&
        old.days[i].date == widget.days[i].date &&
        old.axisDays == widget.axisDays &&
        old.start == widget.start &&
        old.stops == widget.stops;
    if (!sameDays || AppMotion.isReduced(context)) {
      _from = null;
      _c.value = 1;
      return;
    }
    // From the stop as drawn now (mid-move included), in money at the old
    // scale.
    final current = _TodayStopPainter._drawnSpent(
      old.days[i].spent,
      old.max,
      _from,
      _c.value,
    );
    _from = (days: old.days, max: old.max, centreSpent: current);
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  // Its own layer: the stop's move repaints nothing else of the chart.
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      key: DayByDay.todayKey,
      painter: _TodayStopPainter(
        days: widget.days,
        axisDays: widget.axisDays,
        max: widget.max,
        start: widget.start,
        stops: widget.stops,
        colors: widget.colors,
        rtl: widget.rtl,
        from: _from,
        motion: _c,
      ),
    ),
  );
}

/// Today's stop and the dashed link from yesterday's, in a layer of their
/// own: a dashed (3 3) ring r 6.5 in `spent`, `over` once today is over,
/// and a dashed (3 4) 2.5 dp line from yesterday's stop. Mid-change
/// ([from], [motion]) the stop sits between its old and new heights and
/// both links are drawn, cross-fading.
class _TodayStopPainter extends CustomPainter implements TodayStopView {
  /// The stop's move, and the links' cross-fade.
  static const Duration move = Duration(milliseconds: 200);
  static const double _moveMs = 200;
  static const double _fadeMs = 160;

  final List<DayFigures> days;
  final int? axisDays;
  final double max;
  final double start;
  final StopSizes stops;
  final _ChartColors colors;

  /// Right to left: x mirrored, as [_DayByDayPainter] draws the days.
  final bool rtl;
  final ({List<DayFigures> days, double max, double centreSpent})? from;
  final Animation<double>? motion;

  _TodayStopPainter({
    required this.days,
    this.axisDays,
    required this.max,
    required this.start,
    required this.stops,
    required this.colors,
    this.rtl = false,
    this.from,
    this.motion,
  }) : super(repaint: motion);

  double get _ms => (motion?.value ?? 1) * _moveMs;
  bool get _moving => from != null && (motion?.value ?? 1) < 1;

  static double _unit(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  /// The stop's height in reference units at [t] of the move, from
  /// [from]'s (old-scale) height to [spent] at [max].
  static double _y(
    double spent,
    double max,
    ({List<DayFigures> days, double max, double centreSpent})? from,
    double t,
  ) {
    final y1 = DayByDayScale.y(spent, max);
    if (from == null || t >= 1) return y1;
    final y0 = DayByDayScale.y(from.centreSpent, from.max);
    return y0 + (y1 - y0) * AppMotion.lineOut.transform(_unit(t));
  }

  /// The stop as drawn at [t], in money at [max]'s scale, for a change that
  /// arrives mid-move.
  static double _drawnSpent(
    double spent,
    double max,
    ({List<DayFigures> days, double max, double centreSpent})? from,
    double t,
  ) {
    final y = _y(spent, max, from, t);
    return (DayByDayScale.bottom - y) *
        max /
        (DayByDayScale.bottom - DayByDayScale.top);
  }

  int get _today => days.indexWhere((d) => d.isToday);

  @override
  double drawnCenterY(Size size) {
    final i = _today;
    final s = size.width / DayByDayScale.width;
    return _y(days[i].spent, max, from, _moving ? _ms / _moveMs : 1) * s;
  }

  @override
  double targetCenterY(Size size) =>
      DayByDayScale.y(days[_today].spent, max) *
      size.width /
      DayByDayScale.width;

  @override
  (double, double) get linkOpacities {
    if (!_moving) return (0, 1);
    final t = _unit(_ms / _fadeMs);
    return (1 - AppMotion.lineIn.transform(t), AppMotion.lineOut.transform(t));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final i = _today;
    if (i < 0) return;
    final s = size.width / DayByDayScale.width;
    final count = axisDays ?? days.length;
    final today = days[i];
    double mx(double x) => rtl ? size.width - x : x;
    final x = mx(DayByDayScale.x(i, count, start: start) * s);
    final target = Offset(x, DayByDayScale.y(today.spent, max) * s);
    final c = Offset(x, drawnCenterY(size));
    if (i > 0) {
      final (oldO, newO) = linkOpacities;
      final f = from;
      if (oldO > 0 && f != null) {
        final before = f.days[i - 1];
        _link(
          canvas,
          Offset(
            mx(DayByDayScale.x(i - 1, count, start: start) * s),
            DayByDayScale.y(before.spent, f.max) * s,
          ),
          Offset(x, DayByDayScale.y(f.centreSpent, f.max) * s),
          before.over,
          s,
          oldO,
        );
      }
      if (newO > 0) {
        final before = days[i - 1];
        _link(
          canvas,
          Offset(
            mx(DayByDayScale.x(i - 1, count, start: start) * s),
            DayByDayScale.y(before.spent, max) * s,
          ),
          target,
          before.over,
          s,
          newO,
        );
      }
    }
    canvas.drawCircle(c, stops.today, Paint()..color = colors.surface);
    _dashedCircle(
      canvas,
      c,
      stops.today,
      Paint()
        ..color = today.over ? colors.over : colors.spent
        ..style = PaintingStyle.stroke
        ..strokeWidth = stops.todayRing,
      stops.dash,
      stops.dash,
    );
  }

  /// The dashed link from yesterday's stop at [from] to today's at [to]:
  /// it starts at the edge of yesterday's stop, which sits below this
  /// layer, and ends at the edge of today's ring.
  void _link(
    Canvas canvas,
    Offset from,
    Offset to,
    bool beforeOver,
    double s,
    double opacity,
  ) {
    final d = to - from;
    final length = d.distance;
    if (length <= 0) return;
    final unit = d / length;
    final begin = from + unit * (stops.reachOf(over: beforeOver) + 1);
    final end = to - unit * stops.reachOf(over: false, today: true);
    if ((end - begin).distance > 0 &&
        (end - from).distance > (begin - from).distance) {
      _dashedLine(
        canvas,
        begin,
        end,
        Paint()
          ..color = opacity >= 1
              ? colors.spent
              : colors.spent.withValues(alpha: colors.spent.a * opacity)
          ..strokeWidth = 2.5 * s,
        3 * s,
        4 * s,
      );
    }
  }

  @override
  bool shouldRepaint(_TodayStopPainter old) =>
      !listEquals(old.days, days) ||
      old.axisDays != axisDays ||
      old.max != max ||
      old.start != start ||
      old.stops != stops ||
      old.colors != colors ||
      old.rtl != rtl ||
      old.from != from ||
      old.motion != motion;
}

void _dashedLine(
  Canvas canvas,
  Offset a,
  Offset b,
  Paint paint,
  double on,
  double off,
) {
  final d = b - a;
  final length = d.distance;
  if (length == 0) return;
  final unit = d / length;
  var t = 0.0;
  while (t < length) {
    final end = math.min(t + on, length);
    canvas.drawLine(a + unit * t, a + unit * end, paint);
    t = end + off;
  }
}

void _dashedCircle(
  Canvas canvas,
  Offset center,
  double r,
  Paint paint,
  double on,
  double off,
) {
  if (r <= 0) return;
  final rect = Rect.fromCircle(center: center, radius: r);
  final circumference = 2 * math.pi * r;
  var t = 0.0;
  // Starts at the top, as an SVG circle's dashes start at 3 o'clock
  // rotated; either reads the same at this size.
  while (t < circumference) {
    final end = math.min(t + on, circumference);
    canvas.drawArc(rect, -math.pi / 2 + t / r, (end - t) / r, false, paint);
    t = end + off;
  }
}
