import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';

/// Which budgets Reports looks back over. Reports follow the budgets: the
/// active one, the one that ended before it, and earlier ones one at a
/// time. Only budgets in the active budget's currency count, so every
/// amount on the page is in one currency.
abstract final class ReportBudgets {
  /// For this many days from a budget's first day, Reports opens on the
  /// budget that ended before it: the first days of a new budget are when
  /// the last one is reviewed.
  static const int reviewDays = 3;

  /// Sorts budgets for [of], most recent first: the later end, then the
  /// later start. For the same dates (two sets of budgets, side by side),
  /// the amount closest to [of]'s, then the higher id, so the choice never
  /// depends on the order the budgets are listed in.
  static int _order(BudgetEntity of, BudgetEntity a, BudgetEntity b) {
    final byEnd = b.endDate.dateOnly.compareTo(a.endDate.dateOnly);
    if (byEnd != 0) return byEnd;
    final byStart = b.startDate.dateOnly.compareTo(a.startDate.dateOnly);
    if (byStart != 0) return byStart;
    double off(BudgetEntity x) => (x.monthlyAmount - of.monthlyAmount).abs();
    final byAmount = off(a).compareTo(off(b));
    return byAmount != 0 ? byAmount : b.id.compareTo(a.id);
  }

  /// Every budget in [of]'s currency that ended before [of] started, most
  /// recent first.
  static List<BudgetEntity> before(
    BudgetEntity of,
    Iterable<BudgetEntity> all,
  ) {
    final starts = of.startDate.dateOnly;
    return [
      for (final b in all)
        if (b.id != of.id &&
            b.currency == of.currency &&
            b.endDate.dateOnly.isBefore(starts))
          b,
    ]..sort((a, b) => _order(of, a, b));
  }

  /// The budget that ended before [of] started, in its currency: the most
  /// recent of [before]. Null for a first budget.
  static BudgetEntity? previous(BudgetEntity of, Iterable<BudgetEntity> all) {
    final list = before(of, all);
    return list.isEmpty ? null : list.first;
  }

  /// The budget [shown] is set beside in Day by day: the one shown before
  /// it ([shownBeforeId]) when the two compare, else the one that ended
  /// before it; null when neither does. The one shown before is passed over
  /// when another budget for the same dates is closer to [shown]'s amount:
  /// it belongs to another set of budgets.
  static BudgetEntity? comparison(
    BudgetEntity shown, {
    required String? shownBeforeId,
    required Iterable<BudgetEntity> all,
    required DateTime today,
  }) {
    final before = all.where((b) => b.id == shownBeforeId).firstOrNull;
    final fromAnotherSet =
        before != null &&
        all.any(
          (b) =>
              b.id != shown.id &&
              b.currency == before.currency &&
              b.startDate.dateOnly == before.startDate.dateOnly &&
              b.endDate.dateOnly == before.endDate.dateOnly &&
              _order(shown, b, before) < 0,
        );
    for (final other in [if (!fromAnotherSet) before, previous(shown, all)]) {
      if (other != null && compares(shown, other, today)) return other;
    }
    return null;
  }

  /// Whether [a] and [b] can share one chart, day 1 on day 1: the same
  /// currency, one after the other (never two running side by side), at
  /// least two days of each gone by, lengths alike enough for one day axis
  /// (the shorter at least two thirds of the longer) and amounts alike
  /// enough for one scale (the smaller at least half the larger).
  static bool compares(BudgetEntity a, BudgetEntity b, DateTime today) {
    if (a.id == b.id || a.currency != b.currency) return false;
    final apart =
        a.endDate.dateOnly.isBefore(b.startDate.dateOnly) ||
        b.endDate.dateOnly.isBefore(a.startDate.dateOnly);
    if (!apart) return false;
    if (!a.startDate.dateOnly.isBefore(today.dateOnly) ||
        !b.startDate.dateOnly.isBefore(today.dateOnly)) {
      return false;
    }
    final amounts = [a.monthlyAmount, b.monthlyAmount]..sort();
    if (amounts.first * 2 < amounts.last) return false;
    final lengths = [length(a), length(b)]..sort();
    return lengths.first >= 2 && lengths.first * 3 >= lengths.last * 2;
  }

  /// How many days [budget] runs, its first and last included.
  static int length(BudgetEntity budget) =>
      calendarDaysBetween(budget.startDate.dateOnly, budget.endDate.dateOnly) +
      1;

  /// Whether [budget] runs on [today] (its first and last days included).
  static bool runsOn(BudgetEntity budget, DateTime today) {
    final day = today.dateOnly;
    return !day.isBefore(budget.startDate.dateOnly) &&
        !day.isAfter(budget.endDate.dateOnly);
  }

  /// Whether [budget] has ended before [today].
  static bool endedBy(BudgetEntity budget, DateTime today) =>
      budget.endDate.dateOnly.isBefore(today.dateOnly);

  /// The budget Reports opens on: the one that ended before [active] in
  /// [active]'s first [reviewDays] days, or until [active] starts (it has
  /// nothing to show before then), else null (the active budget).
  static BudgetEntity? openOn(
    BudgetEntity active,
    Iterable<BudgetEntity> all,
    DateTime today,
  ) {
    if (active.startDate.dateOnly.isAfter(today.dateOnly)) {
      return previous(active, all);
    }
    if (!runsOn(active, today)) return null;
    if (calendarDaysBetween(active.startDate.dateOnly, today.dateOnly) >=
        reviewDays) {
      return null;
    }
    return previous(active, all);
  }
}
