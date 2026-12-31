import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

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
import '../expense_copy.dart';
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
  /// its tab. [onUndo] replaces the restore (the list restores on its own
  /// bloc, and the row coming back in place is the answer).
  ///
  /// A delete made while this notice is up joins it: "Lunch and Auto to
  /// office ₹240 deleted", then "3 expenses deleted, ₹300"; the countdown
  /// starts again and one Undo puts them all back. Once Undo has run, rows
  /// restored in place are announced ("Lunch ₹120 is back"); otherwise
  /// [messenger] says so ("2 expenses are back"), or why they couldn't be.
  static void offer(
    ScaffoldMessengerState messenger,
    ExpenseEntity deleted, {
    required String title,
    required String? currency,
    TabLinkSnapshot? link,
    VoidCallback? onUndo,
  }) {
    final item = _Deleted(
      deleted,
      (title: title, amount: deleted.amount, currency: currency),
      link,
      onUndo,
    );
    final live = _batch;
    if (live != null && identical(live.messenger, messenger) && !live.done) {
      live.items.add(item);
      live.updates.update(TextSpan(text: live.words));
      return;
    }
    final batch = _DeleteBatch(messenger, item);
    _batch = batch;
    final notice = AppSnack.presentUndo(
      messenger,
      key: const Key('undoDeleteSnackBar'),
      actionKey: const Key('undoDeleteAction'),
      message: batch.updates.message,
      undoLabel: AddCopy.undo,
      updates: batch.updates,
      onUndo: batch.undo,
    );
    notice.closed.whenComplete(() {
      batch.done = true;
      if (identical(_batch, batch)) _batch = null;
    });
  }

  /// Deletes [expense] for a screen that has closed, then says so on
  /// [messenger] as that screen would have: [offer], "Expense deleted" when
  /// not [undoable], or why it couldn't be.
  static Future<void> delete(
    ScaffoldMessengerState messenger,
    ExpenseEntity expense, {
    required String title,
    required String? currency,
    bool undoable = true,
  }) async {
    final outcome = await run(ExpenseDelete(expense.id, undoable: undoable));
    if (!messenger.mounted) return;
    if (outcome?.status != ExpenseBlocStatus.success) {
      final failed = outcome?.message ?? ExpenseCopy.deleteFailed;
      if (!showInLiveBatch(messenger, failed)) {
        AppSnack.showOn(messenger, failed);
      }
    } else if (outcome?.lastDeleted case final deleted?) {
      offer(
        messenger,
        deleted,
        title: title,
        currency: currency,
        link: outcome?.lastDeletedLink,
      );
    } else {
      AppSnack.showOn(messenger, ExpenseCopy.deleted);
    }
  }

  /// Shows [message] (a failure) at once in the delete notice that is up
  /// on [messenger], keeping its Undo for the deletes still waiting; false
  /// when no delete notice is up.
  static bool showInLiveBatch(
    ScaffoldMessengerState messenger,
    String message,
  ) {
    final live = _batch;
    if (live == null || !identical(live.messenger, messenger) || live.done) {
      return false;
    }
    live.updates.update(TextSpan(text: message));
    return true;
  }

  /// The deletes the notice on screen can undo.
  static _DeleteBatch? _batch;

  /// "Dinner ₹250 added. Left today ₹318.18" after [added] was saved, with
  /// Undo and its 4 s countdown (spec §5 demo 8), and the dock's +
  /// shows its tick. [title] is what it was (the note), or its category's
  /// name. [after] is the budget's Today's Safe Spending once it is
  /// counted (`ExpenseState.afterAdd`); without it the note gives the
  /// amount only. Undo deletes the expense (a purchase on a tab comes off
  /// it too); [onUndone] runs right after, to put focus back on what made
  /// it.
  static void offerAdded(
    ScaffoldMessengerState messenger,
    ExpenseEntity added, {
    required String title,
    required String? currency,
    SafeToSpendEntity? after,
    VoidCallback? onUndone,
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
      onUndone?.call();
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

  /// "Lunch ₹120 moved to Home. Left today ₹688.18 · Undo" after
  /// [original] was moved to [to], in the add notice's shape (4 s with its
  /// countdown), the same from the list and from its details. [title] is
  /// what it was (the note), or its category's name; [after] is Today's
  /// Safe Spending of the budget it left. [onUndone] runs once it is back.
  /// A bill payment offers no Undo: the move unlinked it from its bill, and
  /// moving it back can't link it again; it still says what the move did.
  static void offerMoved(
    ScaffoldMessengerState messenger,
    ExpenseEntity original, {
    required String title,
    required String? currency,
    required String to,
    SafeToSpendEntity? after,
    VoidCallback? onUndone,
  }) {
    final words = AddCopy.moved(
      title: title,
      amount: original.amount,
      currency: currency,
      to: to,
      after: after,
    );
    final message = TextSpan(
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
      ],
    );
    if (original.billId != null) {
      AppSnack.present(
        messenger,
        AppSnack.bar(message.toPlainText(), key: const Key('movedSnackBar')),
      );
      return;
    }
    void undo() => _run(
      ExpenseUpdate(original.copyWith(updatedAt: DateTime.now())),
      onDone: onUndone,
    );
    final notice = AppSnack.presentUndo(
      messenger,
      key: const Key('movedSnackBar'),
      actionKey: const Key('undoMoveAction'),
      message: message,
      undoLabel: AddCopy.undo,
      onUndo: undo,
    );
    // The moved row offers Undo to screen readers while the notice is up.
    RowUndo.offer(
      rowId: original.id,
      notice: notice,
      messenger: messenger,
      undo: undo,
    );
  }

  /// Puts [expense] back, as Undo does, and gives the state the restore
  /// finished in (success or error), or null when it didn't finish in time.
  static Future<ExpenseState?> restore(
    ExpenseEntity expense, {
    TabLinkSnapshot? link,
  }) => run(ExpenseRestore(expense, link: link));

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

/// One delete a notice can undo.
final class _Deleted {
  final ExpenseEntity expense;
  final UndoneExpense words;
  final TabLinkSnapshot? link;

  /// Restores it on the list's own bloc (in place); null restores it on a
  /// short-lived bloc (out of sight).
  final VoidCallback? onUndo;

  const _Deleted(this.expense, this.words, this.link, this.onUndo);
}

/// The deletes one notice holds, and its one Undo.
final class _DeleteBatch {
  final ScaffoldMessengerState messenger;
  final List<_Deleted> items;
  late final UndoNoticeUpdates updates = UndoNoticeUpdates(
    TextSpan(text: words),
  );

  /// The notice has gone (timed out, undone or replaced).
  bool done = false;

  _DeleteBatch(this.messenger, _Deleted first) : items = [first];

  String get words =>
      AddCopy.deletedMany([for (final item in items) item.words]);

  /// Puts every delete back. Rows that come back in place are the answer
  /// (a screen reader hears what came back); otherwise one notice says it.
  void undo() {
    done = true;
    final back = AddCopy.back([for (final item in items) item.words]);
    if (items.every((item) => item.onUndo != null)) {
      for (final item in items) {
        item.onUndo!();
      }
      final direction =
          Directionality.maybeOf(messenger.context) ?? TextDirection.ltr;
      SemanticsService.announce(back, direction);
      return;
    }
    unawaited(_restoreAll(back));
  }

  Future<void> _restoreAll(String back) async {
    String? failed;
    for (final item in items) {
      if (item.onUndo case final onUndo?) {
        onUndo();
        continue;
      }
      final outcome = await ExpenseUndo.restore(item.expense, link: item.link);
      if (outcome?.status != ExpenseBlocStatus.success) {
        failed ??= outcome?.message ?? ExpenseCopy.restoreFailed;
      }
    }
    if (!messenger.mounted) return;
    AppSnack.showOn(messenger, failed ?? back);
  }
}
