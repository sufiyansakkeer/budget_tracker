import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/activity_extra.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_for_budgets_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/page_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/search_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/sort_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/expense_copy.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../expense_test_fakes.dart';

/// Today's Safe Spending as the engine works it out for the audit's day:
/// ₹300 of ₹868.18 spent today, ₹568.18 left (9 Nov 2026).
class _Today implements GetSafeToSpendUseCase {
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  SafeToSpendInput get _input => SafeToSpendInput(
    budgetId: 'personal',
    budgetName: 'November',
    currency: 'INR',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    today: DateTime(2026, 11, 9),
    budgetAmount: 30000,
    periodSpent: 6000,
    todaySpent: 300,
    commitments: const [],
    reservedAmount: 3200,
    savingsTarget: 2000,
  );

  @override
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?>
  withoutExpense({
    required String budgetId,
    required double amount,
    required DateTime date,
    bool committed = false,
    DateTime? referenceDate,
  }) async => (
    before: _calculator.calculate(_input),
    after: _calculator.withoutExpense(
      _input,
      amount: amount,
      date: date,
      committed: committed,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ExpenseEntity _expense(String id, double amount, {String? note, int day = 9}) {
  final at = DateTime(2026, 11, day, 13, 10);
  return ExpenseEntity(
    id: id,
    budgetId: 'personal',
    amount: amount,
    categoryId: 'food',
    note: note,
    date: DateTime(2026, 11, day),
    time: at,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;

  setUp(() {
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 11, 1), end: DateTime(2026, 11, 30)),
    ]);
    for (final e in [
      _expense('a', 120, note: 'Lunch'),
      _expense('b', 180, note: 'Taxi'),
    ]) {
      expenses.store[e.id] = e;
    }
  });

  ExpenseHistoryBloc historyBloc() => ExpenseHistoryBloc(
    dayTargets: (_) async => const {},
    activityExtras: (_) async => ActivityExtras.empty,
    getExpensesUseCase: GetExpensesUseCase(repository: expenses),
    getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
      repository: expenses,
    ),
    getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
    searchExpensesUseCase: const SearchExpensesUseCase(),
    filterExpensesUseCase: const FilterExpensesUseCase(),
    sortExpensesUseCase: const SortExpensesUseCase(),
    calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
    pageExpensesUseCase: const PageExpensesUseCase(pageSize: 20),
    budgetRepository: budgets,
  );

  /// [shown]: whether the page is the tab in front (its motion stops when
  /// it is not).
  Future<void> pump(
    WidgetTester tester, {
    bool reduceMotion = false,
    ValueListenable<bool>? shown,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = historyBloc();
    addTearDown(history.close);
    final expenseBloc = memoryExpenseBloc(
      expenses,
      budgets,
      safeToSpend: _Today(),
    );
    addTearDown(expenseBloc.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ExpenseHistoryBloc>.value(value: history),
            BlocProvider<ExpenseBloc>.value(value: expenseBloc),
          ],
          child: shown == null
              ? const ExpenseHistoryScreen()
              : ValueListenableBuilder<bool>(
                  valueListenable: shown,
                  child: const ExpenseHistoryScreen(),
                  builder: (_, on, child) =>
                      TickerMode(enabled: on, child: child!),
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> swipeLunch(WidgetTester tester) async {
    await tester.drag(
      find.byKey(const Key('dismiss_a')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the delete land without settling past the notice's 4 s countdown.
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('letting go of a swipe holds the row and asks; Keep springs it '
      'back and deletes nothing', (tester) async {
    await pump(tester);
    final rest = tester.getTopLeft(find.text('Lunch')).dx;

    await swipeLunch(tester);

    expect(find.text('Delete Lunch?'), findsOneWidget);
    expect(find.textContaining('₹120 for Food, '), findsOneWidget);
    expect(find.textContaining('at 1:10'), findsOneWidget);
    // Held open at the reveal width, not swiped away.
    final held = tester.getTopLeft(find.text('Lunch')).dx;
    expect(held, lessThan(rest - 80));
    expect(held, greaterThan(rest - 200));
    expect(expenses.store, contains('a'));
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('deleteExpenseKeep')))
          .autofocus,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('deleteExpenseKeep')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.getTopLeft(find.text('Lunch')).dx, rest);
    expect(expenses.store, contains('a'));
  });

  testWidgets('the question says what Left today becomes, from the engine', (
    tester,
  ) async {
    await pump(tester);
    await swipeLunch(tester);
    expect(
      find.text('Left today becomes ₹688.18.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('an earlier day\'s delete says what today\'s amount becomes', (
    tester,
  ) async {
    expenses.store['a'] = _expense('a', 120, note: 'Lunch', day: 3);
    await pump(tester);
    await swipeLunch(tester);
    expect(
      find.textContaining('Today’s amount becomes ', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Left today'), findsNothing);
  });

  testWidgets('Delete folds the row away and still offers Undo', (
    tester,
  ) async {
    await pump(tester);
    await swipeLunch(tester);
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    await frames(tester);

    expect(expenses.store, isNot(contains('a')));
    expect(find.text('Lunch'), findsNothing);
    expect(find.text('Lunch ₹120 deleted'), findsOneWidget);
    expect(find.byKey(const Key('undoDeleteAction')), findsOneWidget);
  });

  testWidgets('the underlay is ink, not crimson', (tester) async {
    await pump(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('dismiss_a'))),
    );
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    final ink = AppTheme.lightTheme.colorScheme.onSurface;
    final under = tester.widgetList<Container>(
      find.descendant(
        of: find.byKey(const Key('dismiss_a')),
        matching: find.byType(Container),
      ),
    );
    expect(
      under.any((c) => (c.decoration as BoxDecoration?)?.color == ink),
      isTrue,
    );
    // Let go short of the threshold: it springs back and asks nothing.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(expenses.store, contains('a'));
  });

  testWidgets('long-press Delete asks the same question', (tester) async {
    await pump(tester);
    await tester.longPress(find.text('Lunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('expenseAction_delete')));
    await tester.pumpAndSettle();

    expect(find.text('Delete Lunch?'), findsOneWidget);
    expect(expenses.store, contains('a'));
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    await frames(tester);
    expect(expenses.store, isNot(contains('a')));
  });

  testWidgets('a screen reader\'s Delete action asks the same question', (
    tester,
  ) async {
    await pump(tester);
    final row = tester.widget<ExpenseHistoryItem>(
      find.widgetWithText(ExpenseHistoryItem, 'Lunch'),
    );
    expect(row.onDelete, isNotNull);
    row.onDelete!();
    await tester.pumpAndSettle();
    expect(find.text('Delete Lunch?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deleteExpenseKeep')));
    await tester.pumpAndSettle();
    expect(expenses.store, contains('a'));
  });

  group('Undo', () {
    Future<void> deleteLunch(WidgetTester tester) async {
      await swipeLunch(tester);
      await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
      await frames(tester);
    }

    Color? tint(WidgetTester tester) =>
        (tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: find.text('Lunch'),
                            matching: find.byKey(const Key('rowBackTint')),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration)
            .color;

    testWidgets('back on the list: the row tints for 200 ms, no notice', (
      tester,
    ) async {
      await pump(tester);
      await deleteLunch(tester);

      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text('Lunch'), findsOneWidget);
      expect(tint(tester), isNotNull);
      await tester.pump(const Duration(milliseconds: 250));
      expect(tint(tester), isNull);
      await tester.pumpAndSettle();
      expect(find.textContaining('is back'), findsNothing);
      expect(expenses.store, contains('a'));
    });

    testWidgets('reduced motion: the row simply appears', (tester) async {
      await pump(tester, reduceMotion: true);
      await deleteLunch(tester);

      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('Lunch'), findsOneWidget);
      expect(tint(tester), isNull);
      await tester.pumpAndSettle();
    });

    testWidgets('hidden by a search: a notice says it is back', (tester) async {
      await pump(tester);
      await deleteLunch(tester);

      await tester.tap(find.byKey(const Key('searchButton')));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, 'Taxi');
      await tester.pump(ExpenseHistoryBloc.searchDebounce);
      await tester.pump();

      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Lunch ₹120 is back'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('deleted from its actions', () {
    Future<void> deleteLunch(WidgetTester tester) async {
      await tester.longPress(find.text('Lunch'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenseAction_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
      await tester.pump();
      await tester.pump();
    }

    /// The row's left edge and height as it leaves.
    (double, double) row(WidgetTester tester) => (
      tester.getTopLeft(find.text('Lunch')).dx,
      tester.getSize(find.byKey(const Key('dismiss_a'))).height,
    );

    testWidgets('the row slides out, then folds, then Undo brings it back', (
      tester,
    ) async {
      await pump(tester);
      final (x, height) = row(tester);
      await deleteLunch(tester);

      final seen = <(double, double)>[];
      for (var i = 0; i < 60 && find.text('Lunch').evaluate().isNotEmpty; i++) {
        seen.add(row(tester));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(
        seen.where((r) => r.$1 < x - 4 && r.$1 > x - 390 && r.$2 == height),
        isNotEmpty,
        reason: 'it slides at its full height',
      );
      expect(
        seen.where((r) => r.$2 > 1 && r.$2 < height - 1),
        isNotEmpty,
        reason: 'then folds a step at a time',
      );
      await frames(tester);
      expect(find.text('Lunch'), findsNothing);
      expect(expenses.store, isNot(contains('a')));

      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await tester.pumpAndSettle();
      expect(expenses.store, contains('a'));
      expect(find.text('Lunch'), findsOneWidget);
    });

    testWidgets('reduced motion: gone at once', (tester) async {
      await pump(tester, reduceMotion: true);
      await deleteLunch(tester);
      await tester.pump();
      expect(find.text('Lunch'), findsNothing);
      await frames(tester);
      expect(expenses.store, isNot(contains('a')));
    });

    testWidgets('the page left while the row folds: it is still deleted, '
        'once', (tester) async {
      final original = ExpenseUndo.blocFactory;
      addTearDown(() => ExpenseUndo.blocFactory = original);
      ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
      await pump(tester);
      await deleteLunch(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(expenses.store, contains('a'));

      await tester.pumpWidget(const SizedBox());
      await frames(tester);
      expect(expenses.store.keys, ['b']);
      expect(tester.takeException(), isNull);
    });
  });

  group('swiped, then the page left while the row folds', () {
    Future<void> swipeAndDelete(WidgetTester tester) async {
      await swipeLunch(tester);
      await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(expenses.store, contains('a'));
    }

    testWidgets('it is still deleted, once', (tester) async {
      final original = ExpenseUndo.blocFactory;
      addTearDown(() => ExpenseUndo.blocFactory = original);
      ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
      await pump(tester);
      await swipeAndDelete(tester);

      await tester.pumpWidget(const SizedBox());
      await frames(tester);
      expect(expenses.store.keys, ['b']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hidden behind another tab, it is still deleted', (
      tester,
    ) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await pump(tester, shown: shown);
      await swipeAndDelete(tester);

      shown.value = false;
      await frames(tester);
      expect(expenses.store.keys, ['b']);
      await tester.pumpAndSettle();
    });
  });

  group('moved to another day', () {
    Color? tint(WidgetTester tester, String title) =>
        (tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: find.text(title),
                            matching: find.byKey(const Key('rowBackTint')),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration)
            .color;

    /// Opens a page over the list, moves Lunch to [day] on it, and goes
    /// back.
    Future<void> move(WidgetTester tester, {int day = 7}) async {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      expenses.store['a'] = _expense('a', 120, note: 'Lunch', day: day);
      RefreshBuses.expenses.notifyChanged();
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
    }

    testWidgets('the row tints where it landed once the list is back, then '
        'clears', (tester) async {
      await pump(tester);
      await move(tester);
      expect(tint(tester, 'Lunch'), isNotNull);
      expect(tint(tester, 'Taxi'), isNull);
      expect(
        tester.getTopLeft(find.text('Lunch')).dy,
        greaterThan(tester.getTopLeft(find.text('Taxi')).dy),
      );
      // Still there when the page over it has gone.
      await tester.pump(const Duration(milliseconds: 180));
      expect(tint(tester, 'Lunch'), isNotNull);
      await tester.pump(const Duration(milliseconds: 220));
      expect(tint(tester, 'Lunch'), isNull);
      await tester.pumpAndSettle();
    });

    testWidgets('kept on its day: nothing tints', (tester) async {
      await pump(tester);
      await move(tester, day: 9);
      expect(tint(tester, 'Lunch'), isNull);
      await tester.pumpAndSettle();
    });

    testWidgets('reduced motion: it is simply there', (tester) async {
      await pump(tester, reduceMotion: true);
      await move(tester);
      expect(tint(tester, 'Lunch'), isNull);
      expect(
        tester.getTopLeft(find.text('Lunch')).dy,
        greaterThan(tester.getTopLeft(find.text('Taxi')).dy),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('left while it tints: nothing throws', (tester) async {
      await pump(tester);
      await move(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  });

  group('the page left while a row deleted from its actions folds', () {
    late ExpenseBloc Function() original;
    setUp(() {
      original = ExpenseUndo.blocFactory;
      ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
    });
    tearDown(() => ExpenseUndo.blocFactory = original);

    /// Deletes Lunch, and another page takes this one's place mid-fold.
    Future<void> deleteAndLeave(WidgetTester tester) async {
      await tester.longPress(find.text('Lunch'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenseAction_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(expenses.store, contains('a'));
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .pushReplacement(
              PageRouteBuilder<void>(
                transitionDuration: Duration.zero,
                pageBuilder: (_, _, _) => const Scaffold(body: Text('Next')),
              ),
            ),
      );
      await frames(tester);
      expect(find.byType(ExpenseHistoryScreen), findsNothing);
      expect(find.text('Next'), findsOneWidget);
    }

    testWidgets('the next page offers Undo, which brings it back', (
      tester,
    ) async {
      await pump(tester);
      await deleteAndLeave(tester);
      expect(expenses.store, isNot(contains('a')));
      expect(find.text('Lunch ₹120 deleted'), findsOneWidget);

      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await frames(tester);
      expect(expenses.store, contains('a'));
      expect(find.text('Lunch ₹120 is back'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('a delete that fails says so there', (tester) async {
      await pump(tester);
      expenses.failWrites = 'disk full';
      await deleteAndLeave(tester);
      expect(expenses.store, contains('a'));
      expect(find.text(ExpenseCopy.deleteFailed), findsOneWidget);
      expect(find.byKey(const Key('undoDeleteAction')), findsNothing);
      await tester.pumpAndSettle();
    });
  });
}
