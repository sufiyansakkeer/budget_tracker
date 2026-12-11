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

  /// Whether [a] is more recent than [b]: the later end, then the later
  /// start, then the higher id, so the choice never depends on the order
  /// the budgets are listed in.
  static bool isLater(BudgetEntity a, BudgetEntity b) {
    final byEnd = a.endDate.dateOnly.compareTo(b.endDate.dateOnly);
    if (byEnd != 0) return byEnd > 0;
    final byStart = a.startDate.dateOnly.compareTo(b.startDate.dateOnly);
    if (byStart != 0) return byStart > 0;
    return a.id.compareTo(b.id) > 0;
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
    ]..sort((a, b) => isLater(a, b) ? -1 : (isLater(b, a) ? 1 : 0));
  }

  /// The budget that ended before [of] started, in its currency: the most
  /// recent of [before]. Null for a first budget.
  static BudgetEntity? previous(BudgetEntity of, Iterable<BudgetEntity> all) {
    final list = before(of, all);
    return list.isEmpty ? null : list.first;
  }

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
