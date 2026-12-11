/// Home's Coming up sheets: the bills, tab and fake reads they pay with.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_state.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up_pay.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import '../../../../helpers/pay_later_fixtures.dart';

/// Spec §8's December (₹30,000, 1–30 Dec, today Wed 9 Dec: ₹6,000 spent,
/// ₹300 today, Electricity ₹2,200 set aside for 15 Dec, ₹1,000 kept aside,
/// a ₹2,000 savings goal), plus Phone ₹399, overdue since Sat 5 Dec and
/// linked to no budget.
SafeToSpendInput comingUpInput() => SafeToSpendInput(
  budgetId: 'december',
  budgetName: 'December',
  currency: 'INR',
  startDate: homeStart,
  endDate: homeEnd,
  today: homeToday,
  budgetAmount: 30000,
  periodSpent: 6000,
  todaySpent: 300,
  commitments: [
    bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
  ],
  unlinked: const UnlinkedCommitmentSummary(count: 2, total: 1048),
  reservedAmount: 1000,
  savingsTarget: 2000,
);

final comingUpDecember = BudgetEntity(
  id: 'december',
  name: 'December',
  monthlyAmount: 30000,
  remainingAmount: 24000,
  currency: 'INR',
  startDate: homeStart,
  endDate: homeEnd,
  createdAt: homeStart,
  updatedAt: homeStart,
);

BillEntity comingUpBill(
  String id,
  String title,
  double amount,
  DateTime due, {
  String? budgetId,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.utilities,
  dueDate: due,
  isRecurring: false,
  recurrenceType: RecurrenceType.none,
  isPaid: false,
  createdAt: DateTime(2026, 11, 1),
  updatedAt: DateTime(2026, 11, 1),
  budgetId: budgetId,
);

final payElectricity = ComingUpBill(
  bill: comingUpBill(
    'electricity',
    'Electricity',
    2200,
    DateTime(2026, 12, 15),
    budgetId: 'december',
  ),
  budget: comingUpDecember,
  input: comingUpInput(),
  dueDayPayable: false,
);

final payPhone = ComingUpBill(
  bill: comingUpBill('phone', 'Phone', 399, DateTime(2026, 12, 5)),
  budget: comingUpDecember,
  input: comingUpInput(),
  dueDayPayable: true,
);

final phoneStop = LineStop(
  day: DateTime(2026, 12, 5),
  kind: LineStopKind.notLinked,
  title: 'Phone',
  amount: 399,
  id: 'phone',
);

TabLedger raviLedger() => TabLedger(
  tab: payLaterTab('ravi', name: "Ravi's canteen", currency: 'INR'),
  purchases: const [],
  payments: const [],
  periods: const [],
  owed: 1240,
  credit: 0,
  overdue: 0,
  nextSettleUp: DateTime(2026, 12, 15),
  totalAdded: 1240,
  totalPaid: 0,
  asOf: homeToday,
);

class FakeComingUpPay extends ComingUpPay {
  final Map<String, ComingUpBill> bills;
  final Map<String, TabLedger> ledgers;
  bool ok;

  /// What linking a not-linked bill would do to today's amount.
  ({String before, String after})? link;
  final List<(String, DateTime)> paid = [];
  final List<String> settled = [];

  FakeComingUpPay({
    this.bills = const {},
    this.ledgers = const {},
    this.ok = true,
    this.link,
  });

  @override
  Future<({String before, String after})?> linkPreview(
    ComingUpItem item,
    SafeToSpendEntity entity,
  ) async => link;

  @override
  Future<ComingUpBill?> bill(
    ComingUpItem item,
    SafeToSpendEntity entity,
  ) async => item.kind == LineStopKind.tab ? null : bills[item.id];

  @override
  TabLedger? ledger(BuildContext context, ComingUpItem item) =>
      item.kind == LineStopKind.tab ? ledgers[item.id] : null;

  @override
  Future<({bool ok, BillUndo? undo, BillBloc? bloc})> pay(
    ComingUpBill bill,
    DateTime day,
  ) async {
    paid.add((bill.bill.id, day));
    return (ok: ok, undo: null, bloc: null);
  }

  @override
  Future<bool> settle({
    required ScaffoldMessengerState messenger,
    required TabLedger ledger,
    required DateTime today,
    required bool reduced,
    required Duration noticeAfter,
  }) async {
    settled.add(ledger.tab.id);
    return ok;
  }
}

/// Home with Phone overdue and not linked (the read that lists it).
DashboardLoaded homeWithPhone() => homeState(
  HomeScenario.home,
  entity: safeToSpend(
    budgetId: 'december',
    name: 'December',
    amount: 30000,
    start: homeStart,
    end: homeEnd,
    today: homeToday,
    periodSpent: 6000,
    todaySpent: 300,
    commitments: [
      bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
    ],
    unlinked: const UnlinkedCommitmentSummary(count: 2, total: 1048),
    reserved: 1000,
    savings: 2000,
  ),
  unlinkedToday: [phoneStop],
);

Finder sheetText(String text) => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.textContaining(text, findRichText: true),
);
