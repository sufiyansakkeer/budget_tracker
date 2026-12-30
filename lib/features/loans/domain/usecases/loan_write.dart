import 'dart:developer' as developer;

import '../../../../core/constants/app_copy.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../entities/loan.dart';
import '../entities/loan_failure.dart';
import '../repository/loan_repository.dart';
import '../services/loan_ledger.dart';

/// What every loan write shares: one transaction for the loan rows and the
/// stored remaining amount of each budget it touches, and the checks on a
/// movement's amount, date and budget. A failed check rolls back whatever
/// the write had done.
abstract class LoanWrite {
  final LoanRepository repository;
  final BudgetRepository budgets;
  final DateTime Function() clock;

  LoanWrite({
    required this.repository,
    required this.budgets,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  /// Runs [body] in one transaction. [body] returns the loan before and
  /// after the change; every budget either touches gets its remaining
  /// amount worked out again before the transaction commits.
  Future<LoanResult<T>> write<T>(
    String what,
    Future<({LoanLedger? before, LoanLedger? after, T data})> Function() body,
  ) async {
    try {
      return await repository.transaction(() async {
        final (:before, :after, :data) = await body();
        for (final id in {...?before?.budgetIds, ...?after?.budgetIds}) {
          await budgets.updateBudgetRemainingAmount(id);
        }
        return LoanSuccess(data);
      });
    } on LoanRefused catch (refused) {
      return LoanError(refused.failure);
    } catch (e, stackTrace) {
      developer.log(
        'Failed to $what',
        name: 'Loans',
        error: e,
        stackTrace: stackTrace,
      );
      return LoanError(
        LoanFailure(
          type: LoanErrorType.databaseFailure,
          message: L10n.current.loanSaveFailed,
        ),
      );
    }
  }

  /// The stored loan, or refuses.
  Future<LoanLedger> ledgerOf(String id) async {
    final record = await repository.getLoan(id);
    if (record == null) {
      throw LoanRefused(LoanErrorType.notFound, L10n.current.loanNotFound);
    }
    return LoanLedger.build(
      loan: record.loan,
      entries: record.entries,
      today: clock(),
    );
  }

  /// [amount] at the currency's precision, or refuses zero and less, and
  /// anything the app's other forms refuse.
  double checkedAmount(double amount, String currency) {
    if (!MoneyMath.isWithinLimit(amount)) {
      throw LoanRefused(
        LoanErrorType.invalidInput,
        ValidationCopy.amountTooLarge,
      );
    }
    final money = MoneyMath.forCurrency(currency);
    final units = money.toUnits(amount);
    if (units <= 0) {
      throw LoanRefused(
        LoanErrorType.invalidInput,
        L10n.current.loanEnterAmount,
      );
    }
    return money.toAmount(units);
  }

  void checkNotInFuture(DateTime date) {
    if (date.dateOnly.isAfter(clock().dateOnly)) {
      throw LoanRefused(
        LoanErrorType.invalidInput,
        L10n.current.loanDateInFuture,
      );
    }
  }

  /// Refuses a budget that is gone, in another currency, or whose period
  /// doesn't hold [date]: the rule expenses follow. Null is "not from a
  /// budget" and always passes.
  Future<void> checkBudget(
    String? budgetId, {
    required String currency,
    required DateTime date,
  }) async {
    if (budgetId == null) return;
    final budget = await budgets.getBudgetById(budgetId);
    if (budget == null) {
      throw LoanRefused(
        LoanErrorType.budgetRefused,
        L10n.current.loanBudgetGone,
      );
    }
    final message = refusal(budget, currency: currency, date: date);
    if (message != null) {
      throw LoanRefused(LoanErrorType.budgetRefused, message);
    }
  }

  /// Why [budget] can't take a movement in [currency] on [date], or null
  /// when it can.
  static String? refusal(
    BudgetEntity budget, {
    required String currency,
    required DateTime date,
  }) {
    if (budget.currency != currency) {
      return L10n.current.loanBudgetCurrency(budget.name);
    }
    if (!budget.isActiveOn(date)) {
      return L10n.current.loanBudgetDates(
        AppDates.dayMonth(date),
        budget.name,
        AppDates.span(budget.startDate, budget.endDate),
      );
    }
    return null;
  }

  static String money(double amount, String currency) =>
      CurrencyFormatter.format(amount, code: currency);

  static String? cleaned(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String get wholeName => L10n.current.loanNameError;

  /// Trims [name], or refuses an empty or too long one.
  static String checkedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > LoanPerson.maxName) {
      throw LoanRefused(LoanErrorType.invalidInput, wholeName);
    }
    return trimmed;
  }
}

/// Stops a loan write, and rolls it back, with the reason to show.
class LoanRefused implements Exception {
  final LoanFailure failure;

  LoanRefused(LoanErrorType type, String message)
    : failure = LoanFailure(type: type, message: message);

  @override
  String toString() => 'LoanRefused: ${failure.message}';
}
