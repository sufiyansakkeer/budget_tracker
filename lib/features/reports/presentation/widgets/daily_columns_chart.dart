import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../domain/entities/daily_spending_point.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import 'report_copy.dart';

/// One column per day with a dashed line at the daily average, labelled
/// on the line itself, "Average ₹753.33" (the spec; at large text the
/// label moves under the chart as "Average ₹753.33 a day"). Tapping a
/// column (anywhere in its full height) names the day and its total under
/// the chart (rather than in a floating tooltip), so it reads with large
/// text too; a screen reader steps through the days by swiping up or down.
///
/// Columns are real totals: nothing is smoothed or interpolated.
///
/// In a right-to-left language time runs right to left: the first day is
/// the right-most column and the amount axis sits on the right. fl_chart
/// has no direction of its own, so the columns are given in reverse (each
/// keeps its day's index as its `x`) and the axis moves to `rightTitles`.
class DailyColumnsChart extends StatefulWidget {
  final List<DailySpendingPoint> points;
  final double average;
  final String currency;

  const DailyColumnsChart({
    super.key,
    required this.points,
    required this.average,
    required this.currency,
  });

  @override
  State<DailyColumnsChart> createState() => _DailyColumnsChartState();
}

class _DailyColumnsChartState extends State<DailyColumnsChart> {
  int? _selected;

  /// Width reserved for the amount axis, at the start side.
  static const double _leftAxis = 40;

  /// Height reserved for the day labels, under the columns.
  static const double _dayAxis = 24;

  @override
  void didUpdateWidget(covariant DailyColumnsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A chosen day belongs to its range: another period starts with none
    // chosen, rather than the same column of different dates (UX-091). A
    // refresh of the same days keeps it.
    if (_selected != null &&
        (_selected! >= widget.points.length ||
            !_sameDays(oldWidget.points, widget.points))) {
      _selected = null;
    }
  }

  static bool _sameDays(
    List<DailySpendingPoint> a,
    List<DailySpendingPoint> b,
  ) =>
      a.length == b.length &&
      (a.isEmpty ||
          (a.first.date == b.first.date && a.last.date == b.last.date));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final points = widget.points;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    String money(double v) => AppMoney.format(v, currency: widget.currency);
    // At large text the line's label would cover the columns: it moves
    // under the chart instead.
    final large = AppSizes.isLargeText(context);

    DailySpendingPoint? top;
    for (final p in points) {
      if (top == null || p.amount > top.amount) top = p;
    }
    final maxY = math.max(top?.amount ?? 0, widget.average);
    final selected = _selected == null ? null : points[_selected!];
    final n = points.length;
    final barWidth = n <= 7
        ? 18.0
        : n <= 14
        ? 12.0
        : n <= 31
        ? 6.0
        : 4.0;
    // Label every few days so the axis never crowds, fewer at large text.
    final perAxis = math.max(
      2,
      (6 / MediaQuery.textScalerOf(context).scale(1)).floor(),
    );
    final step = math.max(1, (n / perAxis).ceil());
    final chartMaxY = maxY <= 0 ? 1.0 : maxY * 1.15;

    /// A day number, with its month where the month changes ("28", "1 Oct").
    String dayLabel(int i) {
      final date = points[i].date;
      if (n <= 7) return AppDates.weekdayShort(date);
      final newMonth = i < step || points[i - step].date.month != date.month;
      return newMonth ? AppDates.dayMonth(date) : '${date.day}';
    }

    String dayValue(int i) => CurrencyFormatter.forSpeech(
      '${AppDates.weekdayMonth(points[i].date)}'
      '${L10n.current.commonListSeparator}${money(points[i].amount)}',
    );

    final caption = selected != null
        ? '${AppDates.weekdayMonth(selected.date)} · ${money(selected.amount)}'
        : top == null || top.amount <= 0
        ? ReportCopy.noSpendingYet
        : ReportCopy.highest(
            AppDates.weekdayMonth(top.date),
            money(top.amount),
          );

    // The amount axis, at the start side.
    final amountAxis = AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: _leftAxis,
        getTitlesWidget: (value, meta) {
          if (value == meta.max || value == 0) {
            return const SizedBox.shrink();
          }
          return Text(
            NumberFormat.compact().format(value),
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          );
        },
      ),
    );
    const noTitles = AxisTitles(sideTitles: SideTitles(showTitles: false));
    final groups = [
      for (var i = 0; i < n; i++)
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: points[i].amount,
              width: barWidth,
              // Spent is navy (R-05); columns not chosen stay at 3:1
              // (UX-070).
              color: _selected == null || _selected == i
                  ? context.line.spent
                  : scheme.onSurfaceVariant,
              // Invisible; makes the full height tappable.
              backDrawRodData: BackgroundBarChartRodData(toY: chartMaxY),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.xxs),
              ),
            ),
          ],
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: CurrencyFormatter.forSpeech(
            ReportCopy.dailySpending(
              n,
              money(widget.average),
              highest: top != null && top.amount > 0
                  ? (
                      date: AppDates.weekdayMonth(top.date),
                      amount: money(top.amount),
                    )
                  : null,
            ),
          ),
          value: n == 0
              ? null
              : _selected == null
              ? ReportCopy.noDayChosen
              : dayValue(_selected!),
          increasedValue: n == 0
              ? null
              : dayValue(
                  _selected == null ? 0 : math.min(_selected! + 1, n - 1),
                ),
          decreasedValue: n == 0
              ? null
              : dayValue(
                  _selected == null ? n - 1 : math.max(_selected! - 1, 0),
                ),
          onIncrease: n == 0
              ? null
              : () => setState(
                  () => _selected = _selected == null
                      ? 0
                      : math.min(_selected! + 1, n - 1),
                ),
          onDecrease: n == 0
              ? null
              : () => setState(
                  () => _selected = _selected == null
                      ? n - 1
                      : math.max(_selected! - 1, 0),
                ),
          excludeSemantics: true,
          child: SizedBox(
            height: AppSizes.chartHeight,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // The whole slot around a column answers a tap, not only
                // its 4–18 px rod (fl_chart's default).
                final slot = n == 0
                    ? 0.0
                    : (constraints.maxWidth - _leftAxis) / n;
                final reach = math.max(4.0, (slot - barWidth) / 2);
                // The columns rise from the axis once (never a height
                // tween); a new period's columns are drawn at their heights.
                return _ColumnsRise(
                  startAxis: _leftAxis,
                  bottomAxis: _dayAxis,
                  child: BarChart(
                    duration: Duration.zero,
                    BarChartData(
                      alignment: BarChartAlignment.spaceBetween,
                      maxY: chartMaxY,
                      barTouchData: BarTouchData(
                        handleBuiltInTouches: false,
                        allowTouchBarBackDraw: true,
                        touchExtraThreshold: EdgeInsets.symmetric(
                          horizontal: reach,
                        ),
                        touchCallback: (event, response) {
                          if (event is! FlTapUpEvent) return;
                          // The group's x is its day's index, in either
                          // direction.
                          final index = response?.spot?.touchedBarGroup.x;
                          if (index != null && index != _selected) {
                            AppHaptics.selection();
                          }
                          setState(
                            () => _selected = index == _selected ? null : index,
                          );
                        },
                      ),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          if (widget.average > 0)
                            HorizontalLine(
                              y: widget.average,
                              color: scheme.onSurfaceVariant,
                              strokeWidth: 1,
                              dashArray: const [4, 4],
                              label: HorizontalLineLabel(
                                show: !large,
                                alignment: rtl
                                    ? Alignment.topLeft
                                    : Alignment.topRight,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                                labelResolver: (_) => ReportCopy.averageLabel(
                                  money(widget.average),
                                ),
                              ),
                            ),
                        ],
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(
                        show: true,
                        border: Border(
                          bottom: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: rtl ? noTitles : amountAxis,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: _dayAxis,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= n || i % step != 0) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.xs,
                                ),
                                child: Text(
                                  dayLabel(i),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: rtl ? amountAxis : noTitles,
                      ),
                      // Right to left: the first day at the right.
                      barGroups: rtl ? groups.reversed.toList() : groups,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: selected != null,
          child: Text(caption, style: muted),
        ),
        if (widget.average > 0 && large)
          Padding(
            key: const Key('columnsAverageKey'),
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: SizedBox(
                    width: 18,
                    height: 2,
                    child: CustomPaint(
                      painter: _DashPainter(scheme.onSurfaceVariant),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    ReportCopy.averageADay(money(widget.average)),
                    style: muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The key's swatch for the average: a 4-on, 4-off dash, as on the chart.
class _DashPainter extends CustomPainter {
  final Color color;

  const _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 4, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Uncovers the plot in [child] from its axis up, once (200 ms ease-out),
/// on first view only: the columns rise while the day labels under them
/// ([bottomAxis] high) and the amounts beside them ([startAxis] wide) stand
/// still. A clip read at paint time, so nothing is stretched or rebuilt.
/// Reduced motion shows it in place.
class _ColumnsRise extends StatefulWidget {
  final double startAxis;
  final double bottomAxis;
  final Widget child;

  const _ColumnsRise({
    required this.startAxis,
    required this.bottomAxis,
    required this.child,
  });

  @override
  State<_ColumnsRise> createState() => _ColumnsRiseState();
}

class _ColumnsRiseState extends State<_ColumnsRise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.isReduced(context)) {
      _rise.value = 1;
    } else {
      _rise.forward();
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _PlotClipper(
      _rise,
      startAxis: widget.startAxis,
      bottomAxis: widget.bottomAxis,
      rtl: Directionality.of(context) == TextDirection.rtl,
    ),
    clipBehavior: Clip.hardEdge,
    child: widget.child,
  );
}

class _PlotClipper extends CustomClipper<Path> {
  final Animation<double> rise;
  final double startAxis;
  final double bottomAxis;
  final bool rtl;

  _PlotClipper(
    this.rise, {
    required this.startAxis,
    required this.bottomAxis,
    required this.rtl,
  }) : super(reclip: rise);

  /// Room for labels drawn a little past the chart's edges.
  static const double _around = 100;

  @override
  Path getClip(Size size) {
    final all = (Offset.zero & size).inflate(_around);
    if (rise.isCompleted) return Path()..addRect(all);
    final axis = size.height - bottomAxis;
    final top = axis * (1 - AppMotion.lineOut.transform(rise.value));
    final start = rtl ? size.width - startAxis : startAxis;
    return Path()
      ..addRect(Rect.fromLTRB(all.left, axis, all.right, all.bottom))
      ..addRect(
        rtl
            ? Rect.fromLTRB(start, all.top, all.right, axis)
            : Rect.fromLTRB(all.left, all.top, start, axis),
      )
      ..addRect(
        rtl
            ? Rect.fromLTRB(all.left, top, start, axis)
            : Rect.fromLTRB(start, top, all.right, axis),
      );
  }

  @override
  bool shouldReclip(_PlotClipper old) =>
      old.rise != rise ||
      old.startAxis != startAxis ||
      old.bottomAxis != bottomAxis ||
      old.rtl != rtl;
}
