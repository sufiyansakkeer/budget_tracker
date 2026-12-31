import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import 'day_figures.dart';
import 'mini_platform.dart';
import 'report_copy.dart';
import 'report_period_motion.dart';

/// The table under the chart (spec §3.4): "Day | Spent of that day’s
/// amount | Result", newest first, each day a [MiniPlatform] above "₹300 of
/// ₹868.18", and the result ("₹568.18 left", "[check] ₹285.21 under",
/// "[warning] ₹93.34 over").
///
/// Each row is keyed by its date (`dayRow_2026-12-09`) and its cells are
/// separate widgets, so today's cells can cross-fade when it changes.
///
/// With [limit] only the latest days show, then "Show all 30 days", which
/// folds away as the rest unfolds; with
/// [onOpenDay] each row opens its day (a chevron says so).
class DayByDayTable extends StatefulWidget {
  /// Oldest first; shown newest first unless [newestFirst] is false (then
  /// in the order given).
  final List<DayFigures> days;
  final String currency;
  final int? limit;
  final ValueChanged<DateTime>? onOpenDay;
  final bool newestFirst;

  /// The "Day | Spent of that day’s amount | Result" row.
  final bool header;

  const DayByDayTable({
    super.key,
    required this.days,
    required this.currency,
    this.limit,
    this.onOpenDay,
    this.newestFirst = true,
    this.header = true,
  });

  /// "Show all 30 days".
  static const Key showAllKey = ValueKey('dayByDayShowAll');

  @override
  State<DayByDayTable> createState() => _DayByDayTableState();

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

class _DayByDayTableState extends State<DayByDayTable> {
  bool _all = false;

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
    final days = widget.days;
    final currency = widget.currency;
    final ordered = widget.newestFirst ? days.reversed.toList() : days;
    final limit = widget.limit;
    final cut = limit != null && ordered.length > limit;
    final shown = cut ? ordered.take(limit) : ordered;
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
    Widget row(DayFigures day) => DecoratedBox(
      key: ValueKey('dayRow_${DayByDayTable._iso(day.date)}'),
      decoration: BoxDecoration(border: border),
      child: _DayRow(
        day: day,
        currency: currency,
        stacked: stacked,
        onOpen: widget.onOpenDay == null
            ? null
            : () => widget.onOpenDay!(day.date),
      ),
    );
    // "Show all" sits after the table: a table's children are its rows.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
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
                if (widget.header)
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
                            DayByDayTable._cell(
                              stacked ? null : 58,
                              Text(ReportCopy.tableDay, style: header),
                              header: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DayByDayTable._cell(
                                null,
                                Text(ReportCopy.tableSpentOf, style: header),
                                header: true,
                              ),
                            ),
                            const SizedBox(width: 10),
                            DayByDayTable._cell(
                              null,
                              Text(
                                ReportCopy.tableResult,
                                style: header,
                                textAlign: TextAlign.end,
                              ),
                              header: true,
                            ),
                            if (widget.onOpenDay != null)
                              const SizedBox(width: _DayRow.chevronSlot),
                          ],
                        ),
                      ),
                    ),
                  ),
                for (final day in shown) row(day),
                if (cut)
                  ReportFold(
                    open: _all,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final day in ordered.skip(limit)) row(day),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (cut)
          ReportFold(
            open: !_all,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: DayByDayTable.showAllKey,
                onPressed: () => setState(() => _all = true),
                child: Text(ReportCopy.showAllDays(ordered.length)),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  final DayFigures day;
  final String currency;

  /// Opens the day; null leaves the row still.
  final VoidCallback? onOpen;

  /// The chevron's slot at the row's end, when it opens.
  static const double chevronSlot = 24;

  /// At 150 % text and more the cells stack: the day and its result on one
  /// line (wrapping if they must), the platform and amounts under them.
  final bool stacked;

  const _DayRow({
    required this.day,
    required this.currency,
    required this.stacked,
    this.onOpen,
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
    final figures = [
      AppMoney.format(day.spent, currency: currency),
      AppMoney.format(day.shownTarget, currency: currency, floored: true),
    ];
    // "₹300 of ₹868.18", both figures in their own style.
    final amountsSpan = TextSpan(
      children: [
        for (final part in ReportCopy.figureParts(
          ReportCopy.amountOf(ReportCopy.slot(0), ReportCopy.slot(1)),
        ))
          part.figure == null
              ? TextSpan(text: part.text)
              : TextSpan(text: figures[part.figure!], style: figure),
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
    // "₹568.18 left", "₹285.21 under", "₹93.34 over".
    final resultText = ReportCopy.result(
      ReportCopy.slot(0),
      over: over,
      today: day.isToday,
    );
    // An over day carries the over mark, the crossed ring the chart and
    // its key use, so the row reads as over at a glance.
    final icon = over ? null : (day.isToday ? null : Icons.check_rounded);
    final result = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (over) ...[
          const MoneyShape(kind: MoneyShapeKind.over, size: 15),
          const SizedBox(width: 4),
        ] else if (icon != null) ...[
          Icon(icon, size: 15, color: tone),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                for (final part in ReportCopy.figureParts(resultText))
                  part.figure == null
                      ? TextSpan(text: part.text)
                      : TextSpan(
                          text: amount,
                          style: AppTypography.figureAt(
                            type.moneyCaption,
                            size: 13,
                            weight: FontWeight.w700,
                          ).copyWith(color: tone, height: 1.3),
                        ),
              ],
            ),
            semanticsLabel: CurrencyFormatter.speechLabel(
              ReportCopy.result(amount, over: over, today: day.isToday),
            ),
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

    final Widget cells;
    if (stacked) {
      cells = Column(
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
      );
    } else {
      cells = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DayByDayTable._cell(58, dayText),
          const SizedBox(width: 10),
          Expanded(child: DayByDayTable._cell(null, platform)),
          const SizedBox(width: 10),
          DayByDayTable._cell(null, resultCell),
          if (onOpen != null)
            SizedBox(
              width: chevronSlot,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
    }
    final padded = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: cells,
    );
    final open = onOpen;
    // The row is the table's row node; when it opens its day, the tap is
    // the row's own action, said with its hint.
    return Semantics(
      role: SemanticsRole.row,
      container: true,
      explicitChildNodes: true,
      onTap: open,
      onTapHint: open == null ? null : ReportCopy.openDayHint,
      child: open == null
          ? padded
          : _Pressable(
              onTap: open,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: padded,
              ),
            ),
    );
  }
}

/// The table's key, above it (the spec): its two marks named, "[end mark]
/// That day’s amount" and "[over piece] Past it: over", drawn as the rows
/// draw them. Each item is one phrase to a screen reader.
class DayByDayTableKey extends StatelessWidget {
  const DayByDayTableKey({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final style = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: ink,
    );
    Widget item(Widget mark, String text) => MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: mark),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: style)),
          ],
        ),
      ),
    );
    return Wrap(
      key: const Key('dayByDayTableKey'),
      spacing: 16,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        item(
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          ReportCopy.thatDaysAmount,
        ),
        item(
          Container(
            width: 14,
            height: 8,
            decoration: BoxDecoration(
              color: line.over,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          ReportCopy.tableKeyOver,
        ),
      ],
    );
  }
}

/// A row that opens on tap and shows `raised` while pressed. It adds no
/// semantics node of its own: the table row carries the tap, and a row's
/// children must be its cells.
class _Pressable extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _Pressable({required this.onTap, required this.child});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTapDown: (_) => _set(true),
    onTapCancel: () => _set(false),
    onTapUp: (_) => _set(false),
    onTap: widget.onTap,
    // Colours change at once (spec §5).
    child: ColoredBox(
      color: _down ? context.line.raised : Colors.transparent,
      child: widget.child,
    ),
  );
}
