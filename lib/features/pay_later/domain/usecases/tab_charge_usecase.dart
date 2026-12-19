import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../entities/pay_later_failure.dart';
import '../entities/tab_ledger.dart';
import 'tab_payment_usecase.dart';
import 'tab_purchase_usecase.dart';

/// Where an extra charge on a tab is counted: a budget in the tab's
/// currency and an expense category.
@immutable
class TabChargeTarget {
  final String budgetId;
  final String categoryId;

  const TabChargeTarget({required this.budgetId, required this.categoryId});
}

/// An extra charge on a tab: their total is more than the tab shows
/// (delivery, a service charge), so the difference is added.
///
/// A charge is an ordinary purchase on the tab ([TabPurchaseUseCase.create]),
/// named by its reason. It counts in the budget on its day like any
/// purchase, and payments pay it off like any purchase. "Add and settle up"
/// adds it, then pays what the tab owes ([settle]); [undo] takes back both.
///
/// Callers notify `RefreshBuses.expenses` and `RefreshBuses.payLater`.
class TabChargeUseCase {
  final TabPurchaseUseCase _purchases;
  final TabPaymentUseCase _payments;
  final BudgetRepository _budgets;
  final GetSafeToSpendUseCase? _safeToSpend;
  final DateTime Function() _clock;

  TabChargeUseCase({
    required TabPurchaseUseCase purchases,
    required TabPaymentUseCase payments,
    required BudgetRepository budgets,
    GetSafeToSpendUseCase? safeToSpend,
    DateTime Function()? clock,
  }) : _purchases = purchases,
       _payments = payments,
       _budgets = budgets,
       _safeToSpend = safeToSpend,
       _clock = clock ?? DateTime.now;

  /// The charge's category is the tab's own, else its latest purchase's.
  /// Its budget is the active one when that is in the tab's currency, else
  /// the latest purchase's. Null when either can't be found.
  Future<TabChargeTarget?> targetFor(TabLedger ledger) async {
    ExpenseEntity? latest;
    for (final line in ledger.purchases) {
      if (latest == null || line.expense.time.isAfter(latest.time)) {
        latest = line.expense;
      }
    }
    final categoryId = ledger.tab.defaultCategoryId ?? latest?.categoryId;
    if (categoryId == null) return null;
    String? budgetId;
    try {
      final active = await _budgets.getActiveBudgetId();
      if (active != null && active.isNotEmpty) {
        final budget = await _budgets.getBudgetById(active);
        if (budget?.currency == ledger.tab.currency) budgetId = active;
      }
    } catch (e) {
      developer.log('Reading the active budget: $e', name: 'TabCharge');
    }
    budgetId ??= latest?.budgetId;
    if (budgetId == null) return null;
    return TabChargeTarget(budgetId: budgetId, categoryId: categoryId);
  }

  /// Today's Safe Spending of [target]'s budget now and with a charge of
  /// [amount] on [date]; null when the budget isn't running today or the
  /// figures can't be read (the sheet then leaves them out).
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?> preview(
    TabChargeTarget target, {
    required double amount,
    required DateTime date,
  }) async {
    final useCase = _safeToSpend;
    if (useCase == null) return null;
    try {
      return await useCase.withExpensesAdded(
        budgetId: target.budgetId,
        added: [(amount: amount, date: date.dateOnly)],
        referenceDate: _clock(),
      );
    } catch (e) {
      developer.log(
        'Reading Safe Spending for a charge: $e',
        name: 'TabCharge',
      );
      return null;
    }
  }

  /// Adds a charge of [amount] on [date] to tab [tabId], named [note]. A
  /// charge today carries the time now; one on an earlier day has no time.
  /// [expenseId] is made once by the caller, so a retried save can't add
  /// it twice.
  Future<ExpenseResult<ExpenseEntity>> add({
    required String tabId,
    required TabChargeTarget target,
    required double amount,
    required DateTime date,
    required String note,
    String? expenseId,
  }) {
    final now = _clock();
    final day = date.dateOnly;
    final today = day == now.dateOnly;
    return _purchases.create(
      ExpenseEntity(
        id: expenseId ?? const Uuid().v4(),
        budgetId: target.budgetId,
        amount: amount,
        categoryId: target.categoryId,
        note: note,
        date: day,
        time: today ? now : day,
        hasTime: today,
        createdAt: now,
        updatedAt: now,
      ),
      tabId: tabId,
    );
  }

  /// Pays what tab [tabId] owes now, today, as payment [paymentId]: the
  /// second half of "Add and settle up". Answers the amount paid; zero
  /// when credit already covered everything and nothing was recorded.
  Future<PayLaterResult<double>> settle(
    String tabId, {
    required String paymentId,
  }) async {
    final owed = await _payments.owedAfter(tabId: tabId, amount: 0);
    switch (owed) {
      case PayLaterError(:final failure):
        return PayLaterError(failure);
      case PayLaterSuccess(:final data):
        if (data <= 0) return const PayLaterSuccess(0);
        final paid = await _payments.record(
          paymentId: paymentId,
          tabId: tabId,
          amount: data,
          paidDate: _clock().dateOnly,
        );
        return switch (paid) {
          PayLaterSuccess() => PayLaterSuccess(data),
          PayLaterError(:final failure) => PayLaterError(failure),
        };
    }
  }

  /// Takes back a charge from [add] and, when it was settled with it, the
  /// payment [paymentId]. The payment goes first, so the charge leaves no
  /// credit behind; one already gone is fine. True when both are gone.
  Future<bool> undo({required String expenseId, String? paymentId}) async {
    if (paymentId != null) {
      final unpaid = await _payments.delete(paymentId);
      if (unpaid case PayLaterError(
        :final failure,
      ) when failure.type != PayLaterErrorType.notFound) {
        developer.log(
          'Undoing a settle: ${failure.message}',
          name: 'TabCharge',
        );
        return false;
      }
    }
    final removed = await _purchases.delete(expenseId);
    if (removed case ExpenseError(:final failure)) {
      developer.log('Undoing a charge: ${failure.message}', name: 'TabCharge');
      return false;
    }
    return true;
  }
}
