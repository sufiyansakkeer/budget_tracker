import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import 'day_figures.dart';
import 'mini_platform.dart';
import 'report_copy.dart';

/// The table under the chart (spec §3.4): "Day | Spent of that day’s
/// amount | Result", newest first, each day a [MiniPlatform] above "₹300 of
/// ₹868.18", and the result ("₹568.18 left", "[check] ₹285.21 under",
/// "[warning] ₹93.34 over").
///
/// Each row is keyed by its date (`dayRow_2026-12-09`) and its cells are
/// separate widgets, so today's cells can cross-fade when it changes.
class DayByDayTable extends StatelessWidget {
  final List<DayFigures> days;
  final String currency;

  const DayByDayTable({super.key, required this.days, required this.currency});

  @override
  Widget build(BuildContext context) {
    // Stacked from 150 % text (spec §6), or on a row too narrow for the
    // day, an 80 dp platform and the result side by side.
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    return LayoutBuilder(
      builder: (context, constraints) =>
          _build(context, stacked: stacked || constraints.maxWidth < 260),
    );
  }

  Widget _build(BuildContext context, {required bool stacked}) {
    final theme = Theme.of(context);
    final hair = context.line.hair;
    final header = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final border = Border(bottom: BorderSide(color: hair));
    return Semantics(
      role: SemanticsRole.table,
      container: true,
      explicitChildNodes: true,
      label: ReportCopy.tableLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: hair)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              role: SemanticsRole.row,
              container: true,
              explicitChildNodes: true,
              child: DecoratedBox(
                decoration: BoxDecoration(border: border),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _cell(
                        stacked ? null : 58,
                        Text(ReportCopy.tableDay, style: header),
                        header: true,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _cell(
                          null,
                          Text(ReportCopy.tableSpentOf, style: header),
                          header: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _cell(
                        null,
                        Text(
                          ReportCopy.tableResult,
                          style: header,
                          textAlign: TextAlign.end,
                        ),
                        header: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            for (final day in days.reversed)
              DecoratedBox(
                key: ValueKey('dayRow_${_iso(day.date)}'),
                decoration: BoxDecoration(border: border),
                child: _DayRow(day: day, currency: currency, stacked: stacked),
              ),
          ],
        ),
      ),
    );
  }

  static Widget _cell(double? width, Widget child, {bool header = false}) {
    final cell = Semantics(
      role: header ? SemanticsRole.columnHeader : SemanticsRole.cell,
      container: true,
      child: child,
    );
    return width == null ? cell : SizedBox(width: width, child: cell);
  }

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

class _DayRow extends StatelessWidget {
  final DayFigures day;
  final String currency;

  /// At 150 % text and more the cells stack: the day and its result on one
  /// line (wrapping if they must), the platform and amounts under them.
  final bool stacked;

  const _DayRow({
    required this.day,
    required this.currency,
    required this.stacked,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;

    final dayText = Text(
      ReportCopy.rowDay(day.date),
      style: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontFamilyFallback: AppTypography.fontFamilyFallback,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: ink,
      ),
      softWrap: false,
    );

    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.3,
      color: ink,
    );
    final figure = AppTypography.figureAt(
      type.moneyBody,
      size: 14,
      weight: FontWeight.w500,
    ).copyWith(color: ink, height: 1.3, letterSpacing: 0);
    final amountsSpan = TextSpan(
      children: [
        TextSpan(
          text: AppMoney.format(day.spent, currency: currency),
          style: figure,
        ),
        const TextSpan(text: ReportCopy.of),
        TextSpan(
          text: AppMoney.format(
            day.shownTarget,
            currency: currency,
            floored: true,
          ),
          style: figure,
        ),
      ],
    );
    final amounts = Text.rich(
      amountsSpan,
      semanticsLabel: CurrencyFormatter.speechLabel(amountsSpan.toPlainText()),
      style: words,
    );

    final over = day.over;
    final tone = over ? line.over : ink;
    final amount = over
        ? AppMoney.format(-day.difference, currency: currency)
        : AppMoney.format(day.difference, currency: currency, floored: true);
    final word = over
        ? ReportCopy.over
        : (day.isToday ? ReportCopy.left : ReportCopy.under);
    final icon = over
        ? Icons.error_rounded
        : (day.isToday ? null : Icons.check_rounded);
    final result = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 15, color: tone),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: amount,
                  style: AppTypography.figureAt(
                    type.moneyCaption,
                    size: 13,
                    weight: FontWeight.w700,
                  ).copyWith(color: tone, height: 1.3),
                ),
                TextSpan(text: ' $word'),
              ],
            ),
            semanticsLabel: CurrencyFormatter.speechLabel('$amount $word'),
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: tone,
            ),
            // One line beside the day; stacked, it may wrap between the
            // figure and its word rather than run off the row.
            softWrap: stacked,
          ),
        ),
      ],
    );

    final Widget platformCell = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MiniPlatform(spent: day.spent, target: day.shownTarget),
        const SizedBox(height: 2),
        amounts,
      ],
    );

    // Today's cells cross-fade when today changes (spec §5 demo 5): the old
    // copy stays stacked in place, out of the semantics tree.
    final change = (day.spent, day.shownTarget, day.difference);
    final platform = day.isToday
        ? FadeSwap(swapKey: change, child: platformCell)
        : platformCell;
    final resultCell = day.isToday
        ? FadeSwap(
            swapKey: change,
            alignment: AlignmentDirectional.topEnd,
            child: result,
          )
        : result;

    final Widget body;
    if (stacked) {
      body = Semantics(
        role: SemanticsRole.row,
        container: true,
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 2,
              children: [
                DayByDayTable._cell(null, dayText),
                DayByDayTable._cell(null, resultCell),
              ],
            ),
            const SizedBox(height: 4),
            DayByDayTable._cell(null, platform),
          ],
        ),
      );
    } else {
      body = Semantics(
        role: SemanticsRole.row,
        container: true,
        explicitChildNodes: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DayByDayTable._cell(58, dayText),
            const SizedBox(width: 10),
            Expanded(child: DayByDayTable._cell(null, platform)),
            const SizedBox(width: 10),
            DayByDayTable._cell(null, resultCell),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: body,
    );
  }
}
