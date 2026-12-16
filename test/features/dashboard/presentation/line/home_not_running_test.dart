import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/domain/services/bill_occurrence_enumerator.dart';
import 'package:monivo/features/dashboard/domain/services/next_period_planner.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/domain/services/period_ending.dart';
import 'package:monivo/features/dashboard/presentation/line/home_budget_actions.dart';
import 'package:monivo/features/dashboard/presentation/line/home_ending.dart';
import 'package:monivo/features/dashboard/presentation/line/home_no_budget.dart';
import 'package:monivo/features/dashboard/presentation/line/new_period_handover.dart';
import 'package:monivo/features/dashboard/presentation/line/home_set_up_focus.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/budget/domain/services/new_period_undo.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../pay_later/presentation/fake_pay_later_summary_cubit.dart';
import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';

class _StaticDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  _StaticDashboardBloc(super.initialState) {
    on<DashboardEvent>((_, _) {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Budgets in memory, with what was asked of them.
class _Budgets implements ManageBudgetUseCase {
  final Map<String, BudgetEntity> store = {};
  String? active;
  final List<BudgetEntity> created = [];
  final List<BudgetEntity> updated = [];
  final List<String> deleted = [];

  /// When set, a create waits for it (a slow write).
  Completer<void>? hold;

  @override
  Future<BudgetEntity> create(BudgetEntity budget) async {
    created.add(budget);
    await hold?.future;
    return store[budget.id] = budget;
  }

  @override
  Future<BudgetEntity> update(BudgetEntity budget) async {
    updated.add(budget);
    return store[budget.id] = budget;
  }

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    store.remove(id);
  }

  @override
  Future<BudgetEntity?> getById(String id) async => store[id];

  @override
  Future<void> setActive(String id) async => active = id;

  @override
  Future<BudgetEntity?> getActive() async => store[active];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Bills in memory; a transaction just runs.
class _Bills implements BillRepository {
  final Map<String, BillEntity> store;

  _Bills(List<BillEntity> bills) : store = {for (final b in bills) b.id: b};

  @override
  Future<T> transaction<T>(Future<T> Function() action) => action();

  @override
  Future<BillEntity?> getBillById(String id) async => store[id];

  @override
  Future<void> updateBill(BillEntity bill) async => store[bill.id] = bill;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _created = DateTime(2026, 10, 1);

BudgetEntity _budget(
  String id,
  String name,
  DateTime start,
  DateTime end, {
  double amount = 30000,
  double? kept,
  double? savings,
}) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: amount,
  remainingAmount: amount,
  currency: 'INR',
  startDate: start,
  endDate: end,
  createdAt: _created,
  updatedAt: _created,
  reservedAmount: kept,
  savingsTarget: savings,
);

BillEntity _bill(String id, double amount, DateTime due, {String? budgetId}) =>
    BillEntity(
      id: id,
      title: id[0].toUpperCase() + id.substring(1),
      amount: amount,
      currency: 'INR',
      category: BillCategory.utilities,
      dueDate: due,
      isRecurring: true,
      recurrenceType: RecurrenceType.monthly,
      createdAt: _created,
      updatedAt: _created,
      budgetId: budgetId,
    );

void main() {
  late _Budgets budgets;
  late _Bills bills;
  late InMemoryExpenseRepository expenses;

  setUp(() async {
    await getIt.reset();
    budgets = _Budgets();
    bills = _Bills(const []);
    expenses = InMemoryExpenseRepository();
    getIt.registerSingleton<ManageBudgetUseCase>(budgets);
    getIt.registerFactory<BillRepository>(() => bills);
    getIt.registerSingleton<ExpenseRepository>(expenses);
  });

  /// An expense in [budgetId] on [day], added while Undo is up.
  ExpenseEntity spend(String id, String budgetId, DateTime day) =>
      ExpenseEntity(
        id: id,
        budgetId: budgetId,
        amount: 120,
        categoryId: 'food',
        date: day,
        time: day,
        createdAt: day,
        updatedAt: day,
      );

  tearDown(() async {
    HomeBudgetActions.clock = DateTime.now;
    NewPeriodHandover.reset();
    await getIt.reset();
  });

  Future<void> pump(WidgetTester tester, DashboardState state) async {
    final bloc = _StaticDashboardBloc(state);
    addTearDown(bloc.close);
    final payLater = FakePayLaterSummaryCubit();
    addTearDown(payLater.close);
    tester.view.physicalSize = const Size(720, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<DashboardBloc>.value(value: bloc),
            BlocProvider<PayLaterSummaryCubit>.value(value: payLater),
          ],
          child: const DashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('no budget yet: set it up here', () {
    final today = DateTime(2026, 12, 9);
    final amount = find.byKey(const Key('noBudgetAmount'));
    final start = find.byKey(const Key('startBudgetHere'));
    Finder field() =>
        find.descendant(of: amount, matching: find.byType(EditableText));

    test('the likely paydays are the next 1st and the month’s last day, a '
        'month on when at most a day away', () {
      expect(NoBudgetSetUp.likelyPaydays(today), [
        DateTime(2027, 1, 1),
        DateTime(2026, 12, 31),
      ]);
      expect(NoBudgetSetUp.likelyPaydays(DateTime(2026, 12, 30)), [
        DateTime(2027, 1, 1),
        DateTime(2027, 1, 31),
      ]);
      expect(NoBudgetSetUp.likelyPaydays(DateTime(2026, 12, 31)), [
        DateTime(2027, 2, 1),
        DateTime(2027, 1, 31),
      ]);
    });

    testWidgets('the figure leads as the amount is typed; Start creates '
        'December, active, with Undo', (tester) async {
      await pump(tester, DashboardEmpty(today: today));
      expect(find.byKey(const Key('noBudgetPreviewWaiting')), findsOneWidget);
      expect(
        find.text('Enter an amount to see Today’s Safe Spending here.'),
        findsOneWidget,
      );
      // No budget at all: no title bar, Restore is offered.
      expect(find.text('No budget yet'), findsNothing);
      expect(find.byKey(const Key('restoreBackup')), findsOneWidget);

      await tester.enterText(field(), '20000');
      await tester.pumpAndSettle();
      // ₹20,000 until the day before Fri 1 Jan: 23 days, floored.
      expect(
        find.bySemanticsLabel(RegExp(r'would be ₹869\.56')),
        findsOneWidget,
      );
      expect(
        find.textContaining('₹20,000 over 23 days, today to Thu 31 Dec.'),
        findsOneWidget,
      );

      // Paid Thu 31 Dec: it ends Wed 30 Dec, 22 days.
      await tester.tap(find.byKey(const Key('payday_1')));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'would be ₹909\.09')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('payday_0')));
      await tester.pumpAndSettle();

      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final b = budgets.created.single;
      expect(b.name, 'December');
      expect(b.monthlyAmount, 20000);
      expect(b.currency, 'INR');
      expect(b.startDate, today);
      expect(b.endDate, DateTime(2026, 12, 31));
      expect(budgets.active, b.id);
      expect(find.text('December budget started.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('undoCreateBudget')));
      await tester.pumpAndSettle();
      expect(budgets.deleted, [b.id]);
    });

    testWidgets('Undo after an expense was added to the new budget deletes '
        'nothing: there is no budget to move it to, so it says why', (
      tester,
    ) async {
      await pump(tester, DashboardEmpty(today: today));
      await tester.enterText(field(), '20000');
      await tester.pumpAndSettle();
      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final december = budgets.created.single;
      await expenses.createExpense(spend('lunch', december.id, today));

      await tester.tap(find.byKey(const Key('undoCreateBudget')));
      await tester.pumpAndSettle();
      expect(budgets.deleted, isEmpty);
      expect(budgets.active, december.id);
      expect(expenses.store['lunch']!.budgetId, december.id);
      expect(find.text(NewPeriodUndo.refused), findsOneWidget);
    });

    testWidgets('Start with the amount empty focuses it and says what is '
        'missing; nothing is created', (tester) async {
      await pump(tester, DashboardEmpty(today: today));
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(find.text('Add the money you have first'), findsOneWidget);
      expect(tester.widget<EditableText>(field()).focusNode.hasFocus, isTrue);
      expect(budgets.created, isEmpty);

      await tester.enterText(field(), '500');
      await tester.pumpAndSettle();
      expect(find.text('Add the money you have first'), findsNothing);
    });

    testWidgets('Start over the limit says Monivo can’t hold it; nothing '
        'is created', (tester) async {
      await pump(tester, DashboardEmpty(today: today));
      await tester.enterText(field(), '1000000000000');
      await tester.pumpAndSettle();
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(find.text('That’s more than Monivo can hold'), findsOneWidget);
      expect(tester.widget<EditableText>(field()).focusNode.hasFocus, isTrue);
      expect(budgets.created, isEmpty);

      await tester.enterText(field(), '500');
      await tester.pumpAndSettle();
      expect(find.text('That’s more than Monivo can hold'), findsNothing);
    });

    testWidgets('“Set up on Today” from the + focuses the amount', (
      tester,
    ) async {
      HomeSetUpFocus.request();
      await pump(tester, DashboardEmpty(today: today));
      expect(tester.widget<EditableText>(field()).focusNode.hasFocus, isTrue);
      expect(HomeSetUpFocus.requested.value, isFalse);
    });

    testWidgets('an archived budget prefills the amount and moves its unpaid '
        'bills; the figure counts them, and Undo puts them back', (
      tester,
    ) async {
      final november = _budget(
        'nov',
        'November',
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        amount: 28000,
      ).copyWith(isArchived: true);
      final all = [
        _bill('electricity', 1850, DateTime(2026, 12, 15), budgetId: 'nov'),
        _bill('water', 350, DateTime(2026, 12, 20), budgetId: 'nov'),
        // Linked to no budget: disclosed, never set aside.
        _bill('netflix', 649, DateTime(2026, 12, 18)),
      ];
      bills = _Bills(all);
      await pump(
        tester,
        DashboardEmpty(
          today: today,
          carry: HomeCarry(from: november, bills: all, budgets: [november]),
        ),
      );
      expect(
        find.textContaining('From November, now archived.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Electricity ₹1,850 and Water ₹350.'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Netflix ₹649 isn’t linked, so it isn’t set aside.',
        ),
        findsOneWidget,
      );
      // (28,000 − 2,200) ÷ 23 = 1,121.73.
      expect(
        find.bySemanticsLabel(RegExp(r'would be ₹1,121\.73')),
        findsOneWidget,
      );
      expect(
        find.text(
          '₹28,000 less ₹2,200 of bills, over 23 days, today to Thu '
          '31 Dec.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('restoreBackup')), findsNothing);

      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final december = budgets.created.single;
      expect(december.name, 'December');
      expect(december.monthlyAmount, 28000);
      expect(december.isArchived, isFalse);
      expect(budgets.active, december.id);
      expect(bills.store['electricity']!.budgetId, december.id);
      expect(bills.store['water']!.budgetId, december.id);
      expect(bills.store['netflix']!.budgetId, isNull);

      await tester.tap(find.byKey(const Key('undoCreateBudget')));
      await tester.pumpAndSettle();
      expect(bills.store['electricity']!.budgetId, 'nov');
      expect(bills.store['water']!.budgetId, 'nov');
      expect(budgets.deleted, [december.id]);
      expect(budgets.active, 'nov');
    });

    testWidgets('a budget still running is offered under the set-up', (
      tester,
    ) async {
      final personal = safeToSpend(
        budgetId: 'personal',
        name: 'Personal',
        today: today,
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
        amount: 6200,
      );
      await pump(
        tester,
        DashboardEmpty(today: today, otherBudgetLimits: [limitFor(personal)]),
      );
      expect(find.text('No active budget'), findsOneWidget);
      expect(find.text('Or use a budget you have'), findsOneWidget);
      expect(find.byKey(const ValueKey('running_personal')), findsOneWidget);

      // The running budget's sheet makes it active.
      await tester.tap(find.byKey(const ValueKey('running_personal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('makeActive')));
      await tester.pumpAndSettle();
      expect(budgets.active, 'personal');
    });
  });

  group('not started: preview the first day', () {
    final entity = safeToSpend(
      today: DateTime(2026, 7, 25),
      commitments: [bill('rent', 12000, DateTime(2026, 8, 5), title: 'Rent')],
    );

    testWidgets('“Start it today instead?” shows both ways, then moves the '
        'start to today, with Undo', (tester) async {
      HomeBudgetActions.clock = () => DateTime(2026, 7, 25, 9, 10);
      final stored = _budget(
        'b1',
        'Groceries',
        DateTime(2026, 8, 1),
        DateTime(2026, 8, 31),
        amount: 22000,
      );
      budgets.store['b1'] = stored;
      await pump(
        tester,
        DashboardNotRunning(activeBudgetId: 'b1', safeToSpend: entity),
      );
      // 10,000 over 31 + 7 days.
      expect(
        find.textContaining('runs 38 days, at about ₹263.15'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('seeWhatChanges')));
      await tester.pumpAndSettle();
      expect(find.text('Start Groceries today?'), findsOneWidget);
      expect(find.text('₹322.58 a day'), findsOneWidget);
      expect(find.text('about ₹263.15 a day'), findsOneWidget);

      await tester.tap(find.byKey(const Key('startTodayConfirm')));
      await tester.pumpAndSettle();
      expect(budgets.updated.single.startDate, DateTime(2026, 7, 25));
      expect(find.text('Groceries starts today.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('undoStartToday')));
      await tester.pumpAndSettle();
      expect(budgets.updated.last.startDate, DateTime(2026, 8, 1));
    });

    testWidgets('a budget running today is listed instead of the notice', (
      tester,
    ) async {
      final personal = safeToSpend(
        budgetId: 'personal',
        name: 'Personal',
        today: DateTime(2026, 7, 25),
        start: DateTime(2026, 7, 15),
        end: DateTime(2026, 8, 14),
        amount: 5000,
      );
      await pump(
        tester,
        DashboardNotRunning(
          activeBudgetId: 'b1',
          safeToSpend: entity,
          otherBudgetLimits: [limitFor(personal)],
        ),
      );
      expect(find.byKey(const Key('noBudgetToday')), findsNothing);
      expect(find.text('Running today'), findsOneWidget);
      expect(find.byKey(const ValueKey('running_personal')), findsOneWidget);
    });
  });

  group('ended: same again, one tap', () {
    // Tue 1 Dec: December starts today, so Home hands November over.
    setUp(() => HomeBudgetActions.clock = () => DateTime(2026, 12, 1, 9));

    final november = _budget(
      'nov',
      'November',
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 30),
      kept: 1000,
      savings: 2000,
    );
    final all = [
      _bill('broadband', 999, DateTime(2026, 12, 3), budgetId: 'nov'),
      _bill('electricity', 2000, DateTime(2026, 12, 15), budgetId: 'nov'),
      _bill('netflix', 649, DateTime(2026, 12, 21)),
    ];
    final plan =
        NextPeriodPlanner(
          enumerator: const BillOccurrenceEnumerator(),
          calculator: SafeToSpendCalculator(BudgetCalculationService()),
        ).plan(
          ended: november,
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
          bills: all,
          budgets: [november],
          today: DateTime(2026, 12, 1),
        );
    DashboardNotRunning ended({double spent = 26360}) => DashboardNotRunning(
      activeBudgetId: 'nov',
      safeToSpend: safeToSpend(
        budgetId: 'nov',
        name: 'November',
        today: DateTime(2026, 12, 1),
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 30),
        amount: 30000,
        periodSpent: spent,
        reserved: 1000,
        savings: 2000,
      ),
      nextPeriod: plan,
    );

    testWidgets('November’s result, then December ready at ₹753.29 a day; '
        'one tap starts it with its bills set aside, and Undo puts it all '
        'back', (tester) async {
      bills = _Bills(all);
      await pump(tester, ended());
      // The ending leads Home (the spec): the verdict, the period to scale
      // and its figures, then "Same again".
      expect(find.text('November ended Mon 30 Nov'), findsOneWidget);
      expect(find.text('Savings goal met'), findsOneWidget);
      // What the period left, enlarged: each piece with its label.
      expect(
        find.text('₹640 more not spent', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('₹1,000 kept aside', findRichText: true), findsWidgets);
      expect(
        find.bySemanticsLabel(RegExp(r'November’s ₹30,000 drawn to scale')),
        findsOneWidget,
      );
      expect(find.text('December is ready to start'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Savings goal met')).dy,
        lessThan(tester.getTopLeft(find.text('December is ready to start')).dy),
      );
      expect(find.text('₹3,648'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'December would start at ₹753\.29')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('startNextPeriod')));
      await tester.pumpAndSettle();
      // Home here never shows December (the bloc is fixed), so the start's
      // notice lands once the handover stops waiting for it.
      expect(find.text('December started.'), findsNothing);
      await tester.pump(NewPeriodHandover.wait);
      await tester.pumpAndSettle();
      final december = budgets.created.single;
      expect(december.name, 'December');
      expect(december.startDate, DateTime(2026, 12, 1));
      expect(december.reservedAmount, 1000);
      expect(budgets.active, december.id);
      for (final id in ['broadband', 'electricity', 'netflix']) {
        expect(bills.store[id]!.budgetId, december.id);
      }
      expect(find.text('December started.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('undoStartNext')));
      await tester.pumpAndSettle();
      expect(bills.store['broadband']!.budgetId, 'nov');
      expect(bills.store['electricity']!.budgetId, 'nov');
      expect(bills.store['netflix']!.budgetId, isNull);
      expect(budgets.deleted, [december.id]);
      expect(budgets.active, 'nov');
    });

    testWidgets('Undo after an expense was added to December keeps it: '
        'November has ended and could not count it, so nothing is deleted', (
      tester,
    ) async {
      bills = _Bills(all);
      budgets.store['nov'] = november;
      await pump(tester, ended());
      await tester.tap(find.byKey(const Key('startNextPeriod')));
      await tester.pumpAndSettle();
      await tester.pump(NewPeriodHandover.wait);
      await tester.pumpAndSettle();
      final december = budgets.created.single;
      await expenses.createExpense(
        spend('lunch', december.id, DateTime(2026, 12, 1)),
      );

      await tester.tap(find.byKey(const Key('undoStartNext')));
      await tester.pumpAndSettle();
      expect(budgets.deleted, isEmpty);
      expect(budgets.active, december.id);
      expect(bills.store['broadband']!.budgetId, december.id);
      expect(expenses.store['lunch']!.budgetId, december.id);
      expect(find.text(NewPeriodUndo.refused), findsOneWidget);
    });

    testWidgets('a double tap starts it once; a slow start says it is '
        'starting', (tester) async {
      bills = _Bills(all);
      await pump(tester, ended());
      budgets.hold = Completer<void>();
      final start = find.byKey(const Key('startNextPeriod'));

      await tester.tap(start);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(start, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 50));
      expect(budgets.created, hasLength(1));
      // Quiet for the first 150 ms, then the button says what is happening.
      expect(find.text('Starting December…'), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Starting December…'), findsOneWidget);
      expect(
        find.descendant(
          of: start,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      budgets.hold!.complete();
      await tester.pump();
      await tester.pumpAndSettle();
      await tester.pump(NewPeriodHandover.wait);
      await tester.pumpAndSettle();
      expect(budgets.created, hasLength(1));
      expect(find.text('Starting December…'), findsNothing);
      expect(find.text('December started.'), findsOneWidget);
    });

    testWidgets('after an overspend, changing the amount leads', (
      tester,
    ) async {
      await pump(tester, ended(spent: 30860));
      expect(find.text('November ran ₹860 over'), findsOneWidget);
      final change = find.byKey(const Key('changeNextPeriod'));
      final start = find.byKey(const Key('startNextPeriod'));
      expect(tester.widget(change), isA<FilledButton>());
      expect(find.text('Start December as it is'), findsOneWidget);
      expect(
        tester.getTopLeft(change).dy,
        lessThan(tester.getTopLeft(start).dy),
      );
    });
  });

  group('the ending waits on Home', () {
    late SharedPreferences prefs;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      EndingStore.prefs = () => prefs;
    });
    tearDown(() => EndingStore.prefs = () => null);

    DashboardNotRunning ended({double spent = 26360, double? savings = 2000}) =>
        DashboardNotRunning(
          activeBudgetId: 'nov',
          safeToSpend: safeToSpend(
            budgetId: 'nov',
            name: 'November',
            today: DateTime(2026, 12, 1),
            start: DateTime(2026, 11, 1),
            end: DateTime(2026, 11, 30),
            amount: 30000,
            periodSpent: spent,
            reserved: 1000,
            savings: savings,
          ),
        );

    testWidgets('it plays once, then shows at rest; it is stored as seen', (
      tester,
    ) async {
      await pump(tester, ended());
      expect(find.text('Savings goal met'), findsOneWidget);
      final stored = EndingStore.read()!;
      expect(stored.id, 'nov');
      expect(stored.verdict, EndingVerdict.savingsMet);
      expect(stored.folded, isNull);
      // A later visit: no motion, the block at rest.
      await tester.pumpWidget(const SizedBox());
      await pump(tester, ended());
      expect(find.byKey(const Key('periodEnding')), findsOneWidget);
    });

    testWidgets('no savings goal: it closed under, in Reports’ words', (
      tester,
    ) async {
      await pump(tester, ended(savings: null));
      expect(find.text('November closed ₹3,640 under'), findsOneWidget);
    });

    testWidgets('folded today (started, or its days opened): one row, '
        'then the muted recap after midnight', (tester) async {
      EndingStore.write(
        EndingRecord.of(ended().safeToSpend).foldedOn(DateTime(2026, 12, 1)),
      );
      await pump(tester, ended());
      expect(find.byKey(const Key('periodEnding')), findsNothing);
      expect(find.text('November: savings goal met'), findsOneWidget);
      expect(
        find.text('Ended Mon 30 Nov. Here until midnight, then in Reports.'),
        findsOneWidget,
      );

      EndingStore.write(
        EndingRecord.of(ended().safeToSpend).foldedOn(DateTime(2026, 11, 30)),
      );
      await tester.pumpWidget(const SizedBox());
      await pump(tester, ended());
      expect(find.byKey(const Key('endedRecap')), findsOneWidget);
    });

    testWidgets('the next period’s Home keeps the folded row until '
        'midnight', (tester) async {
      // Folded on Wed 9 Dec, the day Home shows December.
      EndingStore.write(
        EndingRecord.of(ended().safeToSpend).foldedOn(DateTime(2026, 12, 9)),
      );
      await pump(tester, homeState(HomeScenario.morning));
      expect(find.byKey(const Key('endingFoldRow')), findsOneWidget);
      expect(find.text('November: savings goal met'), findsOneWidget);

      EndingStore.write(
        EndingRecord.of(ended().safeToSpend).foldedOn(DateTime(2026, 12, 8)),
      );
      await tester.pumpWidget(const SizedBox());
      await pump(tester, homeState(HomeScenario.morning));
      expect(find.byKey(const Key('endingFoldRow')), findsNothing);
    });

    test('Start folds an ending that was seen, and only that one', () {
      final e = ended().safeToSpend;
      EndingStore.fold('nov', DateTime(2026, 12, 1));
      expect(EndingStore.read(), isNull);
      EndingStore.write(EndingRecord.of(e));
      EndingStore.fold('other', DateTime(2026, 12, 1));
      expect(EndingStore.read()!.folded, isNull);
      EndingStore.fold('nov', DateTime(2026, 12, 1));
      expect(EndingStore.read()!.folded, DateTime(2026, 12, 1));
    });
  });
}
