import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/info_content.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/presentation/widgets/category_visuals.dart';
import '../../domain/entities/category_comparison.dart';
import '../../domain/entities/report_period.dart';
import 'chart_card.dart';
import '../../../../core/dates/calendar_dates.dart';
import 'report_copy.dart';

/// Which categories moved most versus the previous period.
///
/// Shows up to [maxRows] categories ordered by the size of the change, each
/// with its change as a percentage, or "New" when nothing was spent on it
/// before. Kept below C4's "Where it went" (decision D5), which already
/// states each category's amount and its change in money, so this card
/// adds only what is its own: the percentage and "New" (each figure once
/// per screen).
class CategoryComparisonCard extends StatelessWidget {
  final List<CategoryComparison> comparison;
  final List<ExpenseCategory> categories;
  final ReportRange range;
  final String currency;
  final int maxRows;

  /// The stretch compared with (`ReportData.previousStart` / `previousEnd`);
  /// null for the same number of days just before [range].
  final DateTime? previousStart;
  final DateTime? previousEnd;

  /// Whether that stretch is the start of the previous budget ("This
  /// budget"), which the explanation then says.
  final bool previousBudget;

  const CategoryComparisonCard({
    super.key,
    required this.comparison,
    required this.categories,
    required this.range,
    required this.currency,
    this.maxRows = 5,
    this.previousStart,
    this.previousEnd,
    this.previousBudget = false,
  });

  /// Whether there is something to compare against.
  static bool hasComparison(List<CategoryComparison> comparison) =>
      comparison.any((c) => c.previousAmount > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = comparison.take(maxRows).toList();
    final iconById = {for (final c in categories) c.id: c.icon};
    final from = previousStart ?? range.start.addDays(-range.dayCount);
    final to = previousEnd ?? range.start.addDays(-1);
    final days = calendarDaysBetween(from, to) + 1;
    final s = CurrencyFormatter.symbolFor(currency);

    return ChartCard(
      title: 'Categories vs previous period',
      caption:
          'Compared with ${ReportCopy.span(from, to)} '
          '($days ${days == 1 ? 'day' : 'days'})',
      info: InfoContent(
        title: 'Categories vs previous period',
        whatIsThis: previousBudget
            ? ReportCopy.comparisonWhatPreviousBudget
            : 'Which categories you spent more or less on than in the same '
                  'number of days just before this period.',
        howIsItCalculated: previousBudget
            ? ReportCopy.comparisonHowPreviousBudget
            : 'For every category: Change = This period − Previous period, '
                  'where the previous period has the same length and ends '
                  'the day before this one starts. Categories are ordered by '
                  'the size of the change, biggest first.',
        example:
            'Food this period: ${s}6,000\n'
            'Food previous period: ${s}5,000\n'
            'Change: +${s}1,000 (20% up)',
        additionalNotes:
            '• "New" means nothing was spent on that category in the '
            'previous period\n'
            '• Only the five largest changes are listed',
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: AppSpacing.md,
                color: theme.colorScheme.outlineVariant,
              ),
            _ComparisonRow(
              key: ValueKey('comparison_${rows[i].categoryId}'),
              item: rows[i],
              icon: CategoryVisuals.iconFor(
                iconById[rows[i].categoryId] ?? 'category',
              ),
              currency: currency,
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  final CategoryComparison item;
  final IconData icon;
  final String currency;

  const _ComparisonRow({
    super.key,
    required this.item,
    required this.icon,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final diff = item.difference;
    // At the currency's precision (UX-087): "Same" only when the change
    // shows as nothing. A fixed 0.5 hid 400 fils of change in OMR.
    final change = AppMoney.format(diff.abs(), currency: currency);
    final flat = change == AppMoney.format(0, currency: currency);

    final Color deltaColor;
    final IconData deltaIcon;
    final String deltaText;
    if (item.isNew) {
      deltaColor = ink;
      deltaIcon = Icons.fiber_new_rounded;
      deltaText = 'New';
    } else if (flat) {
      deltaColor = theme.colorScheme.onSurfaceVariant;
      deltaIcon = Icons.drag_handle_rounded;
      deltaText = 'Same';
    } else {
      final up = diff > 0;
      // C4: a change is ink, an arrow and a word, never a status colour.
      deltaColor = ink;
      deltaIcon = up ? Icons.north_east_rounded : Icons.south_east_rounded;
      // Not new, so something was spent before and there is a percentage.
      final pct = (item.percentageChange ?? 0).abs().round();
      deltaText = '${up ? '+' : '−'}${pct < 1 ? '<1' : '$pct'}%';
    }
    final spokenChange = deltaText.replaceFirst('+', '').replaceFirst('−', '');

    // Said with any new currency sign read as its code (it holds a
    // percentage today, but a category name may carry one).
    return Semantics(
      label: CurrencyFormatter.forSpeech(
        '${item.categoryName}: '
        '${item.isNew
            ? 'new'
            : flat
            ? 'unchanged'
            : '${diff > 0 ? 'up' : 'down'} $spokenChange'}',
      ),
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(icon, size: 20, color: ink),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.categoryName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // The change may take up to ~45% of the row; with large text it
            // wraps, never overflows.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.45,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AnimatedSwitcher(
                    duration: AppMotion.respectReducedMotion(
                      context,
                      AppMotion.fast,
                    ),
                    child: Row(
                      key: ValueKey(deltaText),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(deltaIcon, size: 15, color: deltaColor),
                        const SizedBox(width: AppSpacing.xxs),
                        Flexible(
                          child: Text(
                            deltaText,
                            textAlign: TextAlign.end,
                            style: AppTypography.figureAt(
                              context.appTypography.moneyBody,
                              size: 15,
                              weight: FontWeight.w700,
                            ).copyWith(color: deltaColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
