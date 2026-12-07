import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/feedback/row_undo.dart';
import '../../../../core/navigation/add_success_signal.dart';
import '../../../../core/navigation/recorded_expense.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../domain/entities/expense_entity.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../quick_add/add_copy.dart';

/// "Expense deleted · Undo" for a screen that closes as it deletes, and
/// "Dinner ₹250 added. Left today ₹318.18 · Undo" for one that closes as
/// it adds.
///
/// The screen's own [ExpenseBloc] is gone by the time Undo is tapped, so
/// the undo runs on a short-lived bloc that closes itself once it has
/// finished (or the attempt failed). A delete is undone by re-creating the
/// same expense with the same id, exactly as Undo in the list does; an add
/// by deleting the expense it created.
abstract final class ExpenseUndo {
  /// Builds the bloc a restore runs on; replaced in tests.
  @visibleForTesting
  static ExpenseBloc Function() blocFactory = () => getIt<ExpenseBloc>();

  /// "Lunch ₹120 deleted · Undo" after [deleted] was deleted, worded and
  /// timed like the notice after an add (4 s with its countdown). [title]
  /// is what it was (the note), or its category's name. [link]: the Pay
  /// later tab link the delete removed, so Undo puts the purchase back on
  /// its tab. Once Undo has run, [messenger] says "Expense restored" or why
  /// it couldn't be. [onUndo] replaces the restore (the list restores on
  /// its own bloc).
  static void offer(
    ScaffoldMessengerState messenger,
    ExpenseEntity deleted, {
    required String title,
    required String? currency,
    TabLinkSnapshot? link,
    VoidCallback? onUndo,
  }) {
    AppSnack.presentUndo(
      messenger,
      key: const Key('undoDeleteSnackBar'),
      actionKey: const Key('undoDeleteAction'),
      message: TextSpan(
        text: AddCopy.deleted(
          title: title,
          amount: deleted.amount,
          currency: currency,
        ),
      ),
      undoLabel: AddCopy.undo,
      onUndo:
          onUndo ??
          () => restore(deleted, link: link, messenger: messenger),
    );
  }

  /// The "deleted · Undo" SnackBar every delete shows; [AppSnack] holds
  /// it longer than a plain message so there is time to tap Undo.
  static SnackBar snackBar({
    String message = 'Expense deleted',
    required VoidCallback onUndo,
  }) => AppSnack.bar(
    message,
    key: const Key('undoDeleteSnackBar'),
    actionKey: const Key('undoDeleteAction'),
    actionLabel: 'Undo',
    onAction: onUndo,
  );

  /// "Dinner ₹250 added. Left today ₹318.18" after [added] was saved, with
  /// Undo and its 4 s countdown (spec §5 demo 8), and the dock's +
  /// shows its tick. [title] is what it was (the note), or its category's
  /// name. [after] is the budget's Today's Safe Spending once it is
  /// counted (`ExpenseState.afterAdd`); without it the note gives the
  /// amount only. Undo deletes the expense (a purchase on a tab comes off
  /// it too).
  static void offerAdded(
    ScaffoldMessengerState messenger,
    ExpenseEntity added, {
    required String title,
    required String? currency,
    SafeToSpendEntity? after,
  }) {
    final words = AddCopy.added(
      title: title,
      amount: added.amount,
      currency: currency,
      after: after,
    );
    void undo() {
      // Undone: no screen should say it was recorded.
      final slot = RecordedExpenseSlot.instance;
      if (slot.value?.expenseId == added.id) slot.value = null;
      remove(added.id);
    }

    final notice = AppSnack.presentUndo(
      messenger,
      key: const Key('undoAddSnackBar'),
      message: TextSpan(
        children: [
          TextSpan(text: words.lead),
          if (words.figure != null)
            TextSpan(
              text: words.figure,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          if (words.tail != null) TextSpan(text: words.tail),
        ],
      ),
      undoLabel: AddCopy.undo,
      onUndo: undo,
    );
    // The new row offers Undo to screen readers while the notice is up.
    RowUndo.offer(
      rowId: added.id,
      notice: notice,
      messenger: messenger,
      undo: undo,
    );
    AddSuccessSignal.instance.fire();
  }

  /// "Moved to Home · Undo" after [original] was moved to [to], the same
  /// from the list and from its details; [onUndone] runs once it is back.
  /// A bill payment offers no Undo: the move unlinked it from its bill, and
  /// moving it back can't link it again.
  static void offerMoved(
    ScaffoldMessengerState messenger,
    ExpenseEntity original, {
    required String to,
    VoidCallback? onUndone,
  }) {
    final message = 'Moved to $to';
    if (original.billId != null) {
      AppSnack.present(messenger, AppSnack.bar(message));
      return;
    }
    void undo() => _run(
      ExpenseUpdate(original.copyWith(updatedAt: DateTime.now())),
      onDone: onUndone,
    );
    final notice = AppSnack.present(
      messenger,
      snackBar(message: message, onUndo: undo),
    );
    // The moved row offers Undo to screen readers while the notice is up.
    RowUndo.offer(
      rowId: original.id,
      notice: notice,
      messenger: messenger,
      undo: undo,
    );
  }

  /// Puts [expense] back and reports when that has finished; with
  /// [messenger], also on screen: "Expense restored", or the failure.
  static Future<void> restore(
    ExpenseEntity expense, {
    TabLinkSnapshot? link,
    ScaffoldMessengerState? messenger,
  }) => _run(
    ExpenseRestore(expense, link: link),
    onOutcome: (outcome) {
      if (messenger == null || outcome == null || !messenger.mounted) return;
      final restored = outcome.status == ExpenseBlocStatus.success;
      AppSnack.showOn(
        messenger,
        restored
            ? 'Expense restored'
            : outcome.message ?? "Couldn't restore the expense. Try again.",
      );
    },
  );

  /// Deletes the expense an add created (a purchase on a tab comes off it
  /// too), and reports when that has finished.
  static Future<void> remove(String id) =>
      _run(ExpenseDelete(id, undoable: false));

  /// Runs [event] on a short-lived bloc, as an Undo does, and gives back
  /// the state it finished in (success or error), or null when it didn't
  /// finish in time; the bloc closes after. Home's "Record again" saves
  /// through it.
  static Future<ExpenseState?> run(ExpenseEvent event) {
    final finished = Completer<ExpenseState?>();
    unawaited(_run(event, onOutcome: finished.complete));
    return finished.future;
  }

  /// [onDone] runs once the bloc has finished, before it closes;
  /// [onOutcome] too, with the state it finished in (success or error), or
  /// null when it didn't finish in time.
  static Future<void> _run(
    ExpenseEvent event, {
    VoidCallback? onDone,
    void Function(ExpenseState? outcome)? onOutcome,
  }) async {
    final bloc = blocFactory();
    final done = bloc.stream.firstWhere(
      (s) =>
          s.status == ExpenseBlocStatus.success ||
          s.status == ExpenseBlocStatus.error,
    );
    bloc.add(event);
    ExpenseState? outcome;
    try {
      outcome = await done.timeout(const Duration(seconds: 10));
    } catch (e) {
      // The bloc reports its own failure; only the bloc needs closing.
      debugPrint('[error] Waiting for an undo to finish: $e');
    }
    onDone?.call();
    onOutcome?.call(outcome);
    await bloc.close();
  }
}
