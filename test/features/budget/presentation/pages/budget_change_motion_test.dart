import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/usecases/get_bills_usecase.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/pages/budget_details_screen.dart';
import 'package:monivo/features/budget/presentation/pages/budget_tab_screen.dart';
import 'package:monivo/features/budget/presentation/widgets/change_target_sheet.dart';
import 'package:monivo/features/budget/presentation/widgets/days_left_section.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';

import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

/// Saves only once [gate], when set, is completed.
class _SlowSaveRepository extends ListBudgetRepository {
  _SlowSaveRepository(super.budgets, super.activeId);

  Completer<void>? gate;

  @override
  Future<BudgetEntity> updateBudget(BudgetEntity budget) async {
    await gate?.future;
    return super.updateBudget(budget);
  }
}

/// A budget changed from its page: the sheet leaves, then the days take
/// their share, then the notice says so.
void main() {
  final december = BudgetEntity(
    id: 'dec',
    name: 'December',
    monthlyAmount: 30000,
    remainingAmount: 30000,
    currency: 'INR',
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 30),
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
    reservedAmount: 1000,
    savingsTarget: 2000,
  );
  late _SlowSaveRepository budgets;

  tearDown(() async {
    BudgetDetailsScreen.clock = DateTime.now;
    await getIt.reset();
  });

  /// Plan → Budget on 9 Dec: ₹27,000 for 22 days, ₹1,227.27 a day.
  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(400, 800),
  }) async {
    await getIt.reset();
    BudgetDetailsScreen.clock = () => DateTime(2026, 12, 9);
    budgets = _SlowSaveRepository([december], 'dec');
    final bills = SafeSpendFakeBillRepository();
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: budgets,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<BudgetRepository>(budgets)
      ..registerSingleton<GetBillsUseCase>(GetBillsUseCase(repository: bills))
      ..registerSingleton<SafeToSpendCalculator>(
        SafeToSpendCalculator(BudgetCalculationService()),
      )
      ..registerSingleton<GetSafeToSpendUseCase>(
        fakeSafeToSpendUseCase(budgets, billRepository: bills),
      );
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const BudgetTabScreen()),
    );
    await tester.pumpAndSettle();
  }

  final sheet = find.byType(ChangeTargetSheet);
  final notice = find.textContaining("Today's Safe Spending updated.");
  Finder today(String s) => find.text('Today  $s', findRichText: true);
  Finder total(String s) => find.text('$s budget', findRichText: true);

  /// Opens the sheet from the Savings goal row and applies [goal].
  Future<void> applyGoal(WidgetTester tester, String goal) async {
    final row = find.byKey(const Key('budgetKey_Savings goal'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('targetSavingsField')),
        matching: find.byType(EditableText),
      ),
      goal,
    );
    await tester.pump();
    final apply = find.byKey(const Key('targetApply'));
    await tester.ensureVisible(apply);
    await tester.pumpAndSettle();
    await tester.tap(apply);
    await tester.pump();
  }

  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 10) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  testWidgets('the sheet leaves first, then the days take their share, then '
      'the notice', (tester) async {
    await pump(tester);
    expect(today('₹1,227.27'), findsOneWidget);

    await applyGoal(tester, '0');
    // While the sheet leaves, the page keeps its figures.
    await run(tester, 100);
    expect(find.byKey(const Key('daysLeftShare')), findsNothing);
    expect(today('₹1,227.27'), findsOneWidget);

    await run(tester, 150);
    expect(sheet, findsNothing);
    expect(find.text('+₹2,000'), findsOneWidget);
    expect(notice, findsNothing);
    // The row is in view to be seen.
    expect(
      tester.getRect(find.byKey(const Key('daysLeftRow'))).bottom,
      lessThanOrEqualTo(800),
    );

    await run(tester, 400);
    expect(find.text('+₹90.91 each'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(today('₹1,318.18'), findsOneWidget);
    expect(notice, findsOneWidget);
  });

  testWidgets('with reduced motion the figures and the notice are there with '
      'the sheet gone', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester);
    await applyGoal(tester, '0');
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(today('₹1,318.18'), findsOneWidget);
    expect(find.text('+₹90.91 each'), findsOneWidget);
    expect(notice, findsOneWidget);
  });

  testWidgets('left while it moves, the notice still says it was saved', (
    tester,
  ) async {
    await pump(tester);
    await applyGoal(tester, '0');
    await run(tester, 300);
    expect(notice, findsNothing);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushReplacement(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => const Scaffold(body: Text('Elsewhere')),
            transitionDuration: Duration.zero,
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.byType(DaysLeftSection), findsNothing);
    expect(notice, findsOneWidget);
  });

  testWidgets('a sheet closed without a change leaves the page as it was', (
    tester,
  ) async {
    await pump(tester);
    final row = find.byKey(const Key('budgetKey_Savings goal'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    Navigator.of(tester.element(sheet)).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daysLeftShare')), findsNothing);
    expect(notice, findsNothing);

    // The page still follows later changes.
    await getIt<ManageBudgetUseCase>().update(
      december.copyWith(monthlyAmount: 33000),
    );
    RefreshBuses.budgets.notifyChanged();
    await tester.pumpAndSettle();
    expect(total('₹33,000'), findsOneWidget);
  });

  testWidgets('a sheet taken away while it saves: the page shows the saved '
      'figures, and later ones', (tester) async {
    await pump(tester, size: const Size(400, 1600));
    final gate = budgets.gate = Completer<void>();
    await applyGoal(tester, '0');
    final context = tester.element(sheet);
    Navigator.of(context).removeRoute(ModalRoute.of(context)!);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(budgets.budgets.single.savingsTarget ?? 0, 0);
    expect(today('₹1,318.18'), findsOneWidget);

    await getIt<ManageBudgetUseCase>().update(
      december.copyWith(monthlyAmount: 33000),
    );
    RefreshBuses.budgets.notifyChanged();
    await tester.pumpAndSettle();
    expect(total('₹33,000'), findsOneWidget);
  });

  testWidgets('a sheet taken away as it leaves does not hold the page', (
    tester,
  ) async {
    await pump(tester, size: const Size(400, 1600));
    await applyGoal(tester, '0');
    // Saved, and on its way out.
    await run(tester, 50);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a change made elsewhere is shared out too, up and down', (
    tester,
  ) async {
    await pump(tester, size: const Size(400, 1600));
    Future<void> change(double amount) async {
      await getIt<ManageBudgetUseCase>().update(
        december.copyWith(monthlyAmount: amount),
      );
      RefreshBuses.budgets.notifyChanged();
      await tester.pumpAndSettle();
    }

    await change(33000);
    expect(total('₹33,000'), findsOneWidget);
    expect(find.text('+₹136.36 each'), findsOneWidget);
    expect(today('₹1,363.63'), findsOneWidget);

    await change(30000);
    expect(find.text('−₹136.36 each'), findsOneWidget);
    expect(today('₹1,227.27'), findsOneWidget);
    expect(find.bySemanticsLabel('22 days left, ₹1,227.27 a day'), findsOne);
  });
}
