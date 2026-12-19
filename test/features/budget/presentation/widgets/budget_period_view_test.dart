import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_period_view.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';

import '../../../dashboard/presentation/widgets/home_spec_fixtures.dart';

/// The day cells (spec §3.5 item 7) fit the row for any period length:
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

  group('a new total cross-fades in place, as the key beside it does', () {
    BudgetEntity budgetOf(SafeToSpendEntity e) => BudgetEntity(
      id: e.budgetId,
      name: e.budgetName,
      monthlyAmount: e.budgetAmount,
      remainingAmount: e.availableBalance,
      currency: e.currency,
      startDate: e.startDate,
      endDate: e.endDate,
      createdAt: e.startDate,
      updatedAt: e.startDate,
    );
    final before = homeEntity(HomeScenario.home);
    final after = homePersonal();
    Finder header(SafeToSpendEntity e) => find.text(
      '${LineCopy.amount(e.budgetAmount, e.currency)} budget',
      findRichText: true,
    );

    /// The period view showing [before] until [shown] is set to [after].
    Future<ValueNotifier<SafeToSpendEntity>> pumpView(
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final shown = ValueNotifier(before);
      addTearDown(shown.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ValueListenableBuilder(
                valueListenable: shown,
                builder: (_, e, _) => BudgetPeriodView(
                  budget: budgetOf(e),
                  e: e,
                  expenseCount: 3,
                  others: const [],
                  onShowWorking: () {},
                  onChangeTarget: () {},
                  onOpenBills: () {},
                  onOpenSpent: () {},
                  onAllBudgets: () {},
                  onOpenOther: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return shown;
    }

    testWidgets('the old total fades out under the new one, then leaves', (
      tester,
    ) async {
      final shown = await pumpView(tester);
      expect(header(before), findsOneWidget);

      shown.value = after;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));
      expect(header(before), findsOneWidget, reason: 'still fading out');
      expect(header(after), findsOneWidget);
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(of: header(before), matching: find.byType(FadeTransition))
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(header(before), findsNothing);
      expect(header(after), findsOneWidget);
      // Said once, as before.
      expect(
        find.bySemanticsLabel(
          '${LineCopy.amount(after.budgetAmount, after.currency)} budget',
        ),
        findsOneWidget,
      );
    });

    testWidgets('with reduced motion the new total is there at once', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final shown = await pumpView(tester);

      shown.value = after;
      await tester.pump();
      expect(header(before), findsNothing);
      expect(header(after), findsOneWidget);
    });
  });
}
