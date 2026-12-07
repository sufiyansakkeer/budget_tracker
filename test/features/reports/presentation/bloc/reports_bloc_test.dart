import 'dart:async';

import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/domain/entities/report_data.dart';
import 'package:monivo/features/reports/domain/entities/report_failure.dart';
import 'package:monivo/features/reports/domain/entities/report_overview.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/entities/spending_trend.dart';
import 'package:monivo/features/reports/domain/entities/time_analytics.dart';
import 'package:monivo/features/reports/domain/services/report_insight_generator.dart';
import 'package:monivo/features/reports/domain/usecases/get_report_data_usecase.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_state.dart';
import 'package:flutter_test/flutter_test.dart';

class MockGetReportDataUseCase implements GetReportDataUseCase {
  final ReportDataResult? resultToReturn;

  MockGetReportDataUseCase({this.resultToReturn});

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<ReportDataResult> call({
    required ReportPeriod period,
    ExpenseHistoryFilter filter = const ExpenseHistoryFilter(),
    DateTime? referenceDate,
    DateTime? customStart,
    DateTime? customEnd,
    BudgetEntity? budget,
    bool acrossBudgets = false,
  }) async {
    if (resultToReturn != null) {
      return resultToReturn!;
    }
    throw UnimplementedError();
  }
}

/// Answers each period after its own delay, so a slow load can finish last.
class _SlowFirstReports implements GetReportDataUseCase {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<ReportDataResult> call({
    required ReportPeriod period,
    ExpenseHistoryFilter filter = const ExpenseHistoryFilter(),
    DateTime? referenceDate,
    DateTime? customStart,
    DateTime? customEnd,
    BudgetEntity? budget,
    bool acrossBudgets = false,
  }) async {
    if (period == ReportPeriod.thisYear) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    return ReportSuccess(buildEmptyData(period));
  }
}

/// Counts loads; answers at once. Keeps the budget each load was given.
class _CountingReports implements GetReportDataUseCase {
  int calls = 0;
  final List<String?> budgets = [];

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<ReportDataResult> call({
    required ReportPeriod period,
    ExpenseHistoryFilter filter = const ExpenseHistoryFilter(),
    DateTime? referenceDate,
    DateTime? customStart,
    DateTime? customEnd,
    BudgetEntity? budget,
    bool acrossBudgets = false,
  }) async {
    calls++;
    budgets.add(budget?.id);
    return ReportSuccess(buildEmptyData(period));
  }
}

ReportData buildEmptyData(ReportPeriod period) {
  return ReportData(
    range: ReportRange(
      start: DateTime(2026, 8, 1),
      end: DateTime(2026, 8, 31),
      period: period,
    ),
    filteredExpenses: const [],
    categories: defaultCategories,
    filter: const ExpenseHistoryFilter(),
    overview: ReportOverview.empty,
    dailySpending: const [],
    spendingBuckets: const [],
    categoryAnalytics: const [],
    timeAnalytics: TimeAnalytics.empty,
    trend: SpendingTrend.empty,
  );
}

ReportData buildData(ReportPeriod period) {
  final now = DateTime(2026, 8, 5);
  final expense = ExpenseEntity(
    id: '1',
    budgetId: 'budget-1',
    amount: 100,
    categoryId: 'food',
    date: now,
    time: now,
    createdAt: now,
    updatedAt: now,
  );
  return ReportData(
    range: ReportRange(
      start: DateTime(2026, 8, 1),
      end: DateTime(2026, 8, 31),
      period: period,
    ),
    filteredExpenses: [expense],
    categories: defaultCategories,
    filter: const ExpenseHistoryFilter(),
    overview: const ReportOverview(
      totalSpending: 100,
      totalTransactions: 1,
      averageDailySpending: 3,
      averageTransactionAmount: 100,
      highestExpense: 100,
      lowestExpense: 100,
    ),
    dailySpending: const [],
    spendingBuckets: const [],
    categoryAnalytics: const [],
    timeAnalytics: TimeAnalytics.empty,
    trend: SpendingTrend.empty,
  );
}

void main() {
  const generator = ReportInsightGenerator();

  test('initial state is ReportsState initial', () {
    final bloc = ReportsBloc(
      getReportDataUseCase: MockGetReportDataUseCase(),
      insightGenerator: generator,
    );
    expect(bloc.state.status, ReportsStatus.initial);
    expect(bloc.state.period, ReportPeriod.thisMonth);
    bloc.close();
  });

  test('emits loading then loaded with data on successful load', () async {
    final data = buildData(ReportPeriod.thisMonth);
    final bloc = ReportsBloc(
      getReportDataUseCase: MockGetReportDataUseCase(
        resultToReturn: ReportSuccess(data),
      ),
      insightGenerator: generator,
    );

    final expectedStates = <ReportsState>[];

    final testSubscription = bloc.stream.listen((state) {
      expectedStates.add(state);
    });

    bloc.add(const ReportsLoad());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await testSubscription.cancel();

    expect(expectedStates.first.status, ReportsStatus.loading);
    expect(expectedStates.last.status, ReportsStatus.loaded);
    expect(expectedStates.last.data, data);
    expect(expectedStates.last.isEmpty, false);
    expect(expectedStates.last.insights, isNotNull);
    bloc.close();
  });

  test('emits loading then error on failure', () async {
    final bloc = ReportsBloc(
      getReportDataUseCase: MockGetReportDataUseCase(
        resultToReturn: const ReportError(
          ReportFailure(
            type: ReportErrorType.databaseFailure,
            message: 'DB error',
          ),
        ),
      ),
      insightGenerator: generator,
    );

    final expectedStates = <ReportsState>[];
    final testSubscription = bloc.stream.listen((state) {
      expectedStates.add(state);
    });

    bloc.add(const ReportsLoad());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await testSubscription.cancel();

    expect(expectedStates.first.status, ReportsStatus.loading);
    expect(expectedStates.last.status, ReportsStatus.error);
    expect(expectedStates.last.errorMessage, 'DB error');
    bloc.close();
  });

  test('marks empty state when report has no expenses', () async {
    final bloc = ReportsBloc(
      getReportDataUseCase: MockGetReportDataUseCase(
        resultToReturn: ReportSuccess(buildEmptyData(ReportPeriod.thisMonth)),
      ),
      insightGenerator: generator,
    );

    final expectedStates = <ReportsState>[];
    final testSubscription = bloc.stream.listen((state) {
      expectedStates.add(state);
    });

    bloc.add(const ReportsLoad());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await testSubscription.cancel();

    expect(expectedStates.last.isEmpty, true);
    expect(expectedStates.last.data!.isEmpty, true);
    bloc.close();
  });

  test('period change reloads with the new period', () async {
    final bloc = ReportsBloc(
      getReportDataUseCase: MockGetReportDataUseCase(
        resultToReturn: ReportSuccess(buildData(ReportPeriod.lastMonth)),
      ),
      insightGenerator: generator,
    );

    final expectedStates = <ReportsState>[];
    final testSubscription = bloc.stream.listen((state) {
      expectedStates.add(state);
    });

    bloc.add(const ReportsLoad());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    bloc.add(const ReportsPeriodChanged(ReportPeriod.lastMonth));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await testSubscription.cancel();

    expect(expectedStates.last.period, ReportPeriod.lastMonth);
    expect(expectedStates.last.status, ReportsStatus.loaded);
    bloc.close();
  });

  test('filter change reloads with the new filter', () async {
    final bloc = ReportsBloc(
      getReportDataUseCase: MockGetReportDataUseCase(
        resultToReturn: ReportSuccess(buildData(ReportPeriod.thisMonth)),
      ),
      insightGenerator: generator,
    );

    final expectedStates = <ReportsState>[];
    final testSubscription = bloc.stream.listen((state) {
      expectedStates.add(state);
    });

    bloc.add(const ReportsLoad());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    bloc.add(
      const ReportsFilterChanged(ExpenseHistoryFilter(categoryId: 'food')),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await testSubscription.cancel();

    expect(expectedStates.last.filter.categoryId, 'food');
    expect(expectedStates.last.status, ReportsStatus.loaded);
    bloc.close();
  });

  test('a slow period that finishes last does not replace the one chosen '
      'after it', () async {
    final bloc = ReportsBloc(
      getReportDataUseCase: _SlowFirstReports(),
      insightGenerator: const ReportInsightGenerator(),
    );
    addTearDown(bloc.close);

    bloc.add(const ReportsPeriodChanged(ReportPeriod.thisYear));
    bloc.add(const ReportsPeriodChanged(ReportPeriod.thisWeek));
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(bloc.state.period, ReportPeriod.thisWeek);
    expect(bloc.state.data?.range.period, ReportPeriod.thisWeek);
  });

  test('UX-065: buses notified together (an import) reload the report '
      'once', () async {
    final reports = _CountingReports();
    final bloc = ReportsBloc(
      getReportDataUseCase: reports,
      insightGenerator: const ReportInsightGenerator(),
    );
    addTearDown(bloc.close);
    bloc.add(const ReportsLoad());
    await pumpEventQueue();
    reports.calls = 0;

    RefreshBuses.budgets.notifyChanged();
    RefreshBuses.expenses.notifyChanged();
    await pumpEventQueue();

    expect(reports.calls, 1);
  });

  test('UX-048: "This Budget" then a quick "This Month" ends on This Month, '
      'not on the budget\'s custom range', () async {
    final bloc = ReportsBloc(
      getReportDataUseCase: _CountingReports(),
      insightGenerator: const ReportInsightGenerator(),
      budgetRepository: _SlowBudgets(),
      clock: () => DateTime(2026, 8, 10),
    );
    addTearDown(bloc.close);

    bloc.add(const ReportsBudgetPeriodSelected());
    bloc.add(const ReportsPeriodChanged(ReportPeriod.thisMonth));
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(bloc.state.followsBudget, isFalse);
    expect(bloc.state.period, ReportPeriod.thisMonth);
    expect(bloc.state.data?.range.period, ReportPeriod.thisMonth);
  });

  test('"This budget" hands its budget to the report, for the comparison '
      'with the previous budget; other periods do not', () async {
    final reports = _CountingReports();
    final bloc = ReportsBloc(
      getReportDataUseCase: reports,
      insightGenerator: const ReportInsightGenerator(),
      budgetRepository: _SlowBudgets(),
      clock: () => DateTime(2026, 8, 10),
    );
    addTearDown(bloc.close);

    bloc.add(const ReportsBudgetPeriodSelected());
    await bloc.stream.firstWhere((s) => s.status == ReportsStatus.loaded);
    bloc.add(const ReportsPeriodChanged(ReportPeriod.thisWeek));
    await bloc.stream.firstWhere(
      (s) =>
          s.status == ReportsStatus.loaded && s.period == ReportPeriod.thisWeek,
    );

    expect(reports.budgets, ['aug', null]);
  });

  group('opening on "This budget"', () {
    test('an active budget is followed from the first load', () async {
      final bloc = ReportsBloc(
        getReportDataUseCase: _CountingReports(),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: _SlowBudgets(),
        clock: () => DateTime(2026, 8, 10),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad(followBudget: true));
      final state = await bloc.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.followsBudget, isTrue);
      expect(state.period, ReportPeriod.custom);
      expect(state.customStart, DateTime(2026, 8, 1));
      expect(state.customEnd, DateTime(2026, 8, 10));
    });

    test('no active budget falls back to This month, not an error', () async {
      final bloc = ReportsBloc(
        getReportDataUseCase: _CountingReports(),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: _NoBudgets(),
        clock: () => DateTime(2026, 8, 10),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad(followBudget: true));
      final state = await bloc.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.followsBudget, isFalse);
      expect(state.period, ReportPeriod.thisMonth);
      expect(state.errorMessage, isNull);
    });

    test('the active budget unreadable falls back to This month, not an '
        'error', () async {
      final bloc = ReportsBloc(
        getReportDataUseCase: _CountingReports(),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: _ThrowingBudgets(),
        clock: () => DateTime(2026, 8, 10),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad(followBudget: true));
      final state = await bloc.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.followsBudget, isFalse);
      expect(state.period, ReportPeriod.thisMonth);
      expect(state.errorMessage, isNull);
    });

    test('a period chosen while the budget is read wins', () async {
      final budgets = _GatedBudgets();
      final bloc = ReportsBloc(
        getReportDataUseCase: _CountingReports(),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: budgets,
        clock: () => DateTime(2026, 8, 10),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad(followBudget: true));
      bloc.add(const ReportsPeriodChanged(ReportPeriod.lastWeek));
      // The chosen period loads while the opening read is still waiting.
      await bloc.stream.firstWhere(
        (s) =>
            s.status == ReportsStatus.loaded &&
            s.period == ReportPeriod.lastWeek,
      );
      expect(budgets.asked, isTrue);

      // Only now does the active budget arrive; it must not take over.
      budgets.open();
      await pumpEventQueue();
      expect(bloc.state.followsBudget, isFalse);
      expect(bloc.state.period, ReportPeriod.lastWeek);
      expect(bloc.state.data?.range.period, ReportPeriod.lastWeek);
    });
  });

  group('the budget\'s days (read only, for Day by day)', () {
    final days = ReportBudgetDays(
      days: [
        DayTarget(
          date: DateTime(2026, 8, 10),
          target: 50,
          spent: 20,
          result: 30,
        ),
      ],
      today: DateTime(2026, 8, 10),
      endDate: DateTime(2026, 8, 31),
    );

    test('are read for the active budget with the report', () async {
      final asked = <(String, DateTime)>[];
      final bloc = ReportsBloc(
        getReportDataUseCase: MockGetReportDataUseCase(
          resultToReturn: ReportSuccess(buildData(ReportPeriod.thisMonth)),
        ),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: _SlowBudgets(),
        budgetDays: (id, now) async {
          asked.add((id, now));
          return days;
        },
        clock: () => DateTime(2026, 8, 10, 9),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad());
      final state = await bloc.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.budgetDays, days);
      expect(asked, [('aug', DateTime(2026, 8, 10, 9))]);
    });

    test('a failure leaves them out; the report still loads', () async {
      final bloc = ReportsBloc(
        getReportDataUseCase: MockGetReportDataUseCase(
          resultToReturn: ReportSuccess(buildData(ReportPeriod.thisMonth)),
        ),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: _SlowBudgets(),
        budgetDays: (_, _) async => throw Exception('engine busy'),
        clock: () => DateTime(2026, 8, 10),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad());
      final state = await bloc.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.budgetDays, isNull);
      expect(state.data, isNotNull);
    });

    test('a bill change reloads: bills move the targets', () async {
      final reports = _CountingReports();
      final bloc = ReportsBloc(
        getReportDataUseCase: reports,
        insightGenerator: const ReportInsightGenerator(),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad());
      await pumpEventQueue();
      reports.calls = 0;

      RefreshBuses.bills.notifyChanged();
      await pumpEventQueue();

      expect(reports.calls, 1);
    });

    test('without the reader there are none', () async {
      final bloc = ReportsBloc(
        getReportDataUseCase: MockGetReportDataUseCase(
          resultToReturn: ReportSuccess(buildData(ReportPeriod.thisMonth)),
        ),
        insightGenerator: const ReportInsightGenerator(),
        budgetRepository: _SlowBudgets(),
        clock: () => DateTime(2026, 8, 10),
      );
      addTearDown(bloc.close);
      bloc.add(const ReportsLoad());
      final state = await bloc.stream.firstWhere(
        (s) => s.status == ReportsStatus.loaded,
      );
      expect(state.budgetDays, isNull);
    });
  });
}

/// An active budget that takes a while to read.
class _SlowBudgets implements BudgetRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => [?await getActiveBudget()];

  @override
  Future<BudgetEntity?> getActiveBudget() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return BudgetEntity(
      id: 'aug',
      name: 'August',
      monthlyAmount: 1000,
      remainingAmount: 1000,
      currency: 'USD',
      startDate: DateTime(2026, 8, 1),
      endDate: DateTime(2026, 8, 31),
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
    );
  }
}

/// The active budget can't be read.
class _ThrowingBudgets implements BudgetRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<BudgetEntity?> getActiveBudget() async => throw StateError('disk I/O');
}

/// Holds the first [getActiveBudget] (the opening read) until the test
/// calls [open]; later reads (each report load's) answer at once.
class _GatedBudgets implements BudgetRepository {
  final _gate = Completer<void>();

  /// Whether the opening read has been asked for.
  bool asked = false;

  void open() => _gate.complete();

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => [?await getActiveBudget()];

  @override
  Future<BudgetEntity?> getActiveBudget() async {
    if (!asked) {
      asked = true;
      await _gate.future;
    }
    return BudgetEntity(
      id: 'aug',
      name: 'August',
      monthlyAmount: 1000,
      remainingAmount: 1000,
      currency: 'USD',
      startDate: DateTime(2026, 8, 1),
      endDate: DateTime(2026, 8, 31),
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
    );
  }
}

/// No active budget.
class _NoBudgets implements BudgetRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => const [];

  @override
  Future<BudgetEntity?> getActiveBudget() async => null;
}
