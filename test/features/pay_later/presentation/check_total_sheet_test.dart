import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/reconcile_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_charge_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_payment_usecase.dart';
import 'package:monivo/features/pay_later/presentation/tab_charge_copy.dart';
import 'package:monivo/features/pay_later/presentation/widgets/check_total_sheet.dart';
import 'package:monivo/features/pay_later/presentation/widgets/payment_sheet.dart';

import '../../../helpers/pay_later_fixtures.dart';
import '../../../helpers/pay_later_memory_repository.dart';

/// Records what the sheet asks of it; every write succeeds unless
/// [failAdd] is set.
class _FakeCharges implements TabChargeUseCase {
  final List<({double amount, String note, DateTime date})> added = [];
  final List<String> settled = [];
  bool failAdd = false;

  @override
  Future<TabChargeTarget?> targetFor(TabLedger ledger) async =>
      const TabChargeTarget(budgetId: 'b1', categoryId: 'cat');

  @override
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?> preview(
    TabChargeTarget target, {
    required double amount,
    required DateTime date,
  }) async => null;

  @override
  Future<ExpenseResult<ExpenseEntity>> add({
    required String tabId,
    required TabChargeTarget target,
    required double amount,
    required DateTime date,
    required String note,
    String? expenseId,
  }) async {
    if (failAdd) {
      return const ExpenseError(
        ExpenseFailure(
          type: ExpenseErrorType.databaseFailure,
          message: 'disk I/O',
        ),
      );
    }
    added.add((amount: amount, note: note, date: date));
    return ExpenseSuccess(
      payLaterExpense(expenseId ?? 'x', amount: amount).copyWith(note: note),
    );
  }

  @override
  Future<PayLaterResult<double>> settle(
    String tabId, {
    required String paymentId,
  }) async {
    settled.add(paymentId);
    return const PayLaterSuccess(7.6);
  }

  @override
  Future<bool> undo({required String expenseId, String? paymentId}) async =>
      true;
}

String omr(double amount) => AppMoney.format(amount, currency: 'OMR');

void main() {
  /// 2 Nov 2026, 10:00.
  final now = DateTime(2026, 11, 2, 10);
  DateTime clock() => now;

  late MemoryPayLaterRepository repo;
  late _FakeCharges charges;

  setUp(() {
    repo = MemoryPayLaterRepository()
      ..addTab(payLaterTab('t1', name: 'Book club'))
      ..addPurchase(
        't1',
        payLaterExpense('e1', amount: 7).copyWith(note: 'Lunch'),
      );
    charges = _FakeCharges();
  });

  Future<TabLedger> ledger() async {
    final result = await GetTabLedgerUseCase(repository: repo, clock: clock)(
      't1',
    );
    return (result as PayLaterSuccess<TabLedger>).data;
  }

  /// Opens the sheet; its outcome lands in the returned list.
  Future<List<CheckTotalOutcome?>> open(
    WidgetTester tester, {
    double? total,
    bool settleFirst = false,
  }) async {
    final current = await ledger();
    final results = <CheckTotalOutcome?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await CheckTotalSheet.show(
                  context,
                  ledger: current,
                  charges: charges,
                  clock: clock,
                  initialTotal: total,
                  settleFirst: settleFirst,
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return results;
  }

  /// Types their total and waits out the pause before the answer.
  Future<void> type(WidgetTester tester, String total) async {
    await tester.enterText(find.byKey(const Key('checkTotalField')), total);
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
  }

  FilledButton main(WidgetTester tester) =>
      tester.widget(find.byKey(const Key('checkTotalMain')));

  testWidgets('nothing typed: a hint and a button that waits', (tester) async {
    await open(tester);
    expect(find.text(TabChargeCopy.emptyHint), findsOneWidget);
    expect(find.text(TabChargeCopy.addTheDifference), findsOneWidget);
    expect(main(tester).onPressed, isNull);
  });

  testWidgets('more: the difference is added as a charge named by its '
      'reason', (tester) async {
    final results = await open(tester);
    await type(tester, '7.6');

    expect(find.text(TabChargeCopy.addCharge(omr(0.6))), findsOneWidget);
    expect(find.text(TabChargeCopy.addAndSettle(omr(7.6))), findsOneWidget);
    expect(find.byKey(const Key('checkTotalBudgetLine')), findsOneWidget);

    await tester.tap(find.byKey(const Key('checkTotalReason_0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('checkTotalMain')));
    await tester.pumpAndSettle();

    expect(charges.added.single.amount, closeTo(0.6, 1e-9));
    expect(charges.added.single.note, TabChargeCopy.delivery);
    expect(charges.added.single.date, DateTime(2026, 11, 2));
    expect(charges.settled, isEmpty);
    final outcome = results.single as ChargeAdded;
    expect(outcome.paymentId, isNull);
  });

  testWidgets('Other, or no reason, names it Extra charge', (tester) async {
    await open(tester);
    await type(tester, '7.6');
    await tester.tap(find.byKey(const Key('checkTotalReason_2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('checkTotalMain')));
    await tester.pumpAndSettle();
    expect(charges.added.single.note, TabChargeCopy.extraCharge);
  });

  testWidgets('from the payment sheet, add and settle up is the main '
      'button', (tester) async {
    final results = await open(tester, total: 7.6, settleFirst: true);
    expect(
      find.descendant(
        of: find.byKey(const Key('checkTotalMain')),
        matching: find.text(TabChargeCopy.addAndSettle(omr(7.6))),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('checkTotalMain')));
    await tester.pumpAndSettle();
    expect(charges.added, hasLength(1));
    expect(charges.settled, hasLength(1));
    final outcome = results.single as ChargeAdded;
    expect(outcome.paymentId, charges.settled.single);
    expect(outcome.paid, 7.6);
  });

  testWidgets('more than double the tab asks to check it first', (
    tester,
  ) async {
    await open(tester);
    await type(tester, '20');
    expect(find.text(TabChargeCopy.bigWarning), findsOneWidget);
    expect(find.text(TabChargeCopy.checkTheAmount), findsOneWidget);
    expect(main(tester).onPressed, isNull);

    await tester.tap(find.byKey(const Key('checkTotalBigConfirm')));
    await tester.pumpAndSettle();
    expect(find.text(TabChargeCopy.bigChecked), findsOneWidget);
    expect(find.text(TabChargeCopy.addCharge(omr(13))), findsOneWidget);
    expect(main(tester).onPressed, isNotNull);
  });

  testWidgets('less: the purchases to check, or a payment for the '
      'difference', (tester) async {
    final results = await open(tester);
    await type(tester, '6.6');
    expect(find.text(TabChargeCopy.less(omr(0.4))), findsOneWidget);
    expect(find.byKey(const Key('checkTotalPurchase_e1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('checkTotalMain')));
    await tester.pumpAndSettle();
    expect((results.single as PaymentInstead).amount, closeTo(0.4, 1e-9));
    expect(charges.added, isEmpty);
  });

  testWidgets('less: tapping a purchase opens it', (tester) async {
    final results = await open(tester);
    await type(tester, '6.6');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checkTotalPurchase_e1')));
    await tester.pumpAndSettle();
    expect((results.single as OpenPurchase).expenseId, 'e1');
  });

  testWidgets('the same total: nothing to change', (tester) async {
    final results = await open(tester);
    await type(tester, '7');
    expect(find.text(TabChargeCopy.same), findsOneWidget);
    await tester.tap(find.byKey(const Key('checkTotalMain')));
    await tester.pumpAndSettle();
    expect(results, [null]);
  });

  testWidgets('the answer waits for typing to pause; the difference does '
      'not', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const Key('checkTotalField')), '7.6');
    await tester.pump();
    expect(find.text(TabChargeCopy.emptyHint), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text(TabChargeCopy.emptyHint), findsNothing);
  });

  testWidgets('a failed save says so and keeps the sheet', (tester) async {
    charges.failAdd = true;
    final results = await open(tester);
    await type(tester, '7.6');
    await tester.tap(find.byKey(const Key('checkTotalMain')));
    await tester.pumpAndSettle();
    expect(find.text(TabChargeCopy.saveFailed), findsOneWidget);
    expect(results, isEmpty);
  });

  group('the payment sheet', () {
    Future<List<double>> openPayment(WidgetTester tester) async {
      final current = await ledger();
      final totals = <double>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => PaymentSheet.show(
                  context,
                  ledger: current,
                  payments: TabPaymentUseCase(
                    repository: repo,
                    reconcileTab: ReconcileTabUseCase(repository: repo),
                    clock: clock,
                  ),
                  clock: clock,
                  onAddCharge: totals.add,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return totals;
    }

    testWidgets('paying more than the tab offers to add the extra as a '
        'charge', (tester) async {
      final totals = await openPayment(tester);
      await tester.enterText(
        find.byKey(const Key('paymentAmountField')),
        '7.6',
      );
      await tester.pumpAndSettle();
      expect(find.text(TabChargeCopy.bridge(omr(0.6))), findsOneWidget);
      expect(find.text('You owe ${omr(7)} on this tab.'), findsNothing);
      final save = tester.widget<FilledButton>(
        find.byKey(const Key('paymentSaveButton')),
      );
      expect(save.onPressed, isNull);

      await tester.tap(find.byKey(const Key('paymentBridgeAddCharge')));
      await tester.pumpAndSettle();
      expect(totals, [7.6]);
      expect(find.byKey(const Key('paymentAmountField')), findsNothing);
    });

    testWidgets('Pay only sets the amount to what the tab owes', (
      tester,
    ) async {
      await openPayment(tester);
      await tester.enterText(
        find.byKey(const Key('paymentAmountField')),
        '7.6',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('paymentBridgePayOnly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paymentBridge')), findsNothing);
      expect(find.byKey(const Key('paymentOwedAfter')), findsOneWidget);
    });
  });
}
