import 'dart:developer' as developer;

import '../../database/app_database.dart';

/// What is wrong with a record, so the check can say it in plain words
/// and offer the fix that fits.
enum IntegrityProblem {
  expenseBudgetGone,
  expenseCategoryGone,
  expenseAmount,
  budgetDates,
  budgetAmount,
  budgetSetAside,
  billAmount,
  billBudgetGone,
  billCurrency,
  billPaymentLeft,
  paymentBillGone,
  repeatingCategoryGone,
}

/// Represents a single integrity issue found during a check.
class IntegrityIssue {
  final String table;

  /// For the log: developer words with ids.
  final String description;
  final String entityId;

  /// What is wrong, for the words people see; null for an unknown kind.
  final IntegrityProblem? problem;

  /// The record as the app names it: an expense's note (else its category),
  /// a bill's or a budget's name.
  final String? name;

  /// The record's amount and its currency, when it has them.
  final double? amount;
  final String? currency;

  /// An expense's or payment's date.
  final DateTime? date;

  const IntegrityIssue({
    required this.table,
    required this.description,
    required this.entityId,
    this.problem,
    this.name,
    this.amount,
    this.currency,
    this.date,
  });

  @override
  String toString() => '[$table] $description (id: $entityId)';
}

/// Result of a comprehensive integrity check.
class IntegrityCheckResult {
  final bool passed;
  final List<IntegrityIssue> issues;
  final DateTime checkedAt;

  const IntegrityCheckResult({
    required this.passed,
    required this.issues,
    required this.checkedAt,
  });

  bool get hasIssues => issues.isNotEmpty;
}

/// Service that performs comprehensive data integrity checks on the local
/// database. It detects orphaned records, invalid references, invalid date
/// ranges, invalid amounts, and other consistency issues.
///
/// This service follows the existing layered architecture and lives in the
/// core domain layer since it operates across multiple feature domains.
class DatabaseIntegrityService {
  final AppDatabase _database;

  DatabaseIntegrityService({required AppDatabase database})
    : _database = database;

  /// Runs all integrity checks and returns a comprehensive result.
  Future<IntegrityCheckResult> runFullCheck() async {
    developer.log('[Database] Starting integrity check', name: 'Database');
    final issues = <IntegrityIssue>[];

    issues.addAll(await _checkOrphanedExpenses());
    issues.addAll(await _checkInvalidBudgetReferences());
    issues.addAll(await _checkBudgetDateRanges());
    issues.addAll(await _checkInvalidAmounts());
    issues.addAll(await _checkOrphanedBillPayments());
    issues.addAll(await _checkOrphanedRecurringExpenseCategories());
    issues.addAll(await _checkOrphanedBillBudgets());
    issues.addAll(await _checkInvalidBudgetSetAside());
    issues.addAll(await _checkLinkedBillCurrencies());
    issues.addAll(await _checkUnpaidBillsWithPayment());

    final result = IntegrityCheckResult(
      passed: issues.isEmpty,
      issues: issues,
      checkedAt: DateTime.now(),
    );

    if (issues.isEmpty) {
      developer.log('[Database] Integrity check: all passed', name: 'Database');
    } else {
      developer.log(
        '[Database] Integrity check: ${issues.length} issues found',
        name: 'Database',
      );
    }

    return result;
  }

  /// Runs [sql] and turns each returned row into an issue.
  ///
  /// Every check is an anti-join or a predicate, so SQLite returns only the
  /// offending rows — usually none. Loading whole tables to fold them in Dart
  /// froze the UI isolate on a large database.
  ///
  /// Each query may also return `name`, `amount`, `currency` and `date`
  /// columns, which name the record for people.
  Future<List<IntegrityIssue>> _query(
    String sql, {
    required String table,
    required String Function(Map<String, Object?> row) describe,
    IntegrityProblem? problem,
    String idColumn = 'id',
  }) async {
    final rows = await _database.customSelect(sql).get();
    return [
      for (final row in rows)
        IntegrityIssue(
          table: table,
          description: describe(row.data),
          entityId: row.data[idColumn]?.toString() ?? 'unknown',
          problem: problem,
          name: switch (row.data['name']) {
            final String name when name.trim().isNotEmpty => name.trim(),
            _ => null,
          },
          amount: (row.data['amount'] as num?)?.toDouble(),
          currency: row.data['currency'] as String?,
          date: _readDate(row.data['date']),
        ),
    ];
  }

  /// Drift stores DateTime columns as unix seconds.
  static DateTime? _readDate(Object? value) {
    final seconds = value is int ? value : int.tryParse('${value ?? ''}');
    return seconds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  /// An expense's name, amount, currency (from its budget, when there is
  /// one) and date, for a query over `expenses e`.
  static const String _expenseNamed =
      'e.id, e.amount, e.date, '
      "COALESCE(NULLIF(TRIM(e.note), ''), c.name) AS name, "
      '(SELECT currency FROM budgets WHERE id = e.budget_id) AS currency '
      'FROM expenses e LEFT JOIN categories c ON c.id = e.category_id';

  /// Checks for expenses that reference non-existent budgets.
  Future<List<IntegrityIssue>> _checkOrphanedExpenses() {
    return _query(
      'SELECT e.budget_id, $_expenseNamed '
      'WHERE e.budget_id NOT IN (SELECT id FROM budgets)',
      table: 'expenses',
      problem: IntegrityProblem.expenseBudgetGone,
      describe: (row) =>
          'Expense references non-existent budget ${row['budget_id']}',
    );
  }

  /// Checks for expenses that reference non-existent categories.
  Future<List<IntegrityIssue>> _checkInvalidBudgetReferences() {
    return _query(
      'SELECT e.category_id, $_expenseNamed '
      'WHERE e.category_id NOT IN (SELECT id FROM categories)',
      table: 'expenses',
      problem: IntegrityProblem.expenseCategoryGone,
      describe: (row) =>
          'Expense references non-existent category ${row['category_id']}',
    );
  }

  /// Checks for budgets with invalid date ranges (startDate > endDate).
  Future<List<IntegrityIssue>> _checkBudgetDateRanges() {
    return _query(
      'SELECT id, name, start_date, end_date FROM budgets '
      'WHERE start_date > end_date',
      table: 'budgets',
      problem: IntegrityProblem.budgetDates,
      describe: (row) =>
          'Budget has start date after end date '
          '(${_asDate(row['start_date'])} > ${_asDate(row['end_date'])})',
    );
  }

  /// Drift stores DateTime columns as unix seconds.
  static String _asDate(Object? value) {
    final seconds = value is int ? value : int.tryParse('$value');
    if (seconds == null) return '$value';
    return DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
    ).toIso8601String();
  }

  /// Checks for expenses, budgets, and bills with invalid amounts
  /// (NaN, infinity, zero, or negative).
  ///
  /// `NOT (amount > 0)` also catches NaN, which compares false to everything.
  Future<List<IntegrityIssue>> _checkInvalidAmounts() async {
    final results = await Future.wait([
      _query(
        'SELECT $_expenseNamed WHERE NOT (e.amount > 0)',
        table: 'expenses',
        problem: IntegrityProblem.expenseAmount,
        describe: (row) => 'Expense has invalid amount: ${row['amount']}',
      ),
      _query(
        'SELECT id, name, monthly_amount FROM budgets '
        'WHERE NOT (monthly_amount >= 0)',
        table: 'budgets',
        problem: IntegrityProblem.budgetAmount,
        describe: (row) =>
            'Budget has invalid monthlyAmount: ${row['monthly_amount']}',
      ),
      _query(
        'SELECT id, title AS name, amount, currency FROM bills '
        'WHERE NOT (amount > 0)',
        table: 'bills',
        problem: IntegrityProblem.billAmount,
        describe: (row) => 'Bill has invalid amount: ${row['amount']}',
      ),
    ]);
    return results.expand((issues) => issues).toList();
  }

  /// Checks for bill payments that reference non-existent bills.
  Future<List<IntegrityIssue>> _checkOrphanedBillPayments() {
    return _query(
      'SELECT id, bill_id, amount, currency, paid_date AS date '
      'FROM bill_payments '
      'WHERE bill_id NOT IN (SELECT id FROM bills)',
      table: 'billPayments',
      problem: IntegrityProblem.paymentBillGone,
      describe: (row) =>
          'Bill payment references non-existent bill ${row['bill_id']}',
    );
  }

  /// Checks for recurring expenses that reference non-existent categories.
  Future<List<IntegrityIssue>> _checkOrphanedRecurringExpenseCategories() {
    return _query(
      'SELECT id, category_id, title AS name, amount FROM recurring_expenses '
      'WHERE category_id NOT IN (SELECT id FROM categories)',
      table: 'recurringExpenses',
      problem: IntegrityProblem.repeatingCategoryGone,
      describe: (row) =>
          'Recurring expense references non-existent category '
          '${row['category_id']}',
    );
  }

  /// Checks for bills linked to a budget that does not exist. A dangling
  /// `expenses.bill_id` is allowed by design (bill deleted, history kept) and
  /// deliberately not checked.
  Future<List<IntegrityIssue>> _checkOrphanedBillBudgets() {
    return _query(
      'SELECT id, budget_id, title AS name, amount, currency FROM bills '
      'WHERE budget_id IS NOT NULL '
      'AND budget_id NOT IN (SELECT id FROM budgets)',
      table: 'bills',
      problem: IntegrityProblem.billBudgetGone,
      describe: (row) =>
          'Bill is linked to non-existent budget ${row['budget_id']}',
    );
  }

  /// Checks for a negative reserve or savings goal. Null means "not set" and
  /// is valid; `NOT (x >= 0)` also catches NaN.
  Future<List<IntegrityIssue>> _checkInvalidBudgetSetAside() {
    return _query(
      'SELECT id, name, reserved_amount, savings_target FROM budgets '
      'WHERE (reserved_amount IS NOT NULL AND NOT (reserved_amount >= 0)) '
      'OR (savings_target IS NOT NULL AND NOT (savings_target >= 0))',
      table: 'budgets',
      problem: IntegrityProblem.budgetSetAside,
      describe: (row) =>
          'Budget has invalid set-aside amounts '
          '(reserved: ${row['reserved_amount']}, '
          'savings goal: ${row['savings_target']})',
    );
  }

  /// Checks for bills whose currency differs from their linked budget's: the
  /// amount cannot be set aside from that budget without a conversion.
  Future<List<IntegrityIssue>> _checkLinkedBillCurrencies() {
    return _query(
      'SELECT b.id, b.title AS name, b.amount, b.currency, '
      'bu.currency AS budget_currency '
      'FROM bills b JOIN budgets bu ON bu.id = b.budget_id '
      'WHERE b.currency <> bu.currency',
      table: 'bills',
      problem: IntegrityProblem.billCurrency,
      describe: (row) =>
          'Bill currency ${row['currency']} differs from its budget currency '
          '${row['budget_currency']}',
    );
  }

  /// Checks for an unpaid one-time bill with a payment expense whose payment
  /// record is gone: marking it unpaid deletes the newest payment record and
  /// the expense recorded with it, so an expense left without its record was
  /// missed. Paying writes both with the same `created_at`. An expense whose
  /// record still exists paid an earlier occurrence (the bill was recurring
  /// then) and is valid history.
  Future<List<IntegrityIssue>> _checkUnpaidBillsWithPayment() {
    return _query(
      'SELECT b.id, b.title AS name, b.amount, b.currency FROM bills b '
      'WHERE b.is_paid = 0 '
      "AND (b.is_recurring = 0 OR b.recurrence_type = 'none') "
      'AND EXISTS (SELECT 1 FROM expenses e WHERE e.bill_id = b.id '
      'AND NOT EXISTS (SELECT 1 FROM bill_payments p '
      'WHERE p.bill_id = b.id AND p.created_at = e.created_at))',
      table: 'bills',
      problem: IntegrityProblem.billPaymentLeft,
      describe: (_) => 'Unpaid one-time bill already has a payment expense',
    );
  }
}
