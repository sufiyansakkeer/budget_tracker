import 'dart:developer' as developer;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../currency/whole_units.dart';
import 'default_categories.dart';

part 'app_database.g.dart';

// 1. Budgets Table
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  RealColumn get monthlyAmount => real()();
  RealColumn get remainingAmount => real()();
  TextColumn get currency => text().withLength(min: 1, max: 10)();
  IntColumn get month => integer().nullable()();
  IntColumn get year => integer().nullable()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  TextColumn get color => text().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Money in this budget the user keeps out of safe-to-spend. Null = not set
  /// (distinct from 0).
  RealColumn get reservedAmount => real().nullable()();

  /// Money the user wants left unspent at the end of the period. Null = not
  /// set (distinct from 0).
  RealColumn get savingsTarget => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [];
}

// 2. Categories Table
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get colorHex => text()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(true))();

  /// Archived categories are hidden from pickers but keep their expenses.
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// 3. Expenses Table
@TableIndex(name: 'index_expenses_date', columns: {#date})
@TableIndex(name: 'index_expenses_category', columns: {#categoryId})
@TableIndex(name: 'index_expenses_budget', columns: {#budgetId})
@TableIndex(name: 'index_expenses_budget_date', columns: {#budgetId, #date})
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get budgetId => text().references(Budgets, #id)();
  RealColumn get amount => real()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get time => dateTime().withDefault(currentDateAndTime)();
  TextColumn get receiptImagePath => text().nullable()();
  TextColumn get tags => text().nullable()(); // JSON string or comma-separated
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// The bill whose occurrence this expense settled, when that occurrence was
  /// set aside in this expense's budget (committed spending). Deliberately no
  /// foreign key: deleting a bill must not touch expense history, and JSON
  /// import brings in expenses without their bills.
  TextColumn get billId => text().nullable()();

  /// False when no clock time was given: an expense added for an earlier
  /// day has a date but no time, and [time] then holds that day's midnight
  /// only so it sorts. True for every row written before v11.
  BoolColumn get hasTime => boolean().withDefault(const Constant(true))();

  // outside: P5
  /// Added from the tile's Quick add over the lock screen (the opt-in "Add
  /// from the lock screen"): Activity marks it "Added while locked". False
  /// for every row written before v13. Never changed by an edit.
  BoolColumn get addedWhileLocked =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// 4. Settings Table
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// 5. Recurring Expenses Table
class RecurringExpenses extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get frequency => text()(); // daily, weekly, monthly, yearly
  DateTimeColumn get nextDueDate => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

// 6. Savings Goals Table
class SavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  RealColumn get targetAmount => real()();
  RealColumn get currentAmount => real().withDefault(const Constant(0.0))();
  DateTimeColumn get targetDate => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// 7. Bills Table
@TableIndex(name: 'index_bills_due_date', columns: {#dueDate})
@TableIndex(name: 'index_bills_budget', columns: {#budgetId})
class Bills extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get note => text().nullable()();
  RealColumn get amount => real()();
  TextColumn get currency => text()();
  TextColumn get category => text()();
  DateTimeColumn get dueDate => dateTime()();
  DateTimeColumn get dueTime => dateTime().nullable()();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  TextColumn get recurrenceType => text().withDefault(const Constant('none'))();
  IntColumn get recurrenceInterval =>
      integer().withDefault(const Constant(1))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderOffsetDays =>
      integer().withDefault(const Constant(1))();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  DateTimeColumn get paidDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// The budget this bill is set aside from until it is paid. Null = not
  /// linked.
  TextColumn get budgetId => text().nullable().references(Budgets, #id)();

  @override
  Set<Column> get primaryKey => {id};
}

// 8. Bill Payments Table (payment history for recurring bills)
class BillPayments extends Table {
  TextColumn get id => text()();
  TextColumn get billId => text().references(Bills, #id)();
  RealColumn get amount => real()();
  TextColumn get currency => text()();
  DateTimeColumn get paidDate => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// 9. Exchange Rates Table (currency converter cache)
//
// One row per provider rate, keyed `BASE_QUOTE` (e.g. `OMR_INR`). The rate
// itself is stored, never a converted amount, so any later amount converts
// locally. `rate` is exact decimal text as the provider returned it (a REAL
// column would be fine for 249.33 but not for arithmetic done on it), and
// `rate_date` is the provider's reference day as `yyyy-MM-dd`, which stays
// timezone-proof unlike a DateTime column.
@DataClassName('ExchangeRateRow')
class ExchangeRates extends Table {
  TextColumn get id => text()();
  TextColumn get baseCurrency => text()();
  TextColumn get quoteCurrency => text()();
  TextColumn get rate => text()();
  TextColumn get rateDate => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  TextColumn get provider => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// 10. Converter Currencies Table (supported-currency list cache)
@DataClassName('ConverterCurrencyRow')
class ConverterCurrencies extends Table {
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get symbol => text().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {code};
}

// 11. Pay Later: tabs (accounts) the user buys on credit from.
@DataClassName('PayLaterAccount')
class PayLaterAccounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Presentation only (icon): food_dining, groceries, shopping, personal,
  /// other.
  TextColumn get category => text()();
  TextColumn get currency => text()();
  TextColumn get note => text().nullable()();
  TextColumn get contact => text().nullable()();

  /// Expense category preselected for new purchases. No foreign key: the
  /// category may be archived or deleted later.
  TextColumn get defaultCategoryId => text().nullable()();

  /// on_demand, every_days, monthly_day, manual_date.
  TextColumn get rhythm => text()();
  IntColumn get rhythmDays => integer().nullable()();
  IntColumn get rhythmDayOfMonth => integer().nullable()();
  DateTimeColumn get rhythmAnchor => dateTime().nullable()();
  DateTimeColumn get nextSettleDate => dateTime().nullable()();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderOffsetDays =>
      integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// 12. Pay Later entries: the link saying an expense is on a tab.
@DataClassName('PayLaterEntry')
@TableIndex(name: 'index_pay_later_entries_account', columns: {#accountId})
class PayLaterEntries extends Table {
  TextColumn get expenseId =>
      text().references(Expenses, #id, onDelete: KeyAction.cascade)();
  TextColumn get accountId => text().references(PayLaterAccounts, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {expenseId};
}

// 13. Pay Later payments: money handed to a tab.
@DataClassName('PayLaterPayment')
@TableIndex(
  name: 'index_pay_later_payments_account_date',
  columns: {#accountId, #paidDate},
)
class PayLaterPayments extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(PayLaterAccounts, #id)();
  RealColumn get amount => real()();
  DateTimeColumn get paidDate => dateTime()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// 14. Pay Later allocations: how much of a payment settles which purchase.
@DataClassName('PayLaterAllocation')
@TableIndex(name: 'index_pay_later_allocations_payment', columns: {#paymentId})
@TableIndex(name: 'index_pay_later_allocations_expense', columns: {#expenseId})
class PayLaterAllocations extends Table {
  TextColumn get id => text()();
  TextColumn get paymentId =>
      text().references(PayLaterPayments, #id, onDelete: KeyAction.cascade)();
  TextColumn get expenseId => text().references(
    PayLaterEntries,
    #expenseId,
    onDelete: KeyAction.cascade,
  )();
  RealColumn get amount => real()();
  BoolColumn get isManual => boolean()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {paymentId, expenseId},
  ];
}

// 15. Loan people: who money was lent to or borrowed from.
@DataClassName('LoanPersonRow')
class LoanPeople extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get contact => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// 16. Loans: money lent to, or borrowed from, one person. The amount is the
// loan's `principal` entry; what is left, settled and overdue are worked out
// from the entries and never stored.
@DataClassName('LoanRow')
@TableIndex(name: 'index_loans_person', columns: {#personId})
@TableIndex(name: 'index_loans_due_date', columns: {#dueDate})
class Loans extends Table {
  TextColumn get id => text()();
  TextColumn get personId => text().references(LoanPeople, #id)();

  /// lent, borrowed.
  TextColumn get direction => text()();
  TextColumn get currency => text().withLength(min: 1, max: 10)();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get note => text().nullable()();

  /// The budget that keeps money aside to pay a borrowed loan back.
  TextColumn get setAsideBudgetId =>
      text().nullable().references(Budgets, #id, onDelete: KeyAction.setNull)();

  /// False once the person turned setting aside off for this loan.
  BoolColumn get wantsSetAside => boolean().withDefault(const Constant(true))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderOffsetDays =>
      integer().withDefault(const Constant(1))();

  /// Set when the loan is cancelled: it leaves every figure but keeps its
  /// history.
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// 17. Loan entries: every movement of a loan, the original amount included,
// so a budget's loan effect is one sum over one table. Never an expense.
@DataClassName('LoanEntryRow')
@TableIndex(name: 'index_loan_entries_loan_date', columns: {#loanId, #date})
@TableIndex(name: 'index_loan_entries_budget_date', columns: {#budgetId, #date})
@TableIndex.sql(
  'CREATE UNIQUE INDEX index_loan_entries_principal '
  "ON loan_entries (loan_id) WHERE kind = 'principal'",
)
class LoanEntries extends Table {
  TextColumn get id => text()();
  TextColumn get loanId =>
      text().references(Loans, #id, onDelete: KeyAction.cascade)();

  /// principal, repayment, written_off.
  TextColumn get kind => text()();
  RealColumn get amount => real()();
  DateTimeColumn get date => dateTime()();

  /// The budget the cash left or reached; null = not from a budget, or the
  /// budget was deleted.
  TextColumn get budgetId =>
      text().nullable().references(Budgets, #id, onDelete: KeyAction.setNull)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Budgets,
    Categories,
    Expenses,
    Settings,
    RecurringExpenses,
    SavingsGoals,
    Bills,
    BillPayments,
    ExchangeRates,
    ConverterCurrencies,
    PayLaterAccounts,
    PayLaterEntries,
    PayLaterPayments,
    PayLaterAllocations,
    LoanPeople,
    Loans,
    LoanEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
    : background = false,
      super(executor ?? _openConnection());

  /// The same database file for an engine that isn't the app (a widget
  /// tap, a notification action): it runs the migrations, so a tap right
  /// after an update migrates correctly, but skips the integrity check and
  /// the default-category check, which cost hundreds of milliseconds on
  /// every cold tap. The app runs both when it next opens.
  AppDatabase.forBackground({QueryExecutor? executor})
    : background = true,
      super(executor ?? _openConnection());

  /// Opened by [AppDatabase.forBackground].
  final bool background;

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        developer.log(
          '[Database] Creating schema v$schemaVersion',
          name: 'Database',
        );
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        developer.log('[Database] Migrating v$from → v$to', name: 'Database');
        if (from < 2) {
          await m.addColumn(expenses, expenses.time);
        }
        if (from < 3) {
          // Single-budget (month/year) → multi-budget (date range). Drift maps
          // Dart getters to snake_case SQL columns, so raw SQL must use the
          // snake_case names.
          await customStatement(
            "ALTER TABLE budgets ADD COLUMN name TEXT NOT NULL DEFAULT 'Personal Budget'",
          );
          await customStatement(
            'ALTER TABLE budgets ADD COLUMN start_date INTEGER NOT NULL DEFAULT 0',
          );
          await customStatement(
            'ALTER TABLE budgets ADD COLUMN end_date INTEGER NOT NULL DEFAULT 0',
          );
          await customStatement(
            'ALTER TABLE budgets ADD COLUMN is_archived INTEGER NOT NULL DEFAULT 0',
          );
          await customStatement('ALTER TABLE budgets ADD COLUMN color TEXT');
          await customStatement('ALTER TABLE budgets ADD COLUMN icon TEXT');
          await customStatement('ALTER TABLE budgets ADD COLUMN notes TEXT');
          await customStatement(
            "ALTER TABLE expenses ADD COLUMN budget_id TEXT NOT NULL DEFAULT ''",
          );
          await _backfillLegacyBudgetDates();
          await _repairOrphanExpenses();
        }
        if (from < 4) {
          await m.createTable(bills);
          await m.createTable(billPayments);
        }
        if (from < 5) {
          // v5 hardens the schema:
          // 1. self-heal databases whose v3 migration wrote camelCase columns,
          // 2. make sure every index exists (older upgraders missed some),
          // 3. add the composite (budget_id, date) index used by every budget
          //    statistic query,
          // 4. seed categories and repair dangling references so foreign-key
          //    enforcement (enabled in beforeOpen) can never fail a write.
          await _healLegacyColumns();
          await _ensureCategoryArchiveColumn(m);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_expenses_date ON expenses (date)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_expenses_category '
            'ON expenses (category_id)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_expenses_budget '
            'ON expenses (budget_id)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_expenses_budget_date '
            'ON expenses (budget_id, date)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_bills_due_date ON bills (due_date)',
          );
          await seedDefaultCategories();
          await _repairOrphanExpenses();
        }
        if (from < 6) {
          // `categories.is_archived` was added to the table definition after
          // v5 had already shipped to test devices, inside the `from < 5`
          // block above — so a database that was upgraded (or created) by
          // that first v5 build sat at version 5 without the column and
          // every category read failed with a null-check error. v6 exists
          // only to run the same idempotent step for those databases.
          await _ensureCategoryArchiveColumn(m);
          // Same class of repair: budgets healed from the camelCase columns
          // by an earlier v5 build kept their millisecond timestamps.
          await _normaliseBudgetDateUnits();
        }
        if (from < 7) {
          // Currency converter caches. New tables only: no existing row is
          // read, changed or removed.
          await m.createTable(exchangeRates);
          await m.createTable(converterCurrencies);
        }
        if (from < 8) {
          // Safe-to-spend v2: bills link to a budget, expenses remember the
          // bill they settled, budgets gain an optional reserve and savings
          // goal. Nullable columns only; no existing row is changed. The bills
          // guard is required because `from < 4` above creates `bills` from
          // the current definition, which already has `budget_id`; createTable
          // creates no index, hence IF NOT EXISTS.
          if (!(await _columnNames('bills')).contains('budget_id')) {
            await m.addColumn(bills, bills.budgetId);
          }
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_bills_budget ON bills (budget_id)',
          );
          if (!(await _columnNames('expenses')).contains('bill_id')) {
            await m.addColumn(expenses, expenses.billId);
          }
          final budgetColumns = await _columnNames('budgets');
          if (!budgetColumns.contains('reserved_amount')) {
            await m.addColumn(budgets, budgets.reservedAmount);
          }
          if (!budgetColumns.contains('savings_target')) {
            await m.addColumn(budgets, budgets.savingsTarget);
          }
        }
        if (from < 9) {
          // Pay Later: four new tables, no existing table or row changes.
          // Created parents first so every foreign key resolves. The
          // existence guard keeps the step idempotent; createTable creates no
          // index, hence the explicit IF NOT EXISTS statements.
          for (final table in <TableInfo>[
            payLaterAccounts,
            payLaterEntries,
            payLaterPayments,
            payLaterAllocations,
          ]) {
            if (!await _tableExists(table.actualTableName)) {
              await m.createTable(table);
            }
          }
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_pay_later_entries_account '
            'ON pay_later_entries (account_id)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_pay_later_payments_account_date '
            'ON pay_later_payments (account_id, paid_date)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_pay_later_allocations_payment '
            'ON pay_later_allocations (payment_id)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS index_pay_later_allocations_expense '
            'ON pay_later_allocations (expense_id)',
          );
        }
        if (from < 10) {
          // UX-088: six built-in categories get new default colours. Data
          // only, no schema change.
          await _recolourDefaultCategories();
        }
        if (from < 11) {
          // An expense may have no clock time (one added for an earlier
          // day), and built-in Shopping draws a bag so it no longer shares
          // Grocery's cart. A nullable-free column with a default: every
          // existing row keeps its time.
          if (!(await _columnNames('expenses')).contains('has_time')) {
            await m.addColumn(expenses, expenses.hasTime);
          }
          await _bagForShopping();
        }
        if (from < 12) {
          // Typed money takes the currency's own decimals now (yen none);
          // amounts saved with sen move to whole yen, never optimistically.
          // Data only, in one transaction: all of it or none.
          await transaction(moveToWholeUnits);
        }
        // outside: P5
        if (from < 13) {
          // "Added while locked" (the tile's opt-in Quick add over the lock
          // screen). A column with a default: every existing row is false.
          // Guarded, so a step run twice changes nothing.
          if (!(await _columnNames(
            'expenses',
          )).contains('added_while_locked')) {
            await m.addColumn(expenses, expenses.addedWhileLocked);
          }
        }
        if (from < 14) {
          // Built-in Travel draws a journey, not an aeroplane: "Auto to
          // office" every working day is not a flight. Data only, no
          // schema change.
          await _journeyForTravel();
        }
        if (from < 15) {
          // Lending and borrowing: three new tables, no existing table or
          // row changes. Parents first; guarded and idempotent as v9 is.
          for (final table in <TableInfo>[loanPeople, loans, loanEntries]) {
            if (!await _tableExists(table.actualTableName)) {
              await m.createTable(table);
            }
          }
          for (final index in const [
            'INDEX IF NOT EXISTS index_loans_person ON loans (person_id)',
            'INDEX IF NOT EXISTS index_loans_due_date ON loans (due_date)',
            'INDEX IF NOT EXISTS index_loan_entries_loan_date '
                'ON loan_entries (loan_id, date)',
            'INDEX IF NOT EXISTS index_loan_entries_budget_date '
                'ON loan_entries (budget_id, date)',
            'UNIQUE INDEX IF NOT EXISTS index_loan_entries_principal '
                "ON loan_entries (loan_id) WHERE kind = 'principal'",
          ]) {
            await customStatement('CREATE $index');
          }
        }
      },
      beforeOpen: (details) async {
        developer.log(
          '[Database] beforeOpen: version=${details.versionNow}, '
          'type=${details.wasCreated ? "created" : "opened"}',
          name: 'Database',
        );

        // The app and an outside engine (a widget tap, a notification
        // action) can each hold a connection to this file: a write waits
        // up to 3 s for the other's lock instead of failing at once. Per
        // connection; the schema is unchanged.
        await customStatement('PRAGMA busy_timeout = 3000');

        // SQLite does not enforce REFERENCES clauses unless this pragma is on
        // for the connection. Migrations above run before it, so legacy data
        // is repaired first and every later write is checked.
        await customStatement('PRAGMA foreign_keys = ON');

        // A background open leaves the checks below to the app.
        if (background) return;

        // Categories must exist before the first expense can be written.
        await seedDefaultCategories();

        // Run integrity check on existing databases (not fresh ones).
        if (!details.wasCreated) {
          try {
            final result = await customSelect(
              'PRAGMA integrity_check',
            ).getSingleOrNull();
            final status = result?.data['integrity_check'] ?? 'unknown';
            if (status != 'ok') {
              developer.log(
                '[Database] ⚠️ Integrity check failed: $status',
                name: 'Database',
              );
            } else {
              developer.log('[Database] Integrity check: OK', name: 'Database');
            }
          } catch (e) {
            developer.log(
              '[Database] ⚠️ Could not run integrity check: $e',
              name: 'Database',
            );
          }
        }
      },
    );
  }

  /// Inserts the default categories that are missing. Idempotent and cheap:
  /// a single count query when everything is already present.
  Future<void> seedDefaultCategories() async {
    final countExp = categories.id.count();
    final row = await (selectOnly(
      categories,
    )..addColumns([countExp])).getSingle();
    if ((row.read(countExp) ?? 0) >= defaultCategoryRows.length) return;

    await batch((b) {
      b.insertAll(categories, [
        for (final c in defaultCategoryRows)
          CategoriesCompanion.insert(
            id: c.id,
            name: c.name,
            icon: c.icon,
            colorHex: c.colorHex,
          ),
      ], mode: InsertMode.insertOrIgnore);
    });
  }

  /// Moves the built-in categories listed in [v9DefaultCategoryColours] to
  /// their v10 colour, but only while a row is still built-in (`is_system`)
  /// and still has exactly the colour v9 shipped. A colour the user picked,
  /// and every category the user made, stays as it is. Idempotent: once
  /// recoloured, a row no longer matches.
  Future<void> _recolourDefaultCategories() async {
    final current = {for (final c in defaultCategoryRows) c.id: c.colorHex};
    for (final MapEntry(key: id, value: oldHex)
        in v9DefaultCategoryColours.entries) {
      await customUpdate(
        'UPDATE categories SET color_hex = ? '
        'WHERE id = ? AND is_system = 1 AND color_hex = ?',
        variables: [
          Variable.withString(current[id]!),
          Variable.withString(id),
          Variable.withString(oldHex),
        ],
        updates: {categories},
      );
    }
  }

  /// Moves every amount saved with a fraction in a currency that has none
  /// (yen) to whole units, never optimistically ([WholeUnits]): expenses,
  /// bills, bill payments, Pay later payments, Kept aside and the Savings
  /// goal round up (anything under 1 becomes 1); the budget's amount rounds
  /// down; Pay later allocations round up, then the last of each payment
  /// is trimmed so they never add up to more than it, and none to more
  /// than its expense; the remaining amount is worked out again over the
  /// budget's period. A row's currency is its own, or its budget's or tab's.
  /// Recurring expenses and savings goals carry no currency and stay.
  ///
  /// Run once by the v12 upgrade, and after a restore or import of a file
  /// written before it. Idempotent: whole amounts are left as they are.
  Future<void> moveToWholeUnits() async {
    final codes = <String>{
      for (final table in const [
        'budgets',
        'bills',
        'bill_payments',
        'pay_later_accounts',
      ])
        for (final row in await customSelect(
          'SELECT DISTINCT currency FROM $table',
        ).get())
          row.read<String>('currency'),
    }.where(WholeUnits.applies).toList();
    if (codes.isEmpty) return;
    final inList = List.filled(codes.length, '?').join(', ');
    final vars = [for (final c in codes) Variable<String>(c)];

    Future<void> round(
      String select,
      String table,
      String column,
      double Function(double) to,
    ) async {
      for (final row in await customSelect(select, variables: vars).get()) {
        final amount = row.readNullable<double>('amount');
        if (amount == null) continue;
        final whole = to(amount);
        if (whole == amount) continue;
        await customUpdate(
          'UPDATE $table SET $column = ? WHERE id = ?',
          variables: [
            Variable<double>(whole),
            Variable<String>(row.read('id')),
          ],
        );
      }
    }

    await round(
      'SELECT e.id, e.amount FROM expenses e '
          'JOIN budgets b ON b.id = e.budget_id WHERE b.currency IN ($inList)',
      'expenses',
      'amount',
      WholeUnits.up,
    );
    await round(
      'SELECT id, amount FROM bills WHERE currency IN ($inList)',
      'bills',
      'amount',
      WholeUnits.up,
    );
    await round(
      'SELECT id, amount FROM bill_payments WHERE currency IN ($inList)',
      'bill_payments',
      'amount',
      WholeUnits.up,
    );
    await round(
      'SELECT p.id, p.amount FROM pay_later_payments p '
          'JOIN pay_later_accounts a ON a.id = p.account_id '
          'WHERE a.currency IN ($inList)',
      'pay_later_payments',
      'amount',
      WholeUnits.up,
    );
    await round(
      'SELECT id, monthly_amount AS amount FROM budgets '
          'WHERE currency IN ($inList)',
      'budgets',
      'monthly_amount',
      WholeUnits.down,
    );
    await round(
      'SELECT id, reserved_amount AS amount FROM budgets '
          'WHERE currency IN ($inList)',
      'budgets',
      'reserved_amount',
      WholeUnits.up,
    );
    await round(
      'SELECT id, savings_target AS amount FROM budgets '
          'WHERE currency IN ($inList)',
      'budgets',
      'savings_target',
      WholeUnits.up,
    );

    // Allocations, per payment in the order they were made.
    final allocations = await customSelect(
      'SELECT al.id, al.payment_id, al.expense_id, al.amount, '
      'p.amount AS payment, e.amount AS expense '
      'FROM pay_later_allocations al '
      'JOIN pay_later_payments p ON p.id = al.payment_id '
      'JOIN pay_later_accounts a ON a.id = p.account_id '
      'JOIN expenses e ON e.id = al.expense_id '
      'WHERE a.currency IN ($inList) '
      'ORDER BY al.payment_id, al.created_at, al.id',
      variables: vars,
    ).get();
    final byPayment = <String, List<QueryRow>>{};
    for (final row in allocations) {
      byPayment.putIfAbsent(row.read('payment_id'), () => []).add(row);
    }
    final whole = <String, double>{};
    final expenseOf = <String, String>{};
    final expenseAmount = <String, double>{};
    for (final rows in byPayment.values) {
      final amounts = WholeUnits.allocations([
        for (final r in rows) r.read<double>('amount'),
      ], rows.first.read<double>('payment'));
      for (final (i, r) in rows.indexed) {
        final id = r.read<String>('id');
        whole[id] = amounts[i];
        expenseOf[id] = r.read('expense_id');
        expenseAmount[r.read('expense_id')] = r.read<double>('expense');
      }
    }
    // No expense is paid past its amount: trim its latest allocations.
    for (final MapEntry(key: expense, value: amount) in expenseAmount.entries) {
      final ids = [
        for (final r in allocations.reversed)
          if (r.read<String>('expense_id') == expense) r.read<String>('id'),
      ];
      var over = ids.fold<double>(0, (sum, id) => sum + whole[id]!) - amount;
      for (final id in ids) {
        if (over <= 0) break;
        final cut = over < whole[id]! ? over : whole[id]!;
        whole[id] = whole[id]! - cut;
        over -= cut;
      }
    }
    for (final row in allocations) {
      final id = row.read<String>('id');
      final amount = whole[id]!;
      if (amount <= 0) {
        await customUpdate(
          'DELETE FROM pay_later_allocations WHERE id = ?',
          variables: [Variable<String>(id)],
        );
      } else if (amount != row.read<double>('amount')) {
        await customUpdate(
          'UPDATE pay_later_allocations SET amount = ? WHERE id = ?',
          variables: [Variable<double>(amount), Variable<String>(id)],
        );
      }
    }

    // Remaining: the budget's amount less what was spent in its period
    // (dates are stored as each day's local midnight).
    await customUpdate(
      'UPDATE budgets SET remaining_amount = monthly_amount - COALESCE(('
      'SELECT SUM(e.amount) FROM expenses e WHERE e.budget_id = budgets.id '
      'AND e.date >= budgets.start_date '
      'AND e.date < budgets.end_date + 86400), 0) '
      'WHERE currency IN ($inList)',
      variables: vars,
    );
  }

  /// Built-in Shopping moves from the cart (Grocery's icon) to the bag,
  /// only while it still has the cart v10 shipped: an icon the user picked
  /// stays. Idempotent.
  Future<void> _bagForShopping() async {
    await customUpdate(
      "UPDATE categories SET icon = 'shopping_bag' "
      "WHERE id = 'shopping' AND is_system = 1 AND icon = 'shopping_cart'",
      updates: {categories},
    );
  }

  /// Built-in Travel moves from the aeroplane (`flight`) to the journey
  /// (`route`), only while it still has the icon v13 and earlier shipped:
  /// an icon the user picked stays. Idempotent.
  Future<void> _journeyForTravel() async {
    await customUpdate(
      "UPDATE categories SET icon = 'route' "
      "WHERE id = 'travel' AND is_system = 1 AND icon = 'flight'",
      updates: {categories},
    );
  }

  /// Points expenses at a real budget/category when their reference is
  /// dangling (pre-v5 backfills could assign an arbitrary or missing budget).
  Future<void> _repairOrphanExpenses() async {
    await customStatement(
      'UPDATE expenses '
      'SET budget_id = (SELECT id FROM budgets WHERE is_archived = 0 '
      'ORDER BY start_date DESC LIMIT 1) '
      'WHERE budget_id NOT IN (SELECT id FROM budgets) '
      'AND EXISTS (SELECT 1 FROM budgets WHERE is_archived = 0)',
    );
    await customStatement(
      'UPDATE expenses '
      'SET budget_id = (SELECT id FROM budgets ORDER BY start_date DESC LIMIT 1) '
      'WHERE budget_id NOT IN (SELECT id FROM budgets) '
      'AND EXISTS (SELECT 1 FROM budgets)',
    );
    await customStatement(
      "UPDATE expenses SET category_id = '$fallbackCategoryId' "
      'WHERE category_id NOT IN (SELECT id FROM categories) '
      "AND EXISTS (SELECT 1 FROM categories WHERE id = '$fallbackCategoryId')",
    );
  }

  /// Adds `categories.is_archived` when it is missing. Idempotent, so every
  /// migration step that may run against a database without it can call it.
  Future<void> _ensureCategoryArchiveColumn(Migrator m) async {
    if (!(await _columnNames('categories')).contains('is_archived')) {
      await m.addColumn(categories, categories.isArchived);
    }
  }

  /// Budgets created before v3 only had month/year: derive the date range.
  /// Drift stores DateTime columns as unix *seconds* and reads them back in
  /// local time, so the boundaries are local midnight (the `'utc'` modifier
  /// tells SQLite the literal date is local and converts it to UTC), never
  /// UTC midnight, which would land on the previous day west of Greenwich.
  Future<void> _backfillLegacyBudgetDates() async {
    await customStatement(
      'UPDATE budgets SET '
      "start_date = strftime('%s', year || '-' || printf('%02d', month) || '-01', 'utc'), "
      "end_date = strftime('%s', year || '-' || printf('%02d', month) || '-01', '+1 month', '-1 day', 'utc') "
      'WHERE (start_date IS NULL OR start_date = 0) '
      'AND year IS NOT NULL AND month IS NOT NULL',
    );
  }

  /// The migration shipped in every 1.x release wrote the legacy camelCase
  /// `startDate`/`endDate` in unix *milliseconds*. Drift reads seconds, so a
  /// value copied verbatim lands in the year 57,000 and the budget never
  /// contains today. Anything above 10^11 (the year 5138 in seconds) can only
  /// be milliseconds.
  Future<void> _normaliseBudgetDateUnits() async {
    const threshold = 100000000000;
    for (final column in ['start_date', 'end_date']) {
      await customStatement(
        'UPDATE budgets SET $column = $column / 1000 WHERE $column > $threshold',
      );
    }
  }

  /// Adds any snake_case column a broken earlier migration left out and
  /// copies data from the camelCase twin when one exists.
  Future<void> _healLegacyColumns() async {
    final budgetColumns = await _columnNames('budgets');
    const budgetSpecs = <String, String>{
      'name': "TEXT NOT NULL DEFAULT 'Personal Budget'",
      'start_date': 'INTEGER NOT NULL DEFAULT 0',
      'end_date': 'INTEGER NOT NULL DEFAULT 0',
      'is_archived': 'INTEGER NOT NULL DEFAULT 0',
      'color': 'TEXT',
      'icon': 'TEXT',
      'notes': 'TEXT',
    };
    for (final entry in budgetSpecs.entries) {
      if (budgetColumns.contains(entry.key)) continue;
      await customStatement(
        'ALTER TABLE budgets ADD COLUMN ${entry.key} ${entry.value}',
      );
      final camel = _camel(entry.key);
      if (camel != entry.key && budgetColumns.contains(camel)) {
        await customStatement(
          'UPDATE budgets SET ${entry.key} = $camel WHERE $camel IS NOT NULL',
        );
      }
    }
    await _normaliseBudgetDateUnits();
    await _backfillLegacyBudgetDates();

    final expenseColumns = await _columnNames('expenses');
    if (!expenseColumns.contains('budget_id')) {
      await customStatement(
        "ALTER TABLE expenses ADD COLUMN budget_id TEXT NOT NULL DEFAULT ''",
      );
      if (expenseColumns.contains('budgetId')) {
        await customStatement(
          "UPDATE expenses SET budget_id = COALESCE(budgetId, '')",
        );
      }
    }
  }

  Future<bool> _tableExists(String table) async =>
      (await _columnNames(table)).isNotEmpty;

  Future<Set<String>> _columnNames(String table) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.map((r) => r.data['name'] as String).toSet();
  }

  static String _camel(String snake) {
    final parts = snake.split('_');
    return parts.first +
        parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'smart_monivo_db');
  }
}
