import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../settings/domain/entities/currency_entity.dart';

import '../../../dashboard/domain/entities/smart_insight_entity.dart';
import '../entities/report_data.dart';

/// Generates rule-based, human-readable [SmartInsight] messages from a
/// computed [ReportData]. Apart from small figures for the copy (weekend
/// share, amount left or over), it translates the analytics results as they
/// are. No AI or network is involved.
class ReportInsightGenerator {
  const ReportInsightGenerator();

  /// Builds a list of insights from [data], ordered by importance. Amounts
  /// are written with [money] when given (the PDF can't draw every symbol).
  List<SmartInsight> generate(
    ReportData data, {
    String Function(double amount)? money,
  }) {
    final format = money ?? (double amount) => _money(amount, data);
    if (data.isEmpty) {
      return const [
        SmartInsight(
          id: 'no_data',
          message: 'Add expenses to see personalized insights.',
          type: InsightType.info,
        ),
      ];
    }

    final insights = <SmartInsight>[];
    _addSpendingComparisonInsight(data, insights);
    _addTopCategoryInsight(data, insights);
    _addHighestSpendingDayInsight(data, insights);
    _addWeekendInsight(data, insights);
    _addProjectionInsight(data, insights, format);
    _addTrendInsight(data, insights);
    _addConsistencyInsight(data, insights);

    if (insights.isEmpty) {
      insights.add(
        SmartInsight(
          id: 'overview',
          message:
              'You spent ${format(data.overview.totalSpending)} across '
              '${data.overview.totalTransactions} transactions.',
          type: InsightType.info,
        ),
      );
    }

    return insights;
  }

  void _addSpendingComparisonInsight(
    ReportData data,
    List<SmartInsight> insights,
  ) {
    final change = data.trend.growthRate;
    if (change.abs() < 0.02) return;
    final decreased = change < 0;
    // "This budget" is compared with the start of the previous budget.
    // When that budget was shorter, the stretch is not "the same number of
    // days", so it is named ("1 – 28 Feb").
    final String than;
    if (data.comparisonStart == null) {
      than = 'than in the same number of days before this period';
    } else if (data.previousClamped) {
      final stretch = AppDates.span(
        data.previousStart,
        data.previousEnd,
        now: data.previousEnd,
      );
      than = 'than in $stretch, at the start of your previous budget';
    } else {
      than =
          'than in the same number of days at the start of your previous '
          'budget';
    }
    final percent = (change.abs() * 100).toStringAsFixed(0);
    insights.add(
      SmartInsight(
        id: decreased ? 'spending_decreased' : 'spending_increased',
        message: decreased
            ? 'You spent $percent% less $than.'
            : 'You spent $percent% more $than.',
        type: decreased ? InsightType.positive : InsightType.warning,
      ),
    );
  }

  void _addTopCategoryInsight(ReportData data, List<SmartInsight> insights) {
    if (data.categoryAnalytics.isEmpty) return;
    final top = data.categoryAnalytics.first;
    insights.add(
      SmartInsight(
        id: 'top_category',
        message:
            '${top.categoryName} accounts for '
            '${top.percentageOfTotal.toStringAsFixed(0)}% of your spending.',
        type: InsightType.info,
      ),
    );
  }

  void _addHighestSpendingDayInsight(
    ReportData data,
    List<SmartInsight> insights,
  ) {
    final day = data.timeAnalytics.highestSpendingWeekday;
    if (day == null) return;
    final names = _weekdayNames();
    insights.add(
      SmartInsight(
        id: 'highest_spending_day',
        message:
            '${names[day - 1]}s cost the most on average during this period.',
        type: InsightType.info,
      ),
    );
  }

  void _addWeekendInsight(ReportData data, List<SmartInsight> insights) {
    final time = data.timeAnalytics;
    final total = time.weekdaySpending + time.weekendSpending;
    if (total <= 0) return;
    final weekendRatio = time.weekendSpending / total;
    if (weekendRatio > 0.45) {
      insights.add(
        const SmartInsight(
          id: 'weekend_spending',
          message:
              'Weekends account for a large share of your spending in this '
              'period.',
          type: InsightType.warning,
        ),
      );
    }
  }

  void _addProjectionInsight(
    ReportData data,
    List<SmartInsight> insights,
    String Function(double amount) money,
  ) {
    if (data.currentBudget == null || data.currentMonthBudget <= 0) return;
    final spent = data.currentMonthSpent;
    final budget = data.currentMonthBudget;
    if (spent < budget) {
      final projectedSavings = budget - spent;
      insights.add(
        SmartInsight(
          id: 'projected_savings',
          message:
              'Your active budget still has ${money(projectedSavings)} '
              'left for its period.',
          type: InsightType.positive,
        ),
      );
    } else {
      final overspent = spent - budget;
      insights.add(
        SmartInsight(
          id: 'budget_exceeded',
          message:
              "You've spent ${money(overspent)} more than your active "
              "budget's total amount.",
          type: InsightType.negative,
        ),
      );
    }
  }

  void _addTrendInsight(ReportData data, List<SmartInsight> insights) {
    if (data.trend.isImproving) {
      insights.add(
        const SmartInsight(
          id: 'trend_improving',
          message:
              'You spent less in the second half of this period than in the '
              'first half.',
          type: InsightType.positive,
        ),
      );
    }
  }

  void _addConsistencyInsight(ReportData data, List<SmartInsight> insights) {
    if (data.trend.consistencyScore >= 0.7 && data.trend.dailyAverage > 0) {
      insights.add(
        const SmartInsight(
          id: 'consistent_spending',
          message: 'Your daily spending is very consistent in this period.',
          type: InsightType.info,
        ),
      );
    }
  }

  String _money(double amount, ReportData data) {
    // The report's own currency: set for every period, unlike the budget
    // snapshot, which is only attached for the current month (the same ₹
    // fallback the report's figures had before).
    final currency = currencyByCode(
      data.currency ?? data.currentBudget?.currency,
    ).code;
    // At the currency's precision, as every figure on Reports (UX-087):
    // whole units turned 0.60 left into "1".
    return CurrencyFormatter.format(
      amount,
      code: currency,
      decimalDigits: CurrencyFormatter.exactDisplayDigits(
        amount,
        code: currency,
      ),
    );
  }

  List<String> _weekdayNames() {
    return const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
  }
}
