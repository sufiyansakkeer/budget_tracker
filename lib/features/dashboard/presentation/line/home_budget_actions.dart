import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../bills/domain/repository/bill_repository.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/services/new_period_undo.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../expenses/domain/repository/expense_repository.dart';
import '../../../loans/domain/usecases/carry_loans_usecase.dart';
import '../../../loans/presentation/loan_access.dart';
import '../../domain/services/next_period_planner.dart';
import 'home_ending.dart';
import 'new_period_handover.dart';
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

  /// Creates [draft] under a new id and makes it the active budget, with
  /// Undo ("December budget started."). [links] are the bills it sets aside
  /// from now, by id, each with the budget it is linked to now, moved in
  /// the same transaction. Undo puts them back, deletes the budget and
  /// makes [previousActive] (an archived budget it started from) active
  /// again. False (and said) when it could not be saved.
  static Future<bool> create(
    BuildContext context,
    BudgetEntity draft, {
    Map<String, String?> links = const {},
    String? previousActive,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final manage = getIt<ManageBudgetUseCase>();
    var carried = CarriedLoans.none;
    final String id;
    try {
      Future<String> write() async {
        final now = DateTime.now();
        final created = await manage.create(
          draft.copyWith(id: _newId(), createdAt: now, updatedAt: now),
        );
        if (links.isNotEmpty) {
          final bills = getIt<BillRepository>();
          for (final billId in links.keys) {
            final bill = await bills.getBillById(billId);
            if (bill == null) continue;
            await bills.updateBill(
              bill.copyWith(budgetId: created.id, updatedAt: now),
            );
          }
        }
        if (previousActive != null) {
          carried = await LoanAccess.carry(
            created,
            after: await manage.getById(previousActive),
            today: clock(),
          );
        }
        return created.id;
      }

      id = links.isEmpty && previousActive == null
          ? await write()
          : await getIt<BillRepository>().transaction(write);
      await manage.setActive(id);
    } catch (e) {
      debugPrint('[error] Creating a budget on Home: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NotRunningCopy.createFailed);
      }
      return false;
    }
    AppHaptics.confirm();
    RefreshBuses.budgets.notifyChanged();
    if (links.isNotEmpty) RefreshBuses.bills.notifyChanged();
    if (!carried.isEmpty) RefreshBuses.loans.notifyChanged();
    if (messenger != null) {
      late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> bar;
      bar = AppSnack.presentUndo(
        messenger,
        key: const Key('budgetStartedSnack'),
        actionKey: const Key('undoCreateBudget'),
        message: TextSpan(text: NotRunningCopy.budgetStarted(draft.name)),
        undoLabel: NotRunningCopy.undo,
        onUndo: () => _undoCreate(
          messenger,
          bar.closed,
          id: id,
          links: links,
          carried: carried,
          previousActive: previousActive,
        ),
      );
    }
    return true;
  }

  static Future<void> _undoCreate(
    ScaffoldMessengerState messenger,
    Future<void> undoClosed, {
    required String id,
    required Map<String, String?> links,
    required CarriedLoans carried,
    required String? previousActive,
  }) async {
    final manage = getIt<ManageBudgetUseCase>();
    try {
      final back = previousActive == null
          ? null
          : await manage.getById(previousActive);
      if (!await _putBack(
        messenger,
        undoClosed,
        id: id,
        links: links,
        carried: carried,
        back: back,
      )) {
        return;
      }
      await manage.delete(id);
      if (previousActive != null) await manage.setActive(previousActive);
    } catch (e) {
      debugPrint('[error] Undoing the budget $id made on Home: $e');
      AppSnack.showOn(messenger, NotRunningCopy.undoFailed);
      return;
    }
    RefreshBuses.budgets.notifyChanged();
    RefreshBuses.bills.notifyChanged();
  }

  /// Before Undo deletes the new budget [id]: puts each bill in [links]
  /// and the loans it took over back, and moves the expenses added to it since (a bill payment
  /// included) to [back], the budget Undo restores. False, with nothing
  /// changed and the reason said, when [back] can't take them
  /// ([NewPeriodUndo]): deleting the budget would delete them. The reason
  /// shows once the Undo snackbar ([undoClosed]) has gone, so its exit
  /// can't take the reason with it.
  static Future<bool> _putBack(
    ScaffoldMessengerState messenger,
    Future<void> undoClosed, {
    required String id,
    required Map<String, String?> links,
    required CarriedLoans carried,
    required BudgetEntity? back,
  }) async {
    final expenses = getIt<ExpenseRepository>();
    final bills = getIt<BillRepository>();
    final added = await NewPeriodUndo.addedTo(expenses, id);
    if (!NewPeriodUndo.fits(added, back)) {
      unawaited(
        undoClosed.whenComplete(() {
          if (messenger.mounted) {
            AppSnack.showOn(messenger, NewPeriodUndo.refused);
          }
        }),
      );
      return false;
    }
    await bills.transaction(() async {
      if (links.isNotEmpty) await _unlink(links);
      if (back != null && added.isNotEmpty) {
        await NewPeriodUndo.moveTo(expenses, bills, added, back.id);
      }
      await LoanAccess.undo(carried, periodId: id, back: back);
    });
    if (added.isNotEmpty) RefreshBuses.expenses.notifyChanged();
    RefreshBuses.loans.notifyChanged();
    return true;
  }

  /// Puts each bill in [links] back on the budget it was linked to.
  static Future<void> _unlink(Map<String, String?> links) {
    final bills = getIt<BillRepository>();
    return bills.transaction(() async {
      final now = DateTime.now();
      for (final MapEntry(key: billId, value: before) in links.entries) {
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
  /// False (and said) when it could not be started.
  static Future<bool> startNext(
    BuildContext context,
    NextPeriodPlan plan, {
    required String endedId,
    SafeToSpendEntity? ended,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final manage = getIt<ManageBudgetUseCase>();
    final bills = getIt<BillRepository>();
    var carried = CarriedLoans.none;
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
        carried = await LoanAccess.carry(
          created,
          after: await manage.getById(endedId),
          today: clock(),
        );
        return created.id;
      });
      await manage.setActive(id);
    } catch (e) {
      debugPrint('[error] Starting the next period of $endedId: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NotRunningCopy.startFailed);
      }
      return false;
    }
    // The ended period's ending folds into one row on the new period's
    // Home until midnight (the spec).
    EndingStore.fold(endedId, clock());
    late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> bar;
    void notice() {
      if (messenger == null || !messenger.mounted) return;
      bar = AppSnack.showOn(
        messenger,
        NotRunningCopy.started(plan.budget.name),
        actionLabel: NotRunningCopy.undo,
        actionKey: const Key('undoStartNext'),
        onAction: () => _undoNext(
          messenger,
          plan,
          bar.closed,
          id: id,
          endedId: endedId,
          carried: carried,
        ),
      );
    }

    // Home hands the ended period over to the new one and lands the
    // confirmation and the notice as its platform settles (the spec's
    // "one line, handed over"); they land at once if Home never shows it.
    NewPeriodHandover.request(
      budgetId: id,
      endedName: ended?.budgetName ?? '',
      endedStart: ended?.startDate,
      endedEnd: ended?.endDate,
      start: plan.budget.startDate,
      today: clock(),
      onConfirm: AppHaptics.confirm,
      onNotice: notice,
    );
    RefreshBuses.budgets.notifyChanged();
    if (plan.links.isNotEmpty) RefreshBuses.bills.notifyChanged();
    if (!carried.isEmpty) RefreshBuses.loans.notifyChanged();
    return true;
  }

  /// Puts each bill back on the budget it was linked to, moves anything
  /// added since to the ended budget (or refuses, [NewPeriodUndo]), deletes
  /// the new budget and makes the ended one active again.
  static Future<void> _undoNext(
    ScaffoldMessengerState messenger,
    NextPeriodPlan plan,
    Future<void> undoClosed, {
    required String id,
    required String endedId,
    required CarriedLoans carried,
  }) async {
    final manage = getIt<ManageBudgetUseCase>();
    try {
      final back = await manage.getById(endedId);
      if (!await _putBack(
        messenger,
        undoClosed,
        id: id,
        links: plan.links,
        carried: carried,
        back: back,
      )) {
        return;
      }
      await manage.delete(id);
      await manage.setActive(endedId);
    } catch (e) {
      debugPrint('[error] Undoing the next period $id: $e');
      AppSnack.showOn(messenger, NotRunningCopy.undoFailed);
      return;
    }
    RefreshBuses.budgets.notifyChanged();
    RefreshBuses.bills.notifyChanged();
  }
}
