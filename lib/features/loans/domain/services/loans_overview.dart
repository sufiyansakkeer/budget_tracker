import '../../../../core/currency/money_math.dart';
import '../entities/loan.dart';
import 'loan_ledger.dart';

/// Which loans a list shows. A cancelled loan is listed with the settled
/// ones.
enum LoanFilter { all, active, overdue, settled }

/// What one side of the loans adds up to in one currency. Cancelled loans
/// count nowhere; amounts in different currencies are never added.
typedef LoanTotals = ({
  String currency,
  double original,
  double outstanding,
  double overdue,
});

/// Totals, filters, search and order over a set of loans. Pure.
abstract final class LoansOverview {
  /// How far ahead a due date counts as coming up.
  static const int soonDays = 30;

  static Iterable<LoanLedger> _side(
    Iterable<LoanLedger> loans,
    LoanDirection direction,
  ) => loans.where((l) => l.loan.direction == direction);

  /// One per currency, the one used first ahead: a new loan in another
  /// currency never moves the totals already there.
  static List<LoanTotals> totals(
    Iterable<LoanLedger> loans,
    LoanDirection direction,
  ) {
    final units = <String, ({int original, int outstanding, int overdue})>{};
    final oldestFirst = [..._side(loans, direction)]
      ..sort((a, b) {
        final byMade = a.loan.createdAt.compareTo(b.loan.createdAt);
        return byMade != 0 ? byMade : a.loan.id.compareTo(b.loan.id);
      });
    for (final l in oldestFirst) {
      if (l.loan.isCancelled) continue;
      final money = MoneyMath.forCurrency(l.loan.currency);
      final left = money.toUnits(l.outstanding);
      final was = units[l.loan.currency];
      units[l.loan.currency] = (
        original: (was?.original ?? 0) + money.toUnits(l.original),
        outstanding: (was?.outstanding ?? 0) + left,
        overdue:
            (was?.overdue ?? 0) + (l.status == LoanStatus.overdue ? left : 0),
      );
    }
    return [
      for (final MapEntry(key: currency, value: u) in units.entries)
        if (MoneyMath.forCurrency(currency) case final money)
          (
            currency: currency,
            original: money.toAmount(u.original),
            outstanding: money.toAmount(u.outstanding),
            overdue: money.toAmount(u.overdue),
          ),
    ];
  }

  /// The soonest due date of an active loan within [soonDays].
  static DateTime? nextDue(
    Iterable<LoanLedger> loans,
    LoanDirection direction,
  ) {
    DateTime? next;
    for (final l in _side(loans, direction)) {
      if (l.status != LoanStatus.active) continue;
      final days = l.daysUntilDue;
      if (days == null || days > soonDays) continue;
      final due = l.loan.dueDate!;
      if (next == null || due.isBefore(next)) next = due;
    }
    return next;
  }

  static bool matches(LoanLedger l, LoanFilter filter) => switch (filter) {
    LoanFilter.all => true,
    LoanFilter.active => l.status == LoanStatus.active,
    LoanFilter.overdue => l.status == LoanStatus.overdue,
    LoanFilter.settled => !l.isOpen,
  };

  /// The loans to list: overdue first, then active, settled and cancelled;
  /// within each the one due first, those with no date last.
  static List<LoanLedger> shown(
    Iterable<LoanLedger> loans, {
    LoanDirection? direction,
    LoanFilter filter = LoanFilter.all,
    String query = '',
  }) {
    final typed = query.trim().toLowerCase();
    return [
      for (final l in direction == null ? loans : _side(loans, direction))
        if (matches(l, filter) &&
            (typed.isEmpty || l.loan.person.name.toLowerCase().contains(typed)))
          l,
    ]..sort(_inOrder);
  }

  static int _rank(LoanLedger l) => switch (l.status) {
    LoanStatus.overdue => 0,
    LoanStatus.active => 1,
    LoanStatus.settled => 2,
    LoanStatus.cancelled => 3,
  };

  static int _inOrder(LoanLedger a, LoanLedger b) {
    final byStatus = _rank(a).compareTo(_rank(b));
    if (byStatus != 0) return byStatus;
    if (!a.isOpen) return b.lastDate.compareTo(a.lastDate);
    final x = a.loan.dueDate;
    final y = b.loan.dueDate;
    if (x != null && y != null) {
      final byDue = x.compareTo(y);
      if (byDue != 0) return byDue;
    } else if (x != null || y != null) {
      return x == null ? 1 : -1;
    }
    final byDate = a.principal.date.compareTo(b.principal.date);
    return byDate != 0 ? byDate : a.loan.id.compareTo(b.loan.id);
  }
}
