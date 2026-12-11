import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../bills/domain/entities/bill_failure.dart';
import '../../../bills/domain/usecases/get_bill_by_id_usecase.dart';
import '../../../bills/domain/usecases/pay_bill_usecase.dart';
import '../../../bills/presentation/bloc/bill_bloc.dart';
import '../../../bills/presentation/bloc/bill_event.dart';
import '../../../bills/presentation/bloc/bill_state.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../pay_later/domain/entities/tab_ledger.dart';
import '../../../pay_later/domain/usecases/tab_payment_usecase.dart';
import '../../../pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import '../../../pay_later/presentation/widgets/settle_up.dart';
import '../../domain/usecases/get_safe_to_spend_usecase.dart';
import 'coming_up.dart';
import 'line_copy.dart';
import 'line_stop.dart';

/// A bill Coming up's sheet can pay from the budget Home shows.
class ComingUpBill {
  /// The bill as stored; the row is its current occurrence.
  final BillEntity bill;

  /// The budget the payment comes from (Home's).
  final BudgetEntity budget;

  /// That budget's input today, for the figures before the tap; null when
  /// it couldn't be read (the sheet then says no figures).
  final SafeToSpendInput? input;

  /// The bill is overdue and its due day lies in [budget], so the payment
  /// can be dated then.
  final bool dueDayPayable;

  const ComingUpBill({
    required this.bill,
    required this.budget,
    required this.input,
    required this.dueDayPayable,
  });

  /// The payment settles what [budget] set aside (committed spending).
  bool get setAside => PayBillUseCase.settlesSetAside(bill, budget);
}

/// What Coming up's sheet reads and writes when it pays a bill or settles a
/// tab (the spec): the same use cases as the pay sheet and the Pay later
/// branch. Every read is guarded, so Home without them (tests, previews)
/// keeps the sheet's links only.
class ComingUpPay {
  const ComingUpPay();

  /// The one Home uses; tests replace it with a fake.
  static ComingUpPay instance = const ComingUpPay();

  /// [item]'s bill when the sheet can pay it from [entity]'s budget today:
  /// unpaid, the row is its current occurrence (the one a payment
  /// settles), and that budget can record it. Null otherwise.
  Future<ComingUpBill?> bill(
    ComingUpItem item,
    SafeToSpendEntity entity,
  ) async {
    final id = item.id;
    final day = item.day;
    if (id == null || day == null) return null;
    if (item.kind != LineStopKind.bill && item.kind != LineStopKind.notLinked) {
      return null;
    }
    if (!getIt.isRegistered<GetBillByIdUseCase>() ||
        !getIt.isRegistered<PayBillUseCase>()) {
      return null;
    }
    try {
      final read = await getIt<GetBillByIdUseCase>()(id);
      final BillEntity bill;
      switch (read) {
        case BillSuccess(:final data):
          bill = data;
        case BillError():
          return null;
      }
      final due = bill.dueDate.dateOnly;
      final today = entity.today.dateOnly;
      if (bill.isPaid || due != day) return null;
      final pay = getIt<PayBillUseCase>();
      BudgetEntity? home(List<BudgetEntity> budgets) {
        for (final b in budgets) {
          if (b.id == entity.budgetId) return b;
        }
        return null;
      }

      final budget = home(await pay.budgetsFor(bill, today));
      if (budget == null) return null;
      final dueDayPayable =
          due.isBefore(today) && home(await pay.budgetsFor(bill, due)) != null;
      SafeToSpendInput? input;
      if (getIt.isRegistered<GetSafeToSpendUseCase>()) {
        try {
          input = await getIt<GetSafeToSpendUseCase>().inputFor(
            budgetId: budget.id,
            referenceDate: entity.today,
          );
        } catch (e) {
          debugPrint('[error] Reading today for a bill payment: $e');
        }
      }
      return ComingUpBill(
        bill: bill,
        budget: budget,
        input: input,
        dueDayPayable: dueDayPayable,
      );
    } catch (e) {
      debugPrint('[error] Reading a Coming up bill: $e');
      return null;
    }
  }

  /// What linking [item]'s bill to [entity]'s budget does to today, before
  /// the tap: Today's Safe Spending now and once linked, from the engine
  /// ([GetSafeToSpendUseCase.withBillLinked]). Null for a bill already
  /// linked, a budget not running today, or when it can't be read.
  Future<({String before, String after})?> linkPreview(
    ComingUpItem item,
    SafeToSpendEntity entity,
  ) async {
    final id = item.id;
    if (id == null || item.kind != LineStopKind.notLinked) return null;
    if (!getIt.isRegistered<GetSafeToSpendUseCase>()) return null;
    try {
      final figures = await getIt<GetSafeToSpendUseCase>().withBillLinked(
        budgetId: entity.budgetId,
        billId: id,
        referenceDate: entity.today,
      );
      if (figures == null) return null;
      final code = entity.currency;
      return (
        before: LineCopy.safeFull(figures.before.dailySafeToSpend, code),
        after: LineCopy.safeFull(figures.after.dailySafeToSpend, code),
      );
    } catch (e) {
      debugPrint('[error] Reading what linking a bill does: $e');
      return null;
    }
  }

  /// A [BillBloc] of Home's own for one payment: it cancels and schedules
  /// reminders, tells every screen, and takes the snapshot Undo puts back,
  /// as the pay sheet's does.
  BillBloc newBillBloc() => getIt<BillBloc>();

  /// How long a payment may go unanswered before the stored bill is read
  /// to see whether it landed.
  static const Duration answerWithin = Duration(seconds: 10);

  /// Pays [bill]'s stored amount on [day] from its budget: whether it was
  /// recorded, its Undo, and the bloc that recorded it (closed by then, or
  /// once it answers; Undo runs on a new one).
  ///
  /// A payment unanswered after [answerWithin] is never called failed: the
  /// write may still land, and a retry would pay twice. If the stored bill
  /// shows it paid, it is recorded (no Undo); otherwise this keeps waiting
  /// for the answer.
  Future<({bool ok, BillUndo? undo, BillBloc? bloc})> pay(
    ComingUpBill bill,
    DateTime day,
  ) async {
    final bloc = newBillBloc();
    final done = bloc.stream.firstWhere(
      (s) =>
          s.status == BillBlocStatus.success ||
          s.status == BillBlocStatus.error,
    );
    // Closed only once it has answered: closing cancels the handler's
    // answer (and its Undo) while the write runs on.
    unawaited(
      done.then<void>((_) {}, onError: (_) {}).whenComplete(bloc.close),
    );
    try {
      bloc.add(
        BillPayWithExpense(
          bill.bill.id,
          amount: bill.bill.amount,
          date: day,
          budgetId: bill.budget.id,
        ),
      );
      BillState outcome;
      try {
        outcome = await done.timeout(answerWithin);
      } on TimeoutException {
        if (await landed(bill)) return (ok: true, undo: null, bloc: null);
        outcome = await done;
      }
      final ok = outcome.status == BillBlocStatus.success;
      return (ok: ok, undo: ok ? outcome.undo : null, bloc: bloc);
    } catch (e) {
      debugPrint('[error] Paying a bill from Coming up: $e');
      return (ok: false, undo: null, bloc: bloc);
    }
  }

  /// Whether [bill]'s payment is stored: the bill is paid, or its due day
  /// has moved on from the occurrence paid. False when it can't be read.
  Future<bool> landed(ComingUpBill bill) async {
    if (!getIt.isRegistered<GetBillByIdUseCase>()) return false;
    try {
      final read = await getIt<GetBillByIdUseCase>()(bill.bill.id);
      return switch (read) {
        BillSuccess(:final data) =>
          data.isPaid || data.dueDate.dateOnly != bill.bill.dueDate.dateOnly,
        BillError() => false,
      };
    } catch (e) {
      debugPrint('[error] Reading whether a bill was paid: $e');
      return false;
    }
  }

  /// The ledger of the tab [item] stands for, from the Pay later summary
  /// the shell keeps; null when it isn't there or owes nothing.
  TabLedger? ledger(BuildContext context, ComingUpItem item) {
    if (item.kind != LineStopKind.tab || item.id == null) return null;
    try {
      final tabs = context.read<PayLaterSummaryCubit>().state?.tabs;
      for (final l in tabs ?? const <TabLedger>[]) {
        if (l.tab.id == item.id && !SettleUp.isSettled(l)) return l;
      }
    } on ProviderNotFoundException {
      // Home shown without the shell (tests, previews).
    }
    return null;
  }

  /// Settles the whole of [ledger] on [today] (the Pay later branch's one
  /// tap); Undo rises after [noticeAfter].
  Future<bool> settle({
    required ScaffoldMessengerState messenger,
    required TabLedger ledger,
    required DateTime today,
    required bool reduced,
    required Duration noticeAfter,
  }) async {
    if (!getIt.isRegistered<TabPaymentUseCase>()) return false;
    return SettleUp.settle(
      messenger: messenger,
      payments: getIt<TabPaymentUseCase>(),
      ledger: ledger,
      today: today,
      rows: const [],
      reduced: reduced,
      noticeAfter: noticeAfter,
    );
  }
}
