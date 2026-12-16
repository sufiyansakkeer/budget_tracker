import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../domain/entities/bill_entity.dart';
import '../../domain/entities/bill_enums.dart';
import '../../domain/entities/bill_failure.dart';
import '../../domain/usecases/mark_bill_unpaid_usecase.dart';
import '../bloc/bill_bloc.dart';
import '../bloc/bill_event.dart';
import '../bloc/bill_state.dart';
import '../../../../core/dates/date_range_format.dart';

/// Confirmations for paying and un-paying a bill, shared by the bills list
/// and bill details so both say exactly what will happen to the budget.
///
/// Each one dispatches the event only when the user confirms, on the
/// [BillBloc] passed in or, without one, the one [context] provides.
class BillPaymentDialogs {
  BillPaymentDialogs._();

  /// Plain "Mark as paid" for a bill that isn't linked to a budget: no
  /// expense, no budget affected.
  ///
  /// [reason] says first why there is no expense (no budget can take one).
  /// True once confirmed (the event is then on its way).
  static Future<bool> markPaid(
    BuildContext context,
    BillEntity bill, {
    String? reason,
    BillBloc? bloc,
  }) async {
    final bills = bloc ?? context.read<BillBloc>();
    final lead = reason == null ? '' : '$reason ';
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Mark as paid?',
      message: bill.isRecurring
          ? '$lead"${bill.title}" will be marked paid and its due date moves '
                'to the next ${bill.recurrenceType.label.toLowerCase()} '
                'occurrence.'
          : '$lead"${bill.title}" will be marked as paid.',
      confirmLabel: 'Mark paid',
    );
    if (confirmed) bills.add(BillMarkPaid(bill.id));
    return confirmed;
  }

  /// "Paid outside this budget" for a linked bill: marks it paid without an
  /// expense. When [budget] (the linked budget, if known) is setting this
  /// occurrence aside on [today], it asks "Paid outside December?" and shows
  /// the two figures that move, from the engine: Free to spend and today's
  /// amount, each from → to, and the next due date. Without the figures it
  /// says Free to spend goes up by the bill and today's amount rises with
  /// it. Otherwise (archived, ended, another currency, due after its end,
  /// or unknown) nothing is set aside, so it asks with the plain [markPaid]
  /// wording instead of promising a change that won't happen.
  static Future<bool> paidOutsideBudget(
    BuildContext context,
    BillEntity bill, {
    BudgetEntity? budget,
    required DateTime today,
    BillBloc? bloc,
  }) async {
    if (!BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
      bill,
      budget,
      today,
    )) {
      return markPaid(context, bill, bloc: bloc);
    }
    final bills = bloc ?? context.read<BillBloc>();
    final name = budget!.name;
    final amount = CurrencyFormatter.format(bill.amount, code: bill.currency);
    final figures = await _paidOutsideFigures(bill, budget, today);
    if (!context.mounted) return false;
    final facts = figures == null
        ? null
        : paidOutsideFacts(bill, figures.before, figures.after, today: today);
    final confirmed = await AppDialog.show<bool>(
      context: context,
      builder: (dc) => _PaidOutsideDialog(
        title: 'Paid outside $name?',
        message:
            "${bill.title} won't be recorded as an expense. Use this only "
            "if the $amount didn't come from $name.",
        facts: facts,
        fallback: facts == null
            ? 'Free to spend goes up by $amount and today\'s amount rises '
                  'with it.${_nextOccurrence(bill)}'
            : null,
      ),
    );
    if (confirmed ?? false) bills.add(BillMarkPaid(bill.id));
    return confirmed ?? false;
  }

  /// The engine's figures before and after [bill] is paid outside
  /// [budget]; null when they can't be worked out.
  static Future<({SafeToSpendEntity before, SafeToSpendEntity after})?>
  _paidOutsideFigures(
    BillEntity bill,
    BudgetEntity budget,
    DateTime today,
  ) async {
    if (!getIt.isRegistered<GetSafeToSpendUseCase>()) return null;
    try {
      return await getIt<GetSafeToSpendUseCase>().withBillPaidOutside(
        budgetId: budget.id,
        billId: bill.id,
        referenceDate: today,
      );
    } catch (e) {
      debugPrint('[error] Working out what paying a bill outside does: $e');
      return null;
    }
  }

  /// The rows of the Paid outside question: Free to spend and today's
  /// amount from [before] to [after] (today's only while the budget runs),
  /// then the next due date of a repeating bill.
  static List<({String label, String value, String spoken})> paidOutsideFacts(
    BillEntity bill,
    SafeToSpendEntity before,
    SafeToSpendEntity after, {
    required DateTime today,
  }) {
    final code = before.currency;
    ({String label, String value, String spoken}) change(
      String label,
      double from,
      double to,
    ) {
      final a = LineCopy.safeFull(from, code);
      final b = LineCopy.safeFull(to, code);
      return a == b
          ? (label: label, value: a, spoken: '$label: $a, unchanged')
          : (
              label: label,
              value: '$a\u00A0→\u00A0$b',
              spoken: '$label: from $a to $b',
            );
    }

    return [
      change('Free to spend', before.freeToSpend, after.freeToSpend),
      if (before.isRunning)
        change(
          'Today\u2019s amount',
          before.dailySafeToSpend,
          after.dailySafeToSpend,
        ),
      if (bill.repeats)
        (
          label: 'Next due',
          value: AppDates.weekday(bill.nextDueDate, now: today),
          spoken:
              'Next due ${AppDates.spokenDay(bill.nextDueDate, now: today)}',
        ),
    ];
  }

  /// "Mark unpaid": names the expense that recorded the payment, which
  /// is deleted with it so the bill is set aside again without also
  /// counting as spent.
  static Future<void> markUnpaid(BuildContext context, BillEntity bill) async {
    final bloc = context.read<BillBloc>();

    // Null when the lookup failed: the use case still deletes whatever it
    // finds, so the dialog must not claim expenses are kept.
    List<ExpenseEntity>? expenses;
    try {
      final result = await getIt<MarkBillUnpaidUseCase>().expensesToRemove(
        bill.id,
      );
      if (result case BillSuccess(:final data)) expenses = data;
    } catch (e) {
      // Unknown: worded as such below.
      debugPrint('[error] Finding the expense that paid a bill: $e');
    }
    if (!context.mounted) return;

    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Mark unpaid?',
      message: unpaidMessage(bill, expenses),
      confirmLabel: 'Mark unpaid',
      isDestructive: expenses == null || expenses.isNotEmpty,
    );
    if (confirmed) bloc.add(BillMarkUnpaid(bill.id));
  }

  /// Copy for [markUnpaid], given the expenses that will be deleted, or
  /// null when they could not be looked up.
  static String unpaidMessage(BillEntity bill, List<ExpenseEntity>? expenses) {
    final title = '"${bill.title}" will go back to unpaid';
    if (expenses == null) {
      return '$title. Any expense recorded when it was marked paid will be '
          'deleted.';
    }
    if (expenses.isEmpty) {
      return '$title. Expenses already recorded for it are kept.';
    }
    if (expenses.length == 1) {
      final e = expenses.single;
      final note = e.note?.trim().isNotEmpty == true
          ? e.note!.trim()
          : 'Bill: ${bill.title}';
      final amount = CurrencyFormatter.format(e.amount, code: bill.currency);
      final date = AppDates.dayWithYear(e.date);
      return '$title and the expense "$note" ($amount, $date) recorded for '
          'it will be deleted.';
    }
    final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final amount = CurrencyFormatter.format(total, code: bill.currency);
    return '$title and the ${expenses.length} expenses recorded for it '
        '($amount) will be deleted.';
  }

  /// "Bill marked as paid · Undo" (or "Bill deleted · Undo"): held long
  /// enough to tap Undo, which puts the bill and its payment history back
  /// as they were and deletes the expense the change recorded (see
  /// [BillUndo]). No confirmation, because it only takes back what was just
  /// done.
  ///
  /// The SnackBar can outlive the screen that showed it (bill details pops
  /// after a delete), so when [bloc] has closed the undo runs on a
  /// short-lived one from [undoBlocFactory] and its outcome is shown on
  /// [messenger].
  static SnackBar undoSnackBar({
    required String message,
    required BillBloc bloc,
    required BillUndo undo,
    required ScaffoldMessengerState messenger,
  }) => AppSnack.bar(
    message,
    key: undo.deleted
        ? const Key('billDeletedUndoSnackBar')
        : const Key('billPaidUndoSnackBar'),
    actionKey: undo.deleted
        ? const Key('billDeletedUndoAction')
        : const Key('billPaidUndoAction'),
    actionLabel: 'Undo',
    onAction: () => _undo(bloc, undo, messenger),
  );

  /// Shows what a bill change did with its Undo on [messenger]: a payment
  /// from the pay sheet as the spec's Undo notice ("Phone paid, ₹399.
  /// **₹169.18** left today.", a 4 s countdown); anything else as
  /// [undoSnackBar].
  ///
  /// A payment notice names today's effect only when there is one
  /// ([BillPaidNotice.changesToday]) and ends with [tail] when given ("Next
  /// due Fri 15 Jan."). [onUndone] runs as Undo is tapped, once the undo
  /// is asked for and before the bill is put back, so the screen can send
  /// its row back. [asPayment] shows a
  /// payment marked paid without the pay sheet (no [BillUndo.notice]) as
  /// the same notice.
  static void presentUndo({
    required String message,
    required BillBloc bloc,
    required BillUndo undo,
    required ScaffoldMessengerState messenger,
    String? tail,
    VoidCallback? onUndone,
    bool asPayment = false,
  }) {
    final notice = undo.notice;
    void undoIt() {
      // The undo first, on its own: the screen that asked for [onUndone]
      // may have gone, and nothing it does may stop the payment going.
      unawaited(_undo(bloc, undo, messenger));
      try {
        onUndone?.call();
      } catch (e) {
        debugPrint('[error] Sending a paid bill back on screen: $e');
      }
    }

    if (undo.deleted || (notice == null && !asPayment)) {
      AppSnack.present(
        messenger,
        undoSnackBar(
          message: message,
          bloc: bloc,
          undo: undo,
          messenger: messenger,
        ),
      );
      return;
    }
    final effect = notice != null && notice.changesToday;
    final head = effect ? message : message.trimRight();
    AppSnack.presentUndo(
      messenger,
      key: const Key('billPaidUndoSnackBar'),
      actionKey: const Key('billPaidUndoAction'),
      message: TextSpan(
        children: [
          TextSpan(text: head),
          if (effect) ...[
            TextSpan(
              text: notice.figure,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: notice.words),
          ],
          if (tail != null) TextSpan(text: ' $tail'),
        ],
      ),
      onUndo: undoIt,
    );
  }

  /// Builds the bloc an undo runs on once the screen's own has closed;
  /// replaced in tests.
  @visibleForTesting
  static BillBloc Function() undoBlocFactory = () => getIt<BillBloc>();

  static Future<void> _undo(
    BillBloc bloc,
    BillUndo undo,
    ScaffoldMessengerState messenger,
  ) async {
    if (!bloc.isClosed) {
      // The screen's listener shows the outcome. A bloc whose close has
      // started (its screen just popped) still says it isn't closed but
      // refuses events.
      try {
        bloc.add(BillUndoRequested(undo));
        return;
      } on StateError catch (e) {
        debugPrint('[BillUndo] Screen bloc closing, using a new one: $e');
      }
    }
    final temporary = undoBlocFactory();
    final done = temporary.stream.firstWhere(
      (s) =>
          s.status == BillBlocStatus.success ||
          s.status == BillBlocStatus.error,
    );
    temporary.add(BillUndoRequested(undo));
    try {
      final outcome = await done.timeout(const Duration(seconds: 10));
      final shown = outcome.message;
      if (shown != null && messenger.mounted) {
        AppSnack.showOn(messenger, shown);
      }
    } catch (e) {
      // Only the bloc needs closing.
      debugPrint('[error] Waiting for a bill undo to finish: $e');
    }
    await temporary.close();
  }

  static String _nextOccurrence(BillEntity bill) => bill.repeats
      ? ' Its due date moves to the next '
            '${bill.recurrenceType.label.toLowerCase()} occurrence.'
      : '';
}

/// "Paid outside December?": one sentence, then the figures that move in
/// parallel rows, end-aligned in tabular figures, each read out as "from …
/// to …". Cancel holds the focus; Mark paid is the ink button.
class _PaidOutsideDialog extends StatelessWidget {
  final String title;
  final String message;
  final List<({String label, String value, String spoken})>? facts;
  final String? fallback;

  const _PaidOutsideDialog({
    required this.title,
    required this.message,
    required this.facts,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final body = TextStyle(fontSize: 15, height: 1.45, color: ink);
    final figure = AppTypography.figureAt(
      context.appTypography.moneyBody,
      size: 15,
      weight: FontWeight.w700,
    ).copyWith(color: ink);
    final rows = facts;
    return AlertDialog(
      key: const Key('paidOutsideDialog'),
      title: Text(title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: body,
            semanticsLabel: CurrencyFormatter.speechLabel(message),
          ),
          if (fallback != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              fallback!,
              style: body.copyWith(color: muted),
              semanticsLabel: CurrencyFormatter.speechLabel(fallback!),
            ),
          ],
          if (rows != null) ...[
            const SizedBox(height: AppSpacing.smd),
            for (final row in rows)
              Semantics(
                container: true,
                label: CurrencyFormatter.forSpeech(row.spoken),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.sm,
                    children: [
                      Text(row.label, style: body.copyWith(color: muted)),
                      Text(row.value, style: figure),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      actions: [
        TextButton(
          key: const Key('paidOutsideCancel'),
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('paidOutsideConfirm'),
          style: FilledButton.styleFrom(
            backgroundColor: ink,
            foregroundColor: theme.scaffoldBackgroundColor,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Mark paid'),
        ),
      ],
    );
  }
}
