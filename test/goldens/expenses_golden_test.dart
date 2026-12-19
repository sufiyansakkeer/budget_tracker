@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_group_header.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_event.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_state.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/pages/expense_details_screen.dart';
import 'package:monivo/features/expenses/presentation/pages/expense_form_screen.dart';
import 'package:monivo/features/expenses/presentation/quick_add/quick_add_sheet.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_purchase_usecase.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../features/expenses/presentation/history/activity_fixture.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/quick_filter_chips.dart';
import 'golden_harness.dart';
import '../helpers/pay_later_fakes.dart';

/// Holds one state; events are ignored.
class _StaticHistoryBloc extends Bloc<ExpenseHistoryEvent, ExpenseHistoryState>
    implements ExpenseHistoryBloc {
  _StaticHistoryBloc(super.initialState) {
    on<ExpenseHistoryEvent>((_, _) {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StaticExpenseBloc extends Bloc<ExpenseEvent, ExpenseState>
    implements ExpenseBloc {
  _StaticExpenseBloc(super.initialState) {
    on<ExpenseEvent>((_, _) {});
  }

  // The form asks which tab an expense is on; none here.
  @override
  final TabPurchaseUseCase tabPurchases = FakeTabPurchaseUseCase();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // Today follows the real clock (the list groups by DateTime.now()) and
  // is drawn without its date. The earlier day is a fixed day in a past
  // year, drawn as "Tue 7 Oct 2025", so the image never changes with the
  // calendar. A day relative to the real clock would be drawn with its
  // weekday and date, which change every day.
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  setUp(() => ExpenseGroupHeader.dateAfterToday = false);
  tearDown(() => ExpenseGroupHeader.dateAfterToday = true);
  final earlier = DateTime(2025, 10, 7);
  final budget = testBudget(
    start: DateTime(today.year, today.month, today.day - 7),
    end: DateTime(today.year, today.month, today.day + 23),
  );

  ExpenseEntity spent(
    String id,
    double amount,
    String categoryId,
    DateTime day,
    int hour,
    int minute, {
    String? note,
    String? receipt,
  }) {
    final at = DateTime(day.year, day.month, day.day, hour, minute);
    return ExpenseEntity(
      id: id,
      budgetId: budget.id,
      amount: amount,
      categoryId: categoryId,
      note: note,
      date: day,
      time: at,
      receiptImagePath: receipt,
      createdAt: at,
      updatedAt: at,
    );
  }

  final list = [
    spent('lunch', 390, 'food', today, 12, 40, note: 'Lunch'),
    spent('fuel', 1250.5, 'fuel', today, 9, 15),
    spent('veg', 642, 'grocery', today, 8, 5, note: 'Vegetables and fruit'),
    spent(
      'gift',
      2200,
      'shopping',
      earlier,
      19,
      30,
      note: 'Birthday gift for Ananya',
      receipt: '/missing/receipt.jpg',
    ),
    spent('cab', 318, 'travel', earlier, 18, 2, note: 'Cab home'),
  ];

  testWidgets('expenses list', (tester) async {
    final state = ExpenseHistoryState(
      status: ExpenseHistoryStatus.loaded,
      allExpenses: list,
      visibleExpenses: list,
      pageExpenses: list,
      loadedExpenses: list,
      categories: defaultCategories,
      summary: const CalculateExpenseSummaryUseCase()(list),
      budgetId: budget.id,
      budgetName: budget.name,
      budgetCurrency: 'INR',
    );
    await expectGoldenMatrix(
      tester,
      'expenses_list',
      BlocProvider<ExpenseHistoryBloc>(
        create: (_) => _StaticHistoryBloc(state),
        child: const ExpenseHistoryScreen(),
      ),
      size: const Size(360, 1100),
    );
  }, skip: goldenSkip);

  // Activity (spec §3.3) as the mockup draws it: spec §8's December,
  // today Wed 9 Dec, 21 expenses on the day line. Fixed dates, so the
  // image never changes with the calendar.
  ExpenseHistoryState homeState({ExpenseHistoryFilter? filter}) {
    final all = ActivityFixture.expenses();
    final visible = filter == null ? all : const <ExpenseEntity>[];
    return ExpenseHistoryState(
      status: ExpenseHistoryStatus.loaded,
      allExpenses: all,
      visibleExpenses: visible,
      pageExpenses: visible,
      loadedExpenses: visible,
      categories: defaultCategories,
      filter: filter ?? const ExpenseHistoryFilter(),
      summary: const CalculateExpenseSummaryUseCase()(visible),
      budgetId: ActivityFixture.budget.id,
      budgetName: ActivityFixture.budget.name,
      budgetCurrency: 'INR',
      dayTargets: ActivityFixture.dayTargets(),
      extras: ActivityFixture.extras,
    );
  }

  testWidgets('activity', (tester) async {
    ExpenseGroupHeader.dateAfterToday = true;
    await expectGoldenMatrix(
      tester,
      'activity',
      BlocProvider<ExpenseHistoryBloc>(
        create: (_) => _StaticHistoryBloc(homeState()),
        child: const ExpenseHistoryScreen(),
      ),
      size: const Size(360, 2000),
    );
  }, skip: goldenSkip);

  testWidgets('activity nothing matches the filters', (tester) async {
    final week = QuickDatePreset.thisWeek.range();
    final filter = const ExpenseHistoryFilter()
        .copyWithCategory('fuel')
        .copyWithKind(ExpenseKind.payLater)
        .copyWithDateRange(
          from: week.$1,
          to: week.$2,
          preset: QuickDatePreset.thisWeek,
        );
    await expectGoldenMatrix(
      tester,
      'activity_empty',
      BlocProvider<ExpenseHistoryBloc>(
        create: (_) => _StaticHistoryBloc(homeState(filter: filter)),
        child: const ExpenseHistoryScreen(),
      ),
    );
  }, skip: goldenSkip);

  // The tablet (expenses_tablet) is drawn through the shell, with the
  // rail and the details pane: wide_golden_test.dart.

  testWidgets('expenses empty', (tester) async {
    final state = ExpenseHistoryState(
      status: ExpenseHistoryStatus.loaded,
      categories: defaultCategories,
      budgetId: budget.id,
      budgetName: budget.name,
      budgetCurrency: 'INR',
    );
    await expectGoldenMatrix(
      tester,
      'expenses_empty',
      BlocProvider<ExpenseHistoryBloc>(
        create: (_) => _StaticHistoryBloc(state),
        child: const ExpenseHistoryScreen(),
      ),
    );
  }, skip: goldenSkip);

  // Fixed dates where a date is drawn ("until 31 Oct", "Wed, 7 Oct 2026"),
  // so these images never change with the calendar or the time zone.
  final october = testBudget(
    start: DateTime(2026, 10, 1),
    end: DateTime(2026, 10, 31),
  );

  // New expense (spec §3.2) as the mockup draws it: spec §8's December
  // (₹30,000, 1–30 Dec 2026, today Wed 9 Dec, the world every golden
  // shares) and its default day (₹868.18 today, ₹300 spent in three pieces)
  // with "Dinner", ₹250 and Food entered, so the preview shows the outlined
  // piece, ₹318.18 left.
  testWidgets('quick add', (tester) async {
    QuickAddSheet.clock = () => DateTime(2026, 12, 9, 20);
    addTearDown(() => QuickAddSheet.clock = DateTime.now);
    final categories = defaultCategories;
    ExpenseCategory byId(String id) => categories.firstWhere((c) => c.id == id);
    final december = testBudget(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 30),
    );
    ExpenseEntity piece(String id, double amount, int hour, int minute) {
      final day = DateTime(2026, 12, 9);
      return ExpenseEntity(
        id: id,
        budgetId: december.id,
        amount: amount,
        categoryId: 'food',
        date: day,
        time: DateTime(2026, 12, 9, hour, minute),
        createdAt: day,
        updatedAt: day,
      );
    }

    final state = ExpenseState(
      categories: categories,
      quickAddLoad: QuickAddLoad.loaded,
      quickAddBudget: december,
      quickAddInput: SafeToSpendInput(
        budgetId: december.id,
        budgetName: december.name,
        currency: 'INR',
        startDate: december.startDate,
        endDate: december.endDate,
        today: DateTime(2026, 12, 9),
        budgetAmount: 30000,
        periodSpent: 6000,
        todaySpent: 300,
        commitments: [
          CommitmentOccurrence(
            billId: 'electricity',
            title: 'Electricity',
            amount: 2200,
            dueDate: DateTime(2026, 12, 15),
            isOverdue: false,
          ),
        ],
        reservedAmount: 1000,
        savingsTarget: 2000,
      ),
      quickAddToday: [
        piece('chai', 60, 8, 40),
        piece('auto', 120, 9, 15),
        piece('lunch', 120, 13, 10),
      ],
      frequentCategories: [
        byId('food'),
        byId('grocery'),
        byId('travel'),
        byId('fuel'),
        byId('shopping'),
      ],
    );
    final sheet = Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        // Drawn like the modal sheet: its colour and top radius.
        child: Builder(
          builder: (context) => Material(
            color:
                Theme.of(context).bottomSheetTheme.backgroundColor ??
                Theme.of(context).colorScheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(LineShapes.sheetTop),
              ),
            ),
            child: BlocProvider<ExpenseBloc>(
              create: (_) => _StaticExpenseBloc(state),
              child: const QuickAddSheet(),
            ),
          ),
        ),
      ),
    );

    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 780) * 2.0;
    addTearDown(tester.view.reset);
    // ₹250 stays inside today; ₹900 goes past it, so the preview shows the
    // stop, the overrun and the note on the days that share it.
    for (final (name, digits) in [
      ('quick_add', ['2', '5', '0']),
      ('quick_add_over', ['9', '0', '0']),
    ]) {
      for (final brightness in Brightness.values) {
        for (final scale in [1.0, 2.0]) {
          // A fresh sheet for each image.
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            goldenFrame(child: sheet, brightness: brightness, textScale: scale),
          );
          await tester.pumpAndSettle();
          Future<void> typeAmount() async {
            for (final d in digits) {
              await tester.tap(find.byKey(Key('amountPad_$d')));
              await tester.pump();
            }
          }

          // Going over is drawn as it happens: the crossing key last, so
          // the sheet has kept the note in view.
          final over = name == 'quick_add_over';
          if (!over) await typeAmount();
          await tester.enterText(
            find.byKey(const Key('quickAddNote')),
            'Dinner',
          );
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.tap(find.byKey(const Key('quickCategory_food')));
          if (over) {
            await tester.pumpAndSettle();
            await typeAmount();
          }
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/$name.${brightness.name}.${scale.toStringAsFixed(0)}x.png',
            ),
          );
        }
      }
    }
  }, skip: goldenSkip);

  // The spec: the New expense sheet grown to full height. Today is a fixed
  // Wed 9 Dec 2026 at 1:10 PM (the form's clock too), so the date chip and
  // the budget's dates never change with the calendar.
  testWidgets('expense form', (tester) async {
    final today = DateTime(2026, 12, 9);
    ExpenseFormScreen.clock = () => DateTime(2026, 12, 9, 13, 10);
    addTearDown(() => ExpenseFormScreen.clock = DateTime.now);
    await getIt.reset();
    final running = testBudget(
      start: DateTime(today.year, today.month, today.day - 8),
      end: DateTime(today.year, today.month, today.day + 21),
    );
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: StubBudgetRepository([running]),
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    addTearDown(getIt.reset);
    final categories = defaultCategories;
    ExpenseCategory byId(String id) => categories.firstWhere((c) => c.id == id);
    final state = ExpenseState(
      status: ExpenseBlocStatus.loaded,
      categories: categories,
      initialDate: today,
      initialTime: today.add(const Duration(hours: 13, minutes: 10)),
      quickAddLoad: QuickAddLoad.loaded,
      quickAddBudget: running,
      quickAddInput: SafeToSpendInput(
        budgetId: running.id,
        budgetName: running.name,
        currency: 'INR',
        startDate: running.startDate,
        endDate: running.endDate,
        today: today,
        budgetAmount: 30000,
        periodSpent: 11200,
        todaySpent: 300,
        commitments: const [],
      ),
      frequentCategories: [
        byId('food'),
        byId('grocery'),
        byId('travel'),
        byId('fuel'),
        byId('shopping'),
      ],
    );
    final form = BlocProvider<ExpenseBloc>(
      create: (_) => _StaticExpenseBloc(state),
      child: const ExpenseFormScreen(
        prefill: ExpensePrefill(
          amount: '220',
          note: 'Vegetables',
          categoryId: 'grocery',
          budgetId: 'personal',
        ),
      ),
    );
    await expectGoldenMatrix(tester, 'expense_form', form);
  }, skip: goldenSkip);

  testWidgets('expense details', (tester) async {
    await getIt.reset();
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: StubBudgetRepository([october]),
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    addTearDown(getIt.reset);
    final gift = spent(
      'gift',
      2200,
      'shopping',
      DateTime(2026, 10, 7),
      19,
      30,
      note: 'Birthday gift for Ananya',
      receipt: '/missing/receipt.jpg',
    );
    final state = ExpenseState(
      status: ExpenseBlocStatus.loaded,
      expense: gift.copyWith(tags: ['family', 'birthday']),
      categories: defaultCategories,
    );
    final details = BlocProvider<ExpenseBloc>(
      create: (_) => _StaticExpenseBloc(state),
      child: const ExpenseDetailsScreen(expenseId: 'gift'),
    );
    // The receipt's file is checked off the build: let that finish first.
    // Fonts first, or text laid out in this frame keeps the test font when
    // this test runs on its own.
    await loadAppFonts();
    await tester.pumpWidget(
      goldenFrame(child: details, brightness: Brightness.dark, textScale: 1),
    );
    // The details wait for the budgets (UX-082), then build the receipt.
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await expectGoldenMatrix(
      tester,
      'expense_details',
      details,
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);
}
