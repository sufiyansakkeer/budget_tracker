import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';
import 'package:monivo/core/biometric/app_lock_bloc.dart';
import 'package:monivo/core/biometric/app_lock_event.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/day_marker.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/main.dart';

import 'helpers/in_memory_database.dart';

/// The dock end to end in the real app (real router, DI and database,
/// in memory): every tab of Today | Spending | + | Plan | Settings shows
/// its face for a running budget with spending today; Spending groups the
/// expenses by day or by category, and Plan holds Budget, Bills and Pay
/// later.
void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'isFirstLaunch': false});
    if (!getIt.isRegistered<SharedPreferences>()) {
      await initDependencyInjection(database: await createInMemoryDatabase());
    }
  });

  /// Lets loads finish without waiting for endless animations to settle.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('Today, Spending, +, Plan and Settings', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await tester.runAsync(() async {
      final budgets = getIt<ManageBudgetUseCase>();
      await budgets.create(
        BudgetEntity(
          id: 'household',
          name: 'Household',
          monthlyAmount: 31000,
          remainingAmount: 31000,
          currency: 'INR',
          startDate: today.subtract(const Duration(days: 7)),
          endDate: DateTime(today.year, today.month, today.day + 23),
          createdAt: today,
          updatedAt: today,
        ),
      );
      await budgets.setActive('household');
      await getIt<ExpenseRepository>().createExpense(
        ExpenseEntity(
          id: 'lunch',
          budgetId: 'household',
          amount: 390,
          categoryId: 'food',
          date: today,
          time: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
    });
    getIt<AppLockBloc>().add(const AppAuthenticated());

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SmartBudgetApp())),
    );
    await settle(tester);

    // Today: today's amount as the platform on the line, what is left
    // said once, Spent today, Coming up, then tomorrow's amount and how
    // it's worked out (the budget's map moved to that sheet and Reports).
    expect(find.byKey(const ValueKey('hero_household')), findsOneWidget);
    expect(find.byKey(const Key('lineRow')), findsOneWidget);
    expect(find.textContaining('left today'), findsOneWidget);
    expect(find.byKey(const Key('comingUp')), findsOneWidget);
    expect(find.text('Spent today'), findsOneWidget);
    expect(find.text('How it’s worked out'), findsOneWidget);
    expect(find.text('Tomorrow and every day after, about'), findsOneWidget);

    // +: New expense, straight away (D4).
    await tester.tap(find.byKey(const Key('nav_add')));
    await settle(tester);
    expect(find.text('New expense'), findsOneWidget);
    await tester.tap(find.byKey(const Key('quickAddClose')));
    await settle(tester);
    expect(find.text('New expense'), findsNothing);

    // Spending, by day: today's header carries its marker and result, under
    // "Day by day", folded.
    await tester.tap(find.byKey(const Key('nav_spending')));
    await settle(tester);
    expect(find.text('Spending'), findsWidgets);
    expect(find.byKey(const Key('dayByDayFold')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is DayMarker && w.kind == DayMarkerKind.today,
      ),
      findsOneWidget,
    );
    expect(find.textContaining(' left'), findsWidgets);

    // By category: Food ranked, with lunch under it.
    await tester.tap(find.byKey(const Key('spendingTab_category')));
    await settle(tester);
    expect(find.byKey(const Key('spendingCategory_food')), findsOneWidget);
    expect(
      find.byKey(const Key('spendingCategoryExpense_lunch')),
      findsOneWidget,
    );
    expect(
      AppRouter.router.routerDelegate.currentConfiguration.uri.toString(),
      '/app/expenses?view=category',
    );

    // Food's row opens By day showing only Food, with a chip to clear it.
    await tester.tap(find.byKey(const Key('spendingCategory_food')));
    await settle(tester);
    expect(find.byKey(const Key('spendingCategory_food')), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is DayMarker && w.kind == DayMarkerKind.today,
      ),
      findsOneWidget,
    );
    expect(find.text('Food'), findsWidgets);

    // An old link to Reports opens Spending by category.
    AppRouter.router.go(AppRouter.reportsPath);
    await settle(tester);
    expect(find.byKey(const Key('spendingCategory_food')), findsOneWidget);

    // Plan opens on Budget: the active budget's period, its total and the
    // budget track (spec §3.5).
    await tester.tap(find.byKey(const Key('nav_plan')));
    await settle(tester);
    expect(find.byKey(const Key('planTab_budget')), findsOneWidget);
    expect(find.text('₹31,000 budget', findRichText: true), findsOneWidget);
    expect(find.byType(BudgetTrack), findsOneWidget);

    // Pay later in two taps from anywhere: Plan, then its tab.
    await tester.tap(find.byKey(const Key('planTab_payLater')));
    await settle(tester);
    expect(find.text('No tabs yet'), findsOneWidget);

    // Bills.
    await tester.tap(find.byKey(const Key('planTab_bills')));
    await settle(tester);
    expect(find.text('No bills yet'), findsOneWidget);

    // An old link to the Pay later root lands on Plan's Pay later tab.
    AppRouter.router.go(AppRouter.homePath);
    await settle(tester);
    AppRouter.router.go('/app/pay-later');
    await settle(tester);
    expect(find.text('No tabs yet'), findsOneWidget);
    expect(
      AppRouter.router.routerDelegate.currentConfiguration.uri.toString(),
      '/app/plan?tab=payLater',
    );

    // Settings is a tab of its own, under the dock, with Tools.
    await tester.tap(find.byKey(const Key('nav_settings')));
    await settle(tester);
    expect(find.text('Your data'), findsOneWidget);
    expect(find.text('Tools'), findsOneWidget);
    expect(find.byKey(const Key('settingsConvert')), findsOneWidget);
    expect(find.byKey(const Key('nav_plan')), findsOneWidget);
  });
}
