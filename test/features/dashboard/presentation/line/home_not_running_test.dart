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
import 'package:monivo/features/dashboard/presentation/line/home_budget_actions.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';

import '../../../pay_later/presentation/fake_pay_later_summary_cubit.dart';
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

  @override
  Future<BudgetEntity> create(BudgetEntity budget) async {
    created.add(budget);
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

  setUp(() async {
    await getIt.reset();
    budgets = _Budgets();
    bills = _Bills(const []);
    getIt.registerSingleton<ManageBudgetUseCase>(budgets);
    getIt.registerFactory<BillRepository>(() => bills);
  });

  tearDown(() async {
    HomeBudgetActions.clock = DateTime.now;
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
    final create = find.byKey(const Key('createBudgetHere'));

    testWidgets('an amount and the end give today’s figure as it is typed, '
        'and one tap creates it, active', (tester) async {
      await pump(tester, DashboardEmpty(today: today));
      expect(find.byKey(const Key('noBudgetPreviewWaiting')), findsOneWidget);

      await tester.enterText(
        find.descendant(of: amount, matching: find.byType(EditableText)),
        '3000',
      );
      await tester.pumpAndSettle();
      // ₹3,000 over 23 days (9 to 31 Dec), floored.
      expect(
        find.bySemanticsLabel(RegExp(r'would be ₹130\.43')),
        findsOneWidget,
      );
      expect(find.text('₹3,000 over 23 days, to Thu 31 Dec.'), findsOneWidget);
      expect(find.textContaining('Saved as “December”'), findsOneWidget);

      await tester.tap(create);
      await tester.pumpAndSettle();
      final b = budgets.created.single;
      expect(b.name, 'December');
      expect(b.monthlyAmount, 3000);
      expect(b.currency, 'INR');
      expect(b.startDate, today);
      expect(b.endDate, DateTime(2026, 12, 31));
      expect(budgets.active, b.id);
    });

    testWidgets('“A day” times the days is the budget amount', (tester) async {
      await pump(tester, DashboardEmpty(today: today));
      await tester.tap(find.text('A day'));
      await tester.tap(find.byKey(const Key('endChoice_thirtyDays')));
      await tester.enterText(
        find.descendant(of: amount, matching: find.byType(EditableText)),
        '100',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('₹100 a day × 30 days = ₹3,000, the budget amount.'),
        findsOneWidget,
      );

      await tester.tap(create);
      await tester.pumpAndSettle();
      final b = budgets.created.single;
      expect(b.monthlyAmount, 3000);
      expect(b.endDate, DateTime(2027, 1, 7));
      expect(b.name, 'December');
    });

    testWidgets('bills from before are named, and so is what setting them '
        'aside would leave; a budget still running is offered', (tester) async {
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
        DashboardEmpty(
          today: today,
          otherBudgetLimits: [limitFor(personal)],
          looseBills: [
            (
              DateTime(2026, 12, 15),
              _bill('electricity', 1200, DateTime(2026, 12, 15)),
            ),
            (
              DateTime(2026, 12, 21),
              _bill('netflix', 649, DateTime(2026, 12, 21)),
            ),
          ],
        ),
      );
      expect(find.text('No active budget'), findsOneWidget);
      expect(find.textContaining('Electricity and Netflix'), findsOneWidget);
      expect(find.text('Or use a budget you have'), findsOneWidget);
      expect(find.byKey(const ValueKey('running_personal')), findsOneWidget);

      await tester.enterText(
        find.descendant(of: amount, matching: find.byType(EditableText)),
        '3000',
      );
      await tester.pumpAndSettle();
      // (3,000 − 1,849) ÷ 23 = 50.04.
      expect(find.textContaining('today becomes ₹50.04'), findsOneWidget);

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
      expect(find.text('November ended Mon 30 Nov'), findsOneWidget);
      expect(find.text('₹3,640 left, savings goal met'), findsOneWidget);
      expect(find.text('December is ready to start'), findsOneWidget);
      expect(find.text('₹3,648'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'December would start at ₹753\.29')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('startNextPeriod')));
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

    testWidgets('after an overspend, changing the amount leads', (
      tester,
    ) async {
      await pump(tester, ended(spent: 30860));
      expect(find.text('₹860 over'), findsOneWidget);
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
}
