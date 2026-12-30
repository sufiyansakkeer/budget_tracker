import 'dart:developer' as developer;
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/database/app_database.dart';
import '../../../budget/domain/usecases/recalculate_remaining_amounts_usecase.dart';
import '../../../pay_later/domain/usecases/reconcile_tab_usecase.dart';
import '../device_only_settings.dart';
import 'data_codec.dart';
import 'file_record_rules.dart';
import 'json_off_main.dart';
import '../../../../l10n/l10n.dart';

/// Metadata captured alongside a backup.
class BackupMetadata {
  final DateTime createdAt;
  final String appVersion;
  final int schemaVersion;

  const BackupMetadata({
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
  });
}

/// What a backup holds, read before Restore replaces anything, so the
/// confirmation can say which file was picked. Also what this phone holds,
/// counted the same way, to set beside it.
class BackupSummary {
  /// When the backup was made; null when the file doesn't say (and for
  /// this phone).
  final DateTime? createdAt;
  final int budgets;
  final int expenses;
  final int bills;
  final int payLaterTabs;
  final int loans;

  /// The date of the newest expense; null with none.
  final DateTime? newestExpense;

  const BackupSummary({
    required this.createdAt,
    required this.budgets,
    required this.expenses,
    required this.bills,
    this.payLaterTabs = 0,
    this.loans = 0,
    this.newestExpense,
  });
}

/// A backup set beside this phone, before Restore replaces anything: what
/// each holds, and what this phone has that the backup doesn't, which a
/// restore would lose.
class RestorePreview {
  final BackupSummary backup;
  final BackupSummary phone;

  /// Records on this phone the backup doesn't have, by kind.
  final int lostBudgets;
  final int lostExpenses;
  final int lostBills;
  final int lostPayLaterTabs;
  final int lostLoans;

  /// When this phone's newest expense was last written; null with none. A
  /// backup made after it holds every expense on the phone.
  final DateTime? phoneLastWrite;

  const RestorePreview({
    required this.backup,
    required this.phone,
    this.lostBudgets = 0,
    this.lostExpenses = 0,
    this.lostBills = 0,
    this.lostPayLaterTabs = 0,
    this.lostLoans = 0,
    this.phoneLastWrite,
  });

  /// Whether a restore would lose anything on this phone.
  bool get losesAnything =>
      lostBudgets + lostExpenses + lostBills + lostPayLaterTabs + lostLoans > 0;
}

/// The stages of a restore, each said as it starts: the file is read and
/// checked, every table is replaced (one transaction), then the budgets'
/// figures are worked out again from the restored records.
enum RestoreStage { reading, replacing, figures }

/// The backup was made by a newer Monivo, whose data this app can't read
/// yet. The file is fine: the app is out of date.
class NewerBackupException implements Exception {
  /// The version that made the backup, when the file says.
  final String? backupVersion;

  /// This phone's version, when it can be read.
  final String? appVersion;

  const NewerBackupException({this.backupVersion, this.appVersion});

  /// "It was made with Monivo 1.1.0. This phone has 1.0.5. Update Monivo,
  /// then restore it.", or the plain sentence when a version is unknown.
  String get message {
    final made = backupVersion;
    final here = appVersion;
    if (made == null || here == null) return L10n.current.backupNewerPlain;
    return L10n.current.backupNewerVersions(made, here);
  }

  @override
  String toString() => message;
}

/// The file picked for Restore is a Monivo file, but not a backup: a data
/// export, which Import merges in rather than replacing. Its [message] is
/// written for people.
class WrongFileKindException implements Exception {
  final String message;

  const WrongFileKindException(this.message);

  @override
  String toString() => message;
}

/// Represents a validation error found during backup/restore validation.
class ValidationError {
  final String field;
  final String message;

  const ValidationError({required this.field, required this.message});

  @override
  String toString() => '$field: $message';
}

/// Handles full database backup and restore to/from a local JSON file.
///
/// Everything remains local — no cloud services.
///
/// The backup format is versioned and includes all application tables:
/// budgets, categories, expenses, settings, recurring expenses,
/// savings goals, bills, bill payments, and the four Pay later tables (tabs,
/// their purchases, payments and allocations).
///
/// Backups from before Pay later lack its keys; they restore with no tabs.
/// The format version stays at 2: a missing key reads as an empty list, and
/// an older app rejects a newer backup by its schema version, so it can never
/// restore one and silently drop the tabs.
class BackupService {
  static const int _backupFormatVersion = 2;

  /// Version string written when the platform version cannot be read (tests,
  /// or a failed platform channel). Never hard-code the real app version here;
  /// it comes from `package_info_plus` so it cannot drift from `pubspec.yaml`.
  static const String unknownAppVersion = 'unknown';

  final AppDatabase _database;
  final Future<String> Function() _appVersionResolver;

  /// Refreshes every budget's stored remaining amount after a restore,
  /// which writes expenses straight to the database.
  final RecalculateRemainingAmountsUseCase? _recalculateRemaining;

  /// Re-derives every tab's automatic allocations inside the restore's
  /// transaction, so a restore never leaves a payment half-applied.
  final ReconcileTabUseCase _reconcileTabs;

  BackupService({
    required AppDatabase database,
    required ReconcileTabUseCase reconcileTabs,
    Future<String> Function()? appVersionResolver,
    RecalculateRemainingAmountsUseCase? recalculateRemaining,
  }) : _database = database,
       _reconcileTabs = reconcileTabs,
       _appVersionResolver = appVersionResolver ?? _platformAppVersion,
       _recalculateRemaining = recalculateRemaining;

  static Future<String> _platformAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return unknownAppVersion;
    }
  }

  /// Builds the full backup payload (data + metadata) as a JSON-serializable
  /// map. This stays pure (no platform channels) so it can be unit tested.
  Future<Map<String, Object?>> buildBackupPayload() async {
    final data = await _collectData();
    final metadata = BackupMetadata(
      createdAt: DateTime.now(),
      appVersion: await _appVersionResolver(),
      schemaVersion: _database.schemaVersion,
    );
    return <String, Object?>{
      'type': 'monivo_backup',
      'backupFormatVersion': _backupFormatVersion,
      'metadata': {
        'createdAt': metadata.createdAt.toIso8601String(),
        'appVersion': metadata.appVersion,
        'schemaVersion': metadata.schemaVersion,
      },
      'data': data,
    };
  }

  /// Writes a full database backup to a temporary file and returns its
  /// path. The file still has to be delivered (saved or shared) to be of any
  /// use: the app's own storage is invisible to the user and to the system
  /// file picker Restore opens, and goes with an uninstall.
  Future<String> createBackup() async {
    final payload = await buildBackupPayload();
    final metadata = payload['metadata'] as Map<String, Object?>;
    final createdAt =
        DateTime.tryParse(metadata['createdAt']?.toString() ?? '') ??
        DateTime.now();

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/${backupFileName(createdAt)}');

    await JsonOffMain.writeIndented(file, payload);
    return file.path;
  }

  /// "monivo-backup-2026-10-10-1430.json": sorts by date in a folder and
  /// says what it is.
  static String backupFileName(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'monivo-backup-${at.year}-${two(at.month)}-${two(at.day)}-'
        '${two(at.hour)}${two(at.minute)}.json';
  }

  /// Whether [payload] is a Monivo data export rather than a backup: marked
  /// `monivo_export`, or (older exports) top-level records with no type.
  static bool isExport(Map<String, Object?> payload) =>
      payload['type'] == 'monivo_export' ||
      (payload['type'] == null &&
          payload['data'] == null &&
          payload['exportedAt'] != null &&
          (payload['expenses'] is List || payload['budgets'] is List));

  /// Validates a backup file without applying it. Returns a list of
  /// validation errors (empty if the backup is valid).
  Future<List<ValidationError>> validateBackup(String path) async {
    final (payload, errors) = await _read(path);
    return payload == null ? errors : _validatePayload(payload);
  }

  /// The file at [path] decoded once, off the UI isolate, or why it
  /// couldn't be: missing, not JSON, or not a JSON object.
  Future<(Map<String, Object?>?, List<ValidationError>)> _read(
    String path,
  ) async {
    if (!await File(path).exists()) {
      return (
        null,
        const [
          ValidationError(field: 'file', message: 'Backup file not found.'),
        ],
      );
    }
    final Object? decoded;
    try {
      decoded = await JsonOffMain.decodeFile(path);
    } on FormatException catch (e) {
      return (
        null,
        [
          ValidationError(
            field: 'format',
            message: 'Corrupted backup file: $e',
          ),
        ],
      );
    }
    if (decoded is! Map<String, Object?>) {
      return (
        null,
        const [
          ValidationError(field: 'format', message: 'Invalid backup format.'),
        ],
      );
    }
    return (decoded, const <ValidationError>[]);
  }

  /// What is wrong with a decoded backup; empty when it can be restored.
  List<ValidationError> _validatePayload(Map<String, Object?> payload) {
    final errors = <ValidationError>[];

    if (payload['type'] != 'monivo_backup') {
      errors.add(
        const ValidationError(
          field: 'type',
          message: 'Not a valid Monivo backup.',
        ),
      );
    }

    final meta = payload['metadata'];
    if (meta is! Map<String, Object?>) {
      errors.add(
        const ValidationError(
          field: 'metadata',
          message: 'Backup metadata missing.',
        ),
      );
    } else {
      final schemaVersion = (meta['schemaVersion'] as num?)?.toInt() ?? 0;
      if (schemaVersion > _database.schemaVersion) {
        errors.add(
          ValidationError(
            field: 'schemaVersion',
            message:
                'Backup schema v$schemaVersion is newer than supported '
                'v${_database.schemaVersion}.',
          ),
        );
      }
    }

    final data = payload['data'];
    if (data is! Map<String, Object?>) {
      errors.add(
        const ValidationError(field: 'data', message: 'Backup data missing.'),
      );
    } else {
      // Validate individual records
      _validateBudgetRecords(data, errors);
      _validateExpenseRecords(data, errors);
      _validateCategoryRecords(data, errors);
      _validateBillRecords(data, errors);
      _validatePayLaterRecords(data, errors);
      errors.addAll([
        for (final (field, message) in FileRecordRules.loans(data))
          ValidationError(field: field, message: message),
      ]);
    }

    return errors;
  }

  /// Restores the database from a backup file at [path].
  ///
  /// Validates the payload and schema before applying. Returns the metadata
  /// that was restored. [onStage] hears each [RestoreStage] as it starts.
  Future<BackupMetadata> restore(
    String path, {
    void Function(RestoreStage stage)? onStage,
  }) async {
    onStage?.call(RestoreStage.reading);
    final payload = await _validatedPayload(path);
    final meta = payload['metadata'] as Map<String, Object?>;
    final data = payload['data'] as Map<String, Object?>;

    developer.log(
      '[Database] Starting restore from backup (schema v'
      '${meta['schemaVersion']})',
      name: 'Database',
    );

    onStage?.call(RestoreStage.replacing);
    await _replaceAll(data);

    onStage?.call(RestoreStage.figures);
    // The backup's stored remaining amounts may not match its expenses (an
    // older import, or a file edited by hand). The data is committed, so a
    // failure here is logged, not thrown.
    try {
      await _recalculateRemaining?.call();
    } catch (error, stackTrace) {
      developer.log(
        '[Database] Could not refresh budgets\' remaining amounts',
        name: 'Database',
        error: error,
        stackTrace: stackTrace,
      );
    }

    developer.log(
      '[Database] Restore completed successfully',
      name: 'Database',
    );

    return BackupMetadata(
      createdAt:
          DateTime.tryParse(meta['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      appVersion: meta['appVersion']?.toString() ?? 'unknown',
      schemaVersion: (meta['schemaVersion'] as num?)?.toInt() ?? 0,
    );
  }

  /// What the backup at [path] holds, read without writing anything. Throws
  /// as [restore] does for an export or a file that fails validation, so
  /// Restore can refuse it before asking to replace the data.
  Future<BackupSummary> readSummary(String path) async =>
      _summaryOf(await _validatedPayload(path));

  BackupSummary _summaryOf(Map<String, Object?> payload) {
    final meta = payload['metadata'] as Map<String, Object?>;
    final data = payload['data'] as Map<String, Object?>;
    int count(String key) => switch (data[key]) {
      final List<Object?> rows => rows.length,
      _ => 0,
    };
    DateTime? newest;
    for (final row in (data['expenses'] as List?) ?? const []) {
      final date = row is Map ? DateTime.tryParse('${row['date']}') : null;
      if (date != null && (newest == null || date.isAfter(newest))) {
        newest = date;
      }
    }
    return BackupSummary(
      createdAt: DateTime.tryParse(meta['createdAt']?.toString() ?? ''),
      budgets: count('budgets'),
      expenses: count('expenses'),
      bills: count('bills'),
      payLaterTabs: count('payLaterAccounts'),
      loans: count('loans'),
      newestExpense: newest,
    );
  }

  /// The backup at [path] beside this phone, read without writing anything.
  /// Throws as [readSummary] does.
  Future<RestorePreview> preview(String path) async {
    final payload = await _validatedPayload(path);
    final backup = _summaryOf(payload);
    final data = payload['data'] as Map<String, Object?>;
    Set<String> fileIds(String key) => {
      for (final row in (data[key] as List?) ?? const [])
        if (row is Map && row['id'] is String) row['id'] as String,
    };

    final budgets = await _database.select(_database.budgets).get();
    final expenses = await _database.select(_database.expenses).get();
    final bills = await _database.select(_database.bills).get();
    final tabs = await _database.select(_database.payLaterAccounts).get();
    final loans = await _database.select(_database.loans).get();
    int lost(Iterable<String> ids, String key) {
      final inFile = fileIds(key);
      return ids.where((id) => !inFile.contains(id)).length;
    }

    DateTime? newest;
    DateTime? lastWrite;
    for (final e in expenses) {
      if (newest == null || e.date.isAfter(newest)) newest = e.date;
      if (lastWrite == null || e.updatedAt.isAfter(lastWrite)) {
        lastWrite = e.updatedAt;
      }
    }
    return RestorePreview(
      backup: backup,
      phone: BackupSummary(
        createdAt: null,
        budgets: budgets.length,
        expenses: expenses.length,
        bills: bills.length,
        payLaterTabs: tabs.length,
        loans: loans.length,
        newestExpense: newest,
      ),
      lostBudgets: lost(budgets.map((b) => b.id), 'budgets'),
      lostExpenses: lost(expenses.map((e) => e.id), 'expenses'),
      lostBills: lost(bills.map((b) => b.id), 'bills'),
      lostPayLaterTabs: lost(tabs.map((t) => t.id), 'payLaterAccounts'),
      lostLoans: lost(loans.map((l) => l.id), 'loans'),
      phoneLastWrite: lastWrite,
    );
  }

  /// What this phone holds now, counted as [preview] counts it: after a
  /// restore, the restored tables, so the ending shows counted figures
  /// rather than what the file said.
  Future<BackupSummary> phoneSummary() async {
    final budgets = await _database.select(_database.budgets).get();
    final expenses = await _database.select(_database.expenses).get();
    final bills = await _database.select(_database.bills).get();
    final tabs = await _database.select(_database.payLaterAccounts).get();
    final loans = await _database.select(_database.loans).get();
    DateTime? newest;
    for (final e in expenses) {
      if (newest == null || e.date.isAfter(newest)) newest = e.date;
    }
    return BackupSummary(
      createdAt: null,
      budgets: budgets.length,
      expenses: expenses.length,
      bills: bills.length,
      payLaterTabs: tabs.length,
      loans: loans.length,
      newestExpense: newest,
    );
  }

  /// The decoded payload at [path] once it is known to be a valid backup.
  /// The file is read and decoded once, off the UI isolate.
  ///
  /// Throws [WrongFileKindException] when [path] holds a Monivo export, so
  /// Restore can say which action to use instead of calling it damaged,
  /// [NewerBackupException] when a newer Monivo made it, and
  /// [FormatException] when it fails validation.
  Future<Map<String, Object?>> _validatedPayload(String path) async {
    final (payload, readErrors) = await _read(path);
    if (payload != null && isExport(payload)) {
      throw WrongFileKindException(L10n.current.backupIsExport);
    }
    final meta = payload?['metadata'];
    if (payload?['type'] == 'monivo_backup' &&
        meta is Map<String, Object?> &&
        ((meta['schemaVersion'] as num?)?.toInt() ?? 0) >
            _database.schemaVersion) {
      final made = meta['appVersion']?.toString();
      final here = await _appVersionResolver();
      throw NewerBackupException(
        backupVersion: made == null || made == unknownAppVersion ? null : made,
        appVersion: here == unknownAppVersion ? null : here,
      );
    }
    final errors = payload == null ? readErrors : _validatePayload(payload);
    if (errors.isNotEmpty) {
      throw FormatException(
        'Backup validation failed:\n${errors.map((e) => '• ${e.message}').join('\n')}',
      );
    }
    return payload!;
  }

  /// Validates budget records in the backup data.
  void _validateBudgetRecords(
    Map<String, Object?> data,
    List<ValidationError> errors,
  ) {
    final budgets = (data['budgets'] as List?) ?? [];
    for (var i = 0; i < budgets.length; i++) {
      final item = budgets[i];
      if (item is! Map) {
        errors.add(
          ValidationError(
            field: 'budgets[$i]',
            message: 'Invalid budget record format.',
          ),
        );
        continue;
      }
      if (item['id'] == null || (item['id'] as String).isEmpty) {
        errors.add(
          ValidationError(
            field: 'budgets[$i].id',
            message: 'Budget record missing id.',
          ),
        );
      }
      if (FileRecordRules.budgetAmount(item['monthlyAmount']) != null) {
        errors.add(
          ValidationError(
            field: 'budgets[$i].monthlyAmount',
            message: 'Budget has invalid amount: ${item['monthlyAmount']}.',
          ),
        );
      }
      final start = DateTime.tryParse('${item['startDate']}');
      final end = DateTime.tryParse('${item['endDate']}');
      if (start != null &&
          end != null &&
          FileRecordRules.period(start, end) != null) {
        errors.add(
          ValidationError(
            field: 'budgets[$i].endDate',
            message: 'Budget ends before it starts.',
          ),
        );
      }
      for (final key in const ['reservedAmount', 'savingsTarget']) {
        if (item[key] != null && item[key] is! num) {
          errors.add(
            ValidationError(
              field: 'budgets[$i].$key',
              message: 'Budget has invalid $key: ${item[key]}.',
            ),
          );
        }
      }
    }
  }

  /// Validates expense records in the backup data.
  void _validateExpenseRecords(
    Map<String, Object?> data,
    List<ValidationError> errors,
  ) {
    // A restore replaces every budget, so an expense's currency is its
    // budget's in this backup.
    final currencyByBudget = {
      for (final b in (data['budgets'] as List?) ?? const [])
        if (b is Map && b['id'] is String && b['currency'] is String)
          b['id'] as String: b['currency'] as String,
    };
    final expenses = (data['expenses'] as List?) ?? [];
    for (var i = 0; i < expenses.length; i++) {
      final item = expenses[i];
      if (item is! Map) {
        errors.add(
          ValidationError(
            field: 'expenses[$i]',
            message: 'Invalid expense record format.',
          ),
        );
        continue;
      }
      if (item['id'] == null || (item['id'] as String).isEmpty) {
        errors.add(
          ValidationError(
            field: 'expenses[$i].id',
            message: 'Expense record missing id.',
          ),
        );
      }
      if (FileRecordRules.amount(
            item['amount'],
            currency: currencyByBudget[item['budgetId']],
          ) !=
          null) {
        errors.add(
          ValidationError(
            field: 'expenses[$i].amount',
            message: 'Expense has invalid amount: ${item['amount']}.',
          ),
        );
      }
      if (item['date'] != null) {
        final date = DateTime.tryParse(item['date'].toString());
        if (date == null || FileRecordRules.date(date) != null) {
          errors.add(
            ValidationError(
              field: 'expenses[$i].date',
              message: 'Expense has invalid date: ${item['date']}.',
            ),
          );
        }
      }
      if (item['billId'] != null && item['billId'] is! String) {
        errors.add(
          ValidationError(
            field: 'expenses[$i].billId',
            message: 'Expense has invalid billId: ${item['billId']}.',
          ),
        );
      }
    }
  }

  /// Validates category records in the backup data.
  void _validateCategoryRecords(
    Map<String, Object?> data,
    List<ValidationError> errors,
  ) {
    final categories = (data['categories'] as List?) ?? [];
    for (var i = 0; i < categories.length; i++) {
      final item = categories[i];
      if (item is! Map) {
        errors.add(
          ValidationError(
            field: 'categories[$i]',
            message: 'Invalid category record format.',
          ),
        );
        continue;
      }
      if (item['id'] == null || (item['id'] as String).isEmpty) {
        errors.add(
          ValidationError(
            field: 'categories[$i].id',
            message: 'Category record missing id.',
          ),
        );
      }
    }
  }

  /// Validates bill records in the backup data.
  void _validateBillRecords(
    Map<String, Object?> data,
    List<ValidationError> errors,
  ) {
    final bills = (data['bills'] as List?) ?? [];
    for (var i = 0; i < bills.length; i++) {
      final item = bills[i];
      if (item is! Map) {
        errors.add(
          ValidationError(
            field: 'bills[$i]',
            message: 'Invalid bill record format.',
          ),
        );
        continue;
      }
      if (item['id'] == null || (item['id'] as String).isEmpty) {
        errors.add(
          ValidationError(
            field: 'bills[$i].id',
            message: 'Bill record missing id.',
          ),
        );
      }
      final currency = item['currency'];
      if (FileRecordRules.amount(
            item['amount'],
            currency: currency is String ? currency : null,
          ) !=
          null) {
        errors.add(
          ValidationError(
            field: 'bills[$i].amount',
            message: 'Bill has invalid amount: ${item['amount']}.',
          ),
        );
      }
      if (item['budgetId'] != null && item['budgetId'] is! String) {
        errors.add(
          ValidationError(
            field: 'bills[$i].budgetId',
            message: 'Bill has invalid budgetId: ${item['budgetId']}.',
          ),
        );
      }
    }
  }

  /// Validates Pay later payment and allocation amounts: a negative or zero
  /// payment would show as credit the user never had. Allocations are
  /// worked out by the app, so they get any currency's decimals.
  void _validatePayLaterRecords(
    Map<String, Object?> data,
    List<ValidationError> errors,
  ) {
    for (final table in const ['payLaterPayments', 'payLaterAllocations']) {
      final rows = (data[table] as List?) ?? const [];
      for (var i = 0; i < rows.length; i++) {
        final item = rows[i];
        if (item is! Map || FileRecordRules.amount(item['amount']) != null) {
          errors.add(
            ValidationError(
              field: '$table[$i].amount',
              message:
                  'Pay later record has invalid amount: '
                  '${item is Map ? item['amount'] : item}.',
            ),
          );
        }
      }
    }
  }

  /// Every table, read in one transaction: a write landing mid-backup
  /// (e.g. the start-up reconcile) is either wholly in the file or not at
  /// all, so no row points at one the file lacks and the file restores.
  Future<Map<String, Object?>> _collectData() =>
      _database.transaction(_readAllTables);

  Future<Map<String, Object?>> _readAllTables() async {
    final expenses = await (_database.select(_database.expenses)).get();
    final categories = await (_database.select(_database.categories)).get();
    final budgets = await (_database.select(_database.budgets)).get();
    final settings = await (_database.select(_database.settings)).get();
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
      'budgets': budgets.map(DataCodec.encodeBudget).toList(),
      'categories': categories.map(DataCodec.encodeCategory).toList(),
      'expenses': expenses.map(DataCodec.encodeExpense).toList(),
      'settings': {
        for (final s in settings)
          if (!DeviceOnlySettings.keys.contains(s.key)) s.key: s.value,
      },
      'recurringExpenses': recurringExpenses
          .map(DataCodec.encodeRecurringExpense)
          .toList(),
      'savingsGoals': savingsGoals.map(DataCodec.encodeSavingsGoal).toList(),
      'bills': bills.map(DataCodec.encodeBill).toList(),
      'billPayments': billPayments.map(DataCodec.encodeBillPayment).toList(),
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

  /// Replaces all table contents with the data from a backup payload, then
  /// reconciles every tab. The operation is atomic — either all tables are
  /// updated and reconciled, or none.
  Future<void> _replaceAll(Map<String, Object?> data) async {
    await _database.transaction(() async {
      final deviceOnly = await (_database.select(
        _database.settings,
      )..where((s) => s.key.isIn(DeviceOnlySettings.keys))).get();

      // Clear in dependency order (children before parents). Pay later rows
      // go first: entries point at expenses, and nothing cascades to tabs.
      await (_database.delete(_database.loanEntries)).go();
      await (_database.delete(_database.loans)).go();
      await (_database.delete(_database.loanPeople)).go();
      await (_database.delete(_database.payLaterAllocations)).go();
      await (_database.delete(_database.payLaterPayments)).go();
      await (_database.delete(_database.payLaterEntries)).go();
      await (_database.delete(_database.payLaterAccounts)).go();
      await (_database.delete(_database.billPayments)).go();
      await (_database.delete(_database.expenses)).go();
      await (_database.delete(_database.bills)).go();
      await (_database.delete(_database.recurringExpenses)).go();
      await (_database.delete(_database.savingsGoals)).go();
      await (_database.delete(_database.categories)).go();
      await (_database.delete(_database.budgets)).go();
      await (_database.delete(_database.settings)).go();

      List<Map> records(String key) => [
        for (final item in (data[key] as List?) ?? const []) item as Map,
      ];

      final budgets = records('budgets');
      // Bills may only link to a budget this backup restores: with foreign
      // keys on, one dangling link would roll back the whole restore.
      final restoredBudgetIds = {for (final map in budgets) map['id']};
      for (final map in budgets) {
        await _database
            .into(_database.budgets)
            .insert(DataCodec.decodeBudget(map));
      }
      for (final map in records('categories')) {
        await _database
            .into(_database.categories)
            .insert(DataCodec.decodeCategory(map));
      }
      for (final map in records('expenses')) {
        await _database
            .into(_database.expenses)
            .insert(
              DataCodec.decodeExpense(
                map,
                budgetId: (map['budgetId'] as String?) ?? '',
              ),
            );
      }

      final settings = (data['settings'] as Map?) ?? const {};
      for (final entry in settings.entries) {
        if (DeviceOnlySettings.keys.contains(entry.key)) continue;
        await _database
            .into(_database.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: entry.key as String,
                value: entry.value.toString(),
              ),
            );
      }
      // The device's own lock choice survives the restore unchanged.
      for (final row in deviceOnly) {
        await _database.into(_database.settings).insert(row);
      }

      for (final map in records('recurringExpenses')) {
        await _database
            .into(_database.recurringExpenses)
            .insert(DataCodec.decodeRecurringExpense(map));
      }
      for (final map in records('savingsGoals')) {
        await _database
            .into(_database.savingsGoals)
            .insert(DataCodec.decodeSavingsGoal(map));
      }
      for (final map in records('bills')) {
        await _database
            .into(_database.bills)
            .insert(
              DataCodec.decodeBill(
                map,
                budgetId: restoredBudgetIds.contains(map['budgetId'])
                    ? map['budgetId'] as String
                    : null,
              ),
            );
      }
      for (final map in records('billPayments')) {
        await _database
            .into(_database.billPayments)
            .insert(DataCodec.decodeBillPayment(map));
      }

      // Pay later, parents first and after the expenses its entries point
      // at. A backup from before Pay later has none of these keys.
      for (final map in records('payLaterAccounts')) {
        await _database
            .into(_database.payLaterAccounts)
            .insert(DataCodec.decodePayLaterAccount(map));
      }
      for (final map in records('payLaterEntries')) {
        await _database
            .into(_database.payLaterEntries)
            .insert(DataCodec.decodePayLaterEntry(map));
      }
      for (final map in records('payLaterPayments')) {
        await _database
            .into(_database.payLaterPayments)
            .insert(DataCodec.decodePayLaterPayment(map));
      }
      for (final map in records('payLaterAllocations')) {
        await _database
            .into(_database.payLaterAllocations)
            .insert(DataCodec.decodePayLaterAllocation(map));
      }

      // Loans, parents first and after the budgets they point at. A backup
      // from before loans has none of these keys.
      final budgetCurrency = {
        for (final map in budgets) map['id']: map['currency'],
      };
      final loanCurrency = {
        for (final map in records('loans')) map['id']: map['currency'],
      };
      // A link to a budget the file lacks, or in another currency, is
      // dropped: the loan stays, "not from a budget".
      String? linked(Object? id, Object? currency) =>
          id is String && budgetCurrency[id] == currency ? id : null;
      for (final map in records('loanPeople')) {
        await _database
            .into(_database.loanPeople)
            .insert(DataCodec.decodeLoanPerson(map));
      }
      for (final map in records('loans')) {
        await _database
            .into(_database.loans)
            .insert(
              DataCodec.decodeLoan(
                map,
                setAsideBudgetId: linked(
                  map['setAsideBudgetId'],
                  map['currency'],
                ),
              ),
            );
      }
      for (final map in records('loanEntries')) {
        await _database
            .into(_database.loanEntries)
            .insert(
              DataCodec.decodeLoanEntry(
                map,
                budgetId: linked(map['budgetId'], loanCurrency[map['loanId']]),
              ),
            );
      }

      // A backup written before schema 12 can hold yen with sen: they move
      // to whole yen as the upgrade moved this device's (whole ones stay).
      await _database.moveToWholeUnits();

      // Re-derive the automatic allocations from what was restored (a file
      // edited by hand, or written mid-change). Its own transaction nests
      // here as a savepoint, so a failure rolls the whole restore back.
      await _reconcileTabs.all();
    });
  }
}
