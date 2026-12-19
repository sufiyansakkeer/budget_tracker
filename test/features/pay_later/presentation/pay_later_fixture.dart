import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_analytics_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tabs_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/manage_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/reconcile_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_charge_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_payment_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_overview_bloc.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_detail_bloc.dart';

import '../../../helpers/pay_later_fakes.dart';
import '../../../helpers/pay_later_fixtures.dart';
import '../../../helpers/pay_later_memory_repository.dart';

/// The spec's Pay later (docs/design/design-spec.md §3.6, §8), built from
/// real ledgers: today Wed 9 Dec 2026, three tabs in rupees.
///
/// * Ravi's canteen, every 15 days from 30 Nov (settles Tue 15 Dec):
///   ₹1,170 from before December, paid ₹600 on Tue 1 Dec, then ₹390 +
///   ₹160 + ₹120 → owes ₹1,240.
/// * Sharma General Store, monthly on the 31st (settles Thu 31 Dec): ₹480
///   from before, then ₹150 + ₹230 → ₹860.
/// * Anil, on demand: ₹500 from before, nothing this month.
///
/// Owed ₹2,600; added ₹1,050 and paid ₹600 in December; nothing overdue
/// (the older purchases sit in the current periods).
final fixturePayLaterNow = DateTime(2026, 12, 9, 10);

ExpenseEntity _purchase(String id, double amount, DateTime day, String note) =>
    payLaterExpense(id, amount: amount).copyWith(
      date: day,
      time: DateTime(day.year, day.month, day.day, 12),
      note: note,
      categoryId: 'food',
    );

TabPayment _payment(String id, String tabId, double amount, DateTime day) =>
    TabPayment(
      id: id,
      tabId: tabId,
      amount: amount,
      paidDate: day,
      createdAt: day,
      updatedAt: day,
    );

/// The three tabs, their purchases and payments, loaded into fakes.
({FakeGetTabsUseCase tabs, FakeGetTabLedgerUseCase ledger})
fixturePayLaterFakes() {
  final tabs = <PayLaterTab>[
    payLaterTab(
      'ravi',
      name: "Ravi's canteen",
      currency: 'INR',
      rhythm: EveryDays(days: 15, anchor: DateTime(2026, 11, 30)),
    ),
    payLaterTab(
      'sharma',
      name: 'Sharma General Store',
      currency: 'INR',
      rhythm: const MonthlyDay(day: 31),
    ).copyWith(category: PayLaterTabCategory.groceries),
    payLaterTab(
      'anil',
      name: 'Anil',
      currency: 'INR',
    ).copyWith(category: PayLaterTabCategory.personal),
  ];
  final getTabs = FakeGetTabsUseCase(tabs);
  final ledger = FakeGetTabLedgerUseCase(
    tabs: tabs,
    clock: () => fixturePayLaterNow,
  );
  ledger.purchases['ravi'] = [
    _purchase('r0', 1170, DateTime(2026, 11, 30), 'Lunches in November'),
    _purchase('r1', 390, DateTime(2026, 12, 2), 'Lunch with the team'),
    _purchase('r2', 160, DateTime(2026, 12, 4), 'Lunch'),
    _purchase('r3', 120, DateTime(2026, 12, 9), 'Lunch'),
  ];
  ledger.payments['ravi'] = [
    _payment('p1', 'ravi', 600, DateTime(2026, 12, 1)),
  ];
  ledger.purchases['sharma'] = [
    _purchase('s0', 480, DateTime(2026, 11, 30), 'Groceries in November'),
    _purchase('s1', 150, DateTime(2026, 12, 4), 'Milk and bread'),
    _purchase('s2', 230, DateTime(2026, 12, 8), 'Vegetables'),
  ];
  ledger.purchases['anil'] = [
    _purchase('a0', 500, DateTime(2026, 11, 20), 'Borrowed for a ticket'),
  ];
  return (tabs: getTabs, ledger: ledger);
}

/// A bloc over [fixturePayLaterFakes]; close it in the test.
PayLaterOverviewBloc fixturePayLaterBloc() {
  final fakes = fixturePayLaterFakes();
  return PayLaterOverviewBloc(
    getOverview: GetPayLaterOverviewUseCase(
      getTabs: fakes.tabs,
      getLedger: fakes.ledger,
      clock: () => fixturePayLaterNow,
    ),
  );
}

class _Categories implements GetCategoriesUseCase {
  @override
  Future<ExpenseResult<List<ExpenseCategory>>> call() async =>
      ExpenseSuccess(defaultCategories);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Ravi's canteen on Wed 9 Dec 2026, as the tab detail golden draws it:
/// owes ₹1,240 after ₹600 paid on 1 Dec, which pays off the first of
/// November's two purchases. Close the bloc in the test.
Future<TabDetailBloc> fixtureTabDetailBloc({TabChargeUseCase? charges}) async {
  DateTime clock() => fixturePayLaterNow;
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
      _purchase('r0', 600, DateTime(2026, 11, 16), 'Lunches, early November'),
    )
    ..addPurchase(
      'ravi',
      _purchase('r1', 570, DateTime(2026, 11, 30), 'Lunches, late November'),
    )
    ..addPurchase(
      'ravi',
      _purchase('r2', 390, DateTime(2026, 12, 2), 'Lunch with the team'),
    )
    ..addPurchase('ravi', _purchase('r3', 160, DateTime(2026, 12, 4), 'Lunch'))
    ..addPurchase('ravi', _purchase('r4', 120, DateTime(2026, 12, 9), 'Lunch'));
  repo.payments['p1'] = _payment('p1', 'ravi', 600, DateTime(2026, 12, 1));
  await ReconcileTabUseCase(repository: repo)('ravi');
  final getLedger = GetTabLedgerUseCase(repository: repo, clock: clock);
  return TabDetailBloc(
    getLedger: getLedger,
    charges: charges,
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
}
