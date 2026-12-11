@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/presentation/pages/evening_review_screen.dart';

import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import 'golden_harness.dart';

void main() {
  // The evening review on Wed 9 Dec (spec §8): ₹300 of ₹868.18 spent;
  // Done says what happens to the day.
  testWidgets('evening review', (tester) async {
    RecentExpenseEntity x(
      String id,
      String note,
      double amount,
      int h,
      int m,
    ) => homeExpense(id, note, amount, h, m);
    await expectGoldenMatrix(
      tester,
      'evening_review',
      EveningReviewScreen(
        load: () async => (
          homeEntity(HomeScenario.home),
          [
            x('lunch', 'Lunch', 120, 13, 10),
            x('auto', 'Auto to office', 120, 9, 15),
            x('chai', 'Chai and samosa', 60, 8, 40),
          ],
        ),
        onAddForgotten: (_) async {},
        now: () => DateTime(2026, 12, 9, 21, 30),
      ),
      size: const Size(360, 1100),
    );
  }, skip: goldenSkip);
}
