import 'package:flutter/material.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../bills/domain/repository/bill_repository.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../domain/services/next_period_planner.dart';
import 'not_running_copy.dart';

/// What Home's budget screens do without the budget form: create a budget
/// from two answers, start a planned budget today, and start the period
/// after one that ended. Each tells every screen ([RefreshBuses]) so Home
/// moves on to the running budget by itself.
abstract final class HomeBudgetActions {
  /// "Today" for [startToday]. Tests pin it.
  static DateTime Function() clock = DateTime.now;

  /// A new id, as the budget form makes them.
  static String _newId() => 'budget_${DateTime.now().microsecondsSinceEpoch}';

  /// Creates [draft] under a new id and makes it the active budget. False
  /// (and said) when it could not be saved.
  static Future<bool> create(BuildContext context, BudgetEntity draft) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final manage = getIt<ManageBudgetUseCase>();
      final now = DateTime.now();
      final created = await manage.create(
        draft.copyWith(id: _newId(), createdAt: now, updatedAt: now),
      );
      await manage.setActive(created.id);
    } catch (e) {
      debugPrint('[error] Creating a budget on Home: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NotRunningCopy.createFailed);
      }
      return false;
    }
    AppHaptics.confirm();
    RefreshBuses.budgets.notifyChanged();
    return true;
  }

  /// Moves the not-started budget [budgetId]'s start to today, with Undo.
  static Future<void> startToday(BuildContext context, String budgetId) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final manage = getIt<ManageBudgetUseCase>();
    final BudgetEntity before;
    try {
      final stored = await manage.getById(budgetId);
      if (stored == null) throw StateError('Budget $budgetId not found');
      before = stored;
      await manage.update(
        stored.copyWith(startDate: clock().dateOnly, updatedAt: DateTime.now()),
      );
    } catch (e) {
      debugPrint('[error] Starting budget $budgetId today: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NotRunningCopy.startFailed);
      }
      return;
    }
    AppHaptics.confirm();
    RefreshBuses.budgets.notifyChanged();
    if (messenger == null) return;
    AppSnack.showOn(
      messenger,
      NotRunningCopy.startedToday(before.name),
      actionLabel: NotRunningCopy.undo,
      actionKey: const Key('undoStartToday'),
      onAction: () async {
        try {
          await manage.update(before.copyWith(updatedAt: DateTime.now()));
          RefreshBuses.budgets.notifyChanged();
        } catch (e) {
          debugPrint('[error] Undoing start today of $budgetId: $e');
          AppSnack.showOn(messenger, NotRunningCopy.undoFailed);
        }
      },
    );
  }

  /// Starts [plan]: creates its budget and links its bills in one
  /// transaction, then makes it active in place of [endedId], with Undo.
  static Future<void> startNext(
    BuildContext context,
    NextPeriodPlan plan, {
    required String endedId,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final manage = getIt<ManageBudgetUseCase>();
    final bills = getIt<BillRepository>();
    final String id;
    try {
      id = await bills.transaction(() async {
        final now = DateTime.now();
        final created = await manage.create(
          plan.budget.copyWith(id: _newId(), createdAt: now, updatedAt: now),
        );
        for (final billId in plan.links.keys) {
          final bill = await bills.getBillById(billId);
          if (bill == null) continue;
          await bills.updateBill(
            bill.copyWith(budgetId: created.id, updatedAt: now),
          );
        }
        return created.id;
      });
      await manage.setActive(id);
    } catch (e) {
      debugPrint('[error] Starting the next period of $endedId: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NotRunningCopy.startFailed);
      }
      return;
    }
    AppHaptics.confirm();
    RefreshBuses.budgets.notifyChanged();
    if (plan.links.isNotEmpty) RefreshBuses.bills.notifyChanged();
    if (messenger == null) return;
    AppSnack.showOn(
      messenger,
      NotRunningCopy.started(plan.budget.name),
      actionLabel: NotRunningCopy.undo,
      actionKey: const Key('undoStartNext'),
      onAction: () => _undoNext(messenger, plan, id: id, endedId: endedId),
    );
  }

  /// Puts each bill back on the budget it was linked to, deletes the new
  /// budget and makes the ended one active again.
  static Future<void> _undoNext(
    ScaffoldMessengerState messenger,
    NextPeriodPlan plan, {
    required String id,
    required String endedId,
  }) async {
    final manage = getIt<ManageBudgetUseCase>();
    final bills = getIt<BillRepository>();
    try {
      await bills.transaction(() async {
        final now = DateTime.now();
        for (final MapEntry(key: billId, value: before) in plan.links.entries) {
          final bill = await bills.getBillById(billId);
          if (bill == null) continue;
          await bills.updateBill(
            bill.copyWith(
              budgetId: before,
              clearBudgetId: before == null,
              updatedAt: now,
            ),
          );
        }
      });
      await manage.delete(id);
      await manage.setActive(endedId);
    } catch (e) {
      debugPrint('[error] Undoing the next period $id: $e');
      AppSnack.showOn(messenger, NotRunningCopy.undoFailed);
      return;
    }
    RefreshBuses.budgets.notifyChanged();
    if (plan.links.isNotEmpty) RefreshBuses.bills.notifyChanged();
  }
}
