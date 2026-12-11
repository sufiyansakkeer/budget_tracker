import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_group.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/day_marker.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_group_header.dart';

void main() {
  final day = DateTime(2026, 10, 7);
  final group = ExpenseGroup(
    type: ExpenseGroupType.earlier,
    date: day,
    expenses: [
      ExpenseEntity(
        id: 'gift',
        budgetId: 'b',
        amount: 4577,
        categoryId: 'shopping',
        date: day,
        time: day,
        createdAt: day,
        updatedAt: day,
      ),
    ],
  );

  Future<void> pump(WidgetTester tester, {DayTarget? target}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExpenseGroupHeader(
              group: group,
              currency: 'INR',
              dayTarget: target,
            ),
          ),
        ),
      );

  DayMarkerKind marker(WidgetTester tester) =>
      tester.widget<DayMarker>(find.byType(DayMarker)).kind;

  testWidgets('without a target: the day\'s total, as before', (tester) async {
    await pump(tester);
    expect(find.text('Spent ₹4,577'), findsOneWidget);
    expect(marker(tester), DayMarkerKind.plain);
  });

  testWidgets('over the day\'s target: a crossed ring and how far over', (
    tester,
  ) async {
    await pump(
      tester,
      target: DayTarget(date: day, target: 1016, spent: 4577, result: -3561),
    );
    expect(marker(tester), DayMarkerKind.over);
    expect(find.text('₹4,577 of ₹1,016'), findsOneWidget);
    expect(find.text('₹3,561 over'), findsOneWidget);
    // Spec §3.3: a 22 dp marker.
    expect(tester.getSize(find.byType(DayMarker)).width, 22);
    expect(find.text('Spent ₹4,577'), findsNothing);
  });

  testWidgets('under it: by how much, of the floored target', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      target: DayTarget(
        date: day,
        target: 867.6299,
        spent: 570,
        result: 297.6299,
      ),
    );
    expect(marker(tester), DayMarkerKind.under);
    expect(find.text('₹297.62 under'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Wed 7 Oct, ₹570 of ₹867\.62, ₹297\.62 under, 1 item$'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('at 200 % text in a 360 dp frame the result wraps and holds', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ExpenseGroupHeader(
              group: group,
              currency: 'INR',
              dayTarget: DayTarget(
                date: day,
                target: 4862.2199,
                spent: 4577,
                result: 285.2199,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final result = find.text('₹285.21 under', findRichText: true);
    expect(result, findsOneWidget);
    expect(tester.getTopRight(result).dx, lessThanOrEqualTo(360));
  });
}
