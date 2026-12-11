import 'dart:developer' as developer;
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/default_categories.dart';
import '../../../budget/domain/usecases/recalculate_remaining_amounts_usecase.dart';
import '../../../pay_later/domain/usecases/reconcile_tab_usecase.dart';
import '../entities/import_report.dart';
import 'data_codec.dart';
import 'file_record_rules.dart';
import 'json_off_main.dart';

/// Handles importing data into the application from CSV or JSON files.
///
/// All imports are transactional: if any record fails validation, no data
/// is written to the database and the existing data remains unchanged.
class ImportService {
  final AppDatabase _database;

  /// Refreshes every budget's stored remaining amount after an import,
  /// which writes expenses straight to the database.
  final RecalculateRemainingAmountsUseCase? _recalculateRemaining;

  /// Re-derives every Pay later tab's allocations inside the import, as
  /// restore does: an imported purchase amount must never leave a tab
  /// owing less than nothing.
  final ReconcileTabUseCase _reconcileTabs;

  ImportService({
    required AppDatabase database,
    required ReconcileTabUseCase reconcileTabs,
    RecalculateRemainingAmountsUseCase? recalculateRemaining,
  }) : _database = database,
       _reconcileTabs = reconcileTabs,
       _recalculateRemaining = recalculateRemaining;

  /// Imports expenses from a CSV file at [path].
  ///
  /// Accepts the file produced by [ExportService.exportCsv] as well as any
  /// spreadsheet with a header row that names at least `amount`, a category
  /// column (`category` or `categoryId`) and `date`. Columns are matched by
  /// header name, so their order does not matter; quoted fields and embedded
  /// commas are handled by the CSV parser. Every row is checked before
  /// anything is written; the rows that pass are written in one transaction.
  ///
  /// Rows are skipped, and counted in the [ImportReport], when:
  /// - their amount or date cannot be read;
  /// - their `id` is already on this device, or earlier in the file, so
  ///   importing the same export twice never doubles the spending;
  /// - their `currency` differs from the budget they name, or no budget uses
  ///   it. An amount is never moved into another currency.
  ///
  /// A row's `id`, when present, is kept, so a later re-import recognises
  /// it. Unknown categories are matched by name and otherwise fall back to
  /// "Others", so a foreign-key violation can never abort the import.
  Future<ImportReport> importCsv(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FormatException('CSV file not found.');
    }

    final raw = await file.readAsString();
    final table = const CsvToListConverter(
      shouldParseNumbers: false,
      eol: '\n',
    ).convert(raw.replaceAll('\r\n', '\n'));

    final headerIndex = table.indexWhere(_isExpenseHeader);
    if (headerIndex == -1 || headerIndex == table.length - 1) {
      throw const FormatException('CSV file is empty or has no data rows.');
    }
    final columns = _ColumnMap.fromHeader(table[headerIndex]);

    await _database.seedDefaultCategories();
    final categoryRows = await (_database.select(_database.categories)).get();
    final categoryIds = {for (final c in categoryRows) c.id};
    final categoryByName = {
      for (final c in categoryRows) c.name.trim().toLowerCase(): c.id,
    };
    final budgets = await (_database.select(_database.budgets)).get();
    final budgetById = {for (final b in budgets) b.id: b};
    final existingIds = await _existingExpenseIds();

    // First pass: check every row before writing anything.
    final validRows = <_CsvRow>[];
    final seenIds = <String>{};
    var unreadable = 0;
    var duplicates = 0;
    var otherCurrency = 0;
    for (final row in table.skip(headerIndex + 1)) {
      final cells = row.map((c) => c.toString().trim()).toList();
      if (cells.every((c) => c.isEmpty)) continue;

      final amount = double.tryParse(columns.read(cells, 'amount') ?? '');
      final date = _parseDate(columns.read(cells, 'date'));
      final currency = columns.read(cells, 'currency')?.toUpperCase();
      final named = budgetById[columns.read(cells, 'budgetid')];
      // The forms' rules: an amount the currency can hold, no future date.
      if (amount == null ||
          date == null ||
          FileRecordRules.amount(
                amount,
                currency: currency ?? named?.currency,
              ) !=
              null ||
          FileRecordRules.date(date) != null) {
        unreadable++;
        continue;
      }

      final id = columns.read(cells, 'id');
      if (id != null && (existingIds.contains(id) || !seenIds.add(id))) {
        duplicates++;
        continue;
      }

      final rawCategory =
          columns.read(cells, 'categoryid') ??
          columns.read(cells, 'category') ??
          '';
      final categoryId = categoryIds.contains(rawCategory)
          ? rawCategory
          : categoryByName[rawCategory.toLowerCase()] ?? fallbackCategoryId;

      if (named != null &&
          currency != null &&
          named.currency.toUpperCase() != currency) {
        otherCurrency++;
        continue;
      }

      final String tags;
      try {
        tags = DataCodec.normalizeTags(columns.read(cells, 'tags')) ?? '';
      } on FormatException {
        unreadable++;
        continue;
      }

      validRows.add(
        _CsvRow(
          id: id,
          amount: amount,
          categoryId: categoryId,
          budgetId: named?.id,
          currency: currency,
          note: columns.read(cells, 'note'),
          date: date,
          time: _parseDate(columns.read(cells, 'time')) ?? date,
          hasTime: _parseHasTime(columns.read(cells, 'hastime')),
          tags: tags,
        ),
      );
    }

    // Rows that name no budget go to one in their currency (the one whose
    // period holds the row's date, if any). Without a currency column they
    // go to the default budget, as before. With no budget on the device, one
    // is created in the first currency the file names, whatever the order
    // of its rows; rows in any other currency are skipped, not put in it.
    final firstCurrency = validRows
        .map((row) => row.currency)
        .nonNulls
        .firstOrNull;
    var importedCount = 0;
    var outsidePeriod = 0;
    // The default budget is created inside the transaction, so a failed
    // import leaves no empty budget behind.
    await _database.transaction(() async {
      String? defaultBudgetId;
      Future<String> defaultBudget() async => defaultBudgetId ??=
          await _findOrCreateDefaultBudgetId(currency: firstCurrency);

      for (final row in validRows) {
        final currency = row.currency;
        final String? budgetId;
        if (row.budgetId != null) {
          budgetId = row.budgetId;
        } else if (currency == null) {
          budgetId = await defaultBudget();
        } else if (budgets.isEmpty) {
          budgetId = currency == firstCurrency ? await defaultBudget() : null;
        } else {
          budgetId = _budgetForCurrency(budgets, currency, row.date);
        }
        if (budgetId == null) {
          otherCurrency++;
          continue;
        }
        // Kept, but said: no budget's totals count a row outside its dates.
        final id = budgetId;
        final budget = budgetById[id] ??= await (_database.select(
          _database.budgets,
        )..where((b) => b.id.equals(id))).getSingle();
        if (!_holds(budget, row.date)) outsidePeriod++;

        await _database
            .into(_database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: row.id ?? const Uuid().v4(),
                budgetId: budgetId,
                amount: row.amount,
                categoryId: row.categoryId,
                note: Value(row.note?.isNotEmpty == true ? row.note : null),
                date: row.date,
                time: Value(row.time),
                hasTime: Value(row.hasTime),
                tags: Value(row.tags.isNotEmpty ? row.tags : null),
              ),
            );
        importedCount++;
      }
    });

    if (importedCount == 0) {
      // Nothing new, but the file was read: say what was skipped rather
      // than calling a re-import "damaged".
      if (duplicates + otherCurrency > 0) {
        return ImportReport(
          duplicates: duplicates,
          unreadable: unreadable,
          otherCurrency: otherCurrency,
        );
      }
      throw const FormatException('No valid data rows found in CSV.');
    }

    // Yen with sen in the file move to whole yen, as typed money is.
    await _database.transaction(_database.moveToWholeUnits);
    await _refreshRemainingAmounts();
    return ImportReport(
      imported: importedCount,
      duplicates: duplicates,
      unreadable: unreadable,
      otherCurrency: otherCurrency,
      outsidePeriod: outsidePeriod,
    );
  }

  /// The ids of every expense already on this device.
  Future<Set<String>> _existingExpenseIds() async {
    final id = _database.expenses.id;
    final rows = await (_database.selectOnly(
      _database.expenses,
    )..addColumns([id])).get();
    return {for (final row in rows) row.read(id)!};
  }

  /// A budget in [currency] for an expense dated [date]: an unarchived one
  /// whose period holds the date, else any unarchived one, else any; null
  /// when no budget uses that currency.
  static String? _budgetForCurrency(
    List<Budget> budgets,
    String currency,
    DateTime date,
  ) {
    final same = budgets
        .where((b) => b.currency.toUpperCase() == currency)
        .toList();
    for (final b in same) {
      if (!b.isArchived && _holds(b, date)) return b.id;
    }
    for (final b in same) {
      if (!b.isArchived) return b.id;
    }
    return same.isEmpty ? null : same.first.id;
  }

  /// Whether [date]'s day falls inside budget [b]'s period.
  static bool _holds(Budget b, DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(
      b.startDate.year,
      b.startDate.month,
      b.startDate.day,
    );
    final end = DateTime(b.endDate.year, b.endDate.month, b.endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  static bool _isExpenseHeader(List<dynamic> row) {
    final names = row.map(_ColumnMap.normalize).toSet();
    return names.contains('amount') &&
        names.contains('date') &&
        (names.contains('category') || names.contains('categoryid'));
  }

  /// A `hasTime` cell: only a plain no ("false", "no", "0") means the
  /// expense has no time of day; anything else, or no cell, means it has.
  static bool _parseHasTime(String? value) =>
      switch (value?.trim().toLowerCase()) {
        'false' || 'no' || '0' => false,
        _ => true,
      };

  static DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  /// The imported data is already committed; a failure here only leaves the
  /// stored remaining amounts as they were, so it is logged, not thrown.
  Future<void> _refreshRemainingAmounts() async {
    try {
      await _recalculateRemaining?.call();
    } catch (error, stackTrace) {
      developer.log(
        '[Import] Could not refresh budgets\' remaining amounts',
        name: 'Import',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Imports a Monivo data file (an export, or a backup's data) at [path].
  ///
  /// Validates structure, schema version and every record before applying,
  /// then upserts in one transaction: records this device already has are
  /// updated, the rest are added. Returns how many expenses were added and
  /// how many updated.
  Future<ImportReport> importJson(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FormatException('JSON file not found.');
    }

    final raw = await file.readAsString();
    final Map<String, Object?> payload;
    try {
      // Decoded off the UI isolate: a full export can be large.
      final decoded = await JsonOffMain.decode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Invalid JSON format.');
      }
      payload = decoded;
    } catch (e) {
      throw FormatException('Corrupted JSON file: $e');
    }

    // Support both backup format and data-only format.
    final data = payload['data'] ?? payload;
    if (data is! Map<String, Object?>) {
      throw const FormatException('Import data missing.');
    }

    // Backups keep the schema version under "metadata"; data exports keep
    // it at the top.
    final meta = payload['metadata'];
    final version = meta is Map<String, Object?>
        ? meta['schemaVersion']
        : payload['schemaVersion'];
    final schemaVersion = (version as num?)?.toInt() ?? 0;
    if (schemaVersion > _database.schemaVersion) {
      throw FormatException(
        'Schema v$schemaVersion is newer than supported '
        'v${_database.schemaVersion}.',
      );
    }

    // Validate records before importing: amounts are checked against the
    // currency of their budget, from the file or already on this device.
    final stored = await _database.select(_database.budgets).get();
    _validateImportData(data, {
      for (final b in stored) b.id: b.currency,
      for (final b in (data['budgets'] as List?) ?? const [])
        if (b is Map && b['id'] is String && b['currency'] is String)
          b['id'] as String: b['currency'] as String,
    });

    final written = await _upsertAll(data);
    // A file written before schema 12 can hold yen with sen: they move to
    // whole yen as the upgrade moved this device's (whole ones stay).
    await _database.transaction(_database.moveToWholeUnits);
    await _refreshRemainingAmounts();
    return ImportReport(
      imported: written.added,
      updated: written.updated,
      // The device's copy is as new as the file's, or newer.
      duplicates: written.unchanged,
    );
  }

  /// Validates import data records before writing to the database, with
  /// the forms' rules (FileRecordRules). [currencyByBudget] names each
  /// budget's currency, for the decimals an expense amount may have.
  void _validateImportData(
    Map<String, Object?> data,
    Map<String, String> currencyByBudget,
  ) {
    // Validate expense records.
    final expenses = (data['expenses'] as List?) ?? [];
    for (var i = 0; i < expenses.length; i++) {
      final item = expenses[i];
      if (item is! Map) {
        throw FormatException('Invalid expense record at index $i.');
      }
      final amountError = FileRecordRules.amount(
        item['amount'],
        currency: currencyByBudget[item['budgetId']],
      );
      if (amountError != null) {
        throw FormatException(
          'Invalid expense amount at index $i: ${item['amount']}. '
          '$amountError',
        );
      }
      if (item['date'] != null) {
        final date = DateTime.tryParse(item['date'].toString());
        if (date == null || FileRecordRules.date(date) != null) {
          throw FormatException(
            'Invalid expense date at index $i: ${item['date']}.',
          );
        }
      }
      final tags = item['tags'];
      if (tags != null && tags is! String && tags is! List) {
        throw FormatException('Invalid expense tags at index $i: $tags.');
      }
    }

    // Validate budget records.
    final budgets = (data['budgets'] as List?) ?? [];
    for (var i = 0; i < budgets.length; i++) {
      final item = budgets[i];
      if (item is! Map) {
        throw FormatException('Invalid budget record at index $i.');
      }
      if (FileRecordRules.budgetAmount(item['monthlyAmount']) != null) {
        throw FormatException(
          'Invalid budget amount at index $i: ${item['monthlyAmount']}.',
        );
      }
      final start = DateTime.tryParse('${item['startDate']}');
      final end = DateTime.tryParse('${item['endDate']}');
      if (start != null &&
          end != null &&
          FileRecordRules.period(start, end) != null) {
        throw FormatException(
          'Invalid budget dates at index $i: it ends before it starts.',
        );
      }
    }

    // A zero or negative payment would show as credit the user never had.
    // A bill's amount fits its own currency; payment splits are worked out
    // by the app, so any decimals pass.
    for (final table in const [
      'bills',
      'billPayments',
      'payLaterPayments',
      'payLaterAllocations',
    ]) {
      final rows = (data[table] as List?) ?? const [];
      for (var i = 0; i < rows.length; i++) {
        final item = rows[i];
        final currency = item is Map && table == 'bills'
            ? item['currency']
            : null;
        if (item is! Map ||
            FileRecordRules.amount(
                  item['amount'],
                  currency: currency is String ? currency : null,
                ) !=
                null) {
          throw FormatException('Invalid amount in $table[$i].');
        }
      }
    }
  }

  /// Returns the id of an existing budget, creating a default one if none exists.
  ///
  /// This is used to assign imported expenses to a budget when the import does
  /// not specify one.
  ///
  /// An unarchived budget is preferred, so imported spending does not land
  /// in one the user has put away. A budget created here uses [currency]
  /// when the file names one.
  ///
  /// Each import looks the budget up afresh and keeps the id only while it
  /// runs: the user can delete the budget before the next import.
  Future<String> _findOrCreateDefaultBudgetId({String? currency}) async {
    final existing =
        await (_database.select(_database.budgets)
              ..where((b) => b.isArchived.equals(false))
              ..limit(1))
            .getSingleOrNull() ??
        await (_database.select(_database.budgets)..limit(1)).getSingleOrNull();
    if (existing != null) return existing.id;

    // Create a default budget spanning the current month.
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0);
    final id = const Uuid().v4();
    await _database
        .into(_database.budgets)
        .insert(
          BudgetsCompanion.insert(
            id: id,
            name: 'Personal Budget',
            monthlyAmount: 0,
            remainingAmount: 0,
            currency: currency ?? 'INR',
            startDate: start,
            endDate: end,
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  /// Inserts or updates data from an import payload, avoiding full replacement
  /// so the user can selectively import. Returns how many expenses were
  /// added, updated, and left as they were (the device's copy is as new).
  ///
  /// Writes keep a key missing from an older export as [Value.absent], so
  /// the stored reserve, savings goal, archived flag or bill link of an
  /// existing row is kept. The screens' rules hold for what a file changes:
  /// - a budget or expense this device has is updated only from a newer copy
  ///   (its `updatedAt`), so an old export never rolls back a later edit;
  /// - a budget keeps its currency: amounts already in it were recorded in
  ///   it (`BudgetCurrencyLockedException`);
  /// - a Pay later tab or payment is likewise added, or updated from a newer
  ///   copy, and a tab keeps its currency;
  /// - a purchase already on a tab here stays on it, and a payment's split
  ///   is kept only where the payment and purchase share a tab;
  /// - a Pay later purchase stays in a budget in its tab's currency, else
  ///   nothing is imported;
  /// - a bill is added or updated from a newer copy, linked only to a budget
  ///   this device has; bill payments, recurring expenses and savings goals
  ///   are added when new;
  /// - settings are never read: theme, currency and reminders stay this
  ///   phone's;
  /// - every tab is reconciled before the import commits, as after restore.
  Future<({int added, int updated, int unchanged})> _upsertAll(
    Map<String, Object?> data,
  ) async {
    List<Map> records(String key) => [
      for (final item in (data[key] as List?) ?? const []) item as Map,
    ];
    bool newer(Value<DateTime> file, DateTime stored) =>
        file.present && file.value.isAfter(stored);

    var added = 0;
    var updated = 0;
    var unchanged = 0;
    await _database.transaction(() async {
      final storedBudgets = {
        for (final b in await _database.select(_database.budgets).get())
          b.id: b,
      };
      for (final map in records('budgets')) {
        final row = DataCodec.decodeBudget(map);
        final stored = storedBudgets[row.id.value];
        if (stored == null) {
          await _database.into(_database.budgets).insert(row);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(_database.budgets)
                ..where((b) => b.id.equals(stored.id)))
              .write(row.copyWith(currency: const Value.absent()));
        }
      }
      for (final map in records('categories')) {
        await _database
            .into(_database.categories)
            .insertOnConflictUpdate(DataCodec.decodeCategory(map));
      }

      // Pay later tabs, as budgets: a tab keeps its currency, since its
      // purchases and payments were recorded in it.
      final storedTabs = {
        for (final t
            in await _database.select(_database.payLaterAccounts).get())
          t.id: t,
      };
      for (final map in records('payLaterAccounts')) {
        final row = DataCodec.decodePayLaterAccount(map);
        final stored = storedTabs[row.id.value];
        if (stored == null) {
          await _database.into(_database.payLaterAccounts).insert(row);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(_database.payLaterAccounts)
                ..where((t) => t.id.equals(stored.id)))
              .write(row.copyWith(currency: const Value.absent()));
        }
      }

      final budgetCurrency = {
        for (final b in await _database.select(_database.budgets).get())
          b.id: b.currency,
      };
      final tabCurrency = {
        for (final t
            in await _database.select(_database.payLaterAccounts).get())
          t.id: t.currency,
      };
      // Which tab each purchase is on: this device's link wins over the
      // file's, so an import never moves a purchase to another tab.
      final tabOfPurchase = {
        for (final map in records('payLaterEntries'))
          map['expenseId'] as String: map['accountId'] as String,
        for (final e in await _database.select(_database.payLaterEntries).get())
          e.expenseId: e.accountId,
      };
      final storedExpenses = {
        for (final e in await _database.select(_database.expenses).get())
          e.id: e,
      };

      String? defaultBudgetId;
      for (final map in records('expenses')) {
        final budgetId =
            (map['budgetId'] as String?) ??
            (defaultBudgetId ??= await _findOrCreateDefaultBudgetId());
        final row = DataCodec.decodeExpense(map, budgetId: budgetId);
        final stored = storedExpenses[row.id.value];
        if (stored != null && !newer(row.updatedAt, stored.updatedAt)) {
          unchanged++;
          continue;
        }
        final tab = tabOfPurchase[row.id.value];
        var currency = budgetCurrency[budgetId];
        // A default budget made for this import is not in the map yet.
        currency ??= (await (_database.select(
          _database.budgets,
        )..where((b) => b.id.equals(budgetId))).getSingleOrNull())?.currency;
        if (tab != null && currency != tabCurrency[tab]) {
          throw const FormatException(
            "A Pay later purchase in this file is in a budget in another "
            "currency than its tab. Nothing was imported.",
          );
        }
        if (stored == null) {
          await _database.into(_database.expenses).insert(row);
          added++;
        } else {
          await (_database.update(
            _database.expenses,
          )..where((e) => e.id.equals(stored.id))).write(row);
          updated++;
        }
      }

      // The rest of Pay later, after the purchases its rows point at.
      for (final map in records('payLaterEntries')) {
        await _database
            .into(_database.payLaterEntries)
            .insert(
              DataCodec.decodePayLaterEntry(map),
              mode: InsertMode.insertOrIgnore,
            );
      }
      final storedPayments = {
        for (final p
            in await _database.select(_database.payLaterPayments).get())
          p.id: p,
      };
      for (final map in records('payLaterPayments')) {
        final row = DataCodec.decodePayLaterPayment(map);
        final stored = storedPayments[row.id.value];
        if (stored == null) {
          await _database.into(_database.payLaterPayments).insert(row);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(
            _database.payLaterPayments,
          )..where((p) => p.id.equals(stored.id))).write(row);
        }
      }
      // A split is kept only where its payment and purchase are on the same
      // tab here; one this device already has is left as it is.
      final tabOfPayment = {
        for (final p
            in await _database.select(_database.payLaterPayments).get())
          p.id: p.accountId,
      };
      for (final map in records('payLaterAllocations')) {
        final tab = tabOfPayment[map['paymentId']];
        if (tab == null || tab != tabOfPurchase[map['expenseId']]) continue;
        await _database
            .into(_database.payLaterAllocations)
            .insert(
              DataCodec.decodePayLaterAllocation(map),
              mode: InsertMode.insertOrIgnore,
            );
      }

      // Bills, as budgets: added, or updated from a newer copy. A bill
      // links only to a budget this device has, else it is left unlinked.
      final storedBills = {
        for (final b in await _database.select(_database.bills).get()) b.id: b,
      };
      for (final map in records('bills')) {
        final row = DataCodec.decodeBill(
          map,
          budgetId: budgetCurrency.containsKey(map['budgetId'])
              ? map['budgetId'] as String
              : null,
        );
        final stored = storedBills[row.id.value];
        if (stored == null) {
          await _database.into(_database.bills).insert(row);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(
            _database.bills,
          )..where((b) => b.id.equals(stored.id))).write(row);
        }
      }
      // Rows with no edit time: added when new, else this device's copy
      // stays.
      for (final map in records('billPayments')) {
        await _database
            .into(_database.billPayments)
            .insert(
              DataCodec.decodeBillPayment(map),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final map in records('recurringExpenses')) {
        await _database
            .into(_database.recurringExpenses)
            .insert(
              DataCodec.decodeRecurringExpense(map),
              mode: InsertMode.insertOrIgnore,
            );
      }
      for (final map in records('savingsGoals')) {
        await _database
            .into(_database.savingsGoals)
            .insert(
              DataCodec.decodeSavingsGoal(map),
              mode: InsertMode.insertOrIgnore,
            );
      }

      await _reconcileTabs.all();
    });
    return (added: added, updated: updated, unchanged: unchanged);
  }
}

/// Internal CSV row representation for two-pass import.
class _CsvRow {
  final String? id;
  final double amount;
  final String categoryId;
  final String? budgetId;
  final String? currency;
  final String? note;
  final DateTime date;
  final DateTime time;

  /// Whether the expense has a time of day (`hasTime`); a file without the
  /// column (older exports, other apps) means it does.
  final bool hasTime;
  final String tags;

  const _CsvRow({
    required this.id,
    required this.amount,
    required this.categoryId,
    required this.budgetId,
    required this.currency,
    required this.note,
    required this.date,
    required this.time,
    required this.hasTime,
    required this.tags,
  });
}

/// Header-name → column-index lookup that ignores case, spaces and
/// underscores (`Category Id`, `category_id` and `categoryId` all match).
class _ColumnMap {
  final Map<String, int> _index;

  const _ColumnMap._(this._index);

  factory _ColumnMap.fromHeader(List<dynamic> header) {
    final map = <String, int>{};
    for (var i = 0; i < header.length; i++) {
      map.putIfAbsent(normalize(header[i]), () => i);
    }
    return _ColumnMap._(map);
  }

  static String normalize(Object? cell) =>
      cell.toString().trim().toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');

  String? read(List<String> cells, String name) {
    final i = _index[name];
    if (i == null || i >= cells.length) return null;
    final value = cells[i];
    return value.isEmpty ? null : value;
  }
}
