import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_period_view.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';

import '../../../dashboard/presentation/widgets/home_spec_fixtures.dart';

/// Plan → Budget's running budget when its figures change.
void main() {
  group('a new total rolls in place', () {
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

    testWidgets('the figure rolls to the new total, said once and at once', (
      tester,
    ) async {
      final shown = await pumpView(tester);
      expect(header(before), findsOneWidget);
      Finder rolling() => find.descendant(
        of: find.byKey(const Key('budgetTotal')),
        matching: find.byType(RollingText),
      );
      expect(rolling(), findsNothing);
      final spoken = find.bySemanticsLabel(
        '${LineCopy.amount(after.budgetAmount, after.currency)} budget',
      );

      shown.value = after;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));
      expect(rolling(), findsOneWidget);
      expect(spoken, findsOneWidget);

      await tester.pumpAndSettle();
      expect(rolling(), findsNothing);
      expect(header(before), findsNothing);
      expect(header(after), findsOneWidget);
      expect(spoken, findsOneWidget);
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
