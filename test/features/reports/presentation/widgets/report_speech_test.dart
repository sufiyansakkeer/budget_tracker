import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/reports/domain/entities/report_data.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/presentation/widgets/category_comparison_card.dart';
import 'package:monivo/features/reports/presentation/widgets/report_headline.dart';

import '../../../dashboard/presentation/line/home_harness.dart';

/// UX-046 on Reports: the Omani rial sign (U+20C4) is drawn from the app's
/// fonts, but speech engines skip it, so the headline, its change line and
/// the forecast say "OMR" to a screen reader; the text on screen keeps the
/// sign.
void main() {
  const sign = CurrencyFormatter.omaniRialSign;

  ExpenseEntity spent(String id, double amount, String category, DateTime d) =>
      ExpenseEntity(
        id: id,
        budgetId: 'muscat',
        amount: amount,
        categoryId: category,
        date: d,
        time: d,
        createdAt: d,
        updatedAt: d,
      );

  /// An OMR report for 1 – 9 Dec compared with 1 – 9 Nov.
  ReportData omr() =>
      AnalyticsService(clock: () => DateTime(2026, 12, 9, 10)).buildReportData(
        range: ReportRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 9),
          period: ReportPeriod.custom,
        ),
        filteredExpenses: [
          spent('d1', 12.5, 'food', DateTime(2026, 12, 2)),
          spent('d2', 3.25, 'fuel', DateTime(2026, 12, 4)),
        ],
        comparisonExpenses: [
          spent('n1', 20, 'food', DateTime(2026, 11, 2)),
          spent('n2', 1, 'fuel', DateTime(2026, 11, 3)),
        ],
        comparisonStart: DateTime(2026, 11, 1),
        comparisonEnd: DateTime(2026, 11, 9),
        categories: defaultCategories,
        filter: const ExpenseHistoryFilter(),
        currency: 'OMR',
      );

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectNoSign(WidgetTester tester) {
    final held = semanticsInOrder(tester).where((s) => s.contains(sign));
    expect(held, isEmpty, reason: 'a screen reader would skip the sign');
  }

  testWidgets('the headline and its change line say OMR', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      ReportHeadline(
        data: omr(),
        currency: 'OMR',
        today: DateTime(2026, 12, 9),
        budgetName: 'Muscat',
      ),
    );

    // The text on screen keeps the sign.
    expect(find.textContaining(sign), findsWidgets);
    final spoken = semanticsInOrder(tester).join('\n');
    expect(spoken, contains('OMR 15.750 spent, 1 – 9 Dec'));
    expect(spoken, contains('Daily average OMR 1.750'));
    expect(spoken, contains('OMR 5.250 less than 1 – 9 Nov.'));
    expectNoSign(tester);
    handle.dispose();
  });

  testWidgets('the forecast says OMR', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      ReportForecast(
        margin: 34.25,
        average: 1.75,
        endDate: DateTime(2026, 12, 30),
        currency: 'OMR',
      ),
    );

    expect(find.textContaining(sign), findsWidgets);
    final spoken = semanticsInOrder(tester).join('\n');
    expect(spoken, contains('About OMR 34.250 free on 30 Dec'));
    expect(spoken, contains('your average of OMR 1.750 a day'));
    expectNoSign(tester);
    handle.dispose();
  });

  testWidgets('the comparison card holds no sign for a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final data = omr();
    await pump(
      tester,
      CategoryComparisonCard(
        comparison: data.categoryComparison,
        categories: data.categories,
        range: data.range,
        currency: 'OMR',
        previousStart: data.previousStart,
        previousEnd: data.previousEnd,
        previousBudget: true,
      ),
    );

    expect(semanticsInOrder(tester), contains('Food: down 38%'));
    expectNoSign(tester);
    handle.dispose();
  });
}
