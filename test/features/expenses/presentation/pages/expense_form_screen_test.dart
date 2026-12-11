import 'dart:async';

import 'package:monivo/core/dates/calendar_dates.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/pages/expense_form_screen.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_copy.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_parts.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../expense_test_fakes.dart';
import '../../../../helpers/haptics_recorder.dart';
import '../../../../helpers/pay_later_fakes.dart';
import 'package:monivo/core/constants/app_copy.dart';

/// Saves only once [gate] completes, so a test can act mid-save.
class _GatedExpenseRepository extends MemoryExpenseRepository {
  final gate = Completer<void>();

  @override
  Future<void> createExpense(ExpenseEntity expense) async {
    await gate.future;
    return super.createExpense(expense);
  }
}

/// Lists budgets only once [gate] completes.
class _GatedBudgetRepository extends StubBudgetRepository {
  final gate = Completer<void>();

  _GatedBudgetRepository(super.initial);

  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async {
    await gate.future;
    return super.getAllBudgets(options: options);
  }
}

void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;

  setUp(() async {
    await getIt.reset();
    expenses = MemoryExpenseRepository();
    final today = DateTime.now();
    budgets = StubBudgetRepository([
      testBudget(
        start: DateTime(today.year, today.month, today.day - 20),
        end: DateTime(today.year, today.month, today.day + 10),
      ),
    ]);
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
  });
  tearDown(() => getIt.reset());

  Future<ExpenseBloc> pumpForm(
    WidgetTester tester, {
    String? expenseId,
    String? copyFromId,
    ExpensePrefill? prefill,
    bool settle = true,
    GetSafeToSpendUseCase? safeToSpend,
  }) async {
    final bloc = memoryExpenseBloc(expenses, budgets, safeToSpend: safeToSpend);
    addTearDown(bloc.close);
    final router = GoRouter(
      initialLocation: '/app/home',
      routes: [
        GoRoute(
          path: '/app/home',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push('/form'),
                child: const Text('Home'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/form',
          builder: (_, _) => BlocProvider<ExpenseBloc>.value(
            value: bloc,
            child: ExpenseFormScreen(
              expenseId: expenseId,
              copyFromId: copyFromId,
              prefill: prefill,
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.tap(find.text('Home'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // Placeholders shimmer until their data arrives.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    return bloc;
  }

  Finder amountField() => find.byType(TextFormField).first;

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('saveExpenseButton')));
    await tester.pumpAndSettle();
  }

  /// Saves and lets the form close, stopping inside the "added" note's
  /// 4 s (pumpAndSettle would run its countdown out).
  Future<void> tapSaveKeepNote(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('saveExpenseButton')));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  group('ExpensePrefill.fromQuery', () {
    test('reads what quick add hands over', () {
      final p = ExpensePrefill.fromQuery({
        'amount': '42.5',
        'note': ' Petrol ',
        'category': 'fuel',
        'date': '2026-10-07',
        'budget': 'personal',
      });
      expect(p.amount, '42.5');
      expect(p.note, 'Petrol');
      expect(p.categoryId, 'fuel');
      expect(p.date, DateTime(2026, 10, 7));
      expect(p.budgetId, 'personal');
    });

    test('ignores anything malformed', () {
      final p = ExpensePrefill.fromQuery({
        'amount': 'abc',
        'date': 'soon',
        'note': '  ',
      });
      expect(p.amount, isNull);
      expect(p.note, isNull);
      expect(p.date, isNull);
      expect(ExpensePrefill.fromQuery(const {}).isEmpty, isTrue);
    });
  });

  testWidgets('"More details" arrives filled in and saves as entered', (
    tester,
  ) async {
    final yesterday = DateTime.now().addDays(-1);
    final day = DateTime(yesterday.year, yesterday.month, yesterday.day);
    await pumpForm(
      tester,
      prefill: ExpensePrefill(
        amount: '42',
        note: 'Petrol',
        categoryId: 'fuel',
        date: day,
        budgetId: 'personal',
      ),
    );

    expect(find.text('42'), findsOneWidget);
    final fuel = tester.widget<AddChip>(
      find.byKey(const Key('formCategory_fuel')),
    );
    expect(fuel.selected, isTrue);
    // An earlier day has no clock time (none is invented); the chip says
    // only the day.
    expect(find.text(AddCopy.dateChip(day, DateTime.now())), findsOneWidget);

    await tapSave(tester);
    final saved = expenses.store.values.single;
    expect(saved.amount, 42);
    expect(saved.note, 'Petrol');
    expect(saved.categoryId, 'fuel');
    expect(saved.date, day);
    expect(saved.budgetId, 'personal');
    expect(saved.hasTime, isFalse);
  });

  testWidgets('the amount is checked on save, not while typing', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(amountField(), '0');
    await tester.pump();
    expect(find.text(ValidationCopy.amountNotPositive), findsNothing);

    await tapSave(tester);
    expect(find.text(ValidationCopy.amountNotPositive), findsOneWidget);
    expect(expenses.store, isEmpty);

    // Typing again clears the message until the next save.
    await tester.enterText(amountField(), '05');
    await tester.pump();
    expect(find.text(ValidationCopy.amountNotPositive), findsNothing);
  });

  testWidgets('a save closes the form at once with a short note', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(amountField(), '120');
    await tester.tap(find.byKey(const Key('formCategory_food')));
    await tester.pump();
    await tapSaveKeepNote(tester);

    expect(expenses.store.values.single.amount, 120);
    expect(find.byType(ExpenseFormScreen), findsNothing);
    // What it was (the category, without a note), with Undo.
    expect(
      find.textContaining('Food ₹120 added', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Undo on the note deletes the expense just added', (
    tester,
  ) async {
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
    addTearDown(() => ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>());
    await pumpForm(tester);
    await tester.enterText(amountField(), '120');
    await tester.tap(find.byKey(const Key('formCategory_food')));
    await tester.pump();
    await tapSaveKeepNote(tester);
    expect(expenses.store, hasLength(1));

    await tester.tap(find.byKey(const Key('undoAddAction')));
    await tester.pumpAndSettle();
    expect(expenses.store, isEmpty);
  });

  testWidgets('closing an untouched form needs no confirmation', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormScreen), findsNothing);
  });

  group('with the keyboard open', () {
    testWidgets('the save button stays above it', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);
      await pumpForm(tester);

      final save = tester.getRect(find.byKey(const Key('saveExpenseButton')));
      expect(save.bottom, lessThanOrEqualTo(800 - 300));
    });

    testWidgets('tapping outside the amount closes it (no Done key on iOS)', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.showKeyboard(amountField());
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.tap(find.text('Paid'));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('choosing a category closes it, from any field', (
      tester,
    ) async {
      // Tall enough that the note and the chips are both on screen.
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpForm(tester);
      await tester.showKeyboard(find.byKey(const Key('expenseNoteField')));
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.tap(find.byKey(const Key('formCategory_food')));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
    });
  });

  testWidgets('closing with something entered asks first', (tester) async {
    await pumpForm(tester);
    await tester.enterText(amountField(), '75');
    await tester.pump();

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this expense?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormScreen), findsOneWidget);
    expect(find.text('75'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormScreen), findsNothing);
    expect(expenses.store, isEmpty);
  });

  testWidgets('the back gesture asks too, even after only a note', (
    tester,
  ) async {
    await pumpForm(tester);
    // The note sits below the fold of a lazily built list.
    final note = find.byKey(const Key('expenseNoteField'));
    await tester.scrollUntilVisible(
      note,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(note, 'Taxi');
    await tester.pump();

    final popped = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(popped, isTrue);
    expect(find.text('Discard this expense?'), findsOneWidget);
  });

  testWidgets('an unchanged edit closes quietly; a changed one asks', (
    tester,
  ) async {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    expenses.store['e1'] = ExpenseEntity(
      id: 'e1',
      budgetId: 'personal',
      amount: 300,
      categoryId: 'food',
      note: 'Dinner',
      date: day,
      time: day.add(const Duration(hours: 20)),
      createdAt: day,
      updatedAt: day,
    );
    await pumpForm(tester, expenseId: 'e1');
    expect(find.text('300'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormScreen), findsNothing);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.enterText(amountField(), '350');
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
  });

  testWidgets('More lists every category, the expense\'s own ticked, and '
      'moves it to one never used', (tester) async {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    ExpenseEntity spent(String id, String category) => ExpenseEntity(
      id: id,
      budgetId: 'personal',
      amount: 100,
      categoryId: category,
      note: id,
      date: day,
      time: day.add(const Duration(hours: 9)),
      createdAt: day,
      updatedAt: day,
    );
    // Five categories used twice each, Health once: Health is sixth, so
    // not one of the chips.
    for (final c in ['food', 'grocery', 'fuel', 'shopping', 'travel']) {
      expenses.store['${c}1'] = spent('${c}1', c);
      expenses.store['${c}2'] = spent('${c}2', c);
    }
    expenses.store['e1'] = spent('e1', 'health');
    await pumpForm(tester, expenseId: 'e1');

    final more = find.byKey(const Key('formCategory_all'));
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();

    expect(find.text('13 categories, most used first'), findsOneWidget);
    expect(find.text('Not used yet'), findsOneWidget);
    // Health, its own category, is there and ticked.
    expect(
      find.descendant(
        of: find.byKey(const Key('allCategory_health')),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    // A category nobody used can be found and chosen.
    await tester.enterText(find.byKey(const Key('categoryFind')), 'ent');
    await tester.pump();
    expect(find.byKey(const Key('allCategory_food')), findsNothing);
    await tester.tap(find.byKey(const Key('allCategory_rent')));
    await tester.pumpAndSettle();

    final chip = tester.widget<AddChip>(
      find.byKey(const Key('formCategory_rent')),
    );
    expect(chip.selected, isTrue);
  });

  group('UX-005: changing an expense to a budget in another currency', () {
    setUp(() {
      final today = DateTime.now();
      budgets.budgets['trip'] = testBudget(
        id: 'trip',
        name: 'Trip',
        currency: 'USD',
        start: DateTime(today.year, today.month, today.day - 20),
        end: DateTime(today.year, today.month, today.day + 10),
      );
      final day = DateTime(today.year, today.month, today.day);
      expenses.store['e1'] = ExpenseEntity(
        id: 'e1',
        budgetId: 'personal',
        amount: 300,
        categoryId: 'food',
        date: day,
        time: day.add(const Duration(hours: 9)),
        createdAt: day,
        updatedAt: day,
      );
    });

    Future<void> pickTrip(WidgetTester tester) async {
      // Budget is under Details, below the first screen.
      final trip = find.byKey(const Key('formBudget_trip'));
      await tester.scrollUntilVisible(
        trip,
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(trip);
      await tester.pumpAndSettle();
    }

    testWidgets('warns, asks before saving, and "Go back" saves nothing', (
      tester,
    ) async {
      await pumpForm(tester, expenseId: 'e1');
      expect(
        find.byKey(const ValueKey('expenseCurrencyChangeWarning')),
        findsNothing,
      );

      await pickTrip(tester);
      expect(
        find.text(
          'Trip uses USD. The amount is not converted, so enter it in USD.',
        ),
        findsOneWidget,
      );

      await tapSave(tester);
      expect(find.text('Count this in USD?'), findsOneWidget);
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(expenses.store['e1']!.budgetId, 'personal', reason: 'not saved');

      await tapSave(tester);
      await tester.tap(find.text('Save in USD'));
      await tester.pumpAndSettle();
      expect(expenses.store['e1']!.budgetId, 'trip');
    });

    testWidgets('the picker names each budget\'s currency when they differ', (
      tester,
    ) async {
      await pumpForm(tester, expenseId: 'e1');

      expect(find.text('Trip · USD'), findsOneWidget);
      expect(find.text('Personal · INR'), findsOneWidget);
    });
  });

  group('OMR budget', () {
    setUp(() {
      final today = DateTime.now();
      budgets.budgets['personal'] = testBudget(
        currency: 'OMR',
        start: DateTime(today.year, today.month, today.day - 20),
        end: DateTime(today.year, today.month, today.day + 10),
      );
    });

    testWidgets('saves an amount to the fils (review: it stopped at two '
        'decimal places)', (tester) async {
      await pumpForm(tester);
      await tester.enterText(amountField(), '7.1259');
      await tester.pump();
      // The field stops at three decimals.
      expect(find.text('7.125'), findsOneWidget);
      await tester.tap(find.byKey(const Key('formCategory_food')));
      await tester.pump();
      await tapSave(tester);

      expect(expenses.store.values.single.amount, 7.125);
    });

    testWidgets('editing shows every saved decimal, never 7.13', (
      tester,
    ) async {
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day);
      expenses.store['omr'] = ExpenseEntity(
        id: 'omr',
        budgetId: 'personal',
        amount: 7.125,
        categoryId: 'food',
        date: day,
        time: day.add(const Duration(hours: 9)),
        createdAt: day,
        updatedAt: day,
      );
      await pumpForm(tester, expenseId: 'omr');

      expect(find.text('7.125'), findsOneWidget);
      expect(find.text('7.13'), findsNothing);
    });

    testWidgets('an expense in an archived budget saves with that budget\'s '
        'decimals', (tester) async {
      // The form listed only unarchived budgets, so the expense's own budget
      // was missing: OMR 7.125 was checked against two decimals and refused.
      final today = DateTime.now();
      budgets.budgets['personal'] = testBudget(
        currency: 'OMR',
        start: DateTime(today.year, today.month, today.day - 20),
        end: DateTime(today.year, today.month, today.day + 10),
        archived: true,
      );
      final day = DateTime(today.year, today.month, today.day);
      expenses.store['omr'] = ExpenseEntity(
        id: 'omr',
        budgetId: 'personal',
        amount: 7.125,
        categoryId: 'food',
        date: day,
        time: day.add(const Duration(hours: 9)),
        createdAt: day,
        updatedAt: day,
      );
      await pumpForm(tester, expenseId: 'omr');

      await tapSave(tester);

      expect(find.textContaining('decimal places'), findsNothing);
      expect(expenses.store['omr']!.amount, 7.125);
      expect(expenses.store['omr']!.budgetId, 'personal');
    });
  });

  group('P3', () {
    Finder listScrollable() => find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    Future<void> scrollTo(WidgetTester tester, Finder finder) =>
        tester.scrollUntilVisible(finder, 200, scrollable: listScrollable());

    void tall(WidgetTester tester) {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    void useBudgets(StubBudgetRepository repo) {
      getIt.unregister<ManageBudgetUseCase>();
      getIt.registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: repo,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      );
    }

    // UX-077: a tag typed but not added with + was dropped on save.
    testWidgets('a tag still being typed is saved with the expense', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.enterText(amountField(), '80');
      await tester.tap(find.byKey(const Key('formCategory_food')));
      await tester.pump();
      final tags = find.widgetWithText(TextField, 'Add a tag');
      await scrollTo(tester, tags);
      await tester.enterText(tags, 'Office');
      await tester.pump();

      await tapSave(tester);

      expect(expenses.store.values.single.tags, ['Office']);
    });

    // UX-077: a new expense moved to another budget closed without asking.
    testWidgets('changing only the budget of a new expense asks before '
        'closing', (tester) async {
      final today = DateTime.now();
      budgets.budgets['trip'] = testBudget(
        id: 'trip',
        name: 'Trip',
        start: DateTime(today.year, today.month, today.day - 20),
        end: DateTime(today.year, today.month, today.day + 10),
      );
      await pumpForm(tester);
      final trip = find.byKey(const Key('formBudget_trip'));
      await scrollTo(tester, trip);
      await tester.tap(trip);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this expense?'), findsOneWidget);
    });

    // UX-078: the picker offered ten years back, whatever the budget.
    testWidgets('the date picker offers only the budget\'s days up to today', (
      tester,
    ) async {
      tall(tester);
      await pumpForm(tester);
      final budget = budgets.budgets['personal']!;
      // The date chip at the top opens the date and the time.
      await tester.tap(find.byKey(const Key('expenseWhenChip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenseDatePicker')));
      await tester.pumpAndSettle();

      final dialog = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      final now = DateTime.now();
      expect(
        dialog.firstDate,
        DateTime(
          budget.startDate.year,
          budget.startDate.month,
          budget.startDate.day,
        ),
      );
      expect(dialog.lastDate, DateTime(now.year, now.month, now.day));
    });

    testWidgets('choosing today again takes its time from the form\'s clock', (
      tester,
    ) async {
      tall(tester);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      ExpenseFormScreen.clock = () => today.add(const Duration(minutes: 187));
      addTearDown(() => ExpenseFormScreen.clock = DateTime.now);
      await pumpForm(
        tester,
        prefill: ExpensePrefill(
          amount: '42',
          date: today.addDays(-1),
          budgetId: 'personal',
        ),
      );
      await tester.tap(find.byKey(const Key('expenseWhenChip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenseDatePicker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      final l10n = MaterialLocalizations.of(
        tester.element(find.byType(DatePickerDialog)),
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        l10n.formatCompactDate(today),
      );
      await tester.tap(find.text(l10n.okButtonLabel));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ExpenseFormScreen));
      final pinned = const TimeOfDay(hour: 3, minute: 7).format(context);
      expect(find.textContaining(pinned), findsWidgets);
    });

    // UX-079: categories that couldn't be read left a shimmer forever.
    testWidgets('categories that cannot be read say so, and Retry loads them', (
      tester,
    ) async {
      expenses.failCategories = 'disk busy';
      await pumpForm(tester);

      expect(find.text("Couldn't load categories."), findsOneWidget);
      expect(find.text('Loading categories'), findsNothing);

      expenses.failCategories = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('formCategory_food')), findsOneWidget);
      expect(find.text("Couldn't load categories."), findsNothing);
    });

    // UX-080: Back during a save offered to discard while it still saved.
    testWidgets('Back does nothing while a save runs', (tester) async {
      final gated = _GatedExpenseRepository();
      expenses = gated;
      await pumpForm(tester);
      addTearDown(() {
        if (!gated.gate.isCompleted) gated.gate.complete();
      });
      await tester.enterText(amountField(), '60');
      await tester.tap(find.byKey(const Key('formCategory_food')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('saveExpenseButton')));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Discard this expense?'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      expect(find.text('Discard this expense?'), findsNothing);
      expect(find.byType(ExpenseFormScreen), findsOneWidget);

      gated.gate.complete();
      await tester.pumpAndSettle();
      expect(expenses.store, hasLength(1));
      expect(find.byType(ExpenseFormScreen), findsNothing);
    });

    // UX-081: the section titles weren't headings.
    testWidgets('the category row is a named group; Details is a heading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester);
      expect(
        find.bySemanticsLabel('Category, most used first'),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Details'));
      expect(
        tester.getSemantics(find.text('Details')),
        containsSemantics(isHeader: true),
      );
      handle.dispose();
    });

    // UX-082: ₹ showed until the budget's currency was known.
    testWidgets('no currency symbol shows before the budget is known', (
      tester,
    ) async {
      final today = DateTime.now();
      final gated = _GatedBudgetRepository([
        testBudget(
          currency: 'OMR',
          start: DateTime(today.year, today.month, today.day - 20),
          end: DateTime(today.year, today.month, today.day + 10),
        ),
      ]);
      useBudgets(gated);
      await pumpForm(tester, settle: false);
      // Runs before the bloc closes, so a failed check never hangs it.
      addTearDown(() {
        if (!gated.gate.isCompleted) gated.gate.complete();
      });

      String? prefix() => tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('expenseAmountField')),
              matching: find.byType(TextField),
            ),
          )
          .decoration!
          .prefixText;
      expect(prefix(), isNull);

      gated.gate.complete();
      await tester.pumpAndSettle();
      expect(prefix(), CurrencyFormatter.symbolFor('OMR'));
    });

    // The spec: the New expense sheet's order, then Details (Budget as
    // chips, tags, the receipt as an outline "Add photo").
    testWidgets('the form keeps the New expense order, then Details', (
      tester,
    ) async {
      tall(tester);
      await pumpForm(tester);

      double top(Finder f) => tester.getTopLeft(f).dy;
      final amount = top(find.byKey(const Key('expenseAmountField')));
      final note = top(find.byKey(const Key('expenseNoteField')));
      final food = top(find.byKey(const Key('formCategory_food')));
      final paid = top(find.byKey(const Key('formPaid_now')));
      final details = top(find.text('Details'));
      final budget = top(find.byKey(const Key('formBudget_personal')));
      expect(amount, lessThan(note));
      expect(note, lessThan(food));
      expect(food, lessThan(paid));
      expect(paid, lessThan(details));
      expect(details, lessThan(budget));
      expect(find.widgetWithText(TextField, 'Add a tag'), findsOneWidget);
      expect(find.text('Add photo'), findsOneWidget);
      expect(find.text('Kept on this phone only.'), findsOneWidget);
      // One filled button; Close is the only other exit.
      expect(find.text('Cancel'), findsNothing);
      expect(find.text('New expense'), findsOneWidget);
    });

    // UX-084: a duplicate kept a budget that had ended, then failed on save.
    testWidgets('a duplicate of an expense in an ended budget starts in the '
        'active one', (tester) async {
      final today = DateTime.now();
      budgets.budgets['old'] = testBudget(
        id: 'old',
        name: 'Old',
        start: DateTime(today.year, today.month, today.day - 60),
        end: DateTime(today.year, today.month, today.day - 30),
      );
      final day = DateTime(today.year, today.month, today.day - 40);
      expenses.store['src'] = ExpenseEntity(
        id: 'src',
        budgetId: 'old',
        amount: 90,
        categoryId: 'food',
        date: day,
        time: day.add(const Duration(hours: 9)),
        createdAt: day,
        updatedAt: day,
      );
      tall(tester);
      await pumpForm(tester, copyFromId: 'src');

      expect(
        tester
            .widget<AddChip>(find.byKey(const Key('formBudget_personal')))
            .selected,
        isTrue,
      );

      // That choice is where the duplicate starts, not an edit to ask about.
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(ExpenseFormScreen), findsNothing);
    });

    testWidgets('a duplicate whose budget still covers today keeps it', (
      tester,
    ) async {
      final today = DateTime.now();
      budgets.budgets['trip'] = testBudget(
        id: 'trip',
        name: 'Trip',
        start: DateTime(today.year, today.month, today.day - 5),
        end: DateTime(today.year, today.month, today.day + 5),
      );
      final day = DateTime(today.year, today.month, today.day);
      expenses.store['src'] = ExpenseEntity(
        id: 'src',
        budgetId: 'trip',
        amount: 90,
        categoryId: 'food',
        date: day,
        time: day.add(const Duration(hours: 9)),
        createdAt: day,
        updatedAt: day,
      );
      tall(tester);
      await pumpForm(tester, copyFromId: 'src');

      expect(
        tester
            .widget<AddChip>(find.byKey(const Key('formBudget_trip')))
            .selected,
        isTrue,
      );
    });
  });

  group('what it does to today, before saving (preview)', () {
    testWidgets('a new expense today shows left today as it is typed', (
      tester,
    ) async {
      await pumpForm(tester, safeToSpend: _TodayInput());
      // The preview platform (spec §2.11): 100 a day, nothing spent.
      expect(
        find.textContaining('₹100.00 left today', findRichText: true),
        findsOneWidget,
      );

      await tester.enterText(amountField(), '40');
      await tester.pump();
      expect(
        find.textContaining(
          '₹60.00 left today  was ₹100.00',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    // The spec: the change that takes today over taps once and says so
    // once; going back under taps nothing.
    testWidgets('crossing today’s amount taps once and is said once', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final announced = <String>[];
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            message,
          ) async {
            final map = message as Map;
            if (map['type'] == 'announce') {
              announced.add((map['data'] as Map)['message'] as String);
            }
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
      await pumpForm(tester, safeToSpend: _TodayInput());
      haptics.clear();

      // 100 a day, 11 days left: 150 is 50 over.
      for (final text in ['1', '15', '150', '1500']) {
        await tester.enterText(amountField(), text);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(haptics.where((h) => h == thresholdHaptic), hasLength(1));
      expect(announced, [
        'Past today’s amount. The overspend is shared by the next 10 days.',
      ]);
      // At 1,500 the period's 1,100 is gone and tomorrow is 0: the engine
      // states no spread (CALCULATION_RULES §Tomorrow), so none is said.
      expect(
        find.text(
          'Outlined: this expense. Today’s amount stays ₹100.00 until '
          'midnight.',
        ),
        findsOneWidget,
      );

      await tester.enterText(amountField(), '15');
      await tester.pumpAndSettle();
      expect(haptics.where((h) => h == thresholdHaptic), hasLength(1));
      expect(announced.last, 'Back within today’s amount.');
    });

    // The form previews on every character typed: its region is not a
    // live region, so a screen reader isn't read the sentence each time.
    testWidgets('the preview is not read out on each keystroke', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester, safeToSpend: _TodayInput());
      SemanticsData region() => tester
          .getSemantics(find.byKey(const Key('todayImpact')))
          .getSemanticsData();
      expect(region().hasFlag(SemanticsFlag.isLiveRegion), isFalse);
      for (final text in ['4', '40']) {
        await tester.enterText(amountField(), text);
        await tester.pump();
        expect(region().hasFlag(SemanticsFlag.isLiveRegion), isFalse);
      }
      handle.dispose();
    });

    testWidgets('editing an expense today previews the change (new − old)', (
      tester,
    ) async {
      final today = DateTime.now();
      final day = DateTime(today.year, today.month, today.day);
      expenses.store['e1'] = ExpenseEntity(
        id: 'e1',
        budgetId: 'personal',
        amount: 30,
        categoryId: 'food',
        date: day,
        time: day,
        createdAt: day,
        updatedAt: day,
      );
      await pumpForm(tester, expenseId: 'e1', safeToSpend: _TodayInput());
      expect(find.byKey(const Key('todayImpact')), findsOneWidget);
      expect(find.text('tap to change'), findsOneWidget);

      await tester.enterText(amountField(), '50');
      await tester.pump();
      // 20 more than it was: 100 − 20 left today.
      expect(
        find.textContaining('₹80.00 left today', findRichText: true),
        findsOneWidget,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(find.text('was ₹30 · tap to change'), findsOneWidget);
    });

    testWidgets('an earlier day says what it takes from the days left', (
      tester,
    ) async {
      final yesterday = DateTime.now().addDays(-1);
      await pumpForm(
        tester,
        safeToSpend: _TodayInput(),
        prefill: ExpensePrefill(
          amount: '110',
          categoryId: 'food',
          date: DateTime(yesterday.year, yesterday.month, yesterday.day),
          budgetId: 'personal',
        ),
      );
      expect(find.byKey(const Key('todayImpact')), findsNothing);
      expect(find.byKey(const Key('earlierDayEffect')), findsOneWidget);
      expect(find.text('An earlier day'), findsOneWidget);
      // 1,100 over 11 days was 100 a day; 990 over 11 is 90.
      expect(find.textContaining('drops by ₹10.00'), findsOneWidget);
      expect(find.text('₹100.00 →'), findsOneWidget);
      // Today's amount and, with nothing spent, what is left today.
      expect(find.text('₹90.00'), findsNWidgets(2));
    });
  });
}

/// 1,100 over the 11 days left of the test budget (it ends in 10 days):
/// 100 a day, nothing spent.
class _TodayInput implements GetSafeToSpendUseCase {
  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return SafeToSpendInput(
      budgetId: budgetId,
      budgetName: 'Personal',
      currency: 'INR',
      startDate: today.subtract(const Duration(days: 20)),
      endDate: DateTime(today.year, today.month, today.day + 10),
      today: today,
      budgetAmount: 1100,
      periodSpent: 0,
      todaySpent: 0,
      commitments: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
