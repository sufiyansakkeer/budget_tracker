// outside: P5 — "Added while locked": what Quick add over the lock screen
// saves carries the mark through the outside path (hand-off map, URI,
// write-alone) into the row, and a backup or CSV export carries it back.
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/presentation/outside_quick_add_writes.dart';
import 'package:monivo/features/settings/domain/services/data_codec.dart';
import 'package:monivo/features/settings/domain/services/export_service.dart';

import 'outside_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  OutsideRequest request({bool locked = true}) => OutsideRequest(
    source: OutsideSource.tile,
    key: 'sheet-1',
    title: 'Food',
    amount: 120,
    categoryId: 'food',
    day: OutsideWorld.today,
    addedWhileLocked: locked,
  );

  group('the request', () {
    test('carries the mark through its map and its URI', () {
      final r = request();
      expect(OutsideRequest.fromMap(r.toMap())!.addedWhileLocked, isTrue);
      expect(OutsideRequest.fromUri(r.toUri())!.addedWhileLocked, isTrue);
    });

    test('an ordinary request has no mark, and none on the wire', () {
      final r = request(locked: false);
      expect(r.toMap().containsKey('locked'), isFalse);
      expect(r.toUri().queryParameters.containsKey('locked'), isFalse);
      expect(OutsideRequest.fromMap(r.toMap())!.addedWhileLocked, isFalse);
    });

    test('Quick add’s outside path passes the sheet’s mark on', () async {
      final now = DateTime(2026, 12, 9, 13);
      final recorded = <OutsideRequest>[];
      final path = OutsideQuickAddPath(
        record: (r) async {
          recorded.add(r);
          return OutsideOutcome(OutsideStatus.saved, expenseId: 'v5');
        },
        undo: (u) async => const OutsideOutcome(OutsideStatus.undone),
        activeBudgetId: () async => 'dec',
        clock: () => now,
      );
      final expense = ExpenseEntity(
        id: 'sheet-1',
        budgetId: 'dec',
        amount: 120,
        categoryId: 'food',
        date: DateTime(2026, 12, 9),
        time: now,
        createdAt: now,
        updatedAt: now,
        addedWhileLocked: true,
      );
      await path.create(expense, alone: () async => ExpenseSuccess(expense));
      expect(recorded.single.addedWhileLocked, isTrue);
    });
  });

  group('the saved row', () {
    late OutsideWorld world;

    setUp(() async => world = await OutsideWorld.create());
    tearDown(() => world.dispose());

    RecordFromOutsideUseCase useCase() => RecordFromOutsideUseCase(
      budgetRepository: world.getIt<BudgetRepository>(),
      expenseRepository: world.getIt<ExpenseRepository>(),
      safeToSpend: world.getIt<GetSafeToSpendUseCase>(),
      writer: world.getIt<RecordFromOutsideUseCase>().writer,
      clock: () => OutsideWorld.now,
    );

    test('is marked, and the mark reads back as the entity’s', () async {
      final outcome = await useCase().record(request());
      expect(outcome.status, OutsideStatus.saved);
      final saved = await world.getIt<ExpenseRepository>().getExpenseById(
        outcome.expenseId!,
      );
      expect(saved!.addedWhileLocked, isTrue);
    });

    test('an ordinary save isn’t marked', () async {
      final outcome = await useCase().record(request(locked: false));
      final saved = await world.getIt<ExpenseRepository>().getExpenseById(
        outcome.expenseId!,
      );
      expect(saved!.addedWhileLocked, isFalse);
    });

    test('an edit keeps the mark', () async {
      final outcome = await useCase().record(request());
      final repo = world.getIt<ExpenseRepository>();
      final saved = await repo.getExpenseById(outcome.expenseId!);
      // The form builds a fresh entity with no mark; the edit leaves it.
      await repo.updateExpense(
        saved!.copyWith(amount: 140, addedWhileLocked: false),
      );
      final edited = await repo.getExpenseById(outcome.expenseId!);
      expect(edited!.amount, 140);
      expect(edited.addedWhileLocked, isTrue);
    });

    test('a backup and the CSV export carry it', () async {
      final outcome = await useCase().record(request());
      final row = await (world.db.select(
        world.db.expenses,
      )..where((e) => e.id.equals(outcome.expenseId!))).getSingle();

      final encoded = DataCodec.encodeExpense(row);
      expect(encoded['addedWhileLocked'], isTrue);
      final decoded = DataCodec.decodeExpense(encoded, budgetId: 'dec');
      expect(decoded.addedWhileLocked, const Value(true));
      // A backup from before v13 has no mark.
      final old = Map<String, Object?>.of(encoded)..remove('addedWhileLocked');
      expect(
        DataCodec.decodeExpense(old, budgetId: 'dec').addedWhileLocked,
        const Value(false),
      );

      final rows = await ExportService(database: world.db).collectCsvRows();
      final column = ExportService.csvHeader.indexOf('addedWhileLocked');
      expect(column, isNot(-1));
      final csvRow = rows.firstWhere((r) => r.first == outcome.expenseId);
      expect(csvRow[column], isTrue);
    });
  });
}
