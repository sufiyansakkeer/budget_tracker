import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

void main() {
  RouteMatchList matchOf(String location) =>
      AppRouter.router.configuration.findMatch(Uri.parse(location));

  String? nameOf(String location) {
    final match = matchOf(location);
    return match.matches.isEmpty ? null : match.last.route.name;
  }

  test('pay later routes resolve', () {
    expect(AppRouter.payLaterPath, '/app/pay-later');
    expect(nameOf('/app/pay-later'), 'payLater');
    expect(nameOf('/app/pay-later/new?currency=OMR'), 'newPayLaterTab');
    expect(nameOf('/app/pay-later/t1/edit'), 'editPayLaterTab');
    expect(nameOf('/app/pay-later/t1'), 'payLaterTab');
  });

  test('Plan is a route of its own, with the tab in the query', () {
    expect(AppRouter.planPath, '/app/plan');
    expect(nameOf('/app/plan'), 'plan');
    expect(nameOf('/app/plan?tab=payLater'), 'plan');
    expect(PlanTab.payLater.location, '/app/plan?tab=payLater');
    expect(PlanTab.bills.location, '/app/plan?tab=bills');
    expect(PlanTab.budget.location, '/app/plan?tab=budget');
    expect(PlanTab.fromQuery('payLater'), PlanTab.payLater);
    expect(PlanTab.fromQuery(null), PlanTab.budget);
    expect(PlanTab.fromQuery('nonsense'), PlanTab.budget);
  });

  test('old_routes_redirect: the old tab roots open Plan on their tab', () {
    expect(
      AppRouter.legacyPlanRedirect(Uri.parse('/app/pay-later')),
      PlanTab.payLater.location,
    );
    expect(
      AppRouter.legacyPlanRedirect(Uri.parse('/app/bills')),
      PlanTab.bills.location,
    );
    expect(
      AppRouter.legacyPlanRedirect(Uri.parse('/app/budgets')),
      PlanTab.budget.location,
    );
  });

  test("a budget's own expenses open on a page of their own; Activity "
      'itself is not redirected', () {
    expect(AppRouter.budgetExpensesPath('b1'), '/app/budgets/b1/expenses');
    expect(nameOf('/app/budgets/b1/expenses'), 'budgetExpenses');
    expect(
      AppRouter.budgetExpensesRedirect(Uri.parse('/app/expenses?budget=b1')),
      '/app/budgets/b1/expenses',
    );
    for (final location in [
      '/app/expenses',
      '/app/expenses?budget=',
      '/app/home?budget=b1',
    ]) {
      expect(
        AppRouter.budgetExpensesRedirect(Uri.parse(location)),
        isNull,
        reason: location,
      );
    }
  });

  test('screens under the old roots are not redirected', () {
    for (final location in [
      '/app/pay-later/t1',
      '/app/pay-later/new?currency=OMR',
      '/app/bills/add',
      '/app/bills/b1',
      '/app/budgets/all',
      '/app/budgets/create?next=b1',
      '/app/budgets/b1/edit',
      '/app/plan?tab=bills',
      '/app/home?quickAdd=1',
      '/app/settings',
    ]) {
      expect(
        AppRouter.legacyPlanRedirect(Uri.parse(location)),
        isNull,
        reason: location,
      );
    }
  });

  test(
    'the old screens still cover the dock and Settings is pushed over it',
    () {
      // Pages on the root navigator cover the shell (and its dock).
      for (final location in [
        '/app/pay-later/t1',
        '/app/pay-later/new',
        '/app/bills/add',
        '/app/bills/b1',
        '/app/bills/edit/b1',
        '/app/budgets/all',
        '/app/budgets/create',
        '/app/budgets/b1',
        '/app/settings',
        '/app/settings/palette',
      ]) {
        final route = matchOf(location).last.route;
        final onRoot =
            route.parentNavigatorKey == AppRouter.rootNavigatorKey ||
            matchOf(location).matches.first is! ShellRouteMatch;
        expect(onRoot, isTrue, reason: location);
      }
      // Settings is not a branch of the shell.
      expect(
        matchOf('/app/settings').matches.first,
        isNot(isA<ShellRouteMatch>()),
      );
    },
  );

  test('branches: today 0, activity 1, reports 2, plan 3', () {
    final shell = AppRouter.router.configuration.routes
        .whereType<StatefulShellRoute>()
        .single;
    final roots = [
      for (final branch in shell.branches)
        (branch.routes.first as GoRoute).path,
    ];
    expect(roots, [
      AppRouter.homePath,
      AppRouter.expensesPath,
      AppRouter.reportsPath,
      AppRouter.planPath,
    ]);
  });
}
