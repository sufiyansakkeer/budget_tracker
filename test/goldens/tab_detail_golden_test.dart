import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_analytics_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tabs_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/manage_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/reconcile_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_payment_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_detail_bloc.dart';
import 'package:monivo/features/pay_later/presentation/pages/tab_detail_screen.dart';

import '../helpers/pay_later_fixtures.dart';
import '../helpers/pay_later_memory_repository.dart';
import 'golden_harness.dart';

class _Categories implements GetCategoriesUseCase {
  @override
  Future<ExpenseResult<List<ExpenseCategory>>> call() async =>
      ExpenseSuccess(defaultCategories);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  // The spec's Ravi's canteen on Wed 9 Dec 2026: owes ₹1,240 with a
  // "Settle up ₹1,240" button. November's ₹1,170 is two purchases here,
  // so the ₹600 paid on 1 Dec pays one off and the branch shows its
  // filled mark with the tick.
  testWidgets('tab detail', (tester) async {
    final now = DateTime(2026, 12, 9, 10);
    DateTime clock() => now;
    ExpenseEntity purchase(
      String id,
      double amount,
      DateTime day,
      String note,
    ) => payLaterExpense(id, amount: amount).copyWith(
      date: day,
      time: DateTime(day.year, day.month, day.day, 12),
      note: note,
      categoryId: 'food',
    );
    final repo = MemoryPayLaterRepository()
      ..addTab(
        payLaterTab(
          'ravi',
          name: "Ravi's canteen",
          currency: 'INR',
          rhythm: EveryDays(days: 15, anchor: DateTime(2026, 11, 30)),
        ),
      )
      ..addPurchase(
        'ravi',
        purchase('r0', 600, DateTime(2026, 11, 16), 'Lunches, early November'),
      )
      ..addPurchase(
        'ravi',
        purchase('r1', 570, DateTime(2026, 11, 30), 'Lunches, late November'),
      )
      ..addPurchase(
        'ravi',
        purchase('r2', 390, DateTime(2026, 12, 2), 'Lunch with the team'),
      )
      ..addPurchase('ravi', purchase('r3', 160, DateTime(2026, 12, 4), 'Lunch'))
      ..addPurchase(
        'ravi',
        purchase('r4', 120, DateTime(2026, 12, 9), 'Lunch'),
      );
    final paid = DateTime(2026, 12, 1);
    repo.payments['p1'] = TabPayment(
      id: 'p1',
      tabId: 'ravi',
      amount: 600,
      paidDate: paid,
      createdAt: paid,
      updatedAt: paid,
    );
    await ReconcileTabUseCase(repository: repo)('ravi');

    final getLedger = GetTabLedgerUseCase(repository: repo, clock: clock);
    final bloc = TabDetailBloc(
      getLedger: getLedger,
      payments: TabPaymentUseCase(
        repository: repo,
        reconcileTab: ReconcileTabUseCase(repository: repo),
        clock: clock,
      ),
      manageTab: ManageTabUseCase(repository: repo, clock: clock),
      getAnalytics: GetPayLaterAnalyticsUseCase(
        getTabs: GetTabsUseCase(repository: repo),
        getLedger: getLedger,
        clock: clock,
      ),
      getCategories: _Categories(),
      clock: clock,
    );
    addTearDown(bloc.close);

    await expectGoldenMatrix(
      tester,
      'tab_detail',
      BlocProvider.value(
        value: bloc,
        child: const TabDetailScreen(tabId: 'ravi'),
      ),
      size: const Size(360, 1500),
    );
  }, skip: goldenSkip);
}
