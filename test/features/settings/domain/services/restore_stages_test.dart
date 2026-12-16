import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/domain/usecases/restore_data_usecase.dart';

import '../../../../helpers/in_memory_database.dart';
import '../../../../helpers/pay_later_fixtures.dart';

/// The restore sheet shows each stage as it starts and, once written, the
/// phone's records counted again (never the file's promise).
void main() {
  late AppDatabase database;
  late BackupService backupService;
  late Directory dir;

  setUp(() async {
    database = await createInMemoryDatabase();
    backupService = BackupService(
      database: database,
      reconcileTabs: reconcileTabsOn(database),
    );
    dir = Directory.systemTemp.createTempSync('restore_stages_');
  });

  tearDown(() async {
    await database.close();
    dir.deleteSync(recursive: true);
  });

  Future<String> backupWithOneBudget() async {
    final file = File('${dir.path}/backup.json');
    await file.writeAsString(
      jsonEncode({
        'type': 'monivo_backup',
        'metadata': {
          'schemaVersion': 2,
          'appVersion': '1.0.0',
          'createdAt': DateTime(2026, 12, 9, 13, 30).toIso8601String(),
        },
        'data': {
          'budgets': [
            {
              'id': 'december',
              'name': 'December',
              'monthlyAmount': 30000,
              'remainingAmount': 30000,
              'currency': 'INR',
              'startDate': DateTime(2026, 12, 1).toIso8601String(),
              'endDate': DateTime(2026, 12, 30).toIso8601String(),
              'isArchived': false,
              'createdAt': DateTime(2026, 12, 1).toIso8601String(),
              'updatedAt': DateTime(2026, 12, 1).toIso8601String(),
            },
          ],
          'categories': <Object?>[],
          'expenses': <Object?>[],
          'settings': <String, Object?>{},
        },
      }),
    );
    return file.path;
  }

  test('a restore says each stage as it starts, in order', () async {
    final heard = <RestoreStage>[];
    await backupService.restore(
      await backupWithOneBudget(),
      onStage: heard.add,
    );
    expect(heard, [
      RestoreStage.reading,
      RestoreStage.replacing,
      RestoreStage.figures,
    ]);
  });

  test(
    'an unreadable file stops at reading, before anything is written',
    () async {
      final file = File('${dir.path}/corrupt.json');
      await file.writeAsString('not valid json {');
      final heard = <RestoreStage>[];
      await expectLater(
        backupService.restore(file.path, onStage: heard.add),
        throwsFormatException,
      );
      expect(heard, [RestoreStage.reading]);
    },
  );

  test('the use case counts the phone again after the write', () async {
    final useCase = RestoreDataUseCase(backupService: backupService);
    final heard = <RestoreStage>[];
    final result = await useCase.restoreInStages(
      await backupWithOneBudget(),
      onStage: heard.add,
    );
    expect(heard.last, RestoreStage.figures);
    final data = (result as SettingsSuccess<RestoredData>).data;
    expect(data.phone?.budgets, 1);
    expect(data.phone?.expenses, 0);
    expect(data.backup.createdAt, DateTime(2026, 12, 9, 13, 30));
  });

  test('a failed restore is an error, with the stage it stopped at', () async {
    final useCase = RestoreDataUseCase(backupService: backupService);
    final file = File('${dir.path}/corrupt.json');
    await file.writeAsString('{');
    final heard = <RestoreStage>[];
    final result = await useCase.restoreInStages(file.path, onStage: heard.add);
    expect(result, isA<SettingsError<RestoredData>>());
    expect(heard, [RestoreStage.reading]);
  });
}
