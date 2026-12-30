import 'dart:io';
import 'dart:ui' show Rect;

import 'package:csv/csv.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:path_provider/path_provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/files/file_delivery_service.dart';
import 'data_codec.dart';
import 'json_off_main.dart';
import '../../../../l10n/l10n.dart';

/// Represents a generated export file and what the share sheet did with it.
class ExportResult {
  final String filePath;

  /// Whether the file reached an app the user chose, as far as the platform
  /// can tell: a closed share sheet is [FileDeliveryOutcome.cancelled].
  final FileDeliveryOutcome outcome;

  const ExportResult({required this.filePath, required this.outcome});
}

/// Exports application data to CSV or JSON files for sharing.
class ExportService {
  final AppDatabase _database;
  final FileDeliveryService _delivery;

  ExportService({
    required AppDatabase database,
    FileDeliveryService delivery = const FileDeliveryService(),
  }) : _database = database,
       _delivery = delivery;

  /// CSV header written by [collectCsvRows]. [ImportService.importCsv] reads
  /// the same names, so an export can always be re-imported.
  static const List<String> csvHeader = [
    'id',
    'date',
    'time',
    // false: the expense was given a date only (no time of day).
    'hasTime',
    'amount',
    'currency',
    'category',
    'categoryId',
    'budget',
    'budgetId',
    'note',
    'tags',
    'receipt',
    // outside: P5 — true: added from the tile over the lock screen.
    'addedWhileLocked',
  ];

  /// One expense per row with its category and budget resolved to names, so
  /// the file opens cleanly in a spreadsheet. Pure (no platform channels) so
  /// it can be unit tested.
  Future<List<List<Object?>>> collectCsvRows() async {
    final expenses = await (_database.select(
      _database.expenses,
    )..orderBy([(e) => OrderingTerm.desc(e.date)])).get();
    final categories = await (_database.select(_database.categories)).get();
    final budgets = await (_database.select(_database.budgets)).get();
    final categoryById = {for (final c in categories) c.id: c};
    final budgetById = {for (final b in budgets) b.id: b};

    return <List<Object?>>[
      csvHeader,
      for (final e in expenses)
        [
          e.id,
          e.date.toIso8601String(),
          e.time.toIso8601String(),
          e.hasTime,
          e.amount,
          budgetById[e.budgetId]?.currency ?? '',
          categoryById[e.categoryId]?.name ?? e.categoryId,
          e.categoryId,
          budgetById[e.budgetId]?.name ?? '',
          e.budgetId,
          e.note ?? '',
          e.tags ?? '',
          e.receiptImagePath ?? '',
          e.addedWhileLocked,
        ],
    ];
  }

  /// Collects the complete application data as a JSON-serializable map.
  /// This stays pure so it can be unit tested.
  ///
  /// Every table of data a backup carries, so Import brings all of it back.
  /// Settings (theme, currency, reminders) stay with each phone, so they
  /// are left out. Read in one transaction, as a backup is: a row written
  /// mid-export is either wholly in the file or not at all, so no purchase,
  /// payment or bill payment points at a row the file lacks.
  Future<Map<String, Object?>> collectJsonData() =>
      _database.transaction(_readJsonData);

  Future<Map<String, Object?>> _readJsonData() async {
    final expenses = await (_database.select(_database.expenses)).get();
    final categories = await (_database.select(_database.categories)).get();
    final budgets = await (_database.select(_database.budgets)).get();
    final recurringExpenses = await (_database.select(
      _database.recurringExpenses,
    )).get();
    final savingsGoals = await (_database.select(_database.savingsGoals)).get();
    final bills = await (_database.select(_database.bills)).get();
    final billPayments = await (_database.select(_database.billPayments)).get();
    final payLaterAccounts = await (_database.select(
      _database.payLaterAccounts,
    )).get();
    final payLaterEntries = await (_database.select(
      _database.payLaterEntries,
    )).get();
    final payLaterPayments = await (_database.select(
      _database.payLaterPayments,
    )).get();
    final payLaterAllocations = await (_database.select(
      _database.payLaterAllocations,
    )).get();
    final loanPeople = await _database.select(_database.loanPeople).get();
    final loans = await _database.select(_database.loans).get();
    final loanEntries = await _database.select(_database.loanEntries).get();

    return <String, Object?>{
      // Marks an export, so Restore can tell it from a backup and point to
      // Import instead.
      'type': 'monivo_export',
      'schemaVersion': _database.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'budgets': budgets.map(DataCodec.encodeBudget).toList(),
      'categories': categories.map(DataCodec.encodeCategory).toList(),
      'expenses': expenses.map(DataCodec.encodeExpense).toList(),
      'recurringExpenses': recurringExpenses
          .map(DataCodec.encodeRecurringExpense)
          .toList(),
      'savingsGoals': savingsGoals.map(DataCodec.encodeSavingsGoal).toList(),
      'bills': bills.map(DataCodec.encodeBill).toList(),
      'billPayments': billPayments.map(DataCodec.encodeBillPayment).toList(),
      // Pay later: tabs, which purchases are on them, payments, and how
      // each payment is split across purchases.
      'payLaterAccounts': payLaterAccounts
          .map(DataCodec.encodePayLaterAccount)
          .toList(),
      'payLaterEntries': payLaterEntries
          .map(DataCodec.encodePayLaterEntry)
          .toList(),
      'payLaterPayments': payLaterPayments
          .map(DataCodec.encodePayLaterPayment)
          .toList(),
      'payLaterAllocations': payLaterAllocations
          .map(DataCodec.encodePayLaterAllocation)
          .toList(),
      'loanPeople': loanPeople.map(DataCodec.encodeLoanPerson).toList(),
      'loans': loans.map(DataCodec.encodeLoan).toList(),
      'loanEntries': loanEntries.map(DataCodec.encodeLoanEntry).toList(),
    };
  }

  /// Exports expenses + categories + budget to a CSV file and opens the share
  /// sheet, anchored at [shareOrigin] on iPad.
  Future<ExportResult> exportCsv({Rect? shareOrigin}) async {
    final rows = await collectCsvRows();
    const converter = ListToCsvConverter();
    final csv = converter.convert(rows);

    final directory = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'budget_export_$timestamp.csv';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(csv);

    return _share(file, fileName, 'text/csv', 'csv', shareOrigin: shareOrigin);
  }

  /// Exports all app data (budgets, categories, expenses, bills, Pay later
  /// tabs), but not the settings, as a data file and opens the share sheet.
  ///
  /// This is an export, not a backup: Import merges it into this device's
  /// data, where Restore would replace it. It used to be named and shared
  /// as "Monivo Backup", which Restore then rejected as damaged.
  Future<ExportResult> exportJson({Rect? shareOrigin}) async {
    final data = await collectJsonData();

    final directory = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'monivo_export_$timestamp.json';
    final file = File('${directory.path}/$fileName');

    await JsonOffMain.writeIndented(file, data);

    return _share(
      file,
      fileName,
      'application/json',
      'json',
      shareOrigin: shareOrigin,
    );
  }

  /// Opens the share sheet for [file] and reports what it did: a closed
  /// sheet is not an export.
  Future<ExportResult> _share(
    File file,
    String fileName,
    String mimeType,
    String extension, {
    Rect? shareOrigin,
  }) async {
    final outcome = await _delivery.deliver(
      file: file,
      fileName: fileName,
      mimeType: mimeType,
      extension: extension,
      destination: FileDestination.share,
      shareText: L10n.current.exportShareText,
      shareOrigin: shareOrigin,
    );
    return ExportResult(filePath: file.path, outcome: outcome);
  }
}
