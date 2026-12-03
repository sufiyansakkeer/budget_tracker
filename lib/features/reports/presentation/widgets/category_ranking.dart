import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_track.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/presentation/widgets/category_visuals.dart';
import '../../../expenses/presentation/widgets/transaction_row.dart';
import '../../domain/entities/category_analytics.dart';
import '../../../../core/dates/date_range_format.dart';
import 'report_copy.dart';

/// Where the money went (C4, spec §3.4 item 6): every category ranked by
/// amount, each row its rank, icon, name, amount and share, an 8 dp
/// `spent` bar to scale (total ÷ largest) and its change against the
/// stretch before. Tapping one lists those expenses, and tapping an
/// expense there opens it.
///
/// The five largest show first; the rest are one tap away, so a long tail
/// never pushes the rest of the report down.
class CategoryRanking extends StatefulWidget {
  final List<CategoryAnalytics> analytics;
  final List<ExpenseCategory> categories;

  /// The report's expenses, to list a category's own.
  final List<ExpenseEntity> expenses;
  final String currency;

  /// Opens one expense from a category's list, after the list closes
  /// (UX-090): its details can edit or delete it, and the list would be
  /// stale behind them.
  final ValueChanged<ExpenseEntity> onOpenExpense;

  /// Each category's change against the stretch before (this − before),
  /// by id; null when there is nothing to compare with.
  final Map<String, double>? changes;

  /// That stretch ("22 – 30 Nov"), said in each change.
  final String? previous;

  const CategoryRanking({
    super.key,
    required this.analytics,
    required this.categories,
    required this.expenses,
    required this.currency,
    required this.onOpenExpense,
    this.changes,
    this.previous,
  });

  static const int collapsed = 5;

  @override
  State<CategoryRanking> createState() => _CategoryRankingState();
}

class _CategoryRankingState extends State<CategoryRanking> {
  bool _all = false;

  ExpenseCategory? _category(String id) {
    for (final c in widget.categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> _open(CategoryAnalytics a) async {
    final own = [
      for (final e in widget.expenses)
        if (e.categoryId == a.categoryId) e,
    ]..sort((x, y) => y.time.compareTo(x.time));
    final chosen = await AppBottomSheet.show<ExpenseEntity>(
      context: context,
      builder: (_) => _CategoryExpensesSheet(
        analytics: a,
        category: _category(a.categoryId),
        expenses: own,
        currency: widget.currency,
      ),
    );
    if (chosen != null && mounted) widget.onOpenExpense(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final ranked = widget.analytics;
    final shown = _all || ranked.length <= CategoryRanking.collapsed
        ? ranked
        : ranked.take(CategoryRanking.collapsed).toList();
    final largest = ranked.isEmpty ? 0.0 : ranked.first.totalAmount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < shown.length; i++)
          _CategoryBar(
            key: ValueKey('rank_${shown[i].categoryId}'),
            rank: i + 1,
            divided: i > 0,
            analytics: shown[i],
            category: _category(shown[i].categoryId),
            // Bars are relative to the largest, so the ranking is easy to
            // read even when one category dominates. They have no track:
            // on one a 37% category drawn full width read as a full
            // budget (UX-088).
            fraction: largest <= 0 ? 0 : shown[i].totalAmount / largest,
            currency: widget.currency,
            change: widget.changes?[shown[i].categoryId],
            previous: widget.previous,
            onTap: () => _open(shown[i]),
          ),
        if (ranked.length > CategoryRanking.collapsed)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(
                _all
                    ? 'Show the top ${CategoryRanking.collapsed}'
                    : 'Show all ${ranked.length} categories',
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final int rank;

  /// A hairline above every row but the first.
  final bool divided;
  final CategoryAnalytics analytics;
  final ExpenseCategory? category;
  final double fraction;
  final String currency;
  final double? change;
  final String? previous;
  final VoidCallback onTap;

  const _CategoryBar({
    super.key,
    required this.rank,
    required this.divided,
    required this.analytics,
    required this.category,
    required this.fraction,
    required this.currency,
    required this.change,
    required this.previous,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final percent = analytics.percentageOfTotal.round();
    final count = analytics.transactionCount;
    final amount = AppMoney.format(analytics.totalAmount, currency: currency);

    String? changeText;
    var less = false;
    final diff = change;
    final before = previous;
    if (diff != null && before != null) {
      final figure = AppMoney.format(diff.abs(), currency: currency);
      final same = figure == AppMoney.format(0, currency: currency);
      less = diff < 0;
      changeText = ReportCopy.rankChange(
        figure,
        less: less,
        same: same,
        previous: before,
      );
    }

    final small = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: muted,
    );

    return Semantics(
      button: true,
      label: CurrencyFormatter.forSpeech(
        '$rank, ${analytics.categoryName}, $amount, $percent% of spending, '
        '$count ${count == 1 ? 'expense' : 'expenses'}'
        '${changeText == null ? '' : ', $changeText'}',
      ),
      hint: 'Shows these expenses',
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: divided ? Border(top: BorderSide(color: line.hair)) : null,
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 14,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '$rank',
                        style: AppTypography.figureAt(
                          type.moneyCaption,
                          size: 13,
                          weight: FontWeight.w700,
                        ).copyWith(color: muted),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      CategoryVisuals.iconFor(category?.icon ?? ''),
                      size: 20,
                      color: ink,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 12,
                          children: [
                            Text(
                              analytics.categoryName,
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontFamilyFallback:
                                    AppTypography.fontFamilyFallback,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                                color: ink,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            // Wraps the share under the amount at large
                            // text rather than overflowing.
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                AppMoney(
                                  amount: analytics.totalAmount,
                                  currency: currency,
                                  role: MoneyRole.body,
                                  color: ink,
                                ),
                                Text(
                                  '$percent%',
                                  style: AppTypography.figureAt(
                                    type.moneyCaption,
                                    size: 12,
                                    weight: FontWeight.w500,
                                  ).copyWith(color: muted),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // To scale, with no track: on one a category drawn
                        // full width read as a full budget (UX-088).
                        AppTrack(
                          value: fraction,
                          color: line.spent,
                          trackColor: Colors.transparent,
                          height: 8,
                        ),
                        if (changeText != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                less
                                    ? Icons.south_east_rounded
                                    : Icons.north_east_rounded,
                                size: 15,
                                color: ink,
                              ),
                              const SizedBox(width: 4),
                              Flexible(child: Text(changeText, style: small)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One category's expenses in the report's period, newest first.
class _CategoryExpensesSheet extends StatelessWidget {
  final CategoryAnalytics analytics;
  final ExpenseCategory? category;
  final List<ExpenseEntity> expenses;
  final String currency;

  const _CategoryExpensesSheet({
    required this.analytics,
    required this.category,
    required this.expenses,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final color = CategoryVisuals.adaptiveColor(context, analytics.colorHex);
    final icon = CategoryVisuals.iconFor(category?.icon ?? '');
    final count = expenses.length;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: analytics.categoryName,
            subtitle:
                '${AppMoney.format(analytics.totalAmount, currency: currency)}'
                ' · $count ${count == 1 ? 'expense' : 'expenses'}',
          ),
          // Built lazily: a busy category over a year has hundreds of
          // rows (UX-090). Dividers as AppGroupedList draws them.
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              itemCount: expenses.length,
              separatorBuilder: (context, _) => Divider(
                indent: AppSizes.avatarSm + AppSpacing.md,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              itemBuilder: (context, i) => _ExpenseRow(
                key: ValueKey('rankExpense_${expenses[i].id}'),
                expense: expenses[i],
                icon: icon,
                color: color,
                categoryName: analytics.categoryName,
                currency: currency,
                onTap: () => Navigator.of(context).pop(expenses[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final ExpenseEntity expense;
  final IconData icon;
  final Color color;
  final String categoryName;
  final String currency;
  final VoidCallback onTap;

  const _ExpenseRow({
    super.key,
    required this.onTap,
    required this.expense,
    required this.icon,
    required this.color,
    required this.categoryName,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final note = expense.note?.trim();
    final title = note == null || note.isEmpty ? categoryName : note;
    final day = AppDates.weekday(expense.date);
    final time = AppDates.time(context, expense.time);
    return TransactionRow(
      icon: icon,
      color: color,
      title: title,
      detail: day,
      when: time,
      amount: expense.amount,
      currency: currency,
      hasReceipt: expense.receiptImagePath != null,
      onTap: onTap,
      semanticLabel:
          '$title, ${AppMoney.format(expense.amount, currency: currency)}, '
          '$day, $time',
    );
  }
}
