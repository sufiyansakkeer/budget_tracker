import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_money.dart';
import '../../domain/entities/category_comparison.dart';
import '../../domain/entities/report_data.dart';
import 'report_copy.dart';
import 'report_section.dart';

/// The change against the stretch compared with, read from the comparison
/// the report already carries (`ReportData.categoryComparison`: every
/// category in either stretch). That stretch is as long as this one and
/// ends the day before it starts; for "This budget" it is the same number
/// of days at the start of the previous budget (`ReportData.previousStart`
/// … `previousEnd`). Nothing new is worked out: the totals are the sums of
/// those per-category amounts.
class ReportChangeFigures {
  /// "1 – 9 Nov".
  final String previous;

  /// This period − the one before.
  final double difference;

  /// Each category's change, this period − the one before, by id.
  final Map<String, double> byCategory;

  /// The categories that fell and rose the most (null when none did).
  final CategoryComparison? fell;
  final CategoryComparison? rose;

  const ReportChangeFigures._({
    required this.previous,
    required this.difference,
    required this.byCategory,
    required this.fell,
    required this.rose,
  });

  /// Null when nothing was spent in the stretch before: there is nothing
  /// to compare with (the report's trend says so too).
  static ReportChangeFigures? of(ReportData data) {
    if (!data.trend.hasPreviousPeriod || data.categoryComparison.isEmpty) {
      return null;
    }
    // A whole previous budget is named ("October"); part of one, or the
    // days before, by its dates ("1 – 9 Nov").
    final previous =
        data.comparisonName ??
        ReportCopy.span(data.previousStart, data.previousEnd);
    var current = 0.0;
    var before = 0.0;
    CategoryComparison? fell;
    CategoryComparison? rose;
    for (final c in data.categoryComparison) {
      current += c.currentAmount;
      before += c.previousAmount;
      if (c.difference < 0 &&
          (fell == null || c.difference < fell.difference)) {
        fell = c;
      }
      if (c.difference > 0 &&
          (rose == null || c.difference > rose.difference)) {
        rose = c;
      }
    }
    return ReportChangeFigures._(
      previous: previous,
      difference: current - before,
      byCategory: {
        for (final c in data.categoryComparison) c.categoryId: c.difference,
      },
      fell: fell,
      rose: rose,
    );
  }
}

/// The average the headline states: the engine's (its forecast's average
/// over the finished days) when the report is the running budget's own,
/// otherwise the report's (over every day of the range).
typedef HeadlineAverage = ({double amount, int finishedDays});

/// Reports' headline (spec §3.4, item 3): "₹6,000 spent, 1 – 9 Dec";
/// "Daily average ₹712.50 over 8 finished days."; "21 expenses in
/// December."; then what changed against the stretch before.
class ReportHeadline extends StatelessWidget {
  final ReportData data;
  final String currency;

  /// Today, to say whether the report's own average counts it.
  final DateTime today;

  /// The budget the report covers ("in December").
  final String? budgetName;

  /// The engine's average over the finished days, when it applies; null
  /// uses the report's own average.
  final HeadlineAverage? average;

  const ReportHeadline({
    super.key,
    required this.data,
    required this.currency,
    required this.today,
    this.budgetName,
    this.average,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final dark = theme.brightness == Brightness.dark;
    final overview = data.overview;
    final range = data.range;

    final h = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: -0.3,
      color: ink,
    );
    // 30 / 800 at 90 % width, tracking −0.03 em.
    final total = AppTypography.figureAt(
      type.moneyDisplay,
      size: 30,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -0.9, height: 1.1);
    final meta = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: dark ? 1.5 : 1.45,
      letterSpacing: dark ? 0.09 : 0,
      color: muted,
    );
    final metaFigure = AppTypography.figureAt(
      type.moneyBody,
      size: 15,
      weight: FontWeight.w700,
    ).copyWith(color: ink, height: meta.height);

    final engine = average;
    final days = range.dayCount;
    final withToday = !range.end.isBefore(today.dateOnly);
    final change = ReportChangeFigures.of(data);

    Widget measure(Widget child) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 34 * 15),
      child: child,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _spoken(
          _figureSpan(
            ReportCopy.spentIn(ReportCopy.slot(0), range.start, range.end),
            AppMoney.format(overview.totalSpending, currency: currency),
            total,
          ),
          style: h,
        ),
        const SizedBox(height: 4),
        measure(
          _spoken(
            _figureSpan(
              ReportCopy.average(
                ReportCopy.slot(0),
                finishedDays: engine?.finishedDays,
                days: days,
                withToday: withToday,
              ),
              AppMoney.format(
                engine?.amount ?? overview.averageDailySpending,
                currency: currency,
              ),
              metaFigure,
            ),
            style: meta,
          ),
        ),
        const SizedBox(height: 4),
        measure(
          Text(
            ReportCopy.expensesIn(overview.totalTransactions, budgetName),
            style: meta,
          ),
        ),
        if (change != null) ...[
          const SizedBox(height: 10),
          measure(ReportChangeLine(change: change, currency: currency)),
        ],
      ],
    );
  }
}

/// "[arrow] **₹780 less than 22 – 30 Nov.** Shopping fell the most, ₹360
/// less. Health rose the most, ₹130 more." With [fellOnly], only the
/// category that fell the most follows (a running budget's summary).
class ReportChangeLine extends StatelessWidget {
  final ReportChangeFigures change;
  final String currency;
  final bool fellOnly;

  const ReportChangeLine({
    super.key,
    required this.change,
    required this.currency,
    this.fellOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final dark = theme.brightness == Brightness.dark;
    String money(double v) => AppMoney.format(v.abs(), currency: currency);
    final difference = money(change.difference);
    final same = difference == money(0);
    final less = change.difference < 0;
    final fell = change.fell;
    final rose = change.rose;
    final copy = ReportCopy.change(
      difference: difference,
      less: less,
      same: same,
      previous: change.previous,
      fell: fell == null
          ? null
          : (name: fell.categoryName, amount: money(fell.difference)),
      rose: rose == null || (fellOnly && fell != null)
          ? null
          : (name: rose.categoryName, amount: money(rose.difference)),
    );
    final style = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: dark ? 1.5 : 1.45,
      color: ink,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ExcludeSemantics(
            child: ReportTrendIcon(
              same
                  ? Icons.east_rounded
                  : (less
                        ? Icons.south_east_rounded
                        : Icons.north_east_rounded),
              size: 18,
              color: ink,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _spoken(
            TextSpan(
              children: [
                TextSpan(
                  text: copy.lead,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (copy.rest.isNotEmpty) TextSpan(text: ' ${copy.rest}'),
              ],
            ),
            style: style,
          ),
        ),
      ],
    );
  }
}

/// The forecast section (spec §3.4, a running budget): "About ₹3,425 free on 30 Dec"
/// and "Forecast, a guide only. …". Every figure is the engine's forecast
/// (its margin at the period's end and its average over the finished
/// days); it never changes today's amount.
class ReportForecast extends StatelessWidget {
  /// Free-to-spend money left at the period's end at this pace; below 0
  /// reads "short".
  final double margin;

  /// The average a day it assumes.
  final double average;
  final DateTime endDate;
  final String currency;

  const ReportForecast({
    super.key,
    required this.margin,
    required this.average,
    required this.endDate,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final type = context.appTypography;
    final title = ReportSection.titleStyle(context);
    final figure = AppTypography.figureAt(
      type.moneyTitle,
      size: 20,
      weight: FontWeight.w700,
    ).copyWith(color: title.color, height: title.height);
    final note = ReportCopy.forecastNote(
      AppMoney.format(average, currency: currency),
    );
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: _spoken(
              _figureSpan(
                ReportCopy.about(
                  ReportCopy.slot(0),
                  endDate,
                  short: margin < 0,
                ),
                AppMoney.format(margin.abs(), currency: currency),
                figure,
              ),
              style: title,
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ReportSection.measure),
            child: Text(
              note,
              semanticsLabel: CurrencyFormatter.speechLabel(note),
              style: ReportSection.subtitleStyle(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// [marked] (a sentence holding `ReportCopy.slot(0)`) with [figure] in its
/// place, drawn in [style].
TextSpan _figureSpan(String marked, String figure, TextStyle style) => TextSpan(
  children: [
    for (final part in ReportCopy.figureParts(marked))
      part.figure == null
          ? TextSpan(text: part.text)
          : TextSpan(text: figure, style: style),
  ],
);

/// A trend arrow (south-east for less, north-east for more, east for the
/// same). Time runs right to left in a right-to-left language, so there it
/// is mirrored: an arrow is a shape, not a glyph.
class ReportTrendIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;

  const ReportTrendIcon(
    this.icon, {
    super.key,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final child = Icon(icon, size: size, color: color);
    return Directionality.of(context) == TextDirection.rtl
        ? Transform.flip(flipX: true, child: child)
        : child;
  }
}

/// [span] as shown, said with each new currency sign read as its code
/// ("OMR 15.750", [CurrencyFormatter.speechLabel]): speech engines skip
/// the signs. Text without one keeps its own semantics.
Text _spoken(TextSpan span, {required TextStyle style}) => Text.rich(
  span,
  semanticsLabel: CurrencyFormatter.speechLabel(span.toPlainText()),
  style: style,
);
