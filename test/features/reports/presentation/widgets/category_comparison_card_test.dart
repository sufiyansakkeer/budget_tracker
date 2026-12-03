import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/reports/domain/entities/category_comparison.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/presentation/widgets/category_comparison_card.dart';
import 'package:monivo/features/reports/presentation/widgets/chart_card.dart';
import 'package:monivo/features/reports/presentation/widgets/report_copy.dart';

void main() {
  final range = ReportRange(
    start: DateTime(2026, 9, 8),
    end: DateTime(2026, 9, 14),
    period: ReportPeriod.custom,
  );

  Widget harness(List<CategoryComparison> comparison) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: SingleChildScrollView(
        child: CategoryComparisonCard(
          comparison: comparison,
          categories: defaultCategories,
          range: range,
          currency: 'INR',
        ),
      ),
    ),
  );

  const up = CategoryComparison(
    categoryId: 'food',
    categoryName: 'Food',
    colorHex: '#FF6B6B',
    currentAmount: 600,
    previousAmount: 500,
  );
  const down = CategoryComparison(
    categoryId: 'fuel',
    categoryName: 'Fuel',
    colorHex: '#FF9F43',
    currentAmount: 100,
    previousAmount: 400,
  );
  const fresh = CategoryComparison(
    categoryId: 'travel',
    categoryName: 'Travel',
    colorHex: '#54A0FF',
    currentAmount: 200,
    previousAmount: 0,
  );

  testWidgets('hasComparison is false without a previous period', (
    tester,
  ) async {
    expect(CategoryComparisonCard.hasComparison(const [fresh]), isFalse);
    expect(CategoryComparisonCard.hasComparison(const [up]), isTrue);
  });

  group('"This budget" info sheet (compared with the previous budget)', () {
    test('the wording, verbatim', () {
      expect(
        ReportCopy.comparisonWhatPreviousBudget,
        'Which categories you spent more or less on than at the start of '
        'your previous budget.',
      );
      expect(
        ReportCopy.comparisonHowPreviousBudget,
        'For every category: Change = This period − Previous period. The '
        'previous period is the start of your previous budget in the same '
        'currency, as many days as this one, or fewer if that budget was '
        'shorter. Categories are ordered by the size of the change, biggest '
        'first.',
      );
    });

    testWidgets('the card uses it when the stretch is the previous budget', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: CategoryComparisonCard(
                comparison: const [up],
                categories: defaultCategories,
                range: range,
                currency: 'INR',
                previousStart: DateTime(2026, 8, 1),
                previousEnd: DateTime(2026, 8, 7),
                previousBudget: true,
              ),
            ),
          ),
        ),
      );
      final card = tester.widget<ChartCard>(find.byType(ChartCard));
      expect(card.info?.whatIsThis, ReportCopy.comparisonWhatPreviousBudget);
      expect(
        card.info?.howIsItCalculated,
        ReportCopy.comparisonHowPreviousBudget,
      );
    });
  });

  testWidgets('shows the compared window in the caption', (tester) async {
    await tester.pumpWidget(harness(const [up]));
    await tester.pumpAndSettle();
    // UX-093: the shared compact span, one style with the other ranges.
    expect(
      find.textContaining(
        'Compared with ${ReportCopy.span(DateTime(2026, 9, 1), DateTime(2026, 9, 7))} ',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('7 days'), findsOneWidget);
  });

  testWidgets('labels increases, decreases and new categories', (tester) async {
    await tester.pumpWidget(harness(const [up, down, fresh]));
    await tester.pumpAndSettle();

    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Fuel'), findsOneWidget);
    expect(find.text('Travel'), findsOneWidget);

    expect(find.textContaining('20%'), findsOneWidget, reason: 'food +20%');
    expect(find.textContaining('75%'), findsOneWidget, reason: 'fuel −75%');
    expect(find.text('New'), findsOneWidget);
    // C4: the arrows of "Where it went" (arrow-up-right, -down-right).
    expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);
    expect(find.byIcon(Icons.south_east_rounded), findsOneWidget);
  });

  testWidgets('fix round 1: no amounts, which "Where it went" already says '
      '(each figure once)', (tester) async {
    await tester.pumpWidget(harness(const [up, down, fresh]));
    await tester.pumpAndSettle();
    expect(find.text('+20%'), findsOneWidget);
    expect(find.text('−75%'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });

  testWidgets('lists at most five categories', (tester) async {
    final many = [
      for (var i = 0; i < 8; i++)
        CategoryComparison(
          categoryId: 'c$i',
          categoryName: 'Cat $i',
          colorHex: '#FF6B6B',
          currentAmount: (8 - i) * 100,
          previousAmount: 10,
        ),
    ];
    await tester.pumpWidget(harness(many));
    await tester.pumpAndSettle();

    expect(find.text('Cat 0'), findsOneWidget);
    expect(find.text('Cat 4'), findsOneWidget);
    expect(find.text('Cat 5'), findsNothing);
  });

  testWidgets('each row exposes a readable semantics label', (tester) async {
    await tester.pumpWidget(harness(const [down]));
    await tester.pumpAndSettle();
    final node = tester.getSemantics(
      find.byKey(const ValueKey('comparison_fuel')),
    );
    expect(node.label, contains('Fuel'));
    expect(node.label, contains('down'));
  });

  group('UX-087: figures at the currency precision', () {
    Widget omr(List<CategoryComparison> comparison) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: CategoryComparisonCard(
            comparison: comparison,
            categories: defaultCategories,
            range: range,
            currency: 'OMR',
          ),
        ),
      ),
    );

    testWidgets('400 fils of change is a change, not "Same"', (tester) async {
      await tester.pumpWidget(
        omr(const [
          CategoryComparison(
            categoryId: 'food',
            categoryName: 'Food',
            colorHex: '#FF6B6B',
            currentAmount: 10.65,
            previousAmount: 10.25,
          ),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Same'), findsNothing);
      // 0.400 of 10.250 (fix round 1: the percentage, not the amount).
      expect(find.text('+4%'), findsOneWidget);
    });

    testWidgets('a change below one fils is "Same"', (tester) async {
      await tester.pumpWidget(
        omr(const [
          CategoryComparison(
            categoryId: 'food',
            categoryName: 'Food',
            colorHex: '#FF6B6B',
            currentAmount: 10.2501,
            previousAmount: 10.25,
          ),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Same'), findsOneWidget);
    });
  });
}
