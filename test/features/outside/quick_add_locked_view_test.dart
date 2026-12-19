// outside: P5 — Quick add over the lock screen (tile A's opt-in) and the
// "Added while locked" mark in Activity. The locked view shows nothing
// that says what was bought or what the budget is doing past the figure:
// no Used before, categories A to Z, no Pay later, no today preview, no
// More details. What it saves carries the mark.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_bottom_sheet.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';
import 'package:monivo/features/expenses/presentation/quick_add/quick_add_sheet.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../expenses/presentation/expense_test_fakes.dart';

final _now = DateTime(2026, 10, 8, 14, 30);

/// 2,400 over 8–31 Oct, nothing spent: today's figure reads.
class _Figures implements GetSafeToSpendUseCase {
  SafeToSpendInput _input(String budgetId) => SafeToSpendInput(
    budgetId: budgetId,
    budgetName: 'Personal',
    currency: 'INR',
    startDate: DateTime(2026, 10, 8),
    endDate: DateTime(2026, 10, 31),
    today: DateTime(2026, 10, 8),
    budgetAmount: 2400,
    periodSpent: 0,
    todaySpent: 0,
    commitments: const [],
  );

  @override
  Future<BudgetResult<SafeToSpendEntity>> call({
    required String budgetId,
    DateTime? referenceDate,
  }) async => BudgetSuccess(
    SafeToSpendCalculator(
      BudgetCalculationService(),
    ).calculate(_input(budgetId)),
  );

  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async => _input(budgetId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;

  setUp(() {
    QuickAddSheet.clock = () => _now;
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 10, 1), end: DateTime(2026, 10, 31)),
    ]);
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
    // Used most: fuel, then travel, each with a description.
    for (final (i, c) in ['fuel', 'fuel', 'fuel', 'travel'].indexed) {
      final e = ExpenseEntity(
        id: 'seed_$i',
        budgetId: 'personal',
        amount: 100,
        categoryId: c,
        note: c == 'fuel' ? 'Petrol' : 'Auto',
        date: DateTime(2026, 10, 2 + i),
        time: DateTime(2026, 10, 2 + i, 9),
        createdAt: DateTime(2026, 10, 2 + i),
        updatedAt: DateTime(2026, 10, 2 + i),
      );
      expenses.store[e.id] = e;
    }
  });
  tearDown(() {
    QuickAddSheet.clock = DateTime.now;
    ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>();
  });

  Future<void> open(WidgetTester tester, {required bool locked}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = memoryExpenseBloc(expenses, budgets, safeToSpend: _Figures());
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => AppBottomSheet.show<String>(
                  context: context,
                  showDragHandle: false,
                  builder: (_) => BlocProvider<ExpenseBloc>.value(
                    value: bloc,
                    child: QuickAddSheet(lockedView: locked),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  List<String> chipOrder(WidgetTester tester) {
    final chips =
        find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'quickCategory_',
                  ),
              skipOffstage: false,
            )
            .evaluate()
            .map(
              (e) => (
                (e.widget.key! as ValueKey<String>).value.substring(
                  'quickCategory_'.length,
                ),
                tester
                    .getTopLeft(find.byWidget(e.widget, skipOffstage: false))
                    .dx,
              ),
            )
            .toList()
          ..sort((a, b) => a.$2.compareTo(b.$2));
    return [for (final c in chips) c.$1];
  }

  testWidgets('the ordinary sheet shows what the locked one hides', (
    tester,
  ) async {
    await open(tester, locked: false);

    expect(find.byKey(const Key('descriptionUsed_0')), findsOneWidget);
    expect(find.byKey(const Key('quickPaid_later')), findsOneWidget);
    expect(find.byKey(const Key('todayImpact')), findsOneWidget);
    expect(
      find.byKey(const Key('quickAddMoreDetails'), skipOffstage: false),
      findsOneWidget,
    );
    expect(chipOrder(tester).take(2), ['fuel', 'travel']);
  });

  testWidgets('over the lock screen: nothing that says what was bought', (
    tester,
  ) async {
    await open(tester, locked: true);

    expect(find.byKey(const Key('descriptionUsed_0')), findsNothing);
    expect(find.text('Petrol'), findsNothing);
    expect(find.byKey(const Key('quickPaid_later')), findsNothing);
    expect(find.byKey(const Key('tabSelector')), findsNothing);
    expect(find.byKey(const Key('todayImpact')), findsNothing);
    expect(
      find.byKey(const Key('quickAddMoreDetails'), skipOffstage: false),
      findsNothing,
    );

    // A to Z, whatever was used most, then More.
    final az = [...defaultCategories.where((c) => !c.isArchived)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    expect(chipOrder(tester), [for (final c in az.take(5)) c.id, 'all']);
  });

  testWidgets('what it saves is marked "Added while locked"', (tester) async {
    await open(tester, locked: true);
    await tester.tap(find.byKey(const Key('amountPad_4')));
    await tester.tap(find.byKey(const Key('amountPad_2')));
    await tester.pump(const Duration(milliseconds: 300));
    final first = find.byKey(ValueKey('quickCategory_${chipOrder(tester)[0]}'));
    await tester.ensureVisible(first);
    await tester.pump();
    await tester.tap(first);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('quickAddSave')));
    await tester.tap(find.byKey(const Key('quickAddSave')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final saved = expenses.store.values.where((e) => e.amount == 42).single;
    expect(saved.addedWhileLocked, isTrue);
    expect(
      expenses.store.values
          .where((e) => e.amount == 100)
          .map((e) => e.addedWhileLocked),
      everyElement(isFalse),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  group('Activity', () {
    ExpenseEntity row({required bool locked}) => ExpenseEntity(
      id: 'r',
      budgetId: 'personal',
      amount: 42,
      categoryId: 'food',
      date: DateTime(2026, 10, 8),
      time: DateTime(2026, 10, 8, 9),
      createdAt: DateTime(2026, 10, 8),
      updatedAt: DateTime(2026, 10, 8),
      addedWhileLocked: locked,
    );

    Future<void> pumpRow(WidgetTester tester, ExpenseEntity e) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ExpenseHistoryItem(
                expense: e,
                category: defaultCategories.first,
                onTap: () {},
              ),
            ),
          ),
        );

    testWidgets('a row added while locked says so, to the eye and the ear', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpRow(tester, row(locked: true));

      expect(find.byKey(const Key('addedWhileLockedMark')), findsOneWidget);
      expect(find.text('Added while locked'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r', added while locked$')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('an ordinary row has no mark', (tester) async {
      await pumpRow(tester, row(locked: false));

      expect(find.byKey(const Key('addedWhileLockedMark')), findsNothing);
      expect(find.text('Added while locked'), findsNothing);
    });
  });
}
