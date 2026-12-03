import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_analytics_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_overview_bloc.dart';

import '../../../helpers/pay_later_fakes.dart';
import '../../../helpers/pay_later_fixtures.dart';

/// The C4 spec's Pay later (docs/design/c4-spec.md §3.6, §8), built from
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
final c4PayLaterNow = DateTime(2026, 12, 9, 10);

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
({FakeGetTabsUseCase tabs, FakeGetTabLedgerUseCase ledger}) c4PayLaterFakes() {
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
    clock: () => c4PayLaterNow,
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

/// A bloc over [c4PayLaterFakes]; close it in the test.
PayLaterOverviewBloc c4PayLaterBloc() {
  final fakes = c4PayLaterFakes();
  return PayLaterOverviewBloc(
    getOverview: GetPayLaterOverviewUseCase(
      getTabs: fakes.tabs,
      getLedger: fakes.ledger,
      clock: () => c4PayLaterNow,
    ),
    getAnalytics: GetPayLaterAnalyticsUseCase(
      getTabs: fakes.tabs,
      getLedger: fakes.ledger,
      clock: () => c4PayLaterNow,
    ),
  );
}
