import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/manage_tab_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_form_cubit.dart';
import 'package:monivo/features/pay_later/presentation/pages/tab_form_screen.dart';

import '../../../helpers/pay_later_fakes.dart';
import 'pay_later_fixture.dart';

/// Records what the tab form saves.
class FakeManageTab implements ManageTabUseCase {
  final List<PayLaterTab> created = [];
  final List<PayLaterTab> updated = [];
  PayLaterFailure? failWith;

  @override
  Future<PayLaterResult<PayLaterTab>> create(PayLaterTab tab) async {
    if (failWith != null) return PayLaterError(failWith!);
    created.add(tab);
    return PayLaterSuccess(tab);
  }

  @override
  Future<PayLaterResult<PayLaterTab>> update(PayLaterTab tab) async {
    if (failWith != null) return PayLaterError(failWith!);
    updated.add(tab);
    return PayLaterSuccess(tab);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// One expense category, Food (`food`), the spec's purchases' category.
class FakeTabFormCategories implements GetCategoriesUseCase {
  @override
  Future<ExpenseResult<List<ExpenseCategory>>> call() async =>
      const ExpenseSuccess([
        ExpenseCategory(
          id: 'food',
          name: 'Food',
          icon: 'restaurant',
          colorHex: '#FF0000',
        ),
      ]);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Only the active budget, which a new tab takes its currency from. (Not
/// the bills helpers' list repository, so these tests don't depend on the
/// bill fakes.)
class _ActiveBudgetRepository implements BudgetRepository {
  final BudgetEntity? active;

  _ActiveBudgetRepository(this.active);

  @override
  Future<BudgetEntity?> getActiveBudget() async => active;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// A tab form cubit over fakes; close it in the test.
TabFormCubit tabFormCubit({
  required ManageTabUseCase manageTab,
  required GetTabLedgerUseCase getLedger,
  List<BudgetEntity> budgets = const [],
  String appCurrency = 'USD',
}) => TabFormCubit(
  manageTab: manageTab,
  getLedger: getLedger,
  getCategories: FakeTabFormCategories(),
  manageBudget: ManageBudgetUseCase(
    repository: _ActiveBudgetRepository(
      budgets.isEmpty ? null : budgets.first,
    ),
    reconcileTabs: FakeReconcileTabUseCase(),
  ),
  appCurrency: () => appCurrency,
);

/// The spec's world (today Wed 9 Dec 2026): a new tab in rupees, or Ravi's
/// canteen from [fixturePayLaterFakes] when [tabId] is `ravi`.
Widget specTabForm({String? tabId, required TabFormCubit cubit}) =>
    BlocProvider.value(
      value: cubit,
      child: TabFormScreen(
        tabId: tabId,
        currency: 'INR',
        today: fixturePayLaterNow,
      ),
    );

/// A cubit over the spec's tabs.
TabFormCubit specTabFormCubit([FakeManageTab? manage]) => tabFormCubit(
  manageTab: manage ?? FakeManageTab(),
  getLedger: fixturePayLaterFakes().ledger,
);
