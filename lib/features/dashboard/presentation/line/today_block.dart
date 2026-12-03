import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../domain/entities/today_expense.dart';
import '../widgets/safe_to_spend_copy.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_labels.dart';
import 'line_row.dart';
import 'line_stop.dart';
import 'share_strip.dart';
import 'today_rows.dart';

/// Today on Home (spec §3.1 items 2–4): the figure with "today" and the
/// status, "fixed until midnight", the row, and (over only) the ×10 strip
/// and its sentence. Builds the row's [LineGeometry] and [LineCopy] at the
/// width it is given.
class TodayBlock extends StatelessWidget {
  final SafeToSpendEntity entity;

  /// Today's discretionary expenses, oldest first: the platform's pieces.
  final List<TodayExpense> expenses;
  final List<LineStop> stops;
  final ValueChanged<String>? onExpense;
  final ValueChanged<StopCopy>? onStop;

  const TodayBlock({
    super.key,
    required this.entity,
    required this.expenses,
    required this.stops,
    this.onExpense,
    this.onStop,
  });

  /// The row's geometry and words at [width].
  static (LineGeometry, LineCopy) lineAt(
    SafeToSpendEntity e,
    List<TodayExpense> expenses,
    List<LineStop> stops,
    double width,
  ) {
    final g = LineGeometry(
      rowWidth: width,
      safe: e.dailySafeToSpend,
      spentInOrder: [
        for (final t in expenses) (t.expense.id, t.expense.amount),
      ],
      daysAfterToday: math.max(0, e.remainingDays - 1),
      stops: stops,
      today: e.today,
      shareOverspend: e.overTodayPerRemainingDay != null,
    );
    final copy = LineCopy.of(
      e,
      g,
      currencyCode: e.currency,
      expenses: [
        for (final t in expenses)
          (
            id: t.expense.id,
            title: TodayRows.titleOf(t),
            amount: t.expense.amount,
          ),
      ],
    );
    return (g, copy);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return LayoutBuilder(
      builder: (context, constraints) {
        final (g, copy) = TodayBlock.lineAt(
          entity,
          expenses,
          stops,
          constraints.maxWidth,
        );
        final noMoney =
            CurrencyFormatter.floorForDisplay(
              entity.dailySafeToSpend,
              code: entity.currency,
            ).amount ==
            0;
        final explanation = noMoney
            ? SafeToSpendCopy.heroExplanation(entity)
            : null;
        final small = TextStyle(fontSize: 13, height: 1.35, color: muted);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: inReadingOrder([
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                _FigureLine(copy: copy, maxWidth: constraints.maxWidth),
                if (copy.status != null)
                  LineStatusChip(label: copy.status!, status: entity.status),
              ],
            ),
            Text(copy.fixedLine, style: small),
            if (explanation != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  explanation,
                  style: small.copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
            const SizedBox(height: 6),
            LineRow(
              geometry: g,
              copy: copy,
              onExpense: onExpense,
              onStops: onStop == null
                  ? null
                  : (mark) => onStop!(
                      copy.stops.firstWhere((s) => s.dayIndex == mark.dayIndex),
                    ),
            ),
            if (g.strip != null && copy.stripSentence != null)
              ShareStrip(
                key: const Key('shareStrip'),
                strip: g.strip!,
                copy: copy,
              )
            else if (copy.overNote != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  copy.overNote!,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
          ]),
        );
      },
    );
  }
}

/// "₹868.18 today": the figure (₹ raised at half size, paise at 0.42 in
/// muted) and the word. The figure grows with text scaling up to 76 dp and
/// never splits; "today" moves under it when both don't fit.
class _FigureLine extends StatelessWidget {
  final LineCopy copy;
  final double maxWidth;

  const _FigureLine({required this.copy, required this.maxWidth});

  /// Splits "₹1,868.18" into ("₹", "1,868", ".18", "").
  static (String, String, String, String) _parts(String figure) {
    final first = figure.indexOf(RegExp(r'\d'));
    final last = figure.lastIndexOf(RegExp(r'\d'));
    if (first < 0) return ('', figure, '', '');
    final prefix = figure.substring(0, first).trim();
    final number = figure.substring(first, last + 1);
    final suffix = figure.substring(last + 1).trim();
    final dot = number.lastIndexOf('.');
    return dot < 0
        ? (prefix, number, '', suffix)
        : (prefix, number.substring(0, dot), number.substring(dot), suffix);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final scaler = MediaQuery.textScalerOf(context);
    final size = math.min(scaler.scale(48), 76.0);
    final base = AppTypography.figureAt(type.figure, size: size).copyWith(
      color: ink,
      letterSpacing:
          size * (theme.brightness == Brightness.dark ? -0.02 : -0.03),
    );
    final cur = AppTypography.figureAt(
      type.figure,
      size: size * 0.5,
      weight: FontWeight.w700,
    ).copyWith(color: ink, letterSpacing: 0);
    final paise = AppTypography.figureAt(
      type.figure,
      size: size * 0.42,
      weight: FontWeight.w700,
    ).copyWith(color: muted, letterSpacing: -0.01 * size * 0.42);
    final (prefix, whole, fraction, suffix) = _parts(copy.figure);

    final figure = Semantics(
      key: const Key('todayFigure'),
      header: true,
      label: copy.figure,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            children: [
              // ₹ at half size, raised so its top sits near the digits'
              // top (spec §1.3: top-aligned, +0.16 em).
              if (prefix.isNotEmpty)
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Transform.translate(
                    offset: Offset(0, -size * 0.27),
                    child: Padding(
                      padding: EdgeInsets.only(right: size * 0.03),
                      child: Text(
                        prefix,
                        style: cur,
                        textScaler: TextScaler.noScaling,
                      ),
                    ),
                  ),
                ),
              TextSpan(text: whole, style: base),
              if (fraction.isNotEmpty) TextSpan(text: fraction, style: paise),
              if (suffix.isNotEmpty) TextSpan(text: ' $suffix', style: paise),
            ],
          ),
          softWrap: false,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
    final word = Text(
      copy.today,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: muted,
        height: 1.2,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: figure),
        const SizedBox(width: 8),
        word,
      ],
    );
  }
}

/// The status: an icon and a word, in ink (only the icon takes `over` for
/// Over and At risk). Shared with Plan → Budget's heading (spec §3.5).
class LineStatusChip extends StatelessWidget {
  final String label;
  final SafeToSpendStatus status;

  /// Let the word wrap within the width it is given (it must then have a
  /// bounded width); off, it keeps one line.
  final bool wrap;

  const LineStatusChip({
    super.key,
    required this.label,
    required this.status,
    this.wrap = false,
  });

  /// The word's style, for callers that measure the chip.
  static const TextStyle textStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );

  /// The icon and the gap before the word.
  static const double iconWidth = 16 + 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final (icon, warn) = switch (status) {
      SafeToSpendStatus.onTrack => (Icons.check_circle_rounded, false),
      SafeToSpendStatus.spendingCarefully => (Icons.warning_rounded, false),
      SafeToSpendStatus.overDailyAllowance => (Icons.error_rounded, true),
      SafeToSpendStatus.budgetAtRisk => (Icons.report_rounded, true),
      SafeToSpendStatus.overcommitted => (Icons.dangerous_rounded, false),
      SafeToSpendStatus.overBudget => (Icons.cancel_rounded, true),
      SafeToSpendStatus.notStarted ||
      SafeToSpendStatus.periodEnded => (Icons.schedule_rounded, false),
    };
    final word = Text(label, style: textStyle.copyWith(color: ink));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: warn ? context.line.over : ink),
        const SizedBox(width: 4),
        if (wrap) Flexible(child: word) else word,
      ],
    );
  }
}
