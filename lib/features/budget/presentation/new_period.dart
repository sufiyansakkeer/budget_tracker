import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/currency/money_math.dart';
import '../../../core/dates/calendar_dates.dart';
import '../../../core/dates/date_range_format.dart';
import '../../../core/di/injection.dart';
import '../../../core/domain/entities/budget_entity.dart';
import '../../../core/events/refresh_bus.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/widgets/app_snack.dart';
import '../../bills/domain/entities/bill_entity.dart';
import '../../bills/domain/repository/bill_repository.dart';
import '../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../dashboard/domain/services/next_period_planner.dart';
import '../../dashboard/domain/services/unlinked_occurrences.dart';
import '../../dashboard/presentation/line/line_copy.dart';
import '../../dashboard/presentation/line/not_running_copy.dart';
import '../../expenses/domain/entities/expense_entity.dart';
import '../../expenses/domain/repository/expense_repository.dart';
import '../../loans/domain/services/loan_budget_effect.dart';
import '../../loans/domain/services/loan_ledger.dart';
import '../../loans/domain/usecases/carry_loans_usecase.dart';
import '../../loans/presentation/loan_access.dart';
import '../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../domain/services/budget_names.dart';
import '../domain/services/new_period_undo.dart';
import '../domain/services/safe_to_spend_calculator.dart';
import '../domain/usecases/manage_budget_usecase.dart';
import 'start_next_period.dart';
import '../../../l10n/l10n.dart';

/// When a new budget period starts.
enum NewPeriodWhen {
  /// The day after the current period ends (the safe choice: the current
  /// one keeps its last days).
  afterCurrent,

  /// Today: the current period, if it is still running, ends yesterday.
  today,

  /// A budget that hasn't started keeps its start day.
  asPlanned,
}

/// One answer to "When does the new period start?": what it creates or
/// changes, the words that say so, and the figure it gives.
class NewPeriodOption {
  final NewPeriodWhen when;

  /// "After December, Thu 31 Dec", "Today, Mon 28 Dec".
  final String title;

  /// What it does to the current period ("December keeps its last 3 days.").
  final String detail;

  /// The button, named for what it does ("Start January today").
  final String action;

  /// The budget to create (id [NextPeriodPlan.draftId]) or, when [creates]
  /// is false, the planned budget with its new dates.
  final BudgetEntity budget;
  final bool creates;

  /// The running budget, ending the day before; null when it is untouched.
  final BudgetEntity? cut;

  /// Bills to link to [budget], each with the budget it is linked to now.
  final Map<String, String?> links;

  /// The budget whose loans [budget] takes over ([LoanSetAside]), as it is
  /// once [budget] starts; null when it takes none.
  final BudgetEntity? after;

  /// The engine's result for [budget]'s first day (today once it has
  /// begun), nothing spent.
  final SafeToSpendEntity firstDay;

  /// Bills in its period no budget sets aside (disclosed, never deducted).
  final List<BillEntity> notLinked;

  /// The day it was worked out on.
  final DateTime today;

  /// Whether choosing it changes nothing (a planned budget kept as it is).
  bool get changesNothing => when == NewPeriodWhen.asPlanned;

  /// Whether it starts today (or began already): its figure is today's,
  /// and it becomes the active budget.
  bool get startsToday => !budget.startDate.dateOnly.isAfter(today.dateOnly);

  const NewPeriodOption({
    required this.when,
    required this.title,
    required this.detail,
    required this.action,
    required this.budget,
    required this.creates,
    required this.cut,
    required this.links,
    this.after,
    required this.firstDay,
    required this.notLinked,
    required this.today,
  });
}

/// The words of the "Start new budget period" sheet.
abstract final class NewPeriodCopy {
  static AppLocalizations get _t => L10n.current;

  static String get title => _t.planStartNewPeriod;
  static String get startsLabel => _t.budgetFormStarts;
  static String get changeAmount => _t.budgetNewChangeAmount;
  static String get figureLabel => _t.budgetTodaysSafe;
  static String get name => _t.budgetFormName;
  static String get dates => _t.budgetFormDates;
  static String get amount => _t.commonAmount;
  static String get billsSetAside => _t.budgetNewBillsSetAside;
  static String get notLinked => _t.budgetNotLinked;
  static String get none => _t.planNone;
  static String get unavailable => _t.budgetNewUnavailable;

  /// "December runs until Wed 30 Dec. When does the new period start?"
  static String question(BudgetEntity current, DateTime today) {
    final end = current.endDate.dateOnly;
    final start = current.startDate.dateOnly;
    if (start.isAfter(today)) {
      return _t.budgetNewAskStarts(current.name, AppDates.weekdayMonth(start));
    }
    if (end.isBefore(today)) {
      return _t.budgetNewAskEnded(current.name, AppDates.weekdayMonth(end));
    }
    return _t.budgetNewAskRuns(current.name, AppDates.weekdayMonth(end));
  }

  static String after(String name, DateTime start) =>
      _t.budgetNewAfter(name, AppDates.weekdayMonth(start));
  static String today(DateTime today) =>
      _t.budgetNewToday(AppDates.weekdayMonth(today));
  static String fromDayAfter(String name, DateTime start) =>
      _t.budgetNewFromDayAfter(AppDates.weekdayMonth(start), name);
  static String asPlanned(DateTime start) =>
      _t.budgetNewAsPlanned(AppDates.weekdayMonth(start));

  /// "December keeps its last 3 days."
  static String keepsLast(String name, int days) =>
      _t.budgetNewKeepsLast(days, name);

  /// "December ends Sun 27 Dec with ₹3,100 left. Anything you add today
  /// goes to January."
  static String endsEarly(
    String name,
    DateTime end,
    String next, {
    String? left,
    bool over = false,
    bool short = false,
  }) {
    final day = AppDates.weekdayMonth(end);
    if (left == null) return _t.budgetNewEndsEarly(name, day, next);
    if (short) return _t.budgetNewEndsEarlyShort(name, day, left, next);
    return over
        ? _t.budgetNewEndsEarlyOver(name, day, left, next)
        : _t.budgetNewEndsEarlyLeft(name, day, left, next);
  }

  static String coversSince(String name) => _t.budgetNewCoversSince(name);
  static String runs(DateTime start, DateTime end) => _t.budgetNewRuns(
    AppDates.weekdayMonth(start),
    AppDates.weekdayMonth(end),
  );
  static String staysUntil(String name, DateTime start) =>
      _t.budgetNewNothingChanges(AppDates.weekdayMonth(start));
  static String dayAfterEnded(String name) => _t.budgetNewDayAfterEnded(name);

  static String setUpFor(String name, DateTime start) =>
      _t.budgetNewSetUpFor(name, AppDates.dayMonth(start));
  static String startToday(String name) => _t.budgetNewStartToday(name);
  static String start(String name) => _t.budgetFormStartNamed(name);
  static String keep(DateTime start) =>
      _t.budgetNewKeep(AppDates.weekdayMonth(start));

  static String monthAfter(String name) => _t.budgetNewMonthAfter(name);
  static String sameSetAsides(String name) => _t.budgetNewSameSetAsides(name);
  static String sameAs(String name) => _t.budgetNewSameAs(name);
  static String days(int n) => NotRunningCopy.days(n);

  /// "Thu 31 Dec – Fri 29 Jan".
  static String span(DateTime start, DateTime end) => _t.budgetNewSpan(
    AppDates.weekdayMonth(start),
    AppDates.weekdayMonth(end),
  );

  /// Under the figure: "today" or "on Thu 31 Dec".
  static String when(NewPeriodOption o) => o.startsToday
      ? _t.budgetFormTodayWord
      : _t.budgetNewOnDay(AppDates.weekdayMonth(o.budget.startDate));

  /// The figure as said: "Today’s Safe Spending ₹868 today".
  static String figureSpoken(String figure, NewPeriodOption o) =>
      _t.budgetNewFigureSpoken(figureLabel, figure, when(o));

  static String setUp(String name, DateTime start) =>
      _t.budgetNewSetUp(name, AppDates.weekdayMonth(start));
}

/// Works out the answers to "When does the new period start?" for
/// [current] on [today], with the same rules as everything else
/// ([NextPeriodPlanner]). Pure: nothing is read or written.
abstract final class NewPeriodOptions {
  /// [currentFigures] is [current]'s engine result today (for what it ends
  /// with when cut short); [running] is the active budget running today
  /// when [current] hasn't started, with its figures. [bills], [budgets]
  /// and [loans] are every bill, budget and loan.
  static List<NewPeriodOption> build({
    required BudgetEntity current,
    required DateTime today,
    required List<BillEntity> bills,
    required List<BudgetEntity> budgets,
    required BillOccurrenceEnumerator enumerator,
    required SafeToSpendCalculator calculator,
    SafeToSpendEntity? currentFigures,
    BudgetEntity? running,
    SafeToSpendEntity? runningFigures,
    List<LoanLedger> loans = const [],
  }) {
    final day = today.dateOnly;
    final planner = NextPeriodPlanner(
      enumerator: enumerator,
      calculator: calculator,
    );
    final start = current.startDate.dateOnly;
    final end = current.endDate.dateOnly;
    // Bills linked to no budget stay that way: shown as not linked, never
    // set aside by the new period.
    final linkedOnly = [
      for (final b in bills)
        if (b.budgetId != null) b,
    ];

    // Not started: keep its day, or start it today.
    if (start.isAfter(day)) {
      return _notStarted(
        current,
        day,
        bills,
        budgets,
        enumerator,
        planner,
        running,
        runningFigures,
        loans,
      );
    }

    NewPeriodOption next({
      required NewPeriodWhen when,
      required DateTime from,
      required DateTime to,
      required String title,
      required String Function(String name) detail,
      required String Function(String name) action,
      BudgetEntity? cut,
    }) {
      final ended = cut ?? current;
      final all = [
        for (final b in budgets)
          if (b.id == ended.id) ended else b,
      ];
      final plan = planner.plan(
        ended: ended,
        start: from,
        end: to,
        bills: linkedOnly,
        budgets: all,
        today: day,
        loans: loans,
      );
      final draft = plan.budget.copyWith(
        name: BudgetNames.next(current, from, to),
      );
      return NewPeriodOption(
        when: when,
        title: title,
        detail: detail(draft.name),
        action: action(draft.name),
        budget: draft,
        creates: true,
        cut: cut,
        links: plan.links,
        after: ended,
        firstDay: plan.firstDay,
        notLinked: _notLinked(
          enumerator,
          draft,
          _linked(bills, plan.links, draft.id),
          all,
          day,
        ),
        today: day,
      );
    }

    final after = StartNextPeriod.datesAfter(current);
    // Still running: after it, or today with the current one ending
    // yesterday (only once it has run a day).
    if (!end.isBefore(day)) {
      final daysLeft = calendarDaysBetween(day, end) + 1;
      final options = [
        next(
          when: NewPeriodWhen.afterCurrent,
          from: after.start,
          to: after.end,
          title: NewPeriodCopy.after(current.name, after.start),
          detail: (_) => NewPeriodCopy.keepsLast(current.name, daysLeft),
          action: (name) => NewPeriodCopy.setUpFor(name, after.start),
        ),
      ];
      if (start.isBefore(day)) {
        final dates = StartNextPeriod.datesFrom(current, day);
        final yesterday = day.addDays(-1);
        final left = _leftAtCut(currentFigures, loans);
        options.add(
          next(
            when: NewPeriodWhen.today,
            from: dates.start,
            to: dates.end,
            title: NewPeriodCopy.today(day),
            detail: (name) => NewPeriodCopy.endsEarly(
              current.name,
              yesterday,
              name,
              left: left == null
                  ? null
                  : LineCopy.amount(left.abs(), current.currency),
              over: left != null && left < 0,
              short: _shortAtCut(left, currentFigures),
            ),
            action: NewPeriodCopy.startToday,
            cut: current.copyWith(endDate: yesterday),
          ),
        );
      }
      return options;
    }

    // Ended: the day after it, which may be today.
    if (!after.start.isBefore(day)) {
      return [
        next(
          when: NewPeriodWhen.today,
          from: after.start,
          to: after.end,
          title: NewPeriodCopy.today(after.start),
          detail: (_) => NewPeriodCopy.dayAfterEnded(current.name),
          action: NewPeriodCopy.startToday,
        ),
      ];
    }
    final dates = StartNextPeriod.datesFrom(current, day);
    return [
      next(
        when: NewPeriodWhen.afterCurrent,
        from: after.start,
        to: after.end,
        title: NewPeriodCopy.fromDayAfter(current.name, after.start),
        detail: (_) => NewPeriodCopy.coversSince(current.name),
        action: NewPeriodCopy.start,
      ),
      next(
        when: NewPeriodWhen.today,
        from: dates.start,
        to: dates.end,
        title: NewPeriodCopy.today(day),
        detail: (_) => NewPeriodCopy.runs(dates.start, dates.end),
        action: NewPeriodCopy.startToday,
      ),
    ];
  }

  /// What [figures]' budget ends with if it stops yesterday: what is left
  /// now plus anything dated today, which moves to the new period: its
  /// spending, and money lent, borrowed or paid back.
  static double? _leftAtCut(
    SafeToSpendEntity? figures,
    List<LoanLedger> loans,
  ) {
    if (figures == null) return null;
    final money = MoneyMath.forCurrency(figures.currency);
    return money.toAmount(
      money.toUnits(figures.availableBalance) +
          money.toUnits(figures.todaySpent) -
          money.toUnits(
            LoanBudgetEffect.cash(
              loans,
              budgetId: figures.budgetId,
              currency: figures.currency,
              start: figures.today,
              end: figures.today,
            ),
          ),
    );
  }

  /// Whether [left] is below zero without the budget being overspent: money
  /// lent took it.
  static bool _shortAtCut(double? left, SafeToSpendEntity? figures) =>
      left != null &&
      left < 0 &&
      figures != null &&
      figures.periodSpent - figures.todaySpent <= figures.budgetAmount;

  static List<NewPeriodOption> _notStarted(
    BudgetEntity planned,
    DateTime day,
    List<BillEntity> bills,
    List<BudgetEntity> budgets,
    BillOccurrenceEnumerator enumerator,
    NextPeriodPlanner planner,
    BudgetEntity? running,
    SafeToSpendEntity? runningFigures,
    List<LoanLedger> loans,
  ) {
    // The running budget ends yesterday when it has run a day and isn't
    // the planned one.
    final cut =
        running != null &&
            running.id != planned.id &&
            running.startDate.dateOnly.isBefore(day) &&
            !running.endDate.dateOnly.isBefore(day)
        ? running.copyWith(endDate: day.addDays(-1))
        : null;
    // The planned budget's own bills count for it as they are.
    final mapped = [
      for (final b in bills)
        b.budgetId == planned.id
            ? b.copyWith(budgetId: NextPeriodPlan.draftId)
            : b,
    ];
    final all = [
      for (final b in budgets)
        if (b.id == cut?.id) cut! else if (b.id != planned.id) b,
    ];

    // So does borrowed money it keeps aside.
    final mappedLoans = [
      for (final l in loans)
        l.loan.setAsideBudgetId == planned.id
            ? LoanLedger.build(
                loan: l.loan.copyWith(setAsideBudgetId: NextPeriodPlan.draftId),
                entries: l.entries,
                today: day,
              )
            : l,
    ];

    NewPeriodOption option(NewPeriodWhen when, DateTime from) {
      final startsNow = when == NewPeriodWhen.today;
      final plan = planner.plan(
        ended: planned,
        start: from,
        end: planned.endDate,
        bills: [
          for (final b in mapped)
            if (b.budgetId != null) b,
        ],
        budgets: all,
        today: day,
        // Kept as planned, it keeps aside what it does now.
        loans: [
          for (final l in mappedLoans)
            if (startsNow || l.loan.setAsideBudgetId == NextPeriodPlan.draftId)
              l,
        ],
        loansFrom: cut,
      );
      final budget = plan.budget.copyWith(id: planned.id, name: planned.name);
      final left = startsNow && cut != null
          ? _leftAtCut(runningFigures, loans)
          : null;
      return NewPeriodOption(
        when: when,
        title: when == NewPeriodWhen.today
            ? NewPeriodCopy.today(day)
            : NewPeriodCopy.asPlanned(from),
        detail: when == NewPeriodWhen.asPlanned
            ? NewPeriodCopy.staysUntil(planned.name, from)
            : cut != null
            ? NewPeriodCopy.endsEarly(
                cut.name,
                cut.endDate,
                planned.name,
                left: left == null
                    ? null
                    : LineCopy.amount(left.abs(), cut.currency),
                over: left != null && left < 0,
                short: _shortAtCut(left, runningFigures),
              )
            : NewPeriodCopy.runs(from, planned.endDate),
        action: when == NewPeriodWhen.today
            ? NewPeriodCopy.startToday(planned.name)
            : NewPeriodCopy.keep(from),
        budget: budget,
        creates: false,
        cut: startsNow ? cut : null,
        after: startsNow ? cut : null,
        links: plan.links,
        firstDay: plan.firstDay,
        notLinked: _notLinked(
          enumerator,
          plan.budget,
          _linked(mapped, plan.links, plan.budget.id),
          [...all, plan.budget],
          day,
        ),
        today: day,
      );
    }

    return [
      option(NewPeriodWhen.asPlanned, planned.startDate.dateOnly),
      option(NewPeriodWhen.today, day),
    ];
  }

  /// [bills] with the ones in [links] moved to [id].
  static List<BillEntity> _linked(
    List<BillEntity> bills,
    Map<String, String?> links,
    String id,
  ) => [
    for (final b in bills)
      links.containsKey(b.id) ? b.copyWith(budgetId: id) : b,
  ];

  /// Bills due in [draft]'s period that no budget sets aside, once [draft]
  /// sets aside the ones it takes, each once.
  static List<BillEntity> _notLinked(
    BillOccurrenceEnumerator enumerator,
    BudgetEntity draft,
    List<BillEntity> bills,
    List<BudgetEntity> budgets,
    DateTime today,
  ) {
    final byId = {for (final b in budgets) b.id: b, draft.id: draft};
    try {
      final occurrences = unlinkedOccurrences(
        enumerator: enumerator,
        budget: draft,
        bills: [
          for (final b in bills)
            if (b.currency == draft.currency) b,
        ],
        budgetsById: byId,
        today: today,
      );
      final seen = <String>{};
      return [
        for (final (_, bill) in occurrences)
          if (seen.add(bill.id)) bill,
      ];
    } catch (e) {
      debugPrint('[error] Finding bills no budget sets aside: $e');
      return const [];
    }
  }
}

/// Starts a [NewPeriodOption]: in one transaction the running budget (if
/// cut) ends yesterday and its expenses dated from today move to the new
/// period, the new period is created (or the planned one moved), and its
/// bills are linked to it. A period that starts today becomes the active
/// budget. Says so with Undo, which puts everything back.
abstract final class NewPeriodWriter {
  static String _newId() => 'budget_${DateTime.now().microsecondsSinceEpoch}';

  /// The new period's id, or null when nothing changed or it failed (and
  /// was said).
  static Future<String?> start(
    ScaffoldMessengerState? messenger,
    NewPeriodOption o,
  ) async {
    if (o.changesNothing) return null;
    final manage = getIt<ManageBudgetUseCase>();
    final bills = getIt<BillRepository>();
    final expenses = getIt<ExpenseRepository>();
    final today = o.today.dateOnly;
    final startsToday = o.startsToday;
    BudgetEntity? cutBefore;
    BudgetEntity? plannedBefore;
    final moved = <String>[];
    var carried = CarriedLoans.none;
    // A planned budget's own expenses, so Undo can tell what was added.
    final held = <String>{};
    final String? activeBefore;
    final String id;
    try {
      activeBefore = await manage.activeBudgetId();
      id = await bills.transaction(() async {
        final now = DateTime.now();
        final cut = o.cut;
        if (cut != null) {
          cutBefore = await manage.getById(cut.id);
          await manage.update(cut.copyWith(updatedAt: now));
        }
        final BudgetEntity period;
        if (o.creates) {
          period = await manage.create(
            o.budget.copyWith(id: _newId(), createdAt: now, updatedAt: now),
          );
        } else {
          plannedBefore = await manage.getById(o.budget.id);
          held.addAll([
            for (final e in await expenses.getExpenses(budgetId: o.budget.id))
              e.id,
          ]);
          period = await manage.update(o.budget.copyWith(updatedAt: now));
        }
        final id = period.id;
        for (final billId in o.links.keys) {
          final bill = await bills.getBillById(billId);
          if (bill == null) continue;
          await bills.updateBill(bill.copyWith(budgetId: id, updatedAt: now));
        }
        if (cut != null) {
          for (final e in await expenses.getExpenses(
            budgetId: cut.id,
            from: today,
          )) {
            // A bill payment moves with the occurrence it settled: the
            // new period takes over today from the one it cuts short.
            await expenses.updateExpense(
              e.copyWith(budgetId: id),
              keepBillId: true,
            );
            moved.add(e.id);
          }
        }
        carried = await LoanAccess.carry(
          period,
          after: o.after,
          movementsFrom: cut == null ? null : today,
          today: today,
        );
        return id;
      });
      if (startsToday) await manage.setActive(id);
    } catch (e) {
      debugPrint('[error] Starting a new budget period: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NotRunningCopy.startFailed);
      }
      return null;
    }
    AppHaptics.confirm();
    _notifyAll(o, moved: moved.isNotEmpty, loans: !carried.isEmpty);
    if (messenger != null) {
      late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> bar;
      bar = AppSnack.showOn(
        messenger,
        startsToday
            ? NotRunningCopy.started(o.budget.name)
            : NewPeriodCopy.setUp(o.budget.name, o.budget.startDate),
        actionLabel: NotRunningCopy.undo,
        actionKey: const Key('undoNewPeriod'),
        onAction: () => _undo(
          messenger,
          o,
          bar.closed,
          id: id,
          cutBefore: cutBefore,
          plannedBefore: plannedBefore,
          moved: moved,
          carried: carried,
          held: held,
          activeBefore: activeBefore,
        ),
      );
    }
    return id;
  }

  static void _notifyAll(
    NewPeriodOption o, {
    required bool moved,
    required bool loans,
  }) {
    RefreshBuses.budgets.notifyChanged();
    if (o.links.isNotEmpty) RefreshBuses.bills.notifyChanged();
    if (moved) RefreshBuses.expenses.notifyChanged();
    if (loans) RefreshBuses.loans.notifyChanged();
  }

  /// [undoClosed]: the Undo snackbar has gone (a refusal waits for it).
  static Future<void> _undo(
    ScaffoldMessengerState messenger,
    NewPeriodOption o,
    Future<void> undoClosed, {
    required String id,
    required BudgetEntity? cutBefore,
    required BudgetEntity? plannedBefore,
    required List<String> moved,
    required CarriedLoans carried,
    required Set<String> held,
    required String? activeBefore,
  }) async {
    final manage = getIt<ManageBudgetUseCase>();
    final bills = getIt<BillRepository>();
    final expenses = getIt<ExpenseRepository>();
    final back = cutBefore?.id;
    final List<ExpenseEntity> added;
    try {
      // Expenses added to the new period since: they go to the budget
      // that has today again, or Undo changes nothing.
      added = await NewPeriodUndo.addedTo(
        expenses,
        id,
        known: {...moved, ...held},
      );
      final restored =
          cutBefore ??
          (activeBefore == null || activeBefore == id
              ? null
              : await manage.getById(activeBefore));
      if (!NewPeriodUndo.fits(added, restored)) {
        unawaited(
          undoClosed.whenComplete(() {
            if (messenger.mounted) {
              AppSnack.showOn(messenger, NewPeriodUndo.refused);
            }
          }),
        );
        return;
      }
      await bills.transaction(() async {
        final now = DateTime.now();
        if (back != null) {
          for (final expenseId in moved) {
            final e = await expenses.getExpenseById(expenseId);
            if (e == null) continue;
            await expenses.updateExpense(
              e.copyWith(budgetId: back),
              keepBillId: true,
            );
          }
        }
        for (final MapEntry(key: billId, value: before) in o.links.entries) {
          final bill = await bills.getBillById(billId);
          if (bill == null) continue;
          await bills.updateBill(
            bill.copyWith(
              budgetId: before,
              clearBudgetId: before == null,
              updatedAt: now,
            ),
          );
        }
        final cut = cutBefore;
        if (cut != null) await manage.update(cut.copyWith(updatedAt: now));
        final planned = plannedBefore;
        if (planned != null) {
          await manage.update(planned.copyWith(updatedAt: now));
        }
        if (restored != null && added.isNotEmpty) {
          await NewPeriodUndo.moveTo(expenses, bills, added, restored.id);
        }
        // A planned budget stays, with the movements it may have had.
        if (o.creates || !carried.isEmpty) {
          await LoanAccess.undo(
            carried,
            periodId: id,
            back: o.creates ? restored : null,
          );
        }
      });
      if (o.creates) await manage.delete(id);
      if (activeBefore != null) await manage.setActive(activeBefore);
    } catch (e) {
      debugPrint('[error] Undoing the new budget period $id: $e');
      AppSnack.showOn(messenger, NotRunningCopy.undoFailed);
      return;
    }
    _notifyAll(o, moved: moved.isNotEmpty || added.isNotEmpty, loans: true);
  }
}
