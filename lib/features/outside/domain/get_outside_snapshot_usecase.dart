import 'dart:developer' as developer;

import '../../../core/dates/calendar_dates.dart';
import '../../../core/domain/entities/budget_entity.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../budget/domain/repository/budget_repository.dart';
import '../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../dashboard/domain/entities/recent_expense_entity.dart';
import '../../dashboard/domain/entities/repeat_purchase.dart';
import '../../dashboard/domain/usecases/get_repeat_purchases_usecase.dart';
import '../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../dashboard/domain/usecases/get_today_expenses_usecase.dart';
import '../../expenses/domain/entities/expense_category.dart';
import '../../expenses/domain/repository/expense_repository.dart';
import '../../pay_later/domain/entities/pay_later_failure.dart';
import '../../pay_later/domain/entities/pay_later_overview.dart';
import '../../pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import '../../settings/domain/repository/settings_repository.dart';
import 'outside_snapshot.dart';

/// Reads everything the outside surfaces show, from the app's own use
/// cases and nothing else (spec: IMPLEMENT.md §2.4 step 1):
///
/// - the active budget and its Today's Safe Spending, from the input
///   `GetSafeToSpendUseCase.inputFor` reads and `SafeToSpendCalculator`;
/// - Record again, `RepeatPurchase.pick` exactly as Home's
///   `DashboardBloc` calls it (the days before, today's expenses, the open
///   tab each was bought on), in pick's order;
/// - each item's after-figures, `SafeToSpendCalculator.preview(input,
///   draftToday: amount)`, the call Quick add's preview makes;
/// - tomorrow's list (today counted in the days before, no counts);
/// - the App lock flag, from the stored setting.
///
/// Read-only. A Record again read that fails leaves the list empty, as Home
/// does; figures that can't be read give [OutsideState.error].
class GetOutsideSnapshotUseCase {
  final BudgetRepository _budgets;
  final GetSafeToSpendUseCase _safeToSpend;
  final SafeToSpendCalculator _calculator;
  final GetRepeatPurchasesUseCase _repeatPurchases;
  final GetTodayExpensesUseCase _todayExpenses;
  final GetPayLaterOverviewUseCase? _payLater;
  final ExpenseRepository _expenses;
  final SettingsRepository _settings;
  final DateTime Function() _clock;

  GetOutsideSnapshotUseCase({
    required BudgetRepository budgetRepository,
    required GetSafeToSpendUseCase safeToSpend,
    required SafeToSpendCalculator calculator,
    required GetRepeatPurchasesUseCase repeatPurchases,
    required GetTodayExpensesUseCase todayExpenses,
    GetPayLaterOverviewUseCase? payLaterOverview,
    required ExpenseRepository expenseRepository,
    required SettingsRepository settingsRepository,
    DateTime Function()? clock,
  }) : _budgets = budgetRepository,
       _safeToSpend = safeToSpend,
       _calculator = calculator,
       _repeatPurchases = repeatPurchases,
       _todayExpenses = todayExpenses,
       _payLater = payLaterOverview,
       _expenses = expenseRepository,
       _settings = settingsRepository,
       _clock = clock ?? DateTime.now;

  /// The snapshot for [now] (the clock's time when null). [textScale] is
  /// the app's text scale, as last seen.
  Future<OutsideSnapshot> call({DateTime? now, double textScale = 1}) async {
    final at = now ?? _clock();
    final day = at.dateOnly;
    final locked = await _locked();

    OutsideSnapshot plain(
      OutsideState state, {
      String? name,
      DateTime? start,
      DateTime? end,
    }) => OutsideSnapshot(
      now: at,
      day: day,
      state: state,
      budgetName: name,
      budgetStart: start,
      budgetEnd: end,
      locked: locked,
      textScale: textScale,
    );

    try {
      final activeId = await _budgets.getActiveBudgetId();
      if (activeId == null || activeId.isEmpty) {
        return plain(OutsideState.noBudget);
      }
      final budget = await _budgets.getBudgetById(activeId);
      // An archived budget isn't offered anywhere (as the widget says).
      if (budget == null || budget.isArchived) {
        return plain(OutsideState.noBudget);
      }
      if (budget.startDate.dateOnly.isAfter(day)) {
        return plain(
          OutsideState.notStarted,
          name: budget.name,
          start: budget.startDate,
          end: budget.endDate,
        );
      }
      if (budget.endDate.dateOnly.isBefore(day)) {
        return plain(
          OutsideState.ended,
          name: budget.name,
          start: budget.startDate,
          end: budget.endDate,
        );
      }

      final input = await _safeToSpend.inputFor(
        budgetId: budget.id,
        referenceDate: day,
      );
      if (input == null) return plain(OutsideState.error, name: budget.name);
      final today = _calculator.calculate(input);

      final reads = await Future.wait<Object?>([
        _recover(
          'days before',
          () => _repeatPurchases(budgetId: budget.id, today: day),
        ),
        _recover('today', () => _todayExpenses(budgetId: budget.id, day: day)),
        _recover(
          'days before tomorrow',
          () => _repeatPurchases(budgetId: budget.id, today: day.addDays(1)),
        ),
        _overview(),
        _recover('categories', _expenses.getCategories),
        _recover('budgets', _budgets.getAllBudgets),
      ]);
      final before = reads[0] as List<RecentExpenseEntity>?;
      final todays = reads[1] as List<RecentExpenseEntity>?;
      final beforeTomorrow = reads[2] as List<RecentExpenseEntity>?;
      final overview = reads[3] as PayLaterOverview?;
      final categories = {
        for (final c in (reads[4] as List<ExpenseCategory>?) ?? const [])
          c.id: c,
      };
      final running = [
        for (final b
            in (reads[5] as List<BudgetEntity>?) ?? const <BudgetEntity>[])
          if (!b.isArchived && b.isActiveOn(day)) b,
      ];

      ({String id, String name})? tabOf(String expenseId) {
        final tab = overview?.tabForPurchase(expenseId);
        return tab == null || tab.isArchived
            ? null
            : (id: tab.id, name: tab.name);
      }

      // Home shows no Record again when either read fails; neither do we.
      final picked = before == null || todays == null
          ? const <RepeatPurchase>[]
          : RepeatPurchase.pick(before: before, todays: todays, tabOf: tabOf);
      // Tomorrow's days before are today and the 13 before it; nothing is
      // recorded tomorrow yet.
      final pickedTomorrow = beforeTomorrow == null
          ? const <RepeatPurchase>[]
          : RepeatPurchase.pick(
              before: beforeTomorrow,
              todays: const [],
              tabOf: tabOf,
            );

      OutsideItem item(int slot, RepeatPurchase p, {SafeToSpendEntity? after}) {
        final category = categories[p.categoryId];
        return OutsideItem(
          slot: slot,
          purchase: p,
          categoryName: category?.name ?? p.title,
          categoryIcon: category?.icon ?? '',
          after: after,
        );
      }

      return OutsideSnapshot(
        now: at,
        day: day,
        state: OutsideState.ready,
        today: today,
        budgetName: budget.name,
        budgetStart: budget.startDate,
        budgetEnd: budget.endDate,
        items: [
          for (final (i, p) in picked.indexed)
            item(i, p, after: _calculator.preview(input, draftToday: p.amount)),
        ],
        tomorrow: [for (final (i, p) in pickedTomorrow.indexed) item(i, p)],
        locked: locked,
        textScale: textScale,
        severalRunning: running.length > 1,
        latestSave: _latest(todays),
      );
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] Could not read the snapshot',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      return plain(OutsideState.error);
    }
  }

  /// Today's newest save (by when it was saved), with how many of today's
  /// purchases share its title.
  static OutsideSave? _latest(List<RecentExpenseEntity>? todays) {
    if (todays == null || todays.isEmpty) return null;
    final newest = todays.reduce(
      (a, b) => b.createdAt.isAfter(a.createdAt) ? b : a,
    );
    final title = RepeatPurchase.titleOf(newest);
    final key = title.toLowerCase();
    return OutsideSave(
      expenseId: newest.id,
      title: title,
      amount: newest.amount,
      category: newest.categoryName,
      createdAt: newest.createdAt,
      today: todays
          .where((e) => RepeatPurchase.titleOf(e).toLowerCase() == key)
          .length,
    );
  }

  /// The stored App lock setting; unreadable counts as on (show less).
  Future<bool> _locked() async {
    try {
      return (await _settings.loadSettings()).biometricEnabled;
    } catch (error) {
      developer.log(
        '[Outside] Could not read the App lock setting: $error',
        name: 'Outside',
      );
      return true;
    }
  }

  Future<PayLaterOverview?> _overview() async {
    final useCase = _payLater;
    if (useCase == null) return null;
    final result = await _recover('Pay later', useCase.call);
    return result is PayLaterSuccess<PayLaterOverview> ? result.data : null;
  }

  static Future<T?> _recover<T>(String what, Future<T> Function() read) async {
    try {
      return await read();
    } catch (error) {
      developer.log('[Outside] Could not read $what: $error', name: 'Outside');
      return null;
    }
  }
}
