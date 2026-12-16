import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/data/datasource/dashboard_local_datasource_impl.dart';
import 'package:monivo/features/dashboard/data/repository/dashboard_repository_impl.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_day_targets_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_recent_expenses_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_smart_insights_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_spending_pace_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_spending_targets_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_today_expenses_usecase.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_overview.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_overview_usecase.dart';

import '../../../../helpers/pay_later_fakes.dart';
import '../../../../integration/app_harness.dart';

/// Today's figures can't be worked out (the engine throws).
class _NoFigures implements GetSpendingTargetsUseCase {
  @override
  Future<PerBudgetSpendingTargetResult> callPerBudget({
    DateTime? referenceDate,
  }) async => throw StateError('figures unavailable');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The read-only selectors Home's layout reads (today's expenses, the
/// per-day targets and the stops on the line), on the real engine and
/// repositories with the spec's demo data (design-spec §8): budget "December"
/// ₹30,000, 1–30 Dec 2026, today Wed 9 Dec.
void main() {
  late AppHarness app;

  /// Wed 9 Dec 2026, evening.
  final clock = DateTime(2026, 12, 9, 18);
  final today = DateTime(2026, 12, 9);

  setUp(() async {
    app = await AppHarness.create();
  });

  tearDown(() => app.dispose());

  ExpenseEntity expense(
    String id,
    double amount,
    DateTime day, {
    int hour = 12,
    int minute = 0,
    String? note,
    String budgetId = 'dec',
  }) => ExpenseEntity(
    id: id,
    budgetId: budgetId,
    amount: amount,
    categoryId: 'food',
    note: note,
    date: DateTime(day.year, day.month, day.day),
    time: DateTime(day.year, day.month, day.day, hour, minute),
    createdAt: DateTime(day.year, day.month, day.day, hour, minute),
    updatedAt: DateTime(day.year, day.month, day.day, hour, minute),
  );

  BillEntity bill(
    String id,
    String title,
    double amount,
    DateTime due, {
    String? budgetId,
    bool isPaid = false,
  }) => BillEntity(
    id: id,
    title: title,
    amount: amount,
    currency: 'INR',
    category: BillCategory.utilities,
    dueDate: due,
    budgetId: budgetId,
    isPaid: isPaid,
    createdAt: DateTime(2026, 11, 20),
    updatedAt: DateTime(2026, 11, 20),
  );

  BudgetEntity budget(
    String id,
    String name,
    double amount, {
    double? reserved,
    double? savings,
  }) => BudgetEntity(
    id: id,
    name: name,
    monthlyAmount: amount,
    remainingAmount: amount,
    currency: 'INR',
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 30),
    createdAt: DateTime(2026, 11, 20),
    updatedAt: DateTime(2026, 11, 20),
    reservedAmount: reserved,
    savingsTarget: savings,
  );

  final lunch = expense(
    'lunch',
    120,
    today,
    hour: 13,
    minute: 10,
    note: 'Lunch',
  );

  /// The spec's default scenario (§8), plus a bill linked to the other
  /// budget, which is set aside there and so is no stop here.
  Future<void> seedSpec() async {
    await app.budgetRepository.createBudget(
      budget('dec', 'December', 30000, reserved: 1000, savings: 2000),
    );
    await app.budgetRepository.createBudget(
      budget('personal', 'Personal', 6000),
    );
    await app.budgetRepository.setActiveBudgetId('dec');

    // Per-day spending, Tue 1 – Tue 8 Dec (§8 per-day targets table).
    const spent = [920.0, 540.0, 1180.0, 610.0, 430.0, 760.0, 690.0, 570.0];
    for (final (i, amount) in spent.indexed) {
      await app.expenseRepository.createExpense(
        expense('d${i + 1}', amount, DateTime(2026, 12, i + 1)),
      );
    }
    // Today: ₹300 in three expenses.
    await app.expenseRepository.createExpense(
      expense('chai', 60, today, hour: 8, minute: 40, note: 'Chai and samosa'),
    );
    await app.expenseRepository.createExpense(
      expense('auto', 120, today, hour: 9, minute: 15, note: 'Auto to office'),
    );
    await app.expenseRepository.createExpense(lunch);

    await app.billRepository.createBill(
      bill(
        'electricity',
        'Electricity',
        2200,
        DateTime(2026, 12, 15),
        budgetId: 'dec',
      ),
    );
    await app.billRepository.createBill(
      bill('netflix', 'Netflix', 649, DateTime(2026, 12, 21)),
    );
    await app.billRepository.createBill(
      bill(
        'broadband',
        'Broadband',
        999,
        DateTime(2026, 12, 5),
        budgetId: 'dec',
        isPaid: true,
      ),
    );
    await app.billRepository.createBill(
      bill('gym', 'Gym', 800, DateTime(2026, 12, 20), budgetId: 'personal'),
    );
  }

  final ravi = PayLaterTab(
    id: 'ravi',
    name: "Ravi's canteen",
    category: PayLaterTabCategory.foodDining,
    currency: 'INR',
    rhythm: ManualDate(nextSettleDate: DateTime(2026, 12, 15)),
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  /// Pay later with Ravi's canteen settling on Tue 15 Dec; Lunch is on it.
  GetPayLaterOverviewUseCase payLater() {
    final tabs = [ravi];
    final ledger = FakeGetTabLedgerUseCase(tabs: tabs, clock: () => clock);
    ledger.purchases['ravi'] = [lunch];
    return GetPayLaterOverviewUseCase(
      getTabs: FakeGetTabsUseCase(tabs),
      getLedger: ledger,
      clock: () => clock,
    );
  }

  DashboardRepositoryImpl dashboardRepository() => DashboardRepositoryImpl(
    localDataSource: DashboardLocalDataSourceImpl(database: app.database),
  );

  /// The bloc as DI builds it, on the harness's database.
  DashboardBloc newBloc({
    DateTime? at,
    GetTodayExpensesUseCase? todayExpenses,
    GetDayTargetsUseCase? dayTargets,
    GetPayLaterOverviewUseCase? overview,
    BillRepository? bills,
    GetSpendingTargetsUseCase? targets,
  }) => DashboardBloc(
    getBudgetSummaryUseCase: app.getBudgetSummary,
    getRecentExpensesUseCase: GetRecentExpensesUseCase(
      repository: dashboardRepository(),
    ),
    getSmartInsightsUseCase: const GetSmartInsightsUseCase(),
    getSpendingTargetsUseCase: targets ?? app.getSpendingTargets,
    getSafeToSpendUseCase: app.getSafeToSpend,
    budgetRepository: app.budgetRepository,
    billRepository: bills ?? app.billRepository,
    getSpendingPaceUseCase: GetSpendingPaceUseCase(
      repository: dashboardRepository(),
    ),
    getTodayExpensesUseCase:
        todayExpenses ??
        GetTodayExpensesUseCase(repository: dashboardRepository()),
    getDayTargetsUseCase:
        dayTargets ??
        GetDayTargetsUseCase(
          safeToSpend: app.getSafeToSpend,
          repository: dashboardRepository(),
          calculator: SafeToSpendCalculator(app.calculationService),
        ),
    getPayLaterOverviewUseCase: overview ?? payLater(),
    clock: () => at ?? clock,
  );

  Future<DashboardLoaded> load(DashboardBloc bloc) async {
    final next = bloc.stream.firstWhere(
      (s) => s is! DashboardLoading && s is! DashboardInitial,
    );
    bloc.add(const DashboardLoadData());
    final state = await next;
    expect(state, isA<DashboardLoaded>());
    return state as DashboardLoaded;
  }

  test('loaded_carries_today_expenses_and_targets', () async {
    await seedSpec();
    final bloc = newBloc();
    addTearDown(bloc.close);

    final state = await load(bloc);

    // Every expense today, oldest first.
    expect(state.todayExpenses.map((e) => e.expense.note).toList(), [
      'Chai and samosa',
      'Auto to office',
      'Lunch',
    ]);
    expect(state.todayExpenses.map((e) => e.expense.amount), [60, 120, 120]);

    // One target per day, 1–9 Dec, today's equal to Home's amount.
    expect(state.dayTargets, hasLength(9));
    expect(state.dayTargets.keys.first, DateTime(2026, 12, 1));
    final todayTarget = state.dayTargets[today]!;
    expect(todayTarget.target, closeTo(19100 / 22, 1e-9));
    expect(
      todayTarget.target,
      closeTo(state.activeSafeToSpend!.dailySafeToSpend, 1e-9),
    );
    expect(state.dayTargets[DateTime(2026, 12, 8)]!.spent, 570);

    // Stops after today: Electricity and the Ravi settle-up on 15 Dec,
    // Netflix (not linked) on 21 Dec, the end on 30 Dec. Gym is linked to
    // Personal, which sets it aside, so it is no stop here.
    expect(state.lineStops, [
      LineStop(
        day: DateTime(2026, 12, 15),
        kind: LineStopKind.bill,
        title: 'Electricity',
        amount: 2200,
        id: 'electricity',
      ),
      LineStop(
        day: DateTime(2026, 12, 15),
        kind: LineStopKind.tab,
        title: "Ravi's canteen",
        id: 'ravi',
      ),
      LineStop(
        day: DateTime(2026, 12, 21),
        kind: LineStopKind.notLinked,
        title: 'Netflix',
        amount: 649,
        id: 'netflix',
      ),
      LineStop(day: DateTime(2026, 12, 30), kind: LineStopKind.end, title: ''),
    ]);
    // The same set the engine discloses as not linked.
    expect(state.activeSafeToSpend!.unlinked.count, 1);
    expect(state.activeSafeToSpend!.unlinked.total, 649);
    expect(state.unlinkedToday, isEmpty);
  });

  test(
    'a not-linked bill due today is no stop but is handed to Home',
    () async {
      await seedSpec();
      await app.billRepository.createBill(bill('water', 'Water', 350, today));
      final bloc = newBloc();
      addTearDown(bloc.close);

      final state = await load(bloc);

      expect(state.lineStops.where((s) => s.id == 'water'), isEmpty);
      expect(state.unlinkedToday, [
        LineStop(
          day: today,
          kind: LineStopKind.notLinked,
          title: 'Water',
          amount: 350,
          id: 'water',
        ),
      ]);
      // The engine counts it too: Netflix and Water, ₹999.
      expect(state.activeSafeToSpend!.unlinked.count, 2);
      expect(state.activeSafeToSpend!.unlinked.total, 999);
    },
  );

  test('an overdue bill not linked to a budget is handed to Home and '
      'counted as not linked', () async {
    await seedSpec();
    // Phone, ₹399, due Sat 5 Dec, linked to no budget and unpaid.
    await app.billRepository.createBill(
      bill('phone', 'Phone', 399, DateTime(2026, 12, 5)),
    );
    final bloc = newBloc();
    addTearDown(bloc.close);

    final state = await load(bloc);

    expect(state.lineStops.where((s) => s.id == 'phone'), isEmpty);
    expect(state.unlinkedToday, [
      LineStop(
        day: DateTime(2026, 12, 5),
        kind: LineStopKind.notLinked,
        title: 'Phone',
        amount: 399,
        id: 'phone',
      ),
    ]);
    // Netflix and Phone, ₹1,048: disclosed, never deducted.
    expect(state.activeSafeToSpend!.unlinked.count, 2);
    expect(state.activeSafeToSpend!.unlinked.total, 1048);
    expect(
      state.activeSafeToSpend!.dailySafeToSpend,
      closeTo(19100 / 22, 1e-9),
    );
  });

  test(
    'an ended budget carries its last day, for the close into the '
    'month, and the bills it set aside that were never marked paid',
    () async {
      await app.budgetRepository.createBudget(
        budget('dec', 'December', 30000, savings: 2000),
      );
      await app.budgetRepository.setActiveBudgetId('dec');
      await app.expenseRepository.createExpense(
        expense('tea', 600, DateTime(2026, 12, 30)),
      );
      await app.billRepository.createBill(
        bill('water', 'Water', 350, DateTime(2026, 12, 20), budgetId: 'dec'),
      );
      await app.billRepository.createBill(
        bill(
          'power',
          'Power',
          1850,
          DateTime(2026, 12, 15),
          budgetId: 'dec',
          isPaid: true,
        ),
      );
      final bloc = newBloc(at: DateTime(2027, 1, 2, 9));
      addTearDown(bloc.close);

      final next = bloc.stream.firstWhere((s) => s is DashboardNotRunning);
      bloc.add(const DashboardLoadData());
      final ended = await next as DashboardNotRunning;

      expect(ended.lastDay?.date, DateTime(2026, 12, 30));
      expect(ended.lastDay?.spent, 600);
      expect([for (final o in ended.endedUnpaid) o.billId], ['water']);
    },
  );

  test('without figures, the bloc says what was spent today: the plain '
      'spending, bills left out; with them, the engine does', () async {
    await seedSpec();
    // Electricity paid early today: a bill payment, not plain spending.
    await app.expenseRepository.createExpense(
      expense('power', 2200, today, hour: 10).copyWith(billId: 'electricity'),
    );

    final without = newBloc(targets: _NoFigures());
    addTearDown(without.close);
    final paused = await load(without);
    expect(paused.activeSafeToSpend, isNull);
    expect(paused.activeBudget?.id, 'dec');
    expect(paused.spentToday, 300);

    final running = newBloc();
    addTearDown(running.close);
    final state = await load(running);
    expect(state.activeSafeToSpend, isNotNull);
    expect(state.spentToday, isNull);
  });

  test('change_since_yesterday_is_up_12_97', () async {
    await seedSpec();
    final bloc = newBloc();
    addTearDown(bloc.close);

    final state = await load(bloc);

    final change = state.changeSinceYesterday!;
    // 868.18 − 855.21 (floored targets).
    expect(change.delta, closeTo(12.97, 1e-9));
    // Tue closed: 855.21 − 570 under.
    expect(change.yesterdayResult, closeTo(285.21, 1e-9));
  });

  test('change since yesterday is null on the period\'s first day', () async {
    await seedSpec();
    final bloc = newBloc(at: DateTime(2026, 12, 1, 18));
    addTearDown(bloc.close);

    final state = await load(bloc);

    expect(state.dayTargets.keys, [DateTime(2026, 12, 1)]);
    expect(state.changeSinceYesterday, isNull);
  });

  test('tab_name_attached', () async {
    await seedSpec();
    final bloc = newBloc();
    addTearDown(bloc.close);

    final state = await load(bloc);

    final names = {
      for (final e in state.todayExpenses) e.expense.id: e.tabName,
    };
    expect(names, {'chai': null, 'auto': null, 'lunch': "Ravi's canteen"});
  });

  test('selectors_do_not_change_engine_output', () async {
    await seedSpec();
    final bloc = newBloc();
    addTearDown(bloc.close);
    final without = app.dashboardBloc(clock: () => clock);
    addTearDown(without.close);

    final state = await load(bloc);
    final plain = await load(without);

    final engine = await app.getSafeToSpend(
      budgetId: 'dec',
      referenceDate: today,
    );
    expect(
      state.activeSafeToSpend,
      (engine as BudgetSuccess<SafeToSpendEntity>).data,
    );
    // Everything the dashboard showed before is unchanged.
    expect(state.budgetSummary, plain.budgetSummary);
    expect(state.budgetDailyLimits, plain.budgetDailyLimits);
    expect(state.recentExpenses, plain.recentExpenses);
    expect(state.upcomingBills, plain.upcomingBills);
    expect(state.insights, plain.insights);
    expect(state.spendingPace, plain.spendingPace);
    // Without the selectors wired, their fields are simply empty; the
    // line's stops need only the repositories, less the Pay later ones.
    expect(plain.todayExpenses, isEmpty);
    expect(plain.dayTargets, isEmpty);
    expect(plain.lineStops, [
      for (final stop in state.lineStops)
        if (stop.kind != LineStopKind.tab) stop,
    ]);
  });

  test('when the new reads fail, Home still loads with empty selectors '
      'and only the engine\'s own stops', () async {
    await seedSpec();
    final bloc = newBloc(
      todayExpenses: _ThrowingTodayExpenses(),
      dayTargets: _ThrowingDayTargets(),
      overview: _ThrowingOverview(),
      bills: _AllBillsFail(app.billRepository),
    );
    addTearDown(bloc.close);

    final state = await load(bloc);

    expect(state.todayExpenses, isEmpty);
    expect(state.dayTargets, isEmpty);
    expect(state.changeSinceYesterday, isNull);
    // The engine still sets Electricity aside, so its stop stays (with the
    // engine's title); Netflix and the tab need the reads that failed.
    expect(state.lineStops.map((s) => s.kind), [
      LineStopKind.bill,
      LineStopKind.end,
    ]);
    expect(state.lineStops.first.title, 'Electricity');
    // The figures are the engine's.
    expect(
      state.activeSafeToSpend!.dailySafeToSpend,
      closeTo(19100 / 22, 1e-9),
    );
    expect(state.recentExpenses, isNotEmpty);
  });

  test('a pay later error result is treated like a failed read', () async {
    await seedSpec();
    final bloc = newBloc(overview: _ErrorOverview());
    addTearDown(bloc.close);

    final state = await load(bloc);

    expect(state.todayExpenses.map((e) => e.tabName), [null, null, null]);
    expect(state.lineStops.where((s) => s.kind == LineStopKind.tab), isEmpty);
    expect(state.lineStops, hasLength(3));
  });
}

class _ThrowingTodayExpenses implements GetTodayExpensesUseCase {
  @override
  Future<List<RecentExpenseEntity>> call({
    required String budgetId,
    required DateTime day,
  }) async => throw StateError('disk I/O');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingDayTargets implements GetDayTargetsUseCase {
  @override
  Future<Map<DateTime, DayTarget>> call(
    String budgetId, {
    DateTime? referenceDate,
  }) async => throw StateError('disk I/O');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingOverview implements GetPayLaterOverviewUseCase {
  @override
  Future<PayLaterResult<PayLaterOverview>> call() async =>
      throw StateError('disk I/O');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ErrorOverview implements GetPayLaterOverviewUseCase {
  @override
  Future<PayLaterResult<PayLaterOverview>> call() async => const PayLaterError(
    PayLaterFailure(
      type: PayLaterErrorType.databaseFailure,
      message: 'Failed to load Pay later: disk I/O',
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The bloc's bill reads for the line fail; Home's other bill reads (and
/// the engine's, which uses its own repository) still work.
class _AllBillsFail implements BillRepository {
  final BillRepository _inner;

  _AllBillsFail(this._inner);

  @override
  Future<List<BillEntity>> getBills() async => throw StateError('disk I/O');

  @override
  Future<List<BillEntity>> getUpcomingBills({DateTime? from, int limit = 3}) =>
      _inner.getUpcomingBills(from: from, limit: limit);

  @override
  Future<List<BillEntity>> getOverdueBills({
    required DateTime today,
    int limit = 3,
  }) => _inner.getOverdueBills(today: today, limit: limit);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
