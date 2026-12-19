/// Quick add's writes in the outside window, sent down the one outside path
/// (IMPLEMENT.md §2.1): handed to the app when it is alive, so Home, the
/// widget and every surface react as they do to an in-app save; otherwise
/// written alone by this engine.
///
/// The sheet itself is unchanged: it dispatches `ExpenseCreate` to an
/// `ExpenseBloc`. The window builds that bloc with these use cases, which
/// turn the sheet's expense into an [OutsideRequest] keyed by the sheet's
/// own id (so a repeat saves once) and remember the id the outside path
/// saved it under, so the notice's Undo removes the right row.
///
/// Two cases stay in this engine, as the full form would write them: an
/// expense for another day (the outside path only records today) and one
/// the sheet sends to a budget that isn't the active one ("Choose another
/// budget"). The window's `OutsideChangeRelay` passes those on to the
/// app (or refreshes the surfaces when no app runs).
library;

import 'dart:developer' as developer;

import '../../expenses/domain/entities/expense_entity.dart';
import '../../expenses/domain/entities/expense_failure.dart';
import '../../expenses/domain/usecases/create_expense_usecase.dart';
import '../../expenses/domain/usecases/delete_expense_usecase.dart';
import '../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../pay_later/domain/usecases/tab_purchase_usecase.dart';
import '../domain/outside_request.dart';
import '../../../l10n/l10n.dart';

/// The outside path and what the hand-off needs to decide on it.
class OutsideQuickAddPath {
  final Future<OutsideOutcome> Function(OutsideRequest request) record;
  final Future<OutsideOutcome> Function(OutsideUndo undo) undo;

  /// The active budget's id (the outside path records there).
  final Future<String?> Function() activeBudgetId;

  /// Which surface opened the window.
  final OutsideSource source;
  final DateTime Function() clock;

  /// The sheet's id → the id the outside path saved it under.
  final Map<String, String> _saved = {};

  OutsideQuickAddPath({
    required this.record,
    required this.undo,
    required this.activeBudgetId,
    this.source = OutsideSource.tile,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  /// The stored id for the sheet's [id].
  String savedId(String id) => _saved[id] ?? id;

  /// Records [expense] (on [tabId]) through the outside path, or with
  /// [alone] when the path can't take it.
  Future<ExpenseResult<ExpenseEntity>> create(
    ExpenseEntity expense, {
    String? tabId,
    required Future<ExpenseResult<ExpenseEntity>> Function() alone,
  }) async {
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(
      expense.date.year,
      expense.date.month,
      expense.date.day,
    );
    String? active;
    try {
      active = await activeBudgetId();
    } catch (e) {
      developer.log('[Outside] Reading the active budget: $e', name: 'Outside');
    }
    if (day != today || active != expense.budgetId) return alone();
    final note = expense.note?.trim();
    final outcome = await record(
      OutsideRequest(
        source: source,
        key: expense.id,
        title: note ?? '',
        note: note == null || note.isEmpty ? null : note,
        amount: expense.amount,
        categoryId: expense.categoryId,
        tabId: tabId,
        day: day,
        addedWhileLocked: expense.addedWhileLocked, // outside: P5
      ),
    );
    switch (outcome.status) {
      case OutsideStatus.saved || OutsideStatus.alreadySaved:
        final id = outcome.expenseId;
        if (id != null) _saved[expense.id] = id;
        return ExpenseSuccess(expense);
      case OutsideStatus.noBudget || OutsideStatus.notRunning:
        return ExpenseError(
          ExpenseFailure(
            type: ExpenseErrorType.invalidInput,
            message: L10n.current.outsideSaveNoBudget,
          ),
        );
      case _:
        return const ExpenseError(
          ExpenseFailure(
            type: ExpenseErrorType.databaseFailure,
            message: 'The outside save failed.',
          ),
        );
    }
  }

  /// Takes back what the sheet recorded as [id].
  Future<bool> remove(String id) async {
    final outcome = await undo(
      OutsideUndo(source: source, expenseId: savedId(id)),
    );
    return outcome.status == OutsideStatus.undone;
  }
}

/// `CreateExpenseUseCase` over [OutsideQuickAddPath].
class HandOffCreateExpenseUseCase extends CreateExpenseUseCase {
  final OutsideQuickAddPath path;

  HandOffCreateExpenseUseCase({required super.repository, required this.path});

  @override
  Future<ExpenseResult<ExpenseEntity>> call(ExpenseEntity expense) =>
      path.create(expense, alone: () => super.call(expense));
}

/// `DeleteExpenseUseCase` over [OutsideQuickAddPath] (the notice's Undo).
class HandOffDeleteExpenseUseCase extends DeleteExpenseUseCase {
  final OutsideQuickAddPath path;

  HandOffDeleteExpenseUseCase({required super.repository, required this.path});

  @override
  Future<ExpenseResult<void>> call(String id) async {
    if (await path.remove(id)) return const ExpenseSuccess(null);
    return super.call(path.savedId(id));
  }
}

/// `TabPurchaseUseCase` over [OutsideQuickAddPath] for Pay later saves and
/// their Undo.
class HandOffTabPurchaseUseCase extends TabPurchaseUseCase {
  final OutsideQuickAddPath path;

  HandOffTabPurchaseUseCase({
    required super.expenseRepository,
    required super.budgetRepository,
    required super.payLaterRepository,
    required super.reconcileTab,
    required this.path,
  });

  @override
  Future<ExpenseResult<ExpenseEntity>> create(
    ExpenseEntity expense, {
    required String tabId,
  }) => path.create(
    expense,
    tabId: tabId,
    alone: () => super.create(expense, tabId: tabId),
  );

  @override
  Future<String?> tabIdFor(String expenseId) =>
      super.tabIdFor(path.savedId(expenseId));

  @override
  Future<ExpenseResult<TabLinkSnapshot?>> delete(String expenseId) async {
    if (await path.remove(expenseId)) return const ExpenseSuccess(null);
    return super.delete(path.savedId(expenseId));
  }
}
