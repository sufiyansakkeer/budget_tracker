import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../entities/loan.dart';
import 'loan_ledger.dart';

/// Which budget can keep money aside to pay borrowed money back. Pure.
abstract final class LoanSetAside {
  /// Whether [budget] can hold it: borrowed, in its currency, and due in
  /// its period.
  static bool fits(
    BudgetEntity budget, {
    required LoanDirection direction,
    required String currency,
    required DateTime? dueDate,
  }) =>
      direction == LoanDirection.borrowed &&
      dueDate != null &&
      budget.currency == currency &&
      budget.isActiveOn(dueDate);

  /// Whether [budget] can go on holding it: it [fits], or it was overdue
  /// before the period began and came over with it.
  static bool canKeep(
    BudgetEntity budget, {
    required LoanDirection direction,
    required String currency,
    required DateTime? dueDate,
  }) =>
      direction == LoanDirection.borrowed &&
      dueDate != null &&
      budget.currency == currency &&
      !dueDate.dateOnly.isAfter(budget.endDate.dateOnly);

  /// The budget to set it aside in: the first of [preferred] that fits,
  /// then the one the money went into ([from]), else the next that begins
  /// once that one is over. Null when none can. Another budget that only
  /// runs beside it is never chosen for the person.
  static BudgetEntity? budgetFor({
    required LoanDirection direction,
    required String currency,
    required DateTime? dueDate,
    required List<BudgetEntity> budgets,
    required DateTime today,
    List<String?> preferred = const [],
    String? from,
  }) {
    final fitting = [
      for (final b in budgets)
        if (!_ended(b, today) &&
            fits(b, direction: direction, currency: currency, dueDate: dueDate))
          b,
    ];
    for (final id in [...preferred, from]) {
      final budget = _byId(fitting, id);
      if (budget != null) return budget;
    }
    final source = _byId(budgets, from);
    return _firstOf([
      for (final b in fitting)
        if (!b.isArchived && (source == null || _follows(b, source))) b,
    ]);
  }

  /// The budget that keeps [l] aside on [today]: the one that does, while
  /// it runs and covers the due date; else the first to follow it that can.
  /// One that has ended stays named until then. A loan nobody keeps goes
  /// by the budget the money went into, unless it was turned off.
  static String? holderId(
    LoanLedger l, {
    required Iterable<BudgetEntity> budgets,
    required DateTime today,
  }) {
    final loan = l.loan;
    final link = loan.setAsideBudgetId;
    final due = loan.dueDate;
    if (!l.isOpen || loan.isLent || !loan.wantsSetAside || due == null) {
      return link;
    }
    final linked = _byId(budgets, link);
    final base = linked ?? _byId(budgets, l.principal.budgetId);
    if (base == null) return link;
    bool keeps(BudgetEntity b) => canKeep(
      b,
      direction: loan.direction,
      currency: loan.currency,
      dueDate: due,
    );
    if (!_ended(base, today)) {
      if (linked != null && keeps(base)) return link;
      if (linked == null && !base.isArchived && base.isActiveOn(due)) {
        return base.currency == loan.currency ? base.id : null;
      }
    }
    final next = _firstOf([
      for (final b in budgets)
        if (!b.isArchived &&
            !_ended(b, today) &&
            _follows(b, base) &&
            keeps(b) &&
            (b.isActiveOn(due) || b.isActiveOn(today)))
          b,
    ]);
    return next?.id ?? (linked != null && keeps(linked) ? link : null);
  }

  /// [loans] as they are kept aside on [today] ([holderId]).
  static List<LoanLedger> settled(
    List<LoanLedger> loans, {
    required Iterable<BudgetEntity> budgets,
    required DateTime today,
  }) => [
    for (final l in loans)
      if (holderId(l, budgets: budgets, today: today) case final id
          when id != l.loan.setAsideBudgetId)
        l.copyWith(
          loan: l.loan.copyWith(
            setAsideBudgetId: id,
            clearSetAside: id == null,
          ),
        )
      else
        l,
  ];

  /// The borrowed loans a new [period] keeps aside, as it takes over the
  /// bills: its own, those the budget before it ([after]) kept aside and
  /// still owes, and those due in its dates that came into [after] or an
  /// earlier budget. While [after] runs on [today] it keeps its own: moving
  /// them would make money it needs look free to spend. A loan turned off,
  /// or one another budget beside it should keep, is left alone.
  static List<LoanLedger> takenOverBy(
    BudgetEntity period, {
    required BudgetEntity? after,
    required DateTime today,
    required Iterable<LoanLedger> loans,
    required Iterable<BudgetEntity> budgets,
  }) {
    final all = [
      for (final b in budgets)
        if (b.id != period.id && b.id != after?.id) b,
      ?after,
      period,
    ];
    bool takes(LoanLedger l) {
      final loan = l.loan;
      final link = loan.setAsideBudgetId;
      if (link == period.id) return true;
      if (after != null && loan.wantsSetAside) {
        if (link == after.id && _ended(after, today)) return true;
        if (link == null && period.isActiveOn(loan.dueDate!)) {
          final from = _byId(all, l.principal.budgetId);
          if (from == null || from.id == after.id || _follows(after, from)) {
            return true;
          }
        }
      }
      return holderId(l, budgets: all, today: today) == period.id;
    }

    return [
      for (final l in loans)
        if (l.isOpen &&
            canKeep(
              period,
              direction: l.loan.direction,
              currency: l.loan.currency,
              dueDate: l.loan.dueDate,
            ) &&
            takes(l))
          l,
    ];
  }

  static bool _ended(BudgetEntity b, DateTime today) =>
      b.endDate.dateOnly.isBefore(today.dateOnly);

  static bool _follows(BudgetEntity b, BudgetEntity before) =>
      b.startDate.dateOnly.isAfter(before.endDate.dateOnly);

  static BudgetEntity? _byId(Iterable<BudgetEntity> budgets, String? id) =>
      id == null ? null : budgets.where((b) => b.id == id).firstOrNull;

  /// The earliest to begin; ties keep their order.
  static BudgetEntity? _firstOf(List<BudgetEntity> budgets) => budgets.isEmpty
      ? null
      : budgets.reduce(
          (a, b) => b.startDate.dateOnly.isBefore(a.startDate.dateOnly) ? b : a,
        );
}
