import 'package:flutter/material.dart';
import '../../../../core/category_icons/category_glyph.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_track.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/presentation/history/widgets/expense_history_item.dart';
import '../../domain/entities/category_analytics.dart';
import 'report_copy.dart';
import 'report_headline.dart';
import 'report_period_motion.dart';

/// Where the money went (spec §3.4 item 8): every category ranked by
/// amount, each row its rank, icon, name, amount and share, an 8 dp
/// `spent` bar to scale (total ÷ largest) and its change against the
/// stretch before. Tapping one lists those expenses, and tapping an
/// expense there opens it.
///
/// The five largest show first; the rest are one tap away, so a long tail
/// never pushes the rest of the report down. The rest unfolds and folds
/// away in place ([ReportFold]).
///
/// When the figures change, each category goes on as itself: its row glides
/// to its new rank while its bar and figures move, and one that is new to
/// the list fades in.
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

  /// The categories the last change brought in.
  Set<String> _new = const {};

  @override
  void didUpdateWidget(CategoryRanking old) {
    super.didUpdateWidget(old);
    if (identical(old.analytics, widget.analytics)) return;
    _new = {for (final a in widget.analytics) a.categoryId}
      ..removeAll([for (final a in old.analytics) a.categoryId]);
  }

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
    final largest = ranked.isEmpty ? 0.0 : ranked.first.totalAmount;

    Widget row(int i) {
      final a = ranked[i];
      return Glide(
        key: ValueKey('rankPlace_${a.categoryId}'),
        token: ranked,
        child: FadeSlideIn(
          animate: _new.contains(a.categoryId),
          offset: 4,
          child: CategoryRankRow(
            key: ValueKey('rank_${a.categoryId}'),
            rank: i + 1,
            divided: i > 0,
            analytics: a,
            category: _category(a.categoryId),
            // Bars are relative to the largest, so the ranking is easy to
            // read even when one category dominates. They have no track:
            // on one a 37% category drawn full width read as a full
            // budget (UX-088).
            fraction: largest <= 0 ? 0 : a.totalAmount / largest,
            currency: widget.currency,
            change: widget.changes?[a.categoryId],
            previous: widget.previous,
            onTap: () => _open(a),
          ),
        ),
      );
    }

    const top = CategoryRanking.collapsed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The rows glide within this layer: what moves the whole list
        // moves them with it.
        RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < ranked.length && i < top; i++) row(i),
            ],
          ),
        ),
        if (ranked.length > top) ...[
          ReportFold(
            open: _all,
            child: RepaintBoundary(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (var i = top; i < ranked.length; i++) row(i)],
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(
                _all
                    ? ReportCopy.showTop(CategoryRanking.collapsed)
                    : ReportCopy.showAllCategories(ranked.length),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One ranked category: its rank, icon, name, amount and share, an 8 dp
/// `spent` bar to scale and its change against the stretch before. The
/// whole row is one button ([onTap]); [hint] says what it does.
class CategoryRankRow extends StatelessWidget {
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

  /// What a tap does, said after the row; null says "Shows these
  /// expenses".
  final String? hint;

  const CategoryRankRow({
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
    this.hint,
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
    var same = false;
    final diff = change;
    final before = previous;
    if (diff != null && before != null) {
      final figure = AppMoney.format(diff.abs(), currency: currency);
      same = figure == AppMoney.format(0, currency: currency);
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
        ReportCopy.rankSpoken(
          rank: rank,
          name: analytics.categoryName,
          amount: amount,
          percent: percent,
          count: count,
          change: changeText,
        ),
      ),
      hint: hint ?? ReportCopy.showsTheseExpenses,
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
                    // The spec's 22 dp, beside the name.
                    child: CategoryIcon(
                      category?.icon,
                      color: ink,
                      name: category?.name,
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
                                RollingText(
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
                          FadeOnChange(
                            changeKey: changeText,
                            child: Row(
                              children: [
                                ReportTrendIcon(
                                  same
                                      ? Icons.east_rounded
                                      : (less
                                            ? Icons.south_east_rounded
                                            : Icons.north_east_rounded),
                                  size: 15,
                                  color: ink,
                                ),
                                const SizedBox(width: 4),
                                Flexible(child: Text(changeText, style: small)),
                              ],
                            ),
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
            subtitle: ReportCopy.categorySheetSub(
              AppMoney.format(analytics.totalAmount, currency: currency),
              count,
            ),
          ),
          // Built lazily: a busy category over a year has hundreds of
          // rows (UX-090).
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              itemCount: expenses.length,
              // Activity's own row (R-07): the same icon, words and
              // amount as the list the expense lives in.
              itemBuilder: (context, i) => ExpenseHistoryItem(
                key: ValueKey('rankExpense_${expenses[i].id}'),
                expense: expenses[i],
                category: category,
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
