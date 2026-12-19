/// The save and the undo behind every surface outside the app.
///
/// ```dart
/// final outcome = await useCase.record(request); // OutsideRequest
/// final undone = await useCase.undo(OutsideUndo(...));
/// RecordFromOutsideUseCase.expenseIdFor(key);    // uuid v5 of the tap key
/// ```
///
/// The expense id is `Uuid().v5(monivoOutsideNamespace, key)`: the same tap
/// delivered twice (a WorkManager retry, an intent redelivered, a hand-off
/// reply lost after a save that worked) makes the same primary key, so it
/// is recorded once. A key already saved returns
/// [OutsideStatus.alreadySaved]. No schema change.
///
/// How it writes is an [OutsideExpenseWriter]: in a background engine
/// [UseCaseExpenseWriter] (the domain use cases, as the app's own save
/// calls them); in the app's main isolate the writer that runs the app's
/// own `ExpenseBloc` (`outside_host.dart`), so Home, the recorded-expense
/// slot and the refresh buses react as they do to an in-app save.
library;

import 'dart:developer' as developer;

import 'package:uuid/uuid.dart';

import '../../budget/domain/entities/budget_error.dart';
import '../../budget/domain/repository/budget_repository.dart';
import '../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../expenses/domain/entities/expense_entity.dart';
import '../../expenses/domain/entities/expense_failure.dart';
import '../../expenses/domain/repository/expense_repository.dart';
import '../../expenses/domain/usecases/create_expense_usecase.dart';
import '../../expenses/domain/usecases/delete_expense_usecase.dart';
import '../../pay_later/domain/usecases/tab_purchase_usecase.dart';
import 'outside_request.dart';

/// The namespace outside expense ids are made in (uuid v5). Never change
/// it: ids made before and after must stay the same for the same key.
const String monivoOutsideNamespace = 'b6c1e7a2-4f3d-4c8e-9a51-2d7f0e3b9c64';

/// Writes and deletes one expense; true when it worked.
abstract interface class OutsideExpenseWriter {
  /// Records [expense] (on tab [tabId] when given).
  Future<bool> create(ExpenseEntity expense, {String? tabId});

  /// Deletes expense [id] (and its tab link, when it is on a tab).
  Future<bool> delete(String id);
}

/// Writes through the domain use cases, as the app's own save does
/// (`ExpenseBloc._onCreate` / `_onDelete`), for an engine with no app to
/// hand off to.
class UseCaseExpenseWriter implements OutsideExpenseWriter {
  final CreateExpenseUseCase _create;
  final DeleteExpenseUseCase _delete;
  final TabPurchaseUseCase _tabPurchases;

  UseCaseExpenseWriter({
    required CreateExpenseUseCase create,
    required DeleteExpenseUseCase delete,
    required TabPurchaseUseCase tabPurchases,
  }) : _create = create,
       _delete = delete,
       _tabPurchases = tabPurchases;

  @override
  Future<bool> create(ExpenseEntity expense, {String? tabId}) async {
    final result = tabId == null
        ? await _create(expense)
        : await _tabPurchases.create(expense, tabId: tabId);
    if (result case ExpenseError(:final failure)) {
      developer.log(
        '[Outside] Save failed: ${failure.message}',
        name: 'Outside',
      );
      return false;
    }
    return true;
  }

  @override
  Future<bool> delete(String id) async {
    final tabId = await _tabPurchases.tabIdFor(id);
    final ExpenseResult<Object?> result = tabId == null
        ? await _delete(id)
        : await _tabPurchases.delete(id);
    if (result case ExpenseError(:final failure)) {
      developer.log(
        '[Outside] Undo failed: ${failure.message}',
        name: 'Outside',
      );
      return false;
    }
    return true;
  }
}

class RecordFromOutsideUseCase {
  final BudgetRepository _budgets;
  final ExpenseRepository _expenses;
  final GetSafeToSpendUseCase _safeToSpend;
  final OutsideExpenseWriter writer;
  final DateTime Function() _clock;

  RecordFromOutsideUseCase({
    required BudgetRepository budgetRepository,
    required ExpenseRepository expenseRepository,
    required GetSafeToSpendUseCase safeToSpend,
    required this.writer,
    DateTime Function()? clock,
  }) : _budgets = budgetRepository,
       _expenses = expenseRepository,
       _safeToSpend = safeToSpend,
       _clock = clock ?? DateTime.now;

  /// The same use case writing through [other] (the main isolate's app
  /// writer).
  RecordFromOutsideUseCase withWriter(OutsideExpenseWriter other) =>
      RecordFromOutsideUseCase(
        budgetRepository: _budgets,
        expenseRepository: _expenses,
        safeToSpend: _safeToSpend,
        writer: other,
        clock: _clock,
      );

  static const Uuid _uuid = Uuid();

  /// The expense id a tap with [key] records under: stable for the key.
  static String expenseIdFor(String key) =>
      _uuid.v5(monivoOutsideNamespace, key);

  /// Records [request] now in the active budget, once per key.
  Future<OutsideOutcome> record(OutsideRequest request) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    if (request.day != today) {
      return const OutsideOutcome(OutsideStatus.staleDay);
    }
    final id = expenseIdFor(request.key);
    try {
      // A repeated delivery: already recorded, nothing new.
      final existing = await _expenses.getExpenseById(id);
      if (existing != null) {
        return OutsideOutcome(
          OutsideStatus.alreadySaved,
          expenseId: id,
          after: await _after(existing.budgetId, today),
        );
      }

      final budgetId = await _budgets.getActiveBudgetId();
      if (budgetId == null || budgetId.isEmpty) {
        return const OutsideOutcome(OutsideStatus.noBudget);
      }
      final budget = await _budgets.getBudgetById(budgetId);
      if (budget == null) return const OutsideOutcome(OutsideStatus.noBudget);
      if (budget.isArchived || !budget.isActiveOn(today)) {
        return const OutsideOutcome(OutsideStatus.notRunning);
      }

      final expense = ExpenseEntity(
        id: id,
        budgetId: budget.id,
        amount: request.amount,
        categoryId: request.categoryId,
        note: request.note,
        date: today,
        time: DateTime(
          today.year,
          today.month,
          today.day,
          now.hour,
          now.minute,
        ),
        createdAt: now,
        updatedAt: now,
        addedWhileLocked: request.addedWhileLocked, // outside: P5
      );
      final saved = await writer.create(expense, tabId: request.tabId);
      if (!saved) {
        // The insert of a key saved meanwhile fails on its primary key:
        // that is a repeat, not a failure.
        if (await _expenses.getExpenseById(id) != null) {
          return OutsideOutcome(
            OutsideStatus.alreadySaved,
            expenseId: id,
            after: await _after(budget.id, today),
          );
        }
        return OutsideOutcome(OutsideStatus.failed, expenseId: id);
      }
      return OutsideOutcome(
        OutsideStatus.saved,
        expenseId: id,
        after: await _after(budget.id, today),
      );
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] Could not record ${request.source.name} request',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      return OutsideOutcome(OutsideStatus.failed, expenseId: id);
    }
  }

  /// Deletes the expense [undo] names. Already gone counts as undone, so a
  /// repeated Undo does nothing more.
  Future<OutsideOutcome> undo(OutsideUndo undo) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final id = undo.expenseId;
    try {
      final existing = await _expenses.getExpenseById(id);
      if (existing == null) {
        return OutsideOutcome(OutsideStatus.undone, expenseId: id);
      }
      final deleted = await writer.delete(id);
      if (!deleted && await _expenses.getExpenseById(id) != null) {
        return OutsideOutcome(OutsideStatus.failed, expenseId: id);
      }
      return OutsideOutcome(
        OutsideStatus.undone,
        expenseId: id,
        after: await _after(existing.budgetId, today),
      );
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] Could not undo $id',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      return OutsideOutcome(OutsideStatus.failed, expenseId: id);
    }
  }

  /// [budgetId]'s figures for [today] when it runs today; null otherwise or
  /// when they can't be read (the save still stands).
  Future<OutsideAfter?> _after(String budgetId, DateTime today) async {
    try {
      final result = await _safeToSpend(
        budgetId: budgetId,
        referenceDate: today,
      );
      if (result case BudgetSuccess(:final data) when data.isRunning) {
        return OutsideAfter.of(data);
      }
    } catch (error) {
      developer.log(
        '[Outside] Could not read the figures after a save: $error',
        name: 'Outside',
      );
    }
    return null;
  }
}
