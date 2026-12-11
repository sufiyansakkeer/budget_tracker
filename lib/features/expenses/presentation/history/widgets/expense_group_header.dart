import 'package:flutter/material.dart';

import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/currency/day_result.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/theme/line_tokens.dart';
import '../../../../../core/widgets/app_money.dart';
import '../../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../domain/entities/expense_group.dart';
import '../activity_copy.dart';
import 'day_marker.dart';

/// The header of one day on Activity's day line (spec §3.3 item 4): a 60 dp
/// marker column on the 4 dp `spent` line, then the day, what was spent of
/// its amount, and the result at the right ("₹285.21 under", "₹93.34
/// over", today "₹568.18 left"). With large text the result wraps under
/// the day instead of being cut short.
class ExpenseGroupHeader extends StatelessWidget {
  final ExpenseGroup group;
  final String? currency;

  /// False when the day mixes currencies, so no single total is shown.
  final bool showTotal;

  /// The active budget's target that day (in [currency]), from the engine.
  /// Figures are floored for display and the result is shown target −
  /// spent (spec §8), as Home's "Tue closed … under".
  final DayTarget? dayTarget;

  /// Tab payments and budget markers listed that day, counted as items.
  final int extraCount;

  /// The engine's today (the last day of the targets); null falls back to
  /// the group's own "today".
  final DateTime? today;

  /// The newest day: the line starts at its marker instead of above it.
  final bool isFirst;

  /// A filter or search is on: the sub line says what is shown of the
  /// day's spending ("₹120 shown of ₹300 spent"), so the day's result
  /// stays true.
  final bool narrowed;

  const ExpenseGroupHeader({
    super.key,
    required this.group,
    this.currency,
    this.showTotal = true,
    this.dayTarget,
    this.extraCount = 0,
    this.today,
    this.isFirst = false,
    this.narrowed = false,
  });

  /// Off in goldens whose fixtures follow the real clock: today's date
  /// would change the image every day.
  @visibleForTesting
  static bool dateAfterToday = true;

  /// The day line's x: its left edge (spec: 4 dp at x 28), so its centre
  /// is the 60 dp marker column's.
  static const double lineLeft = 28;
  static const double lineWidth = 4;
  static const double markerColumn = 60;

  bool get _isToday {
    final date = group.date;
    final t = today;
    if (date == null || t == null) return group.type == ExpenseGroupType.today;
    return date.year == t.year && date.month == t.month && date.day == t.day;
  }

  String _title() {
    final date = group.date;
    if (date == null) return group.label;
    final isToday = _isToday;
    if (isToday && !dateAfterToday) return 'Today';
    return ActivityCopy.dayTitle(date, today: isToday, now: today);
  }

  static String lineKeyFor(DateTime date) =>
      'dayLine_${date.year}-${date.month}-${date.day}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final title = _title();
    final isToday = _isToday;
    final target = dayTarget;
    final count = group.expenses.length + extraCount;

    final small = TextStyle(fontSize: 13, height: 1.35, color: muted);
    final figure = AppTypography.figureAt(
      type.moneyCaption,
      size: 13,
      weight: FontWeight.w600,
    ).copyWith(color: ink, height: 1.35);

    final DayMarkerKind kind;
    final Widget sub;
    Widget? result;
    final spoken = <String>[];
    if (target != null) {
      // The shared display rule (spec §8), as Reports' Day by day.
      final shown = DayResult.of(
        target: target.target,
        spent: target.spent,
        currency: currency ?? '',
      );
      final diff = shown.difference;
      final over = shown.over;
      final spent = AppMoney.format(target.spent, currency: currency);
      final of = AppMoney.format(
        target.target,
        currency: currency,
        floored: true,
      );
      final amount = over
          ? AppMoney.format(-diff, currency: currency)
          : AppMoney.format(diff, currency: currency, floored: true);
      final word = isToday
          ? (over ? ActivityCopy.over : ActivityCopy.left)
          : (over ? ActivityCopy.over : ActivityCopy.under);
      kind = isToday
          ? DayMarkerKind.today
          : (over ? DayMarkerKind.over : DayMarkerKind.under);
      final shownTotal = AppMoney.format(group.totalAmount, currency: currency);
      sub = narrowed
          ? Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: shownTotal, style: figure),
                  const TextSpan(text: ActivityCopy.shownOf),
                  TextSpan(text: spent),
                  const TextSpan(text: ActivityCopy.spentWord),
                ],
              ),
              style: small,
            )
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: spent, style: figure),
                  const TextSpan(text: ActivityCopy.of),
                  TextSpan(text: of, style: figure),
                ],
              ),
              style: small,
            );
      final tone = over ? line.over : ink;
      final resultStyle = TextStyle(
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: tone,
      );
      final icon = over
          ? Icons.error_rounded
          : isToday
          ? null
          : Icons.check_rounded;
      // Flexible, so at large text on a narrow phone the result wraps
      // (the word under its amount) instead of running off the row.
      result = Row(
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
                    ).copyWith(color: tone, height: 1.35),
                  ),
                  TextSpan(text: ' $word'),
                ],
              ),
              style: resultStyle,
            ),
          ),
        ],
      );
      spoken
        ..add(
          narrowed
              ? '$shownTotal${ActivityCopy.shownOf}$spent${ActivityCopy.spentWord}'
              : '$spent${ActivityCopy.of}$of',
        )
        ..add('$amount $word');
    } else {
      kind = isToday ? DayMarkerKind.today : DayMarkerKind.plain;
      final total = AppMoney.format(group.totalAmount, currency: currency);
      sub = showTotal
          ? Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Spent '),
                  TextSpan(text: total, style: figure),
                ],
              ),
              style: small,
            )
          : const SizedBox.shrink();
      if (showTotal) spoken.add(ActivityCopy.spent(total));
    }

    final body = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 2,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            sub,
          ],
        ),
        ?result,
      ],
    );

    final date = group.date;
    final lineBar = ColoredBox(color: line.spent);
    return Semantics(
      header: true,
      label: CurrencyFormatter.forSpeech(
        ActivityCopy.headerSemantics(title, spoken, count),
      ),
      excludeSemantics: true,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: markerColumn),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  // Full width, so the result sits at the right edge.
                  child: SizedBox(width: double.infinity, child: body),
                ),
              ),
            ),
          ),
          Positioned(
            key: date == null ? null : Key(lineKeyFor(date)),
            left: lineLeft,
            width: lineWidth,
            top: 0,
            bottom: 0,
            // Stretched: a childless bar in a loose width would be 0 wide.
            child: isFirst
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      Expanded(child: lineBar),
                    ],
                  )
                : lineBar,
          ),
          Positioned(
            left: 0,
            width: markerColumn,
            top: 0,
            bottom: 0,
            child: Center(child: DayMarker(kind: kind)),
          ),
        ],
      ),
    );
  }
}
