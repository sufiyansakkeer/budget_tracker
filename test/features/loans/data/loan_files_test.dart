import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/usecases/recalculate_remaining_amounts_usecase.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/domain/services/export_service.dart';
import 'package:monivo/features/settings/domain/services/import_service.dart';

import '../../../helpers/in_memory_database.dart';
import '../../../helpers/pay_later_fixtures.dart';
import '../loans_harness.dart';

/// Loans through a backup and restore, and a JSON export and import.
void main() {
  late LoansHarness h;
  late AppDatabase target;
  late Directory temp;

  setUp(() async {
    h = await LoansHarness.open();
    target = await createInMemoryDatabase();
    temp = Directory.systemTemp.createTempSync('monivo_loans_');
    await h.ok(
      h.manage.create(
        h.draft(contact: '98 765', due: DateTime(2026, 8, 20), note: 'Bike'),
      ),
    );
    await h.pay(3000);
    await h.borrow(500, id: 'l2', due: DateTime(2026, 8, 25), setAside: 'aug');
    await h.ok(h.manage.create(h.draft(id: 'l3', budgetId: null)));
    await h.ok(h.manage.cancel('l3'));
  });

  tearDown(() async {
    await h.close();
    await target.close();
    temp.deleteSync(recursive: true);
  });

  Future<String> write(Map<String, Object?> payload) async {
    final file = File('${temp.path}/${payload.length}_data.json');
    await file.writeAsString(jsonEncode(payload));
    return file.path;
  }

  Future<List<Object>> rows(AppDatabase db) async => [
    ...(await db.select(db.loanPeople).get())
      ..sort((a, b) => a.id.compareTo(b.id)),
    ...(await db.select(db.loans).get())..sort((a, b) => a.id.compareTo(b.id)),
    ...(await db.select(db.loanEntries).get())
      ..sort((a, b) => a.id.compareTo(b.id)),
  ];

  BackupService backups(AppDatabase db) =>
      BackupService(database: db, reconcileTabs: reconcileTabsOn(db));
  ImportService imports(AppDatabase db) => ImportService(
    database: db,
    reconcileTabs: reconcileTabsOn(db),
    recalculateRemaining: db == h.db
        ? RecalculateRemainingAmountsUseCase(
            repository: h.budgets,
            calculationService: BudgetCalculationService(),
          )
        : null,
  );

  test('a backup restores every loan as it was', () async {
    final path = await write(await backups(h.db).buildBackupPayload());
    final service = backups(target);
    final preview = await service.preview(path);
    expect(preview.backup.loans, 3);
    await service.restore(path);
    expect(await rows(target), await rows(h.db));
    expect((await service.phoneSummary()).loans, 3);
  });

  test('a backup from before loans restores with none', () async {
    final payload = await backups(target).buildBackupPayload();
    (payload['data'] as Map)
      ..remove('loanPeople')
      ..remove('loans')
      ..remove('loanEntries');
    final service = backups(h.db);
    final path = await write(payload);
    expect((await service.preview(path)).lostLoans, 3);
    await service.restore(path);
    expect(await rows(h.db), isEmpty);
  });

  test('a file repaid past its amount is refused whole', () async {
    final payload = await backups(h.db).buildBackupPayload();
    final entries = (payload['data'] as Map)['loanEntries'] as List;
    (entries.firstWhere((e) => (e as Map)['id'] == 'r1') as Map)['amount'] =
        10000.5;
    final path = await write(payload);
    await expectLater(
      backups(target).restore(path),
      throwsA(isA<FormatException>()),
    );
    expect(await rows(target), isEmpty);
  });

  test('an export imports into an empty phone as it was', () async {
    final path = await write(
      await ExportService(database: h.db).collectJsonData(),
    );
    final report = await imports(target).importJson(path);
    expect(await rows(target), await rows(h.db));
    expect(report.loans.added, unorderedEquals(['Rahul', 'Rahul', 'Meera']));
    // Importing the same file again changes nothing.
    final again = await imports(target).importJson(path);
    expect(again.loans.isEmpty, isTrue);
    expect(again.changedOtherKinds, isFalse);
    expect(await rows(target), await rows(h.db));
  });

  test('two copies whose repayments do not fit keep the stored one', () async {
    final path = await write(
      await ExportService(database: h.db).collectJsonData(),
    );
    await h.ok(h.repay.remove(['r1']));
    await h.pay(9000, entry: 'here');
    final before = await rows(h.db);
    final report = await imports(h.db).importJson(path);
    expect(report.loansKept, ['Rahul']);
    expect(await rows(h.db), before);
  });

  test('a newer copy adds its repayment and the budget follows', () async {
    await h.pay(1000, entry: 'r2');
    final path = await write(
      await ExportService(database: h.db).collectJsonData(),
    );
    await h.ok(h.repay.remove(['r2']));
    final before = await h.remaining();
    final report = await imports(h.db).importJson(path);
    expect(report.loans.updated, ['Rahul']);
    expect(await h.remaining(), before + 1000);
    final loan = (await h.getLoans()).firstWhere((l) => l.loan.id == 'l1');
    expect(loan.outstanding, 6000);
    expect(loan.loan.direction, LoanDirection.lent);
  });
}
