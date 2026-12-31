import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_event.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_state.dart';
import 'package:monivo/core/widgets/change_motion.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up_pay.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up_sheet.dart';
import '../widgets/home_spec_fixtures.dart';
import 'home_harness.dart';

import 'coming_up_pay_fixtures.dart';

/// A [BillBloc] whose payment answers only when [answer] completes: a
/// slow write. [closing] says whether its close has been asked for.
class _SlowBillBloc extends Bloc<BillEvent, BillState> implements BillBloc {
  final answer = Completer<void>();
  bool closing = false;

  _SlowBillBloc() : super(const BillState()) {
    on<BillPayWithExpense>((event, emit) async {
      emit(state.copyWith(status: BillBlocStatus.updating));
      await answer.future;
      emit(state.copyWith(status: BillBlocStatus.success, message: 'Paid'));
    });
  }

  @override
  Future<void> close() {
    closing = true;
    return super.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The real [ComingUpPay.pay] on [bloc]; [landed] answers whether the
/// stored bill shows the payment.
class _SlowPay extends ComingUpPay {
  final BillBloc bloc;
  final bool hasLanded;

  _SlowPay(this.bloc, {required this.hasLanded});

  @override
  BillBloc newBillBloc() => bloc;

  @override
  Future<bool> landed(ComingUpBill bill) async => hasLanded;
}

void main() {
  late FakeComingUpPay pay;

  setUp(() {
    pay = FakeComingUpPay(
      bills: {'electricity': payElectricity, 'phone': payPhone},
      ledgers: {'ravi': raviLedger()},
    );
    ComingUpPay.instance = pay;
  });
  tearDown(() => ComingUpPay.instance = const ComingUpPay());

  /// Runs out the dwell, the drop, the row's leaving and the Undo notice,
  /// whose timers a settle alone doesn't reach.
  Future<void> runOut(WidgetTester tester) async {
    await tester.pump(ComingUpPaySheet.noticeAfter(false));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  testWidgets('an overdue bill not linked is a Coming up row, Overdue, '
      'first', (tester) async {
    await pumpHome(tester, homeWithPhone());
    final phone = find.byKey(const Key('comingUp_notLinked_phone_2026-12-05'));
    expect(phone, findsOneWidget);
    expect(
      find.descendant(of: phone, matching: find.text('Overdue')),
      findsOneWidget,
    );
    final electricity = find.byKey(
      const Key('comingUp_bill_electricity_2026-12-15'),
    );
    expect(
      tester.getTopLeft(phone).dy,
      lessThan(tester.getTopLeft(electricity).dy),
    );
  });

  testWidgets('a set-aside bill: one filled "Mark paid", the effect said '
      'once, then the links', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    await tester.tap(
      find.byKey(const Key('comingUp_bill_electricity_2026-12-15')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('comingUpPay')), findsOneWidget);
    expect(sheetText('Mark paid ₹2,200'), findsOneWidget);
    expect(
      sheetText(
        'Paid today from December, where it’s set aside. Today’s amount '
        'stays ₹868.18.',
      ),
      findsOneWidget,
    );
    expect(sheetText('Change amount or date'), findsOneWidget);
    expect(sheetText('Open bill'), findsOneWidget);
    expect(sheetText('Link bills'), findsNothing);
    expect(sheetText('Paid on'), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);
  });

  testWidgets('Mark paid: tick in the sheet, a dwell, the sheet drops', (
    tester,
  ) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    await tester.tap(
      find.byKey(const Key('comingUp_bill_electricity_2026-12-15')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('comingUpPay')));
    await tester.pump();
    expect(pay.paid, [('electricity', homeToday)]);
    expect(sheetText('Paid'), findsWidgets);
    expect(sheetText('Paid today, ₹2,200 from December'), findsOneWidget);
    expect(MotionHold.active, isTrue, reason: 'Coming up waits for the drop');

    // Still up during the dwell.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.pump(ComingUpPaySheet.dwell);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('a failed payment keeps the sheet open and says so', (
    tester,
  ) async {
    pay.ok = false;
    await pumpHome(tester, homeState(HomeScenario.home));
    await tester.tap(
      find.byKey(const Key('comingUp_bill_electricity_2026-12-15')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('comingUpPay')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byKey(const Key('comingUpPayError')), findsOneWidget);
    expect(sheetText('Mark paid ₹2,200'), findsOneWidget);
  });

  testWidgets('an overdue bill not linked: Paid on, and the effect on today '
      'before the tap, from the engine', (tester) async {
    await pumpHome(tester, homeWithPhone());
    await tester.tap(
      find.byKey(const Key('comingUp_notLinked_phone_2026-12-05')),
    );
    await tester.pumpAndSettle();

    expect(sheetText('Mark paid ₹399'), findsOneWidget);
    expect(
      sheetText('Overdue. Not linked to a budget, so it is not set aside.'),
      findsOneWidget,
    );
    expect(sheetText('Paid on'), findsWidgets);
    expect(sheetText('Sat 5 Dec, its due day'), findsOneWidget);
    // Paid today: (18,401 + 699) ÷ 22 = ₹868.18, ₹169.18 left; tomorrow
    // 18,401 ÷ 21 = about ₹876.23.
    expect(sheetText('₹169.18'), findsWidgets);
    expect(sheetText('About ₹876.23'), findsOneWidget);
    expect(sheetText('Link Phone to December'), findsOneWidget);
    expect(sheetText('Change amount'), findsOneWidget);
    expect(sheetText('Change amount or date'), findsNothing);

    // On its due day it is that day's spending, shared over the 22 days:
    // (18,401 + 300) ÷ 22 = ₹850.04, ₹550.04 left.
    await tester.tap(sheetText('Sat 5 Dec, its due day'));
    await tester.pumpAndSettle();
    expect(sheetText('₹550.04'), findsWidgets);
    expect(sheetText('today’s amount becomes ₹850.04'), findsOneWidget);

    await tester.tap(find.byKey(const Key('comingUpPay')));
    await tester.pump();
    expect(pay.paid, [('phone', DateTime(2026, 12, 5))]);
    await runOut(tester);
  });

  testWidgets('a bill not linked says what linking it does to today, '
      'above its link', (tester) async {
    pay.link = (before: '₹850.04', after: '₹818.27');
    await pumpHome(tester, homeWithPhone());
    await tester.tap(
      find.byKey(const Key('comingUp_notLinked_phone_2026-12-05')),
    );
    await tester.pumpAndSettle();

    final effect = find.byKey(const Key('comingUpLinkEffect'));
    expect(effect, findsOneWidget);
    expect(
      sheetText(
        'Linking sets it aside. Today’s amount ₹850.04\u00A0→\u00A0₹818.27.',
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(effect).dy,
      lessThan(tester.getTopLeft(sheetText('Link Phone to December')).dy),
    );
    await runOut(tester);
  });

  testWidgets('a tab: "Settle up ₹1,240" settles it in one tap', (
    tester,
  ) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    await tester.tap(find.byKey(const Key('comingUp_tab_ravi')));
    await tester.pumpAndSettle();
    expect(find.text("Settle up Ravi's canteen"), findsOneWidget);
    expect(
      sheetText(
        'Pays the whole ₹1,240 today. Today’s amount doesn’t '
        'change.',
      ),
      findsOneWidget,
    );
    expect(sheetText('Open tab'), findsOneWidget);
    await tester.tap(find.byKey(const Key('comingUpPay')));
    await tester.pump();
    expect(pay.settled, ['ravi']);
    expect(sheetText('Settled today, nothing owed'), findsOneWidget);
    await runOut(tester);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('the paid row waits for the drop, fades, then its space '
      'closes and the count rolls on', (tester) async {
    final bloc = await pumpHome(tester, homeWithPhone());
    String count() => tester
        .widget<RollingText>(
          find.descendant(
            of: find.byType(ComingUpSection),
            matching: find.byType(RollingText),
          ),
        )
        .text;
    final before = count();
    await tester.tap(
      find.byKey(const Key('comingUp_notLinked_phone_2026-12-05')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('comingUpPay')));
    await tester.pump();

    // Home reloads while the sheet is still up: Phone is no longer due.
    // ignore: invalid_use_of_protected_member
    bloc.emit(homeState(HomeScenario.home));
    await tester.pump();
    await tester.pump();
    final row = find.byKey(const Key('comingUp_notLinked_phone_2026-12-05'));
    expect(row, findsOneWidget, reason: 'held while the sheet shows');
    expect(
      find.descendant(of: row, matching: find.text('Paid')),
      findsOneWidget,
    );
    expect(count(), before);

    await runOut(tester);
    expect(row, findsNothing);
    expect(count(), isNot(before));
  });

  testWidgets('reduced motion: the same ending, no movement', (tester) async {
    final bloc = await pumpHome(tester, homeWithPhone());
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    String count() => tester
        .widget<RollingText>(
          find.descendant(
            of: find.byType(ComingUpSection),
            matching: find.byType(RollingText),
          ),
        )
        .text;
    final before = count();
    final row = find.byKey(const Key('comingUp_notLinked_phone_2026-12-05'));
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('comingUpPay')));
    await tester.pump();

    // The same ending: the tick, "Paid" and what it did, held for a dwell.
    expect(sheetText('Paid'), findsWidgets);
    expect(sheetText('Paid today, ₹399 from December'), findsOneWidget);
    // ignore: invalid_use_of_protected_member
    bloc.emit(homeState(HomeScenario.home));
    await tester.pump();
    expect(row, findsOneWidget, reason: 'held while the sheet shows');
    expect(find.byType(BottomSheet), findsOneWidget);

    // No movement: when the dwell ends the sheet, the row and the old
    // count go in one frame, with nothing left running (no drop, no fade,
    // no roll, no glide).
    await tester.pump(ComingUpPaySheet.dwellReduced);
    await tester.pump();
    expect(find.byType(BottomSheet), findsNothing);
    expect(row, findsNothing);
    expect(count(), isNot(before));
    expect(tester.hasRunningAnimations, isFalse);
  });

  group('a payment slower than ${ComingUpPay.answerWithin.inSeconds} s', () {
    testWidgets('is not called failed while the write may land, and its '
        'bloc stays open until it answers', (tester) async {
      final bloc = _SlowBillBloc();
      ({bool ok, BillUndo? undo, BillBloc? bloc})? result;
      unawaited(
        _SlowPay(
          bloc,
          hasLanded: false,
        ).pay(payElectricity, homeToday).then((r) => result = r),
      );
      await tester.pump(ComingUpPay.answerWithin + const Duration(seconds: 1));
      expect(result, isNull, reason: 'a retry would pay it twice');
      expect(bloc.closing, isFalse);

      bloc.answer.complete();
      await tester.pump();
      expect(result?.ok, isTrue);
      await tester.pump(const Duration(milliseconds: 10));
      expect(bloc.closing, isTrue);
    });

    testWidgets('that the bill shows landed is paid, and its bloc closes '
        'once it answers', (tester) async {
      final bloc = _SlowBillBloc();
      ({bool ok, BillUndo? undo, BillBloc? bloc})? result;
      unawaited(
        _SlowPay(
          bloc,
          hasLanded: true,
        ).pay(payElectricity, homeToday).then((r) => result = r),
      );
      await tester.pump(ComingUpPay.answerWithin + const Duration(seconds: 1));
      expect(result?.ok, isTrue);
      expect(bloc.closing, isFalse, reason: 'its answer still to come');

      bloc.answer.complete();
      await tester.pump(const Duration(milliseconds: 10));
      expect(bloc.closing, isTrue);
    });
  });
}
