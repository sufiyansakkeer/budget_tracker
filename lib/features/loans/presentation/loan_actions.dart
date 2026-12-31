import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_motion.dart';
import '../../../core/currency/currency_formatter.dart';
import '../../../core/di/injection.dart';
import '../../../core/events/refresh_bus.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/change_motion.dart';
import '../../../l10n/l10n.dart';
import '../domain/entities/loan_entry.dart';
import '../domain/entities/loan_failure.dart';
import '../domain/services/loan_budgets.dart';
import '../domain/services/loan_ledger.dart';
import '../domain/usecases/loan_repayment_usecase.dart';
import '../domain/usecases/manage_loan_usecase.dart';
import 'loan_access.dart';
import 'loan_copy.dart';
import 'loan_payoff.dart';

/// What a write answers: the loan as it is afterwards.
typedef LoanWriteCall = Future<LoanResult<LoanLedger>> Function();

/// Changes to loans from any screen: writes, tells the buses, then says
/// what happened and what it did to today's amount, with Undo.
abstract final class LoanActions {
  static ManageLoanUseCase get _loans => getIt<ManageLoanUseCase>();
  static LoanRepaymentUseCase get _repayments => getIt<LoanRepaymentUseCase>();

  /// How long the line takes to close when a loan is settled; the notice
  /// comes up after it.
  static const Duration settleEnding = Duration(milliseconds: 560);

  /// A notice still waiting for the motion it follows.
  static Timer? _notice;

  static void notifyChanged() {
    RefreshBuses.loans.notifyChanged();
    RefreshBuses.budgets.notifyChanged();
  }

  /// The end of a notice for the change from [before] to [after]
  /// ("Today’s amount is ₹413.63."); null when no figure moves.
  static String? tail(LoanBudgets? before, LoanLedger after) {
    if (before == null) return null;
    final words = LoanCopy.tail(before.changes(after), before);
    return words.isEmpty ? null : words;
  }

  /// Says [message] and [tail] with Undo, which runs [undo]. Waits for a
  /// sheet that is closing ([MotionHold]) and tells the buses as it does,
  /// so the page behind moves once it can be seen. [after] is how long that
  /// move is before the notice comes up; the page may be gone by then.
  static void announce(
    ScaffoldMessengerState messenger, {
    required String message,
    String? tail,
    Duration after = Duration.zero,
    required LoanWriteCall undo,
  }) {
    AppHaptics.confirm();
    final text = [message, ?tail].join(' ');
    _notice?.cancel();
    _notice = null;
    void present() {
      if (!messenger.mounted) return;
      AppSnack.presentUndo(
        messenger,
        key: const Key('loanNotice'),
        actionKey: const Key('loanUndo'),
        message: TextSpan(
          text: text,
          semanticsLabel: CurrencyFormatter.forSpeech(text),
        ),
        onUndo: () async {
          final result = await undo();
          if (result case LoanError(:final failure)) {
            if (messenger.mounted) AppSnack.showOn(messenger, failure.message);
            return;
          }
          notifyChanged();
        },
      );
    }

    MotionHold.after(() {
      notifyChanged();
      if (after == Duration.zero) return present();
      _notice = Timer(after, present);
    });
  }

  /// Ends a sheet that wrote: it closes, and the page behind moves once it
  /// has dropped. A refusal keeps it open and comes back as its words.
  static String? closeSheet(
    BuildContext context,
    LoanResult<LoanLedger> result, {
    required ScaffoldMessengerState messenger,
    required LoanBudgets? budgets,
    required String Function(LoanLedger after) message,
    required LoanWriteCall undo,
  }) {
    switch (result) {
      case LoanError(:final failure):
        AppHaptics.reject();
        return failure.message;
      case LoanSuccess(:final data):
        final reduced = AppMotion.isReduced(context);
        if (!reduced) MotionHold.hold(AppMotion.sheetExit);
        LoanPayoff.remember(budgets, data);
        Navigator.of(context).pop(true);
        announce(
          messenger,
          message: message(data),
          tail: tail(budgets, data),
          after: !reduced && LoanPayoff.settles(budgets, data)
              ? settleEnding
              : Duration.zero,
          undo: undo,
        );
        return null;
    }
  }

  /// Runs [write] from a page. A refusal is said there; null comes back.
  static Future<LoanLedger?> _run(
    BuildContext context,
    LoanWriteCall write, {
    required String Function(LoanLedger after) message,
    LoanLedger Function(LoanLedger after)? counted,
    required LoanWriteCall Function(LoanLedger after) undo,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final before = await LoanAccess.budgets();
    final result = await write();
    switch (result) {
      case LoanError(:final failure):
        AppHaptics.reject();
        if (messenger.mounted) AppSnack.showOn(messenger, failure.message);
        return null;
      case LoanSuccess(:final data):
        announce(
          messenger,
          message: message(data),
          tail: tail(before, counted?.call(data) ?? data),
          undo: undo(data),
        );
        return data;
    }
  }

  static Future<LoanLedger?> cancel(BuildContext context, LoanLedger loan) =>
      _run(
        context,
        () => _loans.cancel(loan.loan.id),
        message: (_) => L10n.current.loanCancelledNotice,
        undo: (_) =>
            () => _loans.restore(loan.loan.id),
      );

  static Future<LoanLedger?> bringBack(BuildContext context, LoanLedger loan) =>
      _run(
        context,
        () => _loans.restore(loan.loan.id),
        message: (_) => L10n.current.loanCountingAgain,
        undo: (_) =>
            () => _loans.cancel(loan.loan.id),
      );

  static Future<LoanLedger?> delete(BuildContext context, LoanLedger loan) =>
      _run(
        context,
        () => _loans.delete(loan.loan.id),
        message: (_) => L10n.current.loanDeleted,
        // Gone counts for nothing, as cancelled does.
        counted: (deleted) => deleted.copyWith(
          loan: deleted.loan.copyWith(cancelledAt: deleted.today),
        ),
        undo: (deleted) =>
            () => _loans.undoDelete(deleted),
      );

  static Future<LoanLedger?> changeDueDate(
    BuildContext context,
    LoanLedger loan,
    DateTime due,
  ) => _run(
    context,
    () => _loans.changeDueDate(loan.loan.id, due),
    message: (after) =>
        L10n.current.loanNowDue(LoanCopy.day(after.loan.dueDate!, after.today)),
    undo: (_) =>
        () => _loans.update(draftOf(loan)),
  );

  /// Counts what was let go as owed again.
  static Future<LoanLedger?> countAgain(BuildContext context, LoanLedger loan) {
    final gone = [
      for (final e in loan.repayments)
        if (e.kind == LoanEntryKind.writtenOff) e,
    ];
    return _run(
      context,
      () => _repayments.remove([for (final e in gone) e.id]),
      message: (_) => L10n.current.loanCountingAgain,
      undo: (_) =>
          () => _repayments.putBack(gone),
    );
  }

  /// [loan] as its form holds it, so an edit can be undone.
  static LoanDraft draftOf(LoanLedger loan) => LoanDraft(
    id: loan.loan.id,
    direction: loan.loan.direction,
    amount: loan.original,
    currency: loan.loan.currency,
    date: loan.principal.date,
    budgetId: loan.principal.budgetId,
    personName: loan.loan.person.name,
    contact: loan.loan.person.contact,
    dueDate: loan.loan.dueDate,
    note: loan.loan.note,
    setAsideBudgetId: loan.loan.setAsideBudgetId,
    wantsSetAside: loan.loan.wantsSetAside,
    reminderEnabled: loan.loan.reminderEnabled,
    reminderOffsetDays: loan.loan.reminderOffsetDays,
  );
}
