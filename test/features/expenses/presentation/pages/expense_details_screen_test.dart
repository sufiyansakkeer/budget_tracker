import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_day_targets_usecase.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/constants/app_spacing.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/app_surface.dart';
import 'package:monivo/core/widgets/fact_rows.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/usecases/get_bill_by_id_usecase.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/pages/expense_details_screen.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../expense_test_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';
import 'package:monivo/core/dates/date_range_format.dart';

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
  final day = DateTime(2026, 10, 6);
  final dinner = ExpenseEntity(
    id: 'e1',
    budgetId: 'muscat',
    amount: 12.75,
    categoryId: 'food',
    note: 'Dinner',
    date: day,
    time: day.add(const Duration(hours: 20, minutes: 15)),
    tags: const ['friends'],
    createdAt: day,
    updatedAt: day,
  );

  setUp(() async {
    await getIt.reset();
    expenses = MemoryExpenseRepository()..store[dinner.id] = dinner;
    budgets = StubBudgetRepository([
      testBudget(
        id: 'muscat',
        name: 'Muscat',
        currency: 'OMR',
        start: DateTime(2026, 10, 1),
        end: DateTime(2026, 10, 31),
      ),
    ]);
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
  });
  tearDown(() async {
    ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>();
    await getIt.reset();
  });

  Future<void> pumpDetails(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
    bool settle = true,
    GetSafeToSpendUseCase? safeToSpend,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = memoryExpenseBloc(
      expenses,
      budgets,
      safeToSpend: safeToSpend,
    );
    addTearDown(bloc.close);
    final router = GoRouter(
      initialLocation: '/app/expenses',
      routes: [
        GoRoute(
          path: '/app/expenses',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push('/details'),
                child: const Text('List'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/details',
          builder: (_, _) => BlocProvider<ExpenseBloc>.value(
            value: bloc,
            child: const ExpenseDetailsScreen(expenseId: 'e1'),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    await tester.tap(find.text('List'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // The placeholder shimmers until the budgets arrive.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('shows the expense facts first, in its budget\'s currency', (
    tester,
  ) async {
    await pumpDetails(tester);

    expect(find.byType(AppSurface), findsNothing);
    expect(find.byType(FactRows), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text(AppMoney.format(12.75, currency: 'OMR')), findsOneWidget);
    expect(find.textContaining(', from Muscat'), findsOneWidget);
    // UX-093: the device's 12/24-hour format, through the shared helper.
    final context = tester.element(find.text('Dinner'));
    expect(find.text(AppDates.time(context, dinner.time)), findsOneWidget);
    expect(find.text('#friends'), findsOneWidget);
  });

  testWidgets('says how much of that day\'s amount it took', (tester) async {
    getIt.registerSingleton<GetDayTargetsUseCase>(
      _DayTargets({
        day: DayTarget(date: day, target: 25.5, spent: 12.75, result: 12.75),
      }),
    );
    await pumpDetails(tester);

    expect(find.text('Share of the day'), findsOneWidget);
    expect(
      find.text(
        "50% of ${AppMoney.format(25.5, currency: 'OMR', floored: true)}",
      ),
      findsOneWidget,
    );
  });

  testWidgets('without the day\'s amount, no share', (tester) async {
    await pumpDetails(tester);
    expect(find.text('Share of the day'), findsNothing);
  });

  testWidgets('a failed read offers a retry, not "not found"', (tester) async {
    expenses.failReadById = 'database is locked';
    await pumpDetails(tester);

    expect(find.text("Couldn't open this expense"), findsOneWidget);
    expect(find.text('Expense not found'), findsNothing);
    expect(find.textContaining('database is locked'), findsNothing);

    expenses.failReadById = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Dinner'), findsWidgets);
  });

  testWidgets('delete asks first; Keep keeps it, Delete closes and Undo '
      'brings it back', (tester) async {
    await pumpDetails(tester);
    await tester.tap(find.byKey(const Key('deleteExpenseButton')));
    await tester.pumpAndSettle();
    expect(find.text('Delete Dinner?'), findsOneWidget);
    // Keep holds the focus.
    final keep = tester.widget<TextButton>(
      find.byKey(const Key('deleteExpenseKeep')),
    );
    expect(keep.autofocus, isTrue);
    await tester.tap(find.byKey(const Key('deleteExpenseKeep')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(expenses.store['e1'], dinner);
    expect(find.byType(ExpenseDetailsScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('deleteExpenseButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    // The notice counts down 4 s and then closes: don't settle past it.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ExpenseDetailsScreen), findsNothing);
    expect(expenses.store, isEmpty);
    expect(find.byKey(const Key('undoDeleteSnackBar')), findsOneWidget);

    await tester.tap(find.byKey(const Key('undoDeleteAction')));
    await tester.pumpAndSettle();
    expect(expenses.store['e1'], dinner);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
      await pumpDetails(tester, size: Size(width, 900), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  // UX-059: nothing showed that an expense paid a bill.
  testWidgets('a bill payment names the bill it paid', (tester) async {
    expenses.store['e1'] = dinner.copyWith(billId: 'rent');
    getIt.registerSingleton<GetBillByIdUseCase>(
      GetBillByIdUseCase(
        repository: SafeSpendFakeBillRepository([
          BillEntity(
            id: 'rent',
            title: 'Rent',
            amount: 12.75,
            currency: 'OMR',
            category: BillCategory.rent,
            dueDate: day,
            createdAt: day,
            updatedAt: day,
          ),
        ]),
      ),
    );
    budgets.budgets['home'] = testBudget(
      id: 'home',
      name: 'Home',
      currency: 'OMR',
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
    );
    await pumpDetails(tester, safeToSpend: _OctoberToday());

    expect(find.text('Paid bill'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
    // What deleting or moving it does, said once, under the bill.
    final hint = find.textContaining(
      'If you delete or move this expense, Rent stays paid. '
      '${AppMoney.format(12.75, currency: 'OMR')} goes back to Free to '
      'spend and today’s amount becomes ',
    );
    expect(hint, findsOneWidget);
    expect(find.textContaining('stays paid'), findsOneWidget);
    expect(find.text('Unlinks the bill. Can’t be undone.'), findsOneWidget);
    // The bill is one tap away, where Mark unpaid lives.
    expect(
      find.descendant(
        of: find.byKey(const Key('expensePaidBillRow')),
        matching: find.byIcon(Icons.chevron_right_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('an expense that paid no bill shows no bill', (tester) async {
    await pumpDetails(tester);
    expect(find.text('Paid bill'), findsNothing);
  });

  // UX-060: the list said "Expense updated" and details "Moved to …",
  // neither with Undo.
  testWidgets('a move says where to, and Undo moves it back', (tester) async {
    budgets.budgets['salalah'] = testBudget(
      id: 'salalah',
      name: 'Salalah',
      currency: 'OMR',
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
    );
    await pumpDetails(tester);

    await tester.tap(find.byKey(const Key('moveExpenseBudgetButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('moveTarget_salalah')));
    // The notice counts down 4 s and then closes: don't settle past it.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(expenses.store['e1']!.budgetId, 'salalah');
    expect(
      find.text(
        'Dinner ${AppMoney.format(12.75, currency: 'OMR')} moved to '
        'Salalah',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.textContaining(', from Salalah'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(expenses.store['e1']!.budgetId, 'muscat');
    expect(find.textContaining(', from Muscat'), findsOneWidget);
  });

  testWidgets('a moved bill payment offers no Undo: it left its bill', (
    tester,
  ) async {
    expenses.store['e1'] = dinner.copyWith(billId: 'rent');
    budgets.budgets['salalah'] = testBudget(
      id: 'salalah',
      name: 'Salalah',
      currency: 'OMR',
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
    );
    await pumpDetails(tester);

    await tester.tap(find.byKey(const Key('moveExpenseBudgetButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('moveTarget_salalah')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Dinner ${AppMoney.format(12.75, currency: 'OMR')} moved to '
        'Salalah',
      ),
      findsOneWidget,
    );
    expect(find.text('Undo'), findsNothing);
  });

  // UX-064: the receipt was checked with sync file IO on every build,
  // decoded at full size and unlabelled.
  testWidgets('a receipt opens as a photo, decoded at its display size, '
      'and labelled', (tester) async {
    final dir = Directory.systemTemp.createTempSync('receipt');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/r.jpg')..writeAsBytesSync([0, 1, 2]);
    expenses.store['e1'] = dinner.copyWith(receiptImagePath: file.path);
    await pumpDetails(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(Image), findsNothing);
    await tester.tap(find.text('Open photo'));
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.semanticLabel, 'Receipt photo');
    final resized = image.image as ResizeImage;
    expect(resized.width, inInclusiveRange(1, 400));
  });

  testWidgets('the receipt row keeps its height while the file is checked', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('receipt');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/r.jpg')..writeAsBytesSync([0, 1, 2]);
    expenses.store['e1'] = dinner.copyWith(receiptImagePath: file.path);
    await pumpDetails(tester);
    final row = find.ancestor(
      of: find.text('Receipt'),
      matching: find.byType(ConstrainedBox),
    );
    final checking = tester.getSize(row.first).height;
    expect(find.text('Open photo'), findsNothing);

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Open photo'), findsOneWidget);
    expect(tester.getSize(row.first).height, checking);
  });

  testWidgets('a receipt whose file is gone says so in ink, and Remove '
      'receipt clears it with Undo', (tester) async {
    expenses.store['e1'] = dinner.copyWith(
      receiptImagePath: '/nonexistent/receipt.jpg',
    );
    await pumpDetails(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Receipt file is missing'), findsNothing);
    expect(find.text('This photo isn’t on this phone'), findsOneWidget);
    expect(
      find.text(
        'It may have been deleted, or it came from another phone’s backup.',
      ),
      findsOneWidget,
    );
    // Not crimson: crimson is kept for over.
    final over = AppTheme.lightTheme.colorScheme.error;
    expect(
      tester
          .widgetList<Text>(find.byType(Text))
          .where((t) => t.style?.color == over),
      isEmpty,
    );

    await tester.ensureVisible(find.byKey(const Key('removeMissingReceipt')));
    await tester.tap(find.byKey(const Key('removeMissingReceipt')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(expenses.store['e1']!.receiptImagePath, isNull);
    expect(find.text('Receipt removed'), findsOneWidget);
    expect(find.text('This photo isn’t on this phone'), findsNothing);

    await tester.tap(find.byKey(const Key('undoReceiptRemoved')));
    await tester.pumpAndSettle();
    expect(expenses.store['e1']!.receiptImagePath, '/nonexistent/receipt.jpg');
  });

  testWidgets('the details clear the side and bottom insets (UX-063)', (
    tester,
  ) async {
    // The route covers the navigation bar, so the gesture bar and a
    // landscape notch are this screen's to clear.
    tester.view.padding = const FakeViewPadding(left: 44, bottom: 34);
    addTearDown(tester.view.resetPadding);
    await pumpDetails(tester);

    final padding =
        tester.widget<ListView>(find.byType(ListView).first).padding!
            as EdgeInsets;
    expect(padding.left, AppSpacing.md + 44);
    expect(padding.bottom, AppSpacing.md + 34);
  });

  // UX-083: "Expense not found" showed in the empty state and a SnackBar.
  testWidgets('a missing expense says so once', (tester) async {
    expenses.store.clear();
    await pumpDetails(tester);

    expect(find.text('Expense not found'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  // UX-076: Undo from details never said whether it worked.
  testWidgets('Undo says the expense is back', (tester) async {
    await pumpDetails(tester);
    await tester.tap(find.byKey(const Key('deleteExpenseButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    // The notice counts down 4 s and then closes: don't settle past it.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.byKey(const Key('undoDeleteAction')));
    await tester.pumpAndSettle();
    // Out of sight (the details closed), so a notice names it.
    expect(
      find.text('Dinner ${AppMoney.format(12.75, currency: 'OMR')} is back'),
      findsOneWidget,
    );
  });

  testWidgets('an Undo that fails says so', (tester) async {
    await pumpDetails(tester);
    await tester.tap(find.byKey(const Key('deleteExpenseButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    // The notice counts down 4 s and then closes: don't settle past it.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expenses.failWrites = 'disk full';
    await tester.tap(find.byKey(const Key('undoDeleteAction')));
    await tester.pumpAndSettle();
    expect(
      find.text("Couldn't restore the expense. Try again."),
      findsOneWidget,
    );
    expect(expenses.store, isEmpty);
  });

  // UX-082: the amount showed in ₹ until the budgets were read.
  testWidgets('the amount waits for its budget\'s currency', (tester) async {
    final gated = _GatedBudgetRepository(budgets.budgets.values.toList());
    getIt.unregister<ManageBudgetUseCase>();
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: gated,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    await pumpDetails(tester, settle: false);
    // Runs before the bloc closes, so a failed check never hangs it.
    addTearDown(() {
      if (!gated.gate.isCompleted) gated.gate.complete();
    });

    expect(find.text(AppMoney.format(12.75, currency: null)), findsNothing);
    expect(find.text('Unknown budget'), findsNothing);

    gated.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(AppMoney.format(12.75, currency: 'OMR')), findsOneWidget);
  });
}

class _DayTargets implements GetDayTargetsUseCase {
  final Map<DateTime, DayTarget> targets;
  _DayTargets(this.targets);

  @override
  Future<Map<DateTime, DayTarget>> call(
    String budgetId, {
    DateTime? referenceDate,
  }) async => targets;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Today's Safe Spending of the Muscat budget on 8 Oct 2026, worked out by
/// the engine, with what a delete would leave.
class _OctoberToday implements GetSafeToSpendUseCase {
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  SafeToSpendInput get _input => SafeToSpendInput(
    budgetId: 'muscat',
    budgetName: 'Muscat',
    currency: 'OMR',
    startDate: DateTime(2026, 10, 1),
    endDate: DateTime(2026, 10, 31),
    today: DateTime(2026, 10, 8),
    budgetAmount: 600,
    periodSpent: 120,
    todaySpent: 0,
    committedSpentInPeriod: 12.75,
    commitments: const [],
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
