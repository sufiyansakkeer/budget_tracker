import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/pay_later/domain/repository/pay_later_repository.dart';
import 'package:uuid/uuid.dart';

import 'outside_world.dart';

/// Records what it is asked to, through another writer, after [before].
class _Writer implements OutsideExpenseWriter {
  final OutsideExpenseWriter inner;
  final Future<void> Function(ExpenseEntity expense)? before;
  final List<String?> tabs = [];
  int creates = 0;

  _Writer(this.inner, {this.before});

  @override
  Future<bool> create(ExpenseEntity expense, {String? tabId}) async {
    creates++;
    tabs.add(tabId);
    await before?.call(expense);
    return inner.create(expense, tabId: tabId);
  }

  @override
  Future<bool> delete(String id) => inner.delete(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OutsideWorld world;

  setUp(() async => world = await OutsideWorld.create());
  tearDown(() => world.dispose());

  RecordFromOutsideUseCase useCase({_Writer? writer, DateTime? now}) =>
      RecordFromOutsideUseCase(
        budgetRepository: world.getIt<BudgetRepository>(),
        expenseRepository: world.getIt<ExpenseRepository>(),
        safeToSpend: world.getIt<GetSafeToSpendUseCase>(),
        writer: writer ?? world.getIt<RecordFromOutsideUseCase>().writer,
        clock: () => now ?? OutsideWorld.now,
      );

  OutsideRequest lunch({String key = 'tap-1', DateTime? day, String? tabId}) =>
      OutsideRequest(
        source: OutsideSource.widget,
        key: key,
        title: 'Lunch',
        note: 'Lunch',
        amount: 120,
        categoryId: 'food',
        tabId: tabId,
        day: day ?? OutsideWorld.today,
      );

  Future<int> expenseCount() async =>
      (await world.db.select(world.db.expenses).get()).length;

  test('the expense id is uuid v5 of the key, stable across runs', () {
    expect(
      RecordFromOutsideUseCase.expenseIdFor('tap-1'),
      'f093c5a9-c5a7-5999-99ee-64a06d2bfe17',
    );
    expect(
      RecordFromOutsideUseCase.expenseIdFor('tap-1'),
      const Uuid().v5(monivoOutsideNamespace, 'tap-1'),
    );
    expect(
      RecordFromOutsideUseCase.expenseIdFor('tap-2'),
      isNot(RecordFromOutsideUseCase.expenseIdFor('tap-1')),
    );
  });

  test(
    'records now, in the active budget, and gives the figures after',
    () async {
      final before = await expenseCount();

      final outcome = await useCase().record(lunch());

      expect(outcome.status, OutsideStatus.saved);
      expect(outcome.expenseId, RecordFromOutsideUseCase.expenseIdFor('tap-1'));
      expect(await expenseCount(), before + 1);
      final saved = (await world.getIt<ExpenseRepository>().getExpenseById(
        outcome.expenseId!,
      ))!;
      expect(saved.budgetId, OutsideWorld.budgetId);
      expect(saved.note, 'Lunch');
      expect(saved.date, OutsideWorld.today);
      expect(saved.time, DateTime(2026, 12, 9, 14, 5));
      expect(LineCopy.safeFull(outcome.after!.leftToday, 'INR'), '₹448.18');
      expect(LineCopy.safeFull(outcome.after!.daily, 'INR'), '₹868.18');
    },
  );

  test('the same key twice saves once', () async {
    final before = await expenseCount();
    final record = useCase();

    final first = await record.record(lunch());
    final second = await record.record(lunch());

    expect(first.status, OutsideStatus.saved);
    expect(second.status, OutsideStatus.alreadySaved);
    expect(second.expenseId, first.expenseId);
    expect(second.ok, isTrue);
    expect(await expenseCount(), before + 1);
  });

  test('a duplicate-key failure is read as already saved', () async {
    // Another engine saves the same tap between the check and the insert:
    // the insert then fails on its primary key.
    final real = world.getIt<RecordFromOutsideUseCase>().writer;
    final racing = _Writer(
      real,
      before: (e) => world.getIt<ExpenseRepository>().createExpense(e),
    );
    final before = await expenseCount();

    final outcome = await useCase(writer: racing).record(lunch());

    expect(racing.creates, 1);
    expect(outcome.status, OutsideStatus.alreadySaved);
    expect(await expenseCount(), before + 1);
  });

  test('a tab purchase goes through TabPurchaseUseCase', () async {
    final writer = _Writer(world.getIt<RecordFromOutsideUseCase>().writer);

    final outcome = await useCase(
      writer: writer,
    ).record(lunch(tabId: OutsideWorld.tabId));

    expect(outcome.status, OutsideStatus.saved);
    expect(writer.tabs, [OutsideWorld.tabId]);
    expect(
      await world.getIt<PayLaterRepository>().tabIdForExpense(
        outcome.expenseId!,
      ),
      OutsideWorld.tabId,
    );
  });

  test("a day that isn't today is refused", () async {
    final before = await expenseCount();

    final outcome = await useCase().record(lunch(day: DateTime(2026, 12, 8)));

    expect(outcome.status, OutsideStatus.staleDay);
    expect(outcome.ok, isFalse);
    expect(await expenseCount(), before);
  });

  test('a budget that has ended or is archived records nothing', () async {
    final budgets = world.getIt<BudgetRepository>();
    final dec = (await budgets.getBudgetById(OutsideWorld.budgetId))!;
    await budgets.updateBudget(dec.copyWith(endDate: DateTime(2026, 12, 8)));
    final before = await expenseCount();

    expect((await useCase().record(lunch())).status, OutsideStatus.notRunning);

    await world.getIt<BudgetRepository>().setBudgetArchived(
      OutsideWorld.budgetId,
      archived: true,
    );
    expect(
      (await useCase().record(lunch(key: 'tap-2'))).status,
      OutsideStatus.notRunning,
    );
    expect(await expenseCount(), before);
  });

  test('undo deletes by id, and a second undo does nothing more', () async {
    final record = useCase();
    final saved = await record.record(lunch(tabId: OutsideWorld.tabId));
    final before = await expenseCount();
    final undo = OutsideUndo(
      source: OutsideSource.widget,
      expenseId: saved.expenseId!,
    );

    final first = await record.undo(undo);
    final second = await record.undo(undo);

    expect(first.status, OutsideStatus.undone);
    expect(LineCopy.safeFull(first.after!.leftToday, 'INR'), '₹568.18');
    expect(second.status, OutsideStatus.undone);
    expect(await expenseCount(), before - 1);
    expect(
      await world.getIt<PayLaterRepository>().tabIdForExpense(saved.expenseId!),
      isNull,
    );
  });
}
