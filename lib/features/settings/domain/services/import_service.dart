import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/default_categories.dart';
import '../../../budget/domain/usecases/recalculate_remaining_amounts_usecase.dart';
import '../../../pay_later/domain/usecases/reconcile_tab_usecase.dart';
import '../../../../core/currency/money_math.dart';
import '../../../loans/domain/entities/loan_entry.dart';
import '../entities/csv_import_preview.dart';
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

  /// Whether the file at [path] is a data file (JSON) rather than a
  /// spreadsheet, told by its first character. Its name can't say: a file
  /// sent from another phone may have been renamed on the way.
  Future<bool> isDataFile(String path) async {
    final start = await File(path).openRead(0, 256).expand((b) => b).toList();
    return utf8.decode(start, allowMalformed: true).trimLeft().startsWith('{');
  }

  /// Imports expenses from a CSV file at [path], into the budget
  /// [previewCsv] picks for rows that name none.
  Future<ImportReport> importCsv(String path) async =>
      importPreview(await previewCsv(path));

  /// Reads and checks the CSV file at [path] without writing anything, so
  /// the person sees what will come in first.
  ///
  /// Accepts the file produced by [ExportService.exportCsv] as well as any
  /// spreadsheet with a header row that names at least `amount`, a category
  /// column (`category` or `categoryId`) and `date`. Columns are matched by
  /// header name, so their order does not matter; quoted fields and embedded
  /// commas are handled by the CSV parser.
  ///
  /// Rows are skipped, with their row numbers, when:
  /// - their amount is missing, or their amount or date cannot be read;
  /// - their `id` is already on this device, or earlier in the file, so
  ///   importing the same export twice never doubles the spending;
  /// - their `currency` differs from the budget they name, or no budget uses
  ///   it. An amount is never moved into another currency.
  ///
  /// A row's `id`, when present, is kept, so a later re-import recognises
  /// it. Unknown categories are matched by name and otherwise fall back to
  /// "Others", so a foreign-key violation can never abort the import.
  Future<CsvImportPreview> previewCsv(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FormatException('CSV file not found.');
    }

    // In chunks: a photo picked by mistake is a [FormatException] at its
    // first bytes.
    final raw = await utf8.decoder.bind(file.openRead()).join();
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

    // Check every row before writing anything.
    final rows = <CsvImportRow>[];
    final seenIds = <String>{};
    final skipped = <CsvSkip, List<int>>{};
    void skip(CsvSkip why, int row) => (skipped[why] ??= []).add(row);
    for (var i = headerIndex + 1; i < table.length; i++) {
      // Spreadsheet rows count from 1, the header included.
      final rowNumber = i + 1;
      final cells = table[i].map((c) => c.toString().trim()).toList();
      if (cells.every((c) => c.isEmpty)) continue;

      final amountCell = columns.read(cells, 'amount');
      final amount = double.tryParse(amountCell ?? '');
      final date = _parseDate(columns.read(cells, 'date'));
      final currency = columns.read(cells, 'currency')?.toUpperCase();
      final named = budgetById[columns.read(cells, 'budgetid')];
      if (amountCell == null) {
        skip(CsvSkip.noAmount, rowNumber);
        continue;
      }
      // The forms' rules: an amount the currency can hold, no future date.
      if (amount == null ||
          date == null ||
          FileRecordRules.amount(
                amount,
                currency: currency ?? named?.currency,
              ) !=
              null ||
          FileRecordRules.date(date) != null) {
        skip(CsvSkip.unreadable, rowNumber);
        continue;
      }

      final id = columns.read(cells, 'id');
      if (id != null && (existingIds.contains(id) || !seenIds.add(id))) {
        skip(CsvSkip.alreadyHere, rowNumber);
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
        skip(CsvSkip.otherCurrency, rowNumber);
        continue;
      }

      final String tags;
      try {
        tags = DataCodec.normalizeTags(columns.read(cells, 'tags')) ?? '';
      } on FormatException {
        skip(CsvSkip.unreadable, rowNumber);
        continue;
      }

      rows.add(
        CsvImportRow(
          row: rowNumber,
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
          addedWhileLocked: _parseYes(columns.read(cells, 'addedwhilelocked')),
        ),
      );
    }

    final preview = CsvImportPreview(
      path: path,
      rows: rows,
      skipped: skipped,
      budgets: [
        for (final b in budgets)
          CsvImportBudget(
            id: b.id,
            name: b.name,
            currency: b.currency,
            amount: b.monthlyAmount,
            startDate: b.startDate,
            endDate: b.endDate,
            isArchived: b.isArchived,
          ),
      ],
    );
    // Nothing to bring in and nothing already here: not a file of
    // expenses, rather than a re-import with nothing new.
    final plan = preview.plan();
    if (plan.count == 0 &&
        plan.otherCurrencyRows.isEmpty &&
        (skipped[CsvSkip.alreadyHere]?.isEmpty ?? true) &&
        (skipped[CsvSkip.otherCurrency]?.isEmpty ?? true)) {
      throw const FormatException('No valid data rows found in CSV.');
    }
    return preview;
  }

  /// Writes a previewed spreadsheet, the rows that name no budget going
  /// into [targetBudgetId] (the preview's choice when null), in one
  /// transaction. A row whose id reached this phone since the preview is
  /// skipped as already here.
  Future<ImportReport> importPreview(
    CsvImportPreview preview, {
    String? targetBudgetId,
  }) async {
    final plan = preview.plan(targetBudgetId);
    var duplicates = preview.skipped[CsvSkip.alreadyHere]?.length ?? 0;
    final unreadable =
        (preview.skipped[CsvSkip.noAmount]?.length ?? 0) +
        (preview.skipped[CsvSkip.unreadable]?.length ?? 0);
    final otherCurrency =
        (preview.skipped[CsvSkip.otherCurrency]?.length ?? 0) +
        plan.otherCurrencyRows.length;
    final added = <String>[];
    final byBudget = <String, List<({double amount, DateTime date})>>{};
    // A budget made for the rows is created inside the transaction, so a
    // failed import leaves no empty budget behind.
    await _database.transaction(() async {
      final existing = await _existingExpenseIds();
      String? madeBudgetId;
      for (final MapEntry(key: row, value: into) in plan.into.entries) {
        if (row.id != null && existing.contains(row.id)) {
          duplicates++;
          continue;
        }
        final budgetId = into == CsvImportPreview.newBudget
            ? madeBudgetId ??= await _findOrCreateDefaultBudgetId(
                currency: plan.newBudgetCurrency,
              )
            : into;
        final id = row.id ?? const Uuid().v4();
        await _database
            .into(_database.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: id,
                budgetId: budgetId,
                amount: row.amount,
                categoryId: row.categoryId,
                note: Value(row.note?.isNotEmpty == true ? row.note : null),
                date: row.date,
                time: Value(row.time),
                hasTime: Value(row.hasTime),
                tags: Value(row.tags.isNotEmpty ? row.tags : null),
                addedWhileLocked: Value(row.addedWhileLocked),
              ),
            );
        added.add(id);
        (byBudget[budgetId] ??= []).add((amount: row.amount, date: row.date));
      }
    });

    if (added.isNotEmpty) {
      // Yen with sen in the file move to whole yen, as typed money is.
      await _database.transaction(_database.moveToWholeUnits);
      await _refreshRemainingAmounts();
    }
    return ImportReport(
      imported: added.length,
      duplicates: duplicates,
      unreadable: unreadable,
      otherCurrency: otherCurrency,
      outsidePeriod: plan.outsideRows.length,
      addedExpenseIds: added,
      groups: await _groups(byBudget),
      undoable: added.isNotEmpty,
    );
  }

  /// The added expenses by budget, with each budget's name and currency.
  Future<List<ImportedGroup>> _groups(
    Map<String, List<({double amount, DateTime date})>> byBudget,
  ) async {
    if (byBudget.isEmpty) return const [];
    final budgets = {
      for (final b in await _database.select(_database.budgets).get()) b.id: b,
    };
    return [
      for (final MapEntry(key: id, value: rows) in byBudget.entries)
        if (budgets[id] case final budget?)
          ImportedGroup(
            budgetId: id,
            budgetName: budget.name,
            currency: budget.currency,
            dates: [for (final r in rows) r.date],
            total: () {
              final money = MoneyMath.forCurrency(budget.currency);
              return money.toAmount(
                rows.fold<int>(0, (sum, r) => sum + money.toUnits(r.amount)),
              );
            }(),
          ),
    ];
  }

  /// Takes the expenses an import added back out ([ImportReport.undoable]),
  /// and only those, then refreshes the budgets' remaining amounts.
  Future<void> undoImport(List<String> expenseIds) async {
    if (expenseIds.isEmpty) return;
    await _database.transaction(() async {
      for (var i = 0; i < expenseIds.length; i += 500) {
        final chunk = expenseIds.sublist(
          i,
          (i + 500).clamp(0, expenseIds.length),
        );
        await (_database.delete(
          _database.expenses,
        )..where((e) => e.id.isIn(chunk))).go();
      }
    });
    await _refreshRemainingAmounts();
  }

  /// The ids of every expense already on this device.
  Future<Set<String>> _existingExpenseIds() async {
    final id = _database.expenses.id;
    final rows = await (_database.selectOnly(
      _database.expenses,
    )..addColumns([id])).get();
    return {for (final row in rows) row.read(id)!};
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

  /// An `addedWhileLocked` cell: only a plain yes ("true", "yes", "1")
  /// marks the expense; anything else, or no cell, doesn't.
  static bool _parseYes(String? value) => switch (value?.trim().toLowerCase()) {
    'true' || 'yes' || '1' => true,
    _ => false,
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
    final report = written.report;
    return ImportReport(
      imported: report.addedExpenseIds.length,
      updated: report.updated,
      // The device's copy is as new as the file's, or newer.
      duplicates: report.duplicates,
      addedExpenseIds: report.addedExpenseIds,
      groups: await _groups(written.byBudget),
      budgets: report.budgets,
      bills: report.bills,
      payLaterTabs: report.payLaterTabs,
      categories: report.categories,
      loans: report.loans,
      loansKept: report.loansKept,
      setAside: report.setAside,
      // Only new expenses were written: taking them out puts it all back.
      undoable:
          report.addedExpenseIds.isNotEmpty &&
          report.updated == 0 &&
          !report.changedOtherKinds &&
          !written.wroteMore,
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

    if (FileRecordRules.loans(data).firstOrNull case (final field, final why)) {
      throw FormatException('$field: $why');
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
  ///
  /// Returns what it wrote, by kind and name ([ImportReport]'s counts), the
  /// added expenses by budget, and whether it wrote anything else (Pay
  /// later purchases, payments, a budget made for the file), which an Undo
  /// of the expenses alone would leave behind.
  Future<
    ({
      ImportReport report,
      Map<String, List<({double amount, DateTime date})>> byBudget,
      bool wroteMore,
    })
  >
  _upsertAll(Map<String, Object?> data) async {
    List<Map> records(String key) => [
      for (final item in (data[key] as List?) ?? const []) item as Map,
    ];
    bool newer(Value<DateTime> file, DateTime stored) =>
        file.present && file.value.isAfter(stored);

    final addedExpenses = <String>[];
    final byBudget = <String, List<({double amount, DateTime date})>>{};
    var updated = 0;
    var unchanged = 0;
    var wroteMore = false;
    final budgetsAdded = <String>[];
    final budgetsUpdated = <String>[];
    final tabsAdded = <String>[];
    final tabsUpdated = <String>[];
    final billsAdded = <String>[];
    final billsUpdated = <String>[];
    final categoriesAdded = <String>[];
    final categoriesUpdated = <String>[];
    final loansAdded = <String>[];
    final loansUpdated = <String>[];
    final loansKept = <String>[];
    final setAside = <ImportedSetAside>[];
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
          budgetsAdded.add(row.name.value);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(_database.budgets)
                ..where((b) => b.id.equals(stored.id)))
              .write(row.copyWith(currency: const Value.absent()));
          budgetsUpdated.add(row.name.present ? row.name.value : stored.name);
        }
      }
      // Categories come from the file's list; only a real change counts.
      final storedCategories = {
        for (final c in await _database.select(_database.categories).get())
          c.id: c,
      };
      for (final map in records('categories')) {
        final row = DataCodec.decodeCategory(map);
        await _database.into(_database.categories).insertOnConflictUpdate(row);
        final id = row.id.value;
        final before = storedCategories[id];
        final after = await (_database.select(
          _database.categories,
        )..where((c) => c.id.equals(id))).getSingleOrNull();
        if (before == null) {
          categoriesAdded.add(after?.name ?? id);
        } else if (after != null && after != before) {
          categoriesUpdated.add(after.name);
        }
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
          tabsAdded.add(row.name.value);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(_database.payLaterAccounts)
                ..where((t) => t.id.equals(stored.id)))
              .write(row.copyWith(currency: const Value.absent()));
          tabsUpdated.add(row.name.present ? row.name.value : stored.name);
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
          addedExpenses.add(row.id.value);
          // A new bill payment: taking it out would leave its bill paid.
          if (row.billId.present && row.billId.value != null) {
            wroteMore = true;
          }
          (byBudget[budgetId] ??= []).add((
            amount: row.amount.value,
            date: row.date.value,
          ));
        } else {
          await (_database.update(
            _database.expenses,
          )..where((e) => e.id.equals(stored.id))).write(row);
          updated++;
        }
      }

      // A budget made for expenses that name none.
      final made = defaultBudgetId;
      if (made != null && !budgetCurrency.containsKey(made)) {
        final budget = await (_database.select(
          _database.budgets,
        )..where((b) => b.id.equals(made))).getSingle();
        budgetsAdded.add(budget.name);
        wroteMore = true;
      }

      // The rest of Pay later, after the purchases its rows point at.
      final entriesBefore = await _count(_database.payLaterEntries);
      for (final map in records('payLaterEntries')) {
        await _database
            .into(_database.payLaterEntries)
            .insert(
              DataCodec.decodePayLaterEntry(map),
              mode: InsertMode.insertOrIgnore,
            );
      }
      if (await _count(_database.payLaterEntries) != entriesBefore) {
        wroteMore = true;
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
          wroteMore = true;
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(
            _database.payLaterPayments,
          )..where((p) => p.id.equals(stored.id))).write(row);
          wroteMore = true;
        }
      }
      // A split is kept only where its payment and purchase are on the same
      // tab here; one this device already has is left as it is.
      final tabOfPayment = {
        for (final p
            in await _database.select(_database.payLaterPayments).get())
          p.id: p.accountId,
      };
      final allocationsBefore = await _count(_database.payLaterAllocations);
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

      if (await _count(_database.payLaterAllocations) != allocationsBefore) {
        wroteMore = true;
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
        final String name;
        if (stored == null) {
          await _database.into(_database.bills).insert(row);
          billsAdded.add(name = row.title.value);
        } else if (newer(row.updatedAt, stored.updatedAt)) {
          await (_database.update(
            _database.bills,
          )..where((b) => b.id.equals(stored.id))).write(row);
          billsUpdated.add(
            name = row.title.present ? row.title.value : stored.title,
          );
        } else {
          continue;
        }
        // A bill set aside from a budget moves that budget's figures.
        final bill = await (_database.select(
          _database.bills,
        )..where((b) => b.id.equals(row.id.value))).getSingle();
        final link = bill.budgetId;
        if (link != null && !bill.isPaid) {
          final budget = await (_database.select(
            _database.budgets,
          )..where((b) => b.id.equals(link))).getSingleOrNull();
          if (budget != null) {
            setAside.add(
              ImportedSetAside(
                bill: name,
                amount: bill.amount,
                currency: bill.currency,
                budget: budget.name,
              ),
            );
          }
        }
      }
      // Rows with no edit time: added when new, else this device's copy
      // stays.
      final othersBefore =
          await _count(_database.billPayments) +
          await _count(_database.recurringExpenses) +
          await _count(_database.savingsGoals);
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

      if (await _count(_database.billPayments) +
              await _count(_database.recurringExpenses) +
              await _count(_database.savingsGoals) !=
          othersBefore) {
        wroteMore = true;
      }

      final loans = await _upsertLoans(records, budgetCurrency);
      loansAdded.addAll(loans.added);
      loansUpdated.addAll(loans.updated);
      loansKept.addAll(loans.kept);

      await _reconcileTabs.all();
    });
    return (
      report: ImportReport(
        updated: updated,
        duplicates: unchanged,
        addedExpenseIds: addedExpenses,
        budgets: ImportedKind(added: budgetsAdded, updated: budgetsUpdated),
        bills: ImportedKind(added: billsAdded, updated: billsUpdated),
        payLaterTabs: ImportedKind(added: tabsAdded, updated: tabsUpdated),
        categories: ImportedKind(
          added: categoriesAdded,
          updated: categoriesUpdated,
        ),
        loans: ImportedKind(added: loansAdded, updated: loansUpdated),
        loansKept: loansKept,
        setAside: setAside,
      ),
      byBudget: byBudget,
      wroteMore: wroteMore,
    );
  }

  /// Loans, one at a time: a new one is added with its movements; for one
  /// this device has, the newer copy of its details and of each movement
  /// wins and new movements are added. A loan's currency and direction are
  /// never changed. Where the two copies' repayments together pass the
  /// original amount, this device's loan is left as it is (`kept`). A link
  /// to a budget this device lacks, or in another currency, is dropped.
  Future<({List<String> added, List<String> updated, List<String> kept})>
  _upsertLoans(
    List<Map> Function(String key) records,
    Map<String, String> budgetCurrency,
  ) async {
    final added = <String>[];
    final updated = <String>[];
    final kept = <String>[];
    final loans = records('loans');
    if (loans.isEmpty) return (added: added, updated: updated, kept: kept);
    String? linked(Object? id, String currency) =>
        id is String && budgetCurrency[id] == currency ? id : null;

    final storedPeople = {
      for (final p in await _database.select(_database.loanPeople).get())
        p.id: p,
    };
    final filePeople = {for (final p in records('loanPeople')) p['id']: p};
    final storedLoans = {
      for (final l in await _database.select(_database.loans).get()) l.id: l,
    };
    final storedEntries = <String, Map<String, LoanEntryRow>>{};
    for (final e in await _database.select(_database.loanEntries).get()) {
      (storedEntries[e.loanId] ??= {})[e.id] = e;
    }
    final fileEntries = <Object?, List<Map>>{};
    for (final e in records('loanEntries')) {
      (fileEntries[e['loanId']] ??= []).add(e);
    }

    for (final map in loans) {
      final stored = storedLoans[map['id']];
      final currency = stored?.currency ?? map['currency'] as String;
      final loan = DataCodec.decodeLoan(
        map,
        setAsideBudgetId: linked(map['setAsideBudgetId'], currency),
      );
      final person = DataCodec.decodeLoanPerson(filePeople[map['personId']]!);
      final name = person.name.value;
      final here = storedEntries[map['id']] ?? const {};
      final write = [
        for (final e in fileEntries[map['id']] ?? const <Map>[])
          DataCodec.decodeLoanEntry(
            e,
            budgetId: linked(e['budgetId'], currency),
          ),
      ];
      write.removeWhere((e) {
        final row = here[e.id.value];
        // One original amount per loan, this device's when both have one.
        if (row == null) {
          return stored != null && e.kind.value == LoanEntryKind.principal.key;
        }
        return !e.updatedAt.value.isAfter(row.updatedAt);
      });

      if (stored != null) {
        final other =
            stored.direction != map['direction'] ||
            stored.currency != map['currency'];
        final money = MoneyMath.forCurrency(currency);
        final merged = {
          for (final e in here.values) e.id: (kind: e.kind, amount: e.amount),
          for (final e in write)
            e.id.value: (kind: e.kind.value, amount: e.amount.value),
        };
        var left = 0;
        for (final e in merged.values) {
          final units = money.toUnits(e.amount);
          left += e.kind == LoanEntryKind.principal.key ? units : -units;
        }
        if (other || left < 0) {
          kept.add(name);
          continue;
        }
      }

      final storedPerson = storedPeople[person.id.value];
      if (storedPerson == null ||
          person.updatedAt.value.isAfter(storedPerson.updatedAt)) {
        await _database
            .into(_database.loanPeople)
            .insertOnConflictUpdate(person);
      }
      final detailsNewer =
          stored != null && loan.updatedAt.value.isAfter(stored.updatedAt);
      if (stored == null) {
        await _database.into(_database.loans).insert(loan);
      } else if (detailsNewer) {
        await (_database.update(
          _database.loans,
        )..where((l) => l.id.equals(stored.id))).write(loan);
      }
      for (final e in write) {
        await _database.into(_database.loanEntries).insertOnConflictUpdate(e);
      }
      if (stored == null) {
        added.add(name);
      } else if (detailsNewer || write.isNotEmpty) {
        updated.add(name);
      }
    }
    return (added: added, updated: updated, kept: kept);
  }

  /// How many rows [table] holds.
  Future<int> _count(TableInfo<Table, Object?> table) async {
    final count = countAll();
    final row = await (_database.selectOnly(
      table,
    )..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }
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
