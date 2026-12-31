import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/report_budget_view.dart';

import '../../../../goldens/golden_harness.dart';
import '../reports_demo_fixture.dart';
import '../two_budgets_harness.dart';

const double _width = 360;
const double _above = 900;

/// The card's edge and the space over the plot, which nothing draws in.
const double _cardTop = 9;

/// However the scale changes, both lines stay inside the plot in every
/// frame.
void main() {
  setUpAll(loadAppFonts);

  DayLine line(
    String id, {
    required double target,
    required double spent,
    required int days,
    Map<int, double> on = const {},
    bool today = false,
  }) => DayLine(
    id: id,
    name: id,
    days: DayByDay.figuresOf(
      [
        for (var i = 1; i <= days; i++)
          DayTarget(
            date: DateTime(2026, 11, i),
            target: target,
            spent: on[i] ?? spent,
            result: target - (on[i] ?? spent),
          ),
      ],
      today: today ? DateTime(2026, 11, days) : null,
      currency: 'INR',
    ),
  );

  final picture = GlobalKey();

  Widget page(DayLine shown, DayLine? behind, {String currency = 'INR'}) =>
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: RepaintBoundary(
          key: picture,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.only(top: _above),
              child: DayCompareChart(
                shown: shown,
                behind: behind,
                dayCount: 30,
                currency: currency,
              ),
            ),
          ),
        ),
      );

  /// Everything drawn above the plot, the space over it in the card
  /// included.
  Future<Uint32List> abovePlot(WidgetTester tester) async {
    final boundary =
        picture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = (await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    image.dispose();
    return bytes.buffer.asUint32List(0, (_width * (_above + _cardTop)).round());
  }

  Future<void> expectInside(
    WidgetTester tester, {
    required Widget from,
    required Widget to,
    Duration after = const Duration(milliseconds: 500),
  }) async {
    tester.view.physicalSize = const Size(_width, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(from);
    await tester.pump(after);
    await tester.pumpWidget(to);
    final frames = <Uint32List>[];
    for (var ms = 0; ms <= 400; ms += 10) {
      frames.add(await abovePlot(tester));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pumpAndSettle();
    final rest = await abovePlot(tester);
    expect(
      [
        for (final (i, frame) in frames.indexed)
          if (!_same(frame, rest)) '${i * 10} ms',
      ],
      isEmpty,
      reason: 'frames that drew above the plot',
    );
  }

  final running = line(
    'december',
    target: 850,
    spent: 700,
    days: 9,
    today: true,
  );
  final oneBigDay = line(
    'november',
    target: 850,
    spent: 700,
    days: 30,
    on: {12: 4800},
  );

  testWidgets('one big day in the budget behind, landing after the first '
      'drawing began', (tester) async {
    await expectInside(
      tester,
      from: page(running, null),
      to: page(running, oneBigDay),
      after: const Duration(milliseconds: 60),
    );
  });

  testWidgets('a big day that goes away again', (tester) async {
    await expectInside(
      tester,
      from: page(running, oneBigDay),
      to: page(running, line('november', target: 850, spent: 700, days: 30)),
    );
  });

  for (final (name, before, after, currency) in [
    ('a budget a third the size', 850.0, 300.0, 'INR'),
    ('a budget three times the size', 300.0, 850.0, 'INR'),
    ('rupees to dollars', 850.0, 30.0, 'USD'),
    ('dollars to rupees', 30.0, 850.0, 'INR'),
  ]) {
    testWidgets(name, (tester) async {
      await expectInside(
        tester,
        from: page(
          line('a', target: before, spent: before * 1.05, days: 30),
          line('b', target: before, spent: before * 0.95, days: 30),
        ),
        to: page(
          line('c', target: after, spent: after * 0.9, days: 9, today: true),
          line('d', target: after, spent: after * 1.05, days: 30),
          currency: currency,
        ),
      );
    });
  }

  testWidgets('a running budget leaving for a smaller one', (tester) async {
    await expectInside(
      tester,
      from: page(running, oneBigDay),
      to: page(line('c', target: 300, spent: 280, days: 30), null),
    );
  });

  testWidgets('turned round mid-way between two sizes', (tester) async {
    final small = page(
      line('c', target: 300, spent: 280, days: 9, today: true),
      line('d', target: 300, spent: 250, days: 30),
    );
    final large = page(
      line('a', target: 850, spent: 900, days: 30),
      line('b', target: 850, spent: 800, days: 30),
    );
    tester.view.physicalSize = const Size(_width, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(large);
    await tester.pumpAndSettle();
    await expectInside(
      tester,
      from: small,
      to: large,
      after: const Duration(milliseconds: 90),
    );
  });

  testWidgets('an active budget in another currency: another page, which '
      'cross-fades', (tester) async {
    BudgetEntity budget(String id, int month, double amount, String currency) =>
        ReportsDemo.budget().copyWith(
          id: id,
          name: id,
          monthlyAmount: amount,
          currency: currency,
          startDate: DateTime(2026, month, 1),
          endDate: DateTime(2026, month, 30),
        );
    final budgets = [
      budget('rupeesDec', 12, 25000, 'INR'),
      budget('rupeesNov', 11, 25000, 'INR'),
      budget('dollarsDec', 12, 900, 'USD'),
      budget('dollarsNov', 11, 900, 'USD'),
    ];
    final engine = SafeToSpendCalculator(BudgetCalculationService());
    final harness = TwoBudgets(
      all: budgets,
      spent: [
        for (final b in budgets)
          ExpenseEntity(
            id: 'x_${b.id}',
            budgetId: b.id,
            amount: b.monthlyAmount / 30,
            categoryId: 'food',
            date: b.startDate,
            time: b.startDate,
            createdAt: b.startDate,
            updatedAt: b.startDate,
          ),
      ],
    );
    harness.budgets.activeId = 'rupeesDec';
    for (final b in budgets) {
      final month = b.startDate.month;
      final days = month == 12 ? 9 : 30;
      final each = b.monthlyAmount / 30;
      harness.days[b.id] = ReportBudgetDays(
        days: [
          for (var i = 1; i <= days; i++)
            DayTarget(
              date: DateTime(2026, month, i),
              target: each,
              spent: each,
              result: 0,
            ),
        ],
        today: DateTime(2026, month, days),
        endDate: b.endDate,
        safeToSpend: engine.calculate(
          SafeToSpendInput(
            budgetId: b.id,
            budgetName: b.name,
            currency: b.currency,
            startDate: b.startDate,
            endDate: b.endDate,
            today: ReportsDemo.today,
            budgetAmount: b.monthlyAmount,
            periodSpent: days * each,
            todaySpent: 0,
            commitments: const [],
          ),
        ),
      );
    }
    await harness.open(tester);
    final rupees = tester.state(find.byType(ReportBudgetView));
    harness.budgets.activeId = 'dollarsDec';
    RefreshBuses.budgets.notifyChanged();
    await tester.pumpAndSettle();
    expect(find.byType(DayCompareChart), findsOneWidget);
    expect(tester.state(find.byType(ReportBudgetView)), isNot(same(rupees)));
  });
}

bool _same(Uint32List a, Uint32List b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
