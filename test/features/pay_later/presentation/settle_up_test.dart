import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_payment_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_overview_bloc.dart';
import 'package:monivo/features/pay_later/presentation/pages/pay_later_overview_screen.dart';
import 'package:monivo/features/pay_later/presentation/widgets/settle_up.dart';
import 'package:monivo/features/pay_later/presentation/widgets/tab_branch_line.dart';

import '../../../helpers/haptics_recorder.dart';
import '../../../helpers/pay_later_fakes.dart';
import '../../../helpers/pay_later_fixtures.dart';
import 'pay_later_fixture.dart';

/// Records and deletes payments straight into the fake ledger.
class _Payments implements TabPaymentUseCase {
  final FakeGetTabLedgerUseCase ledger;
  final List<TabPayment> recorded = [];
  final List<String> deleted = [];

  /// Set to refuse the next payments with this message, as the use case
  /// does when the tab owes less than asked.
  String? refuse;

  _Payments(this.ledger);

  @override
  Future<PayLaterResult<TabPayment>> record({
    required String paymentId,
    required String tabId,
    required double amount,
    required DateTime paidDate,
    String? note,
    Set<String> chosenExpenseIds = const {},
  }) async {
    final refused = refuse;
    if (refused != null) {
      return PayLaterError(
        PayLaterFailure(type: PayLaterErrorType.invalidInput, message: refused),
      );
    }
    final p = TabPayment(
      id: paymentId,
      tabId: tabId,
      amount: amount,
      paidDate: paidDate,
      createdAt: fixturePayLaterNow,
      updatedAt: fixturePayLaterNow,
    );
    (ledger.payments[tabId] ??= []).add(p);
    recorded.add(p);
    return PayLaterSuccess(p);
  }

  @override
  Future<PayLaterResult<void>> delete(String paymentId) async {
    for (final list in ledger.payments.values) {
      list.removeWhere((p) => p.id == paymentId);
    }
    deleted.add(paymentId);
    return const PayLaterSuccess(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The spec's settle-up on Plan → Pay later: one tap on "Settle up ₹1,240"
/// pays the whole amount today, the branch ticks and ends "Settled ₹0",
/// the total rolls, and Undo is offered.
void main() {
  late _Payments payments;
  late FakeGetTabLedgerUseCase ledgers;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fakes = fixturePayLaterFakes();
    ledgers = fakes.ledger;
    payments = _Payments(fakes.ledger);
    getIt.registerSingleton<TabPaymentUseCase>(payments);
    addTearDown(() => getIt.unregister<TabPaymentUseCase>());
    final bloc = PayLaterOverviewBloc(
      getOverview: GetPayLaterOverviewUseCase(
        getTabs: fakes.tabs,
        getLedger: fakes.ledger,
        clock: () => fixturePayLaterNow,
      ),
    );
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(
          value: bloc,
          child: const PayLaterOverviewScreen(embedded: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder ravi(Finder f) => find.descendant(
    of: find.byKey(const Key('payLaterBranch_ravi')),
    matching: f,
  );
  Iterable<BranchDot> raviDots(WidgetTester tester) =>
      tester.widgetList<BranchDot>(ravi(find.byType(BranchDot)));
  Finder rich(String text) => find.textContaining(text, findRichText: true);
  double buttonOpacity(WidgetTester tester, Finder button) => tester
      .widget<FadeTransition>(
        find.ancestor(of: button, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;

  testWidgets('one tap settles the whole amount today, then Undo', (
    tester,
  ) async {
    await pump(tester);
    final haptics = recordHaptics(tester);
    expect(raviDots(tester).where((d) => d.paidOff), isEmpty);

    await tester.tap(find.byKey(const Key('payLaterSettleUp_ravi')));
    await tester.pump();
    await tester.pump();

    // No sheet: ₹1,240, today, as one payment; the light confirm tap.
    expect(payments.recorded.single.amount, 1240);
    expect(payments.recorded.single.paidDate, DateTime(2026, 12, 9));
    expect(haptics, [confirmHaptic]);

    // The four marks the payment covers tick, oldest first; the branch
    // hasn't taken the payment yet.
    await tester.pump(const Duration(milliseconds: 300));
    expect(raviDots(tester).where((d) => d.paidOff), hasLength(4));
    expect(ravi(find.text('−₹1,240')), findsNothing);
    expect(rich('₹2,600 owed on 3 tabs'), findsOneWidget);

    // Then the payment row, the settled end and the total.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(ravi(find.text('Settled')), findsOneWidget);
    expect(ravi(find.text('Nothing owed')), findsOneWidget);
    expect(ravi(find.text('₹0')), findsOneWidget);
    expect(ravi(find.text('−₹1,240')), findsOneWidget);
    expect(raviDots(tester).map((d) => d.mark), contains(BranchMark.settled));
    expect(find.byKey(const Key('payLaterSettleUp_ravi')), findsNothing);
    expect(rich('₹1,360 owed on 2 tabs'), findsOneWidget);
    expect(rich('paid ₹1,840'), findsOneWidget);
    // The button has gone: focus is on the settled stop, which names the
    // result.
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Settled stop');
    expect(
      find.ancestor(
        of: ravi(find.text('Settled')),
        matching: find.byType(Focus),
      ),
      findsWidgets,
    );

    // Undo, in the app's notice.
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('Ravi’s canteen settled, ₹1,240.', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('settleUpUndo')));
    await tester.pumpAndSettle();
    expect(payments.deleted, [payments.recorded.single.id]);
    expect(rich('₹2,600 owed on 3 tabs'), findsOneWidget);
    expect(find.byKey(const Key('payLaterSettleUp_ravi')), findsOneWidget);
    expect(raviDots(tester).where((d) => d.paidOff), isEmpty);
  });

  testWidgets('a second tap while it settles records nothing more', (
    tester,
  ) async {
    await pump(tester);
    final button = find.byKey(const Key('payLaterSettleUp_ravi'));
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button, warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    expect(payments.recorded, hasLength(1));
  });

  testWidgets('with reduced motion it all shows at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester);

    await tester.tap(find.byKey(const Key('payLaterSettleUp_ravi')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(ravi(find.text('Settled')), findsOneWidget);
    expect(rich('₹1,360 owed on 2 tabs'), findsOneWidget);
    expect(
      find.text('Ravi’s canteen settled, ₹1,240.', findRichText: true),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a refused settle-up says why, un-ticks and brings the button '
      'back', (tester) async {
    await pump(tester);
    payments.refuse = "That's more than this tab owes.";

    await tester.tap(find.byKey(const Key('payLaterSettleUp_ravi')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(payments.recorded, isEmpty);
    expect(find.text("That's more than this tab owes."), findsOneWidget);
    expect(raviDots(tester).where((d) => d.paidOff), isEmpty);
    expect(ravi(find.text('Settled')), findsNothing);
    final button = find.byKey(const Key('payLaterSettleUp_ravi'));
    expect(button, findsOneWidget);
    expect(buttonOpacity(tester, button), 1);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a purchase landing while it settles: the tab shows what it '
      'owes again, with its button', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('payLaterSettleUp_ravi')));
    await tester.pump();
    await tester.pump();
    expect(payments.recorded, hasLength(1));

    // Before the branch takes the payment, a purchase lands on the tab.
    ledgers.purchases['ravi']!.add(
      payLaterExpense('r4', amount: 80).copyWith(
        date: DateTime(2026, 12, 9),
        time: DateTime(2026, 12, 9, 13),
        note: 'Tea',
        categoryId: 'food',
      ),
    );
    RefreshBuses.expenses.notifyChanged();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    // The ledger owes ₹80 again: not "Settled", and the purchases are not
    // all paid off; Settle up offers the ₹80.
    expect(ravi(find.text('Settled')), findsNothing);
    expect(ravi(find.text('Tea')), findsOneWidget);
    final button = find.byKey(const Key('payLaterSettleUp_ravi'));
    expect(button, findsOneWidget);
    expect(
      find.descendant(of: button, matching: find.textContaining('₹80')),
      findsOneWidget,
    );
    expect(buttonOpacity(tester, button), 1);
    expect(
      raviDots(
        tester,
      ).where((d) => d.mark == BranchMark.purchase && !d.paidOff),
      isNotEmpty,
    );
    await tester.pump(const Duration(seconds: 5));
  });

  test('ticks count only what the payment pays off', () async {
    final fakes = fixturePayLaterFakes();
    Future<List<BranchRow>> rowsOf(String id) async {
      final result = await fakes.ledger(id);
      final ledger = (result as PayLaterSuccess).data;
      return TabBranchLine.rows(ledger, today: fixturePayLaterNow);
    }

    // Anil: ₹500 from before, then "No purchases this month": the note
    // never ticks.
    expect(SettleUp.ticks(await rowsOf('anil')), 1);

    // Paid ahead before December: "From before" is a credit, never ticked;
    // only December's purchase does.
    fakes.ledger.payments['anil'] = [
      TabPayment(
        id: 'pa',
        tabId: 'anil',
        amount: 700,
        paidDate: DateTime(2026, 11, 25),
        createdAt: DateTime(2026, 11, 25),
        updatedAt: DateTime(2026, 11, 25),
      ),
    ];
    fakes.ledger.purchases['anil']!.add(
      payLaterExpense(
        'a1',
        amount: 300,
      ).copyWith(date: DateTime(2026, 12, 5), time: DateTime(2026, 12, 5, 12)),
    );
    final rows = await rowsOf('anil');
    expect(rows.first.value, startsWith('−'));
    expect(SettleUp.ticks(rows), 1);
  });

  test('ticks start 40 ms apart, all within 120 ms', () {
    expect(
      [for (var i = 0; i < 4; i++) SettleUp.tickDelay(i, 4).inMilliseconds],
      [0, 40, 80, 120],
    );
    expect(SettleUp.tickDelay(9, 10).inMilliseconds, lessThanOrEqualTo(120));
    expect(SettleUp.beforeBranch(4), const Duration(milliseconds: 440));
  });
}
