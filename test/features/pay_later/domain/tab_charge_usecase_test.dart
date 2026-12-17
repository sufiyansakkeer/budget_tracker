import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/budget/data/datasource/budget_local_datasource_impl.dart';
import 'package:monivo/features/budget/data/repository/budget_repository_impl.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/expenses/data/datasource/expense_local_datasource_impl.dart';
import 'package:monivo/features/expenses/data/repository/expense_repository_impl.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/pay_later/data/datasource/pay_later_local_datasource_impl.dart';
import 'package:monivo/features/pay_later/data/repository/pay_later_repository_impl.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/reconcile_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_charge_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_payment_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_purchase_usecase.dart';

import '../../../helpers/in_memory_database.dart';
import '../../../helpers/pay_later_fixtures.dart';

void main() {
  /// 5 Nov 2026, 18:00.
  final now = DateTime(2026, 11, 5, 18);
  DateTime clock() => now;

  late AppDatabase db;
  late BudgetRepositoryImpl budgets;
  late PayLaterRepositoryImpl payLater;
  late TabPurchaseUseCase purchases;
  late TabChargeUseCase charges;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await createInMemoryDatabase();
    budgets = BudgetRepositoryImpl(
      localDataSource: BudgetLocalDataSourceImpl(
        database: db,
        sharedPreferences: await SharedPreferences.getInstance(),
      ),
      calculationService: BudgetCalculationService(),
    );
    payLater = PayLaterRepositoryImpl(
      localDataSource: PayLaterLocalDataSourceImpl(database: db),
    );
    final reconcile = ReconcileTabUseCase(repository: payLater);
    purchases = TabPurchaseUseCase(
      expenseRepository: ExpenseRepositoryImpl(
        localDataSource: ExpenseLocalDataSourceImpl(database: db),
        budgetRepository: budgets,
      ),
      budgetRepository: budgets,
      payLaterRepository: payLater,
      reconcileTab: reconcile,
    );
    charges = TabChargeUseCase(
      purchases: purchases,
      payments: TabPaymentUseCase(
        repository: payLater,
        reconcileTab: reconcile,
        clock: clock,
      ),
      budgets: budgets,
      clock: clock,
    );
    await seedPayLaterBudget(db); // b1, OMR; category cat
    await payLater.createTab(payLaterTab('t1', name: 'Book club'));
    // One purchase of 7 OMR on 1 Nov.
    final added = await purchases.create(
      payLaterExpense('e1', amount: 7),
      tabId: 't1',
    );
    expect(added, isA<ExpenseSuccess<dynamic>>());
  });

  tearDown(() => db.close());

  Future<TabLedger> ledger() async {
    final result = await GetTabLedgerUseCase(
      repository: payLater,
      clock: clock,
    )('t1');
    return (result as PayLaterSuccess<TabLedger>).data;
  }

  test('a charge counts where the latest purchase did', () async {
    final target = await charges.targetFor(await ledger());
    expect(target?.budgetId, 'b1');
    expect(target?.categoryId, 'cat');
  });

  test('the tab\'s own category comes first', () async {
    final tab = (await payLater.getTab('t1'))!;
    await payLater.updateTab(tab.copyWith(defaultCategoryId: 'food'));
    final target = await charges.targetFor(await ledger());
    expect(target?.categoryId, 'food');
  });

  test('a charge is a purchase on the tab, named by its reason', () async {
    final target = (await charges.targetFor(await ledger()))!;
    final result = await charges.add(
      tabId: 't1',
      target: target,
      amount: 0.6,
      date: now,
      note: 'Delivery',
      expenseId: 'charge',
    );
    final charge = (result as ExpenseSuccess).data;
    expect(charge.note, 'Delivery');
    expect(charge.date, DateTime(2026, 11, 5));
    expect(charge.time, now);
    expect(charge.hasTime, isTrue);

    final after = await ledger();
    expect(after.owed, closeTo(7.6, 1e-9));
    expect(after.purchases.map((p) => p.expense.id), contains('charge'));
  });

  test('a charge on an earlier day has no time', () async {
    final target = (await charges.targetFor(await ledger()))!;
    final result = await charges.add(
      tabId: 't1',
      target: target,
      amount: 0.6,
      date: DateTime(2026, 11, 2, 9),
      note: 'Extra charge',
    );
    final charge = (result as ExpenseSuccess).data;
    expect(charge.date, DateTime(2026, 11, 2));
    expect(charge.hasTime, isFalse);
  });

  test('settle pays what the tab owes with the charge in it', () async {
    final target = (await charges.targetFor(await ledger()))!;
    await charges.add(
      tabId: 't1',
      target: target,
      amount: 0.6,
      date: now,
      note: 'Delivery',
    );
    final paid = await charges.settle('t1', paymentId: 'p1');
    expect((paid as PayLaterSuccess<double>).data, closeTo(7.6, 1e-9));
    final after = await ledger();
    expect(after.owed, 0);
    expect(after.payments.single.payment.id, 'p1');
  });

  test('undo takes back the charge and its payment', () async {
    final target = (await charges.targetFor(await ledger()))!;
    await charges.add(
      tabId: 't1',
      target: target,
      amount: 0.6,
      date: now,
      note: 'Delivery',
      expenseId: 'charge',
    );
    await charges.settle('t1', paymentId: 'p1');

    expect(await charges.undo(expenseId: 'charge', paymentId: 'p1'), isTrue);
    final after = await ledger();
    expect(after.owed, closeTo(7, 1e-9));
    expect(after.payments, isEmpty);
    expect(after.purchases.map((p) => p.expense.id), ['e1']);
  });

  test('undo of a charge alone leaves the tab as it was', () async {
    final target = (await charges.targetFor(await ledger()))!;
    await charges.add(
      tabId: 't1',
      target: target,
      amount: 0.6,
      date: now,
      note: 'Delivery',
      expenseId: 'charge',
    );
    expect(await charges.undo(expenseId: 'charge'), isTrue);
    expect((await ledger()).owed, closeTo(7, 1e-9));
  });
}
