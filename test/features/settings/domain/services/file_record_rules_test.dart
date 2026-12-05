import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/pay_later/data/datasource/pay_later_local_datasource_impl.dart';
import 'package:monivo/features/pay_later/data/repository/pay_later_repository_impl.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/domain/services/data_codec.dart';
import 'package:monivo/features/settings/domain/services/import_service.dart';

import '../../../../helpers/in_memory_database.dart';
import '../../../../helpers/pay_later_fixtures.dart';

/// SEC-08: import and restore accept only what the app's own forms would
/// have saved: an amount below the limit and no finer than the currency's
/// unit, a date no later than tomorrow, a budget that ends after it starts.
void main() {
  late AppDatabase database;
  late Directory dir;

  setUp(() async {
    database = await createInMemoryDatabase();
    dir = Directory.systemTemp.createTempSync('file_record_rules_');
  });

  tearDown(() async {
    await database.close();
    dir.deleteSync(recursive: true);
  });

  Future<String> write(String name, String contents) async {
    final file = File('${dir.path}/$name');
    await file.writeAsString(contents);
    return file.path;
  }

  Map<String, Object?> budget({
    String id = 'b1',
    String currency = 'INR',
    DateTime? start,
    DateTime? end,
  }) => {
    'id': id,
    'name': 'Personal',
    'monthlyAmount': 5000,
    'remainingAmount': 5000,
    'currency': currency,
    'startDate': (start ?? DateTime(2024, 1, 1)).toIso8601String(),
    'endDate': (end ?? DateTime(2024, 1, 31)).toIso8601String(),
    'isArchived': false,
    'createdAt': DateTime(2024, 1, 1).toIso8601String(),
    'updatedAt': DateTime(2024, 1, 1).toIso8601String(),
  };

  Map<String, Object?> expense({
    String id = 'e1',
    String budgetId = 'b1',
    Object amount = 100,
    DateTime? date,
  }) {
    final day = (date ?? DateTime(2024, 1, 10)).toIso8601String();
    return {
      'id': id,
      'budgetId': budgetId,
      'amount': amount,
      'categoryId': 'food',
      'note': null,
      'date': day,
      'time': day,
      'createdAt': day,
      'updatedAt': day,
    };
  }

  Future<int> expenseCount() async =>
      (await database.select(database.expenses).get()).length;

  group('CSV import', () {
    late ImportService importer;
    setUp(
      () => importer = ImportService(
        database: database,
        reconcileTabs: reconcileTabsOn(database),
      ),
    );

    test('skips amounts the forms refuse', () async {
      final path = await write(
        'amounts.csv',
        'amount,categoryId,note,date,currency\n'
            '100,food,fine,2024-01-10,INR\n'
            '1e300,food,huge,2024-01-10,INR\n'
            '1000000000000,food,at the limit,2024-01-10,INR\n'
            '0.001,food,below one paisa,2024-01-10,INR\n'
            '15e-4,food,exponent,2024-01-10,INR\n',
      );

      final report = await importer.importCsv(path);

      expect(report.imported, 1);
      expect(report.unreadable, 4);
      expect(await expenseCount(), 1);
    });

    test('keeps a three-decimal amount in a three-decimal currency', () async {
      final path = await write(
        'omr.csv',
        'amount,categoryId,note,date,currency\n'
            '7.125,food,,2024-01-10,OMR\n',
      );

      final report = await importer.importCsv(path);

      expect(report.imported, 1);
      final row = await database.select(database.expenses).getSingle();
      expect(row.amount, 7.125);
    });

    test('skips a row dated after tomorrow', () async {
      final path = await write(
        'future.csv',
        'amount,categoryId,note,date,currency\n'
            '100,food,,2024-01-10,INR\n'
            '100,food,,2099-01-01,INR\n',
      );

      final report = await importer.importCsv(path);

      expect(report.imported, 1);
      expect(report.unreadable, 1);
    });

    test('says how many rows fall outside every budget period', () async {
      await database
          .into(database.budgets)
          .insert(DataCodec.decodeBudget(budget()));
      final path = await write(
        'period.csv',
        'amount,categoryId,note,date,currency\n'
            '100,food,,2024-01-10,INR\n'
            '100,food,,2023-06-01,INR\n',
      );

      final report = await importer.importCsv(path);

      expect(report.imported, 2);
      expect(report.outsidePeriod, 1);
    });
  });

  group('JSON import', () {
    late ImportService importer;
    setUp(
      () => importer = ImportService(
        database: database,
        reconcileTabs: reconcileTabsOn(database),
      ),
    );

    Future<String> file(Map<String, Object?> data) =>
        write('data.json', jsonEncode(data));

    for (final (name, amount) in [
      ('too large', 1e300),
      ('at the limit', 1e12),
      ('finer than the currency', 0.001),
    ]) {
      test('rejects an expense amount $name, writing nothing', () async {
        final path = await file({
          'budgets': [budget()],
          'expenses': [expense(amount: amount)],
        });

        await expectLater(importer.importJson(path), throwsFormatException);
        expect(await expenseCount(), 0);
        expect(await database.select(database.budgets).get(), isEmpty);
      });
    }

    test('accepts a three-decimal amount in a three-decimal budget', () async {
      final path = await file({
        'budgets': [budget(currency: 'OMR')],
        'expenses': [expense(amount: 7.125)],
      });

      await importer.importJson(path);

      expect(await expenseCount(), 1);
    });

    test('rejects an expense dated after tomorrow', () async {
      final path = await file({
        'budgets': [budget()],
        'expenses': [expense(date: DateTime(2099, 1, 1))],
      });

      await expectLater(importer.importJson(path), throwsFormatException);
      expect(await expenseCount(), 0);
    });

    test('rejects a budget that ends before it starts', () async {
      final path = await file({
        'budgets': [
          budget(start: DateTime(2024, 2, 1), end: DateTime(2024, 1, 1)),
        ],
        'expenses': <Object?>[],
      });

      await expectLater(importer.importJson(path), throwsFormatException);
      expect(await database.select(database.budgets).get(), isEmpty);
    });
  });

  group('Restore', () {
    late BackupService backups;
    setUp(
      () => backups = BackupService(
        database: database,
        reconcileTabs: reconcileTabsOn(database),
      ),
    );

    /// A backup the app itself made: budget b1 (OMR), a 7.125 expense,
    /// tab t1 with purchase e1 (5) paid by p1 (5), and a bill.
    Future<Map<String, Object?>> realBackup() async {
      await seedPayLaterBudget(database);
      final payLater = PayLaterRepositoryImpl(
        localDataSource: PayLaterLocalDataSourceImpl(database: database),
      );
      await payLater.createTab(payLaterTab('t1'));
      await addPayLaterExpense(database, payLaterExpense('e1'));
      await payLater.linkExpense(expenseId: 'e1', tabId: 't1');
      await addPayLaterExpense(database, payLaterExpense('e2', amount: 7.125));
      await payLater.createPayment(
        TabPayment(
          id: 'p1',
          tabId: 't1',
          amount: 5,
          paidDate: DateTime(2026, 11, 2),
          createdAt: payLaterStamp,
          updatedAt: payLaterStamp,
        ),
      );
      await reconcileTabsOn(database).all();
      await database
          .into(database.bills)
          .insert(
            BillsCompanion.insert(
              id: 'bill1',
              title: 'Rent',
              amount: 200,
              currency: 'OMR',
              category: 'rent',
              dueDate: DateTime(2026, 11, 20),
            ),
          );
      final payload = await backups.buildBackupPayload();
      // Round-trip through JSON, as the file does.
      return jsonDecode(jsonEncode(payload)) as Map<String, Object?>;
    }

    Map<String, Object?> data(Map<String, Object?> payload) =>
        payload['data'] as Map<String, Object?>;

    Map<String, Object?> first(Map<String, Object?> payload, String table) =>
        (data(payload)[table] as List).first as Map<String, Object?>;

    Map<String, Object?> byId(
      Map<String, Object?> payload,
      String table,
      String id,
    ) => (data(payload)[table] as List).cast<Map<String, Object?>>().firstWhere(
      (row) => row['id'] == id,
    );

    Future<String> file(Map<String, Object?> payload) =>
        write('backup.json', jsonEncode(payload));

    test('restores a backup the app made', () async {
      final payload = await realBackup();

      await backups.restore(await file(payload));

      expect(await expenseCount(), 2);
    });

    for (final (name, amount) in [
      ('too large', 1e300),
      ('finer than the currency', 0.0001),
    ]) {
      test('rejects an expense amount $name', () async {
        final payload = await realBackup();
        byId(payload, 'expenses', 'e2')['amount'] = amount;

        await expectLater(
          backups.restore(await file(payload)),
          throwsFormatException,
        );
      });
    }

    test('rejects an expense dated after tomorrow', () async {
      final payload = await realBackup();
      byId(payload, 'expenses', 'e2')['date'] = DateTime(
        2099,
        1,
        1,
      ).toIso8601String();

      await expectLater(
        backups.restore(await file(payload)),
        throwsFormatException,
      );
    });

    test('rejects a budget that ends before it starts', () async {
      final payload = await realBackup();
      first(payload, 'budgets')['endDate'] = DateTime(
        2026,
        10,
        1,
      ).toIso8601String();

      await expectLater(
        backups.restore(await file(payload)),
        throwsFormatException,
      );
    });

    test('rejects a bill amount that is too large', () async {
      final payload = await realBackup();
      first(payload, 'bills')['amount'] = 1e300;

      await expectLater(
        backups.restore(await file(payload)),
        throwsFormatException,
      );
    });

    test('rejects a negative Pay later payment', () async {
      final payload = await realBackup();
      first(payload, 'payLaterPayments')['amount'] = -5;

      await expectLater(
        backups.restore(await file(payload)),
        throwsFormatException,
      );
    });

    test('rejects a Pay later allocation that is not positive', () async {
      final payload = await realBackup();
      first(payload, 'payLaterAllocations')['amount'] = 0;

      await expectLater(
        backups.restore(await file(payload)),
        throwsFormatException,
      );
    });
  });
}
