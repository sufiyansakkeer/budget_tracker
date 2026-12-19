import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/presentation/outside_quick_add_writes.dart';

/// Quick add in the outside window saves down the one outside path, keyed
/// by the sheet's own id, and its Undo removes the row the path saved.
void main() {
  final now = DateTime(2026, 12, 9, 13);

  ExpenseEntity expense({DateTime? date, String budgetId = 'dec'}) =>
      ExpenseEntity(
        id: 'sheet-1',
        budgetId: budgetId,
        amount: 120,
        categoryId: 'food',
        note: ' Lunch ',
        date: date ?? DateTime(2026, 12, 9),
        time: now,
        createdAt: now,
        updatedAt: now,
      );

  late List<OutsideRequest> recorded;
  late List<OutsideUndo> undone;
  late int alone;
  late OutsideStatus recordStatus;

  OutsideQuickAddPath path() => OutsideQuickAddPath(
    record: (r) async {
      recorded.add(r);
      return OutsideOutcome(recordStatus, expenseId: 'v5-${r.key}');
    },
    undo: (u) async {
      undone.add(u);
      return OutsideOutcome(OutsideStatus.undone, expenseId: u.expenseId);
    },
    activeBudgetId: () async => 'dec',
    clock: () => now,
  );

  Future<ExpenseResult<ExpenseEntity>> writeAlone(ExpenseEntity e) async {
    alone++;
    return ExpenseSuccess(e);
  }

  setUp(() {
    recorded = [];
    undone = [];
    alone = 0;
    recordStatus = OutsideStatus.saved;
  });

  test(
    "today in the active budget: the outside path, keyed by the sheet's id",
    () async {
      final p = path();
      final e = expense();
      final result = await p.create(e, tabId: 't1', alone: () => writeAlone(e));

      expect(result, isA<ExpenseSuccess<ExpenseEntity>>());
      expect(alone, 0);
      final r = recorded.single;
      expect(r.key, 'sheet-1');
      expect(r.source, OutsideSource.tile);
      expect(r.amount, 120);
      expect(r.note, 'Lunch');
      expect(r.tabId, 't1');
      expect(p.savedId('sheet-1'), 'v5-sheet-1');

      // The notice's Undo removes the row the path saved.
      expect(await p.remove('sheet-1'), isTrue);
      expect(undone.single.expenseId, 'v5-sheet-1');
    },
  );

  test('another day: written alone (the relay tells the app)', () async {
    final p = path();
    final e = expense(date: DateTime(2026, 12, 8));
    await p.create(e, alone: () => writeAlone(e));

    expect(recorded, isEmpty);
    expect(alone, 1);
    expect(p.savedId('sheet-1'), 'sheet-1');
  });

  test('another budget: written alone', () async {
    final p = path();
    final e = expense(budgetId: 'trip');
    await p.create(e, alone: () => writeAlone(e));

    expect(recorded, isEmpty);
    expect(alone, 1);
  });

  test('no budget running: an error the sheet can show', () async {
    recordStatus = OutsideStatus.notRunning;
    final p = path();
    final e = expense();
    final result = await p.create(e, alone: () => writeAlone(e));

    expect(result, isA<ExpenseError<ExpenseEntity>>());
    expect(
      (result as ExpenseError<ExpenseEntity>).failure.type,
      ExpenseErrorType.invalidInput,
    );
  });

  test('a failed save: a database error, nothing remembered', () async {
    recordStatus = OutsideStatus.failed;
    final p = path();
    final e = expense();
    final result = await p.create(e, alone: () => writeAlone(e));

    expect(
      (result as ExpenseError<ExpenseEntity>).failure.type,
      ExpenseErrorType.databaseFailure,
    );
    expect(p.savedId('sheet-1'), 'sheet-1');
  });
}
