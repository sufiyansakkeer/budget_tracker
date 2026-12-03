import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';

/// The day cells (C4 spec §3.5 item 7) fit the row for any period length:
/// one cell per day, today outlined, the cells inside the row.
void main() {
  for (final (total, day) in [(30, 9), (31, 1), (31, 31), (90, 45)]) {
    testWidgets('every day of a $total-day period is a cell inside the row '
        '(day $day)', (tester) async {
      tester.view.physicalSize = const Size(360, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.topCenter,
                child: BudgetDayCells(totalDays: total, day: day),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final row = tester.getRect(find.byType(BudgetDayCells));
      for (var i = 0; i < total; i++) {
        final cell = find.byKey(Key('budgetDay_$i'));
        expect(cell, findsOneWidget, reason: 'day $i');
        final r = tester.getRect(cell);
        expect(r.width, greaterThan(0), reason: 'day $i');
        expect(r.left, greaterThanOrEqualTo(row.left - 0.01));
        expect(r.right, lessThanOrEqualTo(row.right + 0.01));
      }
      expect(find.bySemanticsLabel('Day $day of $total'), findsOneWidget);
    });
  }
}
