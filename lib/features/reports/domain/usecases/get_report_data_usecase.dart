import 'package:flutter/foundation.dart';

import '../../../../core/domain/entities/budget_entity.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_history_filter.dart';
import '../entities/report_failure.dart';
import '../entities/report_period.dart';
import '../repository/reports_repository.dart';
import '../services/analytics_service.dart';
import '../../../../core/dates/calendar_dates.dart';

/// Loads all data needed to render the reports screen and computes report
/// analytics via [AnalyticsService].
class GetReportDataUseCase {
  final ReportsRepository repository;
  final AnalyticsService analyticsService;

  GetReportDataUseCase({
    required this.repository,
    required this.analyticsService,
  });

  /// [budget] is set for "This budget" only: the budget whose own period
  /// the range is. The report is then compared with the same number of
  /// days at the start of the previous budget (see [_previousBudgetStretch])
  /// instead of the days just before the range, which are outside the
  /// budget and hold none of its spending.
  Future<ReportDataResult> call({
    required ReportPeriod period,
    ExpenseHistoryFilter filter = const ExpenseHistoryFilter(),
    DateTime? referenceDate,
    DateTime? customStart,
    DateTime? customEnd,
    BudgetEntity? budget,
  }) async {
    try {
      final range = repository.resolveRange(
        period,
        referenceDate: referenceDate,
        customStart: customStart,
        customEnd: customEnd,
      );

      if (!range.isValid) {
        return const ReportError(
          ReportFailure(
            type: ReportErrorType.invalidRange,
            message: 'The selected date range is invalid.',
          ),
        );
      }

      // Build a date-bounded filter for the selected period.
      final effectiveFrom = filter.dateFrom ?? range.start;
      final effectiveTo = filter.dateTo ?? range.end;
      final boundedFilter = ExpenseHistoryFilter(
        categoryId: filter.categoryId,
        dateFrom: effectiveFrom,
        dateTo: effectiveTo,
        minAmount: filter.minAmount,
        maxAmount: filter.maxAmount,
        tags: filter.tags,
        receiptOnly: filter.receiptOnly,
      );

      // The comparison window starts one period earlier and ends with the
      // selected range, so it is a superset: one query serves both, and the
      // narrower set is taken from it rather than read again. "This budget"
      // is compared with another budget instead, so reads its range only.
      final comparisonFilter = ExpenseHistoryFilter(
        categoryId: filter.categoryId,
        dateFrom: budget == null
            ? effectiveFrom.addDays(-range.dayCount)
            : effectiveFrom,
        dateTo: effectiveTo,
        minAmount: filter.minAmount,
        maxAmount: filter.maxAmount,
        tags: filter.tags,
        receiptOnly: filter.receiptOnly,
      );
      final read = await repository.getFilteredExpenses(comparisonFilter);
      final rangeStart = DateTime(
        effectiveFrom.year,
        effectiveFrom.month,
        effectiveFrom.day,
      );
      final expenses = read.where((e) {
        final day = DateTime(e.date.year, e.date.month, e.date.day);
        return !day.isBefore(rangeStart);
      }).toList();
      final previous = budget == null
          ? null
          : await _previousBudgetStretch(budget, range, boundedFilter);
      // "This budget" with no previous budget compares with nothing.
      final List<ExpenseEntity> comparisonExpenses = budget == null
          ? read
          : previous?.expenses ?? const [];
      final categories = await repository.getCategories();

      // The active budget is read for every period: its currency labels
      // every amount (the expenses are this budget's). Its budget context is
      // attached only when the range covers the current month; otherwise the
      // budget cards are omitted. Before, a period outside the current month
      // carried no currency at all and every amount fell back to ₹.
      final activeBudget = await repository.getCurrentBudget();
      BudgetEntity? currentBudget;
      var currentMonthSpent = 0.0;
      var currentMonthBudget = 0.0;
      if (range.coversCurrentMonth) {
        currentBudget = activeBudget;
        currentMonthSpent = await repository.getCurrentMonthSpent();
        if (currentBudget != null) {
          currentMonthBudget = currentBudget.monthlyAmount;
        }
      }

      final data = analyticsService.buildReportData(
        range: range,
        filteredExpenses: expenses,
        categories: categories,
        filter: boundedFilter,
        comparisonExpenses: comparisonExpenses,
        comparisonStart: previous?.start,
        comparisonEnd: previous?.end,
        currency: activeBudget?.currency,
        currentBudget: currentBudget,
        currentMonthSpent: currentMonthSpent,
        currentMonthBudget: currentMonthBudget,
      );

      return ReportSuccess(data);
    } catch (e) {
      return ReportError(
        ReportFailure(
          type: ReportErrorType.databaseFailure,
          message: 'Failed to load report: ${e.toString()}',
        ),
      );
    }
  }

  /// Whether [a] is more recent than [b]: the later end, then the later
  /// start, then the higher id, so the choice never depends on the order
  /// the budgets are listed in.
  static bool _isLater(BudgetEntity a, BudgetEntity b) {
    final byEnd = a.endDate.dateOnly.compareTo(b.endDate.dateOnly);
    if (byEnd != 0) return byEnd > 0;
    final byStart = a.startDate.dateOnly.compareTo(b.startDate.dateOnly);
    if (byStart != 0) return byStart > 0;
    return a.id.compareTo(b.id) > 0;
  }

  /// The stretch "This budget" is compared with: the same number of days
  /// as [range] covers (N, today included), at the start of the previous
  /// budget, the most recent budget in [budget]'s currency that ended
  /// before [budget] started. From its start to start + N − 1, stopping
  /// at its end; with that budget's own expenses only, filtered as the
  /// report is.
  ///
  /// Null when there is no such budget (the first budget, or only ones in
  /// another currency), or when it can't be read: the report then loads
  /// without a comparison.
  Future<({DateTime start, DateTime end, List<ExpenseEntity> expenses})?>
  _previousBudgetStretch(
    BudgetEntity budget,
    ReportRange range,
    ExpenseHistoryFilter filter,
  ) async {
    try {
      final starts = budget.startDate.dateOnly;
      BudgetEntity? previous;
      for (final b in await repository.getAllBudgets()) {
        if (b.id == budget.id || b.currency != budget.currency) continue;
        if (!b.endDate.dateOnly.isBefore(starts)) continue;
        if (previous == null || _isLater(b, previous)) previous = b;
      }
      if (previous == null) return null;

      final start = previous.startDate.dateOnly;
      final last = start.addDays(range.dayCount - 1);
      final ends = previous.endDate.dateOnly;
      final end = last.isAfter(ends) ? ends : last;
      final expenses = await repository.getFilteredExpenses(
        ExpenseHistoryFilter(
          categoryId: filter.categoryId,
          dateFrom: start,
          dateTo: end,
          minAmount: filter.minAmount,
          maxAmount: filter.maxAmount,
          tags: filter.tags,
          receiptOnly: filter.receiptOnly,
        ),
        budgetId: previous.id,
      );
      return (start: start, end: end, expenses: expenses);
    } catch (e) {
      debugPrint('[error] Reading the previous budget for reports: $e');
      return null;
    }
  }
}
