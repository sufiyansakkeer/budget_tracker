import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/reports/domain/entities/report_budget_days.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_state.dart';
import 'package:monivo/features/reports/presentation/widgets/report_headline.dart';

import '../reports_demo_fixture.dart';
import '../two_budgets_harness.dart';

/// A budget and its report land in one state, and the budget it is set
/// beside is read without holding that state up.
void main() {
  late TwoBudgets page;
  late ReportsBloc reports;
  late List<ReportsState> states;

  void start([TwoBudgets? with_]) {
    page = with_ ?? TwoBudgets();
    reports = page.bloc();
    addTearDown(reports.close);
    states = [];
    final sub = reports.stream.listen(states.add);
    addTearDown(sub.cancel);
  }

  Future<void> settle() async {
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// The budget whose first day [s]'s figures start on.
  String? figuresOf(ReportsState s) => switch (s.data?.range.start) {
    null => null,
    DateTime(month: 12) => 'december',
    DateTime(month: 11, day: 1) => 'november',
    _ => 'other dates',
  };

  void expectWhole(Iterable<ReportsState> all) {
    for (final s in all) {
      if (s.data == null) continue;
      expect(s.budget?.id ?? 'other dates', figuresOf(s));
      if (s.budget != null) {
        expect(s.budgetDays?.safeToSpend?.budgetId, s.budget!.id);
        expect(s.comparison?.budget.id, isNot(s.budget!.id));
      }
    }
  }

  test('no state holds one budget and another one\'s figures', () async {
    start();
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    for (final id in ['november', null, 'november']) {
      reports.add(ReportsBudgetPeriodSelected(budgetId: id));
      await settle();
    }
    reports.add(const ReportsPeriodChanged(ReportPeriod.last30Days));
    await settle();
    reports.add(const ReportsBudgetPeriodSelected());
    await settle();

    expectWhole(states);
    expect(states.last.budget?.id, 'december');
    expect(states.last.status, ReportsStatus.loaded);
  });

  test('the budget asked for is named at once, its report still the old one '
      'until it lands', () async {
    start();
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    states.clear();
    reports.add(const ReportsBudgetPeriodSelected(budgetId: 'november'));
    await settle();

    expect(states.first.status, ReportsStatus.loading);
    expect(states.first.followedBudgetId, 'november');
    expect(states.first.budget?.id, 'december');
    // One landing: the other budget's days were on screen already.
    expect(states.where((s) => s.status == ReportsStatus.loaded).length, 1);
    expect(states.last.budget?.id, 'november');
    expect(states.last.comparison?.budget.id, 'december');
    expect(states.last.comparison?.days?.days.length, 9);
  });

  test('two quick picks: the last one lands, whole', () async {
    start();
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    reports
      ..add(const ReportsBudgetPeriodSelected(budgetId: 'november'))
      ..add(const ReportsBudgetPeriodSelected());
    await settle();
    expectWhole(states);
    expect(states.last.budget?.id, 'december');
    expect(states.last.followedBudgetId, isNull);
  });

  test('the report does not wait for the other budget\'s days', () async {
    start();
    final held = page.holdDays['november'] = Completer<void>();
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();

    expect(states.last.status, ReportsStatus.loaded);
    expect(states.last.data, isNotNull);
    expect(states.last.comparison?.budget.id, 'november');
    expect(states.last.comparison?.days, isNull);

    held.complete();
    await settle();
    expect(states.last.comparison?.days?.days.length, 30);
  });

  test(
    'days that can\'t be read: no comparison, and the report stays',
    () async {
      start();
      page.unreadable.add('november');
      reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
      await settle();
      expect(states.last.status, ReportsStatus.loaded);
      expect(states.last.budget?.id, 'december');
      expect(states.last.comparison, isNull);
    },
  );

  test('another currency: no comparison, and its days are not read', () async {
    final november = ReportsDemo.november();
    start(
      TwoBudgets(
        all: <BudgetEntity>[
          ReportsDemo.budget(),
          november.copyWith(currency: 'USD'),
        ],
      ),
    );
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    expect(states.last.comparison, isNull);
    expect(page.daysRead, ['december']);
  });

  test('a refresh reads the other budget again', () async {
    start();
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    page.daysRead.clear();
    reports.add(const ReportsRefresh());
    await settle();
    expect(page.daysRead, ['december', 'november']);
    // It stays drawn meanwhile.
    expect(states.every((s) => s.data == null || s.comparison != null), isTrue);
  });

  test('the chip, the sentence and the line are about the same budget when '
      'two sets of budgets share their dates', () async {
    BudgetEntity of(String id, int month, double amount) =>
        ReportsDemo.budget().copyWith(
          id: id,
          name: id,
          monthlyAmount: amount,
          startDate: DateTime(2026, month, 1),
          endDate: DateTime(2026, month, 30),
        );
    ExpenseEntity spent(String budget, int month, double amount) {
      final at = DateTime(2026, month, 2, 12);
      return ExpenseEntity(
        id: 'spent_$budget',
        budgetId: budget,
        amount: amount,
        categoryId: 'food',
        date: DateTime(2026, month, 2),
        time: at,
        createdAt: at,
        updatedAt: at,
      );
    }

    start(
      TwoBudgets(
        all: [
          of('december', 12, 30000),
          of('a-home', 11, 28000),
          of('z-personal', 11, 6000),
        ],
        spent: [
          spent('december', 12, 1000),
          spent('a-home', 11, 1500),
          spent('z-personal', 11, 40),
        ],
      ),
    );
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    expect(states.last.previousBudget?.id, 'a-home');
    expect(ReportChangeFigures.of(states.last.data!)?.difference, -500);
    expect(page.daysRead, ['december', 'a-home']);
  });

  test('Spending never asks for a comparison: one read of the budget\'s '
      'days, one landing, per change', () async {
    start();
    // As the Spending tab opens it.
    reports.add(const ReportsBudgetPeriodSelected());
    await settle();
    expect(page.daysRead, ['december']);
    expect(states.last.comparison, isNull);

    for (final change in [RefreshBuses.expenses, RefreshBuses.bills]) {
      page.daysRead.clear();
      states.clear();
      change.notifyChanged();
      await settle();
      expect(page.daysRead, ['december']);
      expect(states.where((s) => s.status == ReportsStatus.loaded).length, 1);
      expect(states.last.comparison, isNull);
    }
    page.daysRead.clear();
    reports.add(const ReportsBudgetPeriodSelected(budgetId: 'november'));
    await settle();
    // The budget, then the running one for the hand-over.
    expect(page.daysRead, ['november', 'december']);
  });

  group('days known before a change', () {
    /// November after an expense on its first day.
    ReportBudgetDays changed() {
      final n = ReportsDemo.novemberBudgetDays();
      return ReportBudgetDays(
        days: [
          DayTarget(
            date: n.days.first.date,
            target: n.days.first.target,
            spent: 5000,
            result: n.days.first.target - 5000,
          ),
          ...n.days.skip(1),
        ],
        today: n.today,
        endDate: n.endDate,
        safeToSpend: n.safeToSpend,
      );
    }

    double? firstDay() => states.last.comparison?.days?.days.first.spent;

    Future<void> onNovember() async {
      start();
      reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
      await settle();
      reports.add(const ReportsBudgetPeriodSelected(budgetId: 'november'));
      await settle();
      expect(states.last.budget?.id, 'november');
      states.clear();
      page.days['november'] = changed();
    }

    void expectDrawnThroughout() => expect(
      states
          .where((s) => s.budget?.id == 'december')
          .every((s) => s.comparison?.days != null),
      isTrue,
      reason: 'the old line stays until the new days arrive',
    );

    test('are read again after a refresh that was overtaken', () async {
      await onNovember();
      final held = page.holdDays['november'] = Completer<void>();
      reports.add(const ReportsRefresh());
      await settle();
      expect(states.last.status, ReportsStatus.refreshing);
      reports.add(const ReportsBudgetPeriodSelected());
      await settle();
      held.complete();
      await settle();
      expect(states.last.budget?.id, 'december');
      expect(firstDay(), 5000);
      expectDrawnThroughout();
    });

    test('are read again after a refresh that failed', () async {
      await onNovember();
      page.expenses.failCategories = 'disk busy';
      reports.add(const ReportsRefresh());
      await settle();
      expect(states.last.status, ReportsStatus.error);
      page.expenses.failCategories = null;
      reports.add(const ReportsBudgetPeriodSelected());
      await settle();
      expect(firstDay(), 5000);
      expectDrawnThroughout();
    });

    test('are read again after another filter', () async {
      await onNovember();
      reports
        ..add(
          const ReportsFilterChanged(ExpenseHistoryFilter(categoryId: 'food')),
        )
        ..add(const ReportsBudgetPeriodSelected());
      await settle();
      expect(states.last.budget?.id, 'december');
      expect(firstDay(), 5000);
      expectDrawnThroughout();
    });

    test('are read once: the next choice uses them', () async {
      await onNovember();
      reports.add(const ReportsRefresh());
      await settle();
      page.daysRead.clear();
      reports.add(const ReportsBudgetPeriodSelected());
      await settle();
      expect(page.daysRead, ['december']);
      expect(firstDay(), 5000);
    });
  });

  test('days that couldn\'t be read leave no comparison until they arrive, '
      'through every refresh', () async {
    start();
    page.unreadable.add('november');
    reports.add(const ReportsLoad(followBudget: true, compareBudgets: true));
    await settle();
    states.clear();
    for (var i = 0; i < 2; i++) {
      final held = page.holdDays['november'] = Completer<void>();
      reports.add(const ReportsRefresh());
      await settle();
      expect(states.last.status, ReportsStatus.loaded);
      held.complete();
      await settle();
    }
    expect(states.every((s) => s.comparison == null), isTrue);

    page.unreadable.clear();
    reports.add(const ReportsRefresh());
    await settle();
    expect(states.last.comparison?.days?.days.length, 30);
    // From nothing to the whole line.
    expect(
      states.any((s) => s.comparison != null && s.comparison!.days == null),
      isFalse,
    );
  });
}
