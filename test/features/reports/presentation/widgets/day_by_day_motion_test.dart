import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/navigation/recorded_expense.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';

import '../reports_demo_fixture.dart';

/// Reports' motion (C4 spec §5 demo 5): Dinner out ₹700 recorded tonight
/// moves today's stop from its old height to its new one (200 ms,
/// ease-out), its link to yesterday cross-fades to the new copy (160 ms),
/// and today's table cells cross-fade to "₹131.82 over".
void main() {
  List<DayTarget> over() {
    final days = ReportsDemo.days();
    days[8] = DayTarget(
      date: DateTime(2026, 12, 9),
      target: 868.18,
      spent: 1000,
      result: -131.82,
    );
    return days;
  }

  Widget chart(List<DayTarget> days, {bool reduced = false}) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 2400),
        disableAnimations: reduced,
      ),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DayByDay(
            days: days,
            today: ReportsDemo.today,
            currency: 'INR',
            budgetId: 'december',
          ),
        ),
      ),
    ),
  );

  Future<void> start(WidgetTester tester, {bool reduced = false}) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(chart(ReportsDemo.days(), reduced: reduced));
    await tester.pumpAndSettle();
  }

  CustomPaint todayLayer(WidgetTester tester) =>
      tester.widget<CustomPaint>(find.byKey(DayByDay.todayKey));

  TodayStopView painter(WidgetTester tester) =>
      todayLayer(tester).painter! as TodayStopView;

  Size layerSize(WidgetTester tester) =>
      tester.getSize(find.byKey(DayByDay.todayKey));

  testWidgets("charts: today's stop rises over 200 ms on ease-out", (
    tester,
  ) async {
    await start(tester);
    final size = layerSize(tester);
    final y0 = painter(tester).drawnCenterY(size);

    await tester.pumpWidget(chart(over()));
    await tester.pump();
    final y1 = painter(tester).targetCenterY(size);
    expect(y1, lessThan(y0));
    // Starts where it was.
    expect(painter(tester).drawnCenterY(size), closeTo(y0, 0.01));

    await tester.pump(const Duration(milliseconds: 100));
    final e = AppMotion.lineOut.transform(0.5);
    expect(
      painter(tester).drawnCenterY(size),
      closeTo(y0 + (y1 - y0) * e, 0.01),
    );
    // The links cross-fade over 160 ms.
    final (oldLink, newLink) = painter(tester).linkOpacities;
    expect(oldLink, closeTo(1 - AppMotion.lineIn.transform(100 / 160), 1e-6));
    expect(newLink, closeTo(AppMotion.lineOut.transform(100 / 160), 1e-6));
    await tester.pump(const Duration(milliseconds: 101));
    expect(painter(tester).drawnCenterY(size), closeTo(y1, 1e-9));
  });

  testWidgets("charts: today's cells cross-fade, the new copy said once", (
    tester,
  ) async {
    await start(tester);
    await tester.pumpWidget(chart(over()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('₹568.18 left', findRichText: true), findsOneWidget);
    expect(find.text('₹131.82 over', findRichText: true), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('568.18 left')), findsNothing);
    handle.dispose();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(find.text('₹568.18 left', findRichText: true), findsNothing);
    expect(find.text('₹131.82 over', findRichText: true), findsOneWidget);
  });

  testWidgets('charts: reduced motion jumps in one pump', (tester) async {
    await start(tester, reduced: true);
    await tester.pumpWidget(chart(over(), reduced: true));
    await tester.pump();
    final size = layerSize(tester);
    expect(
      painter(tester).drawnCenterY(size),
      closeTo(painter(tester).targetCenterY(size), 1e-9),
    );
    expect(find.text('₹568.18 left', findRichText: true), findsNothing);
  });

  testWidgets('charts: the note says it verbatim once (spec §5 demo 5)', (
    tester,
  ) async {
    RecordedExpenseSlot.clock = () => DateTime(2026, 12, 9, 20, 30);
    addTearDown(() {
      RecordedExpenseSlot.clock = DateTime.now;
      RecordedExpenseSlot.instance.value = null;
    });
    await start(tester);
    // No gap before anything is recorded.
    expect(tester.getSize(find.byKey(const Key('recordedNote'))).height, 0);
    Rect plot() => tester.getRect(find.byKey(DayByDay.plotKey));
    double tableTop() => tester
        .getTopLeft(find.bySemanticsLabel(RegExp('^Day by day: spent')))
        .dy;
    final handle = tester.ensureSemantics();

    RecordedExpenseSlot.record(
      RecordedExpense(
        expenseId: 'dinner',
        budgetId: 'december',
        title: 'Dinner out',
        amount: 700,
        currency: 'INR',
        at: DateTime(2026, 12, 9, 20, 30),
      ),
    );
    await tester.pump();
    // The space is reserved before the figures land.
    expect(
      tester.getSize(find.byKey(const Key('recordedNote'))).height,
      greaterThan(0),
    );
    final plot0 = plot();
    final table0 = tableTop();

    await tester.pumpWidget(chart(over()));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      // The chart and the table stay put while the stop moves.
      expect(plot(), plot0);
      expect(tableTop(), table0);
    }
    handle.dispose();
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Dinner out ₹700 recorded. Today is ₹131.82 over its amount, which '
        'stays ₹868.18.',
      ),
      findsOneWidget,
    );
    expect(RecordedExpenseSlot.instance.value, isNull);
  });

  testWidgets('charts: an expense in another budget reserves nothing here', (
    tester,
  ) async {
    RecordedExpenseSlot.clock = () => DateTime(2026, 12, 9, 20, 30);
    addTearDown(() {
      RecordedExpenseSlot.clock = DateTime.now;
      RecordedExpenseSlot.instance.value = null;
    });
    await start(tester);
    RecordedExpenseSlot.record(
      RecordedExpense(
        expenseId: 'lunch',
        budgetId: 'personal',
        title: 'Lunch',
        amount: 700,
        currency: 'INR',
        at: DateTime(2026, 12, 9, 20, 30),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byKey(const Key('recordedNote'))).height, 0);
    await tester.pumpWidget(chart(over()));
    await tester.pumpAndSettle();
    expect(find.textContaining('recorded'), findsNothing);
    expect(tester.getSize(find.byKey(const Key('recordedNote'))).height, 0);
  });
}
