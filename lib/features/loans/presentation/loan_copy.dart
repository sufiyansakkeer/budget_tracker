import 'package:intl/intl.dart' show Bidi;

import '../../../core/dates/calendar_dates.dart';
import '../../../core/dates/date_range_format.dart';
import '../../../l10n/l10n.dart';
import '../../dashboard/presentation/line/line_copy.dart';
import '../domain/entities/loan.dart';
import '../domain/entities/loan_entry.dart';
import '../domain/services/loan_budgets.dart';
import '../domain/services/loan_ledger.dart';
import '../domain/services/loans_overview.dart';

/// Words with a part to stress: [loud] is found inside [text] ("4 days
/// late" in "4 days late, due Sat 5 Dec").
typedef LoudWords = ({String text, String? loud});

/// What loans are called and how they read, in the app's language.
abstract final class LoanCopy {
  static AppLocalizations get _t => L10n.current;

  static String money(double v, String currency) =>
      LineCopy.amount(v, currency);

  /// "−₹1,000": what a repayment takes off.
  static String less(double v, String currency) =>
      ltr('−${money(v, currency)}');

  /// Keeps a figure or a phone number in its own order inside
  /// right-to-left text.
  static String ltr(String text) =>
      Bidi.isRtlLanguage(_t.localeName) ? '\u200E$text\u200E' : text;

  static String day(DateTime d, DateTime today) =>
      AppDates.weekday(d, now: today);

  /// "Today", else "Fri 20 Nov".
  static String dayOrToday(DateTime d, DateTime today) =>
      calendarDaysBetween(d, today) == 0 ? _t.commonToday : day(d, today);

  /// Titles and particles that are no name on their own.
  static const Set<String> _joins = {
    'mr', 'mrs', 'ms', 'dr', 'prof', 'abu', 'abdul', 'umm', 'al', 'el', //
    'عبد', 'أبو', 'ابو', 'أم', 'ام', 'بن', 'بنت', 'د', 'डॉ', 'श्री', 'श्रीमती',
  };

  /// "Rahul" for "Rahul Menon"; "عبد الله" and "Dr Shah" stay whole.
  static String first(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length < 2) return name.trim();
    final join = words.first.toLowerCase().replaceAll('.', '');
    return _joins.contains(join) ? '${words[0]} ${words[1]}' : words.first;
  }

  // ── The overview ───────────────────────────────────────────────────────

  static String sideTitle(LoanDirection d) =>
      d == LoanDirection.lent ? _t.loansOwedToYou : _t.loansYouOwe;

  static String heading(LoanDirection d) =>
      d == LoanDirection.lent ? _t.loansMoneyLent : _t.loansMoneyBorrowed;

  static String add(LoanDirection d) =>
      d == LoanDirection.lent ? _t.loansLend : _t.loansBorrow;

  /// "of ₹19,000 lent"; with several currencies "of ₹19,000 and $40 lent".
  static String ofTotal(LoanDirection d, List<LoanTotals> totals) {
    final all = joined([for (final t in totals) money(t.original, t.currency)]);
    return d == LoanDirection.lent
        ? _t.loansOfLent(all)
        : _t.loansOfBorrowed(all);
  }

  static String? overdue(List<LoanTotals> totals) {
    final late = [
      for (final t in totals)
        if (t.overdue > 0) money(t.overdue, t.currency),
    ];
    return late.isEmpty ? null : _t.loansOverdueAmount(joined(late));
  }

  static String next(DateTime? due, DateTime today) => due == null
      ? _t.loansNothingSoon
      : calendarDaysBetween(today, due) == 0
      ? _t.loansNextToday
      : _t.loansNext(day(due, today));

  static String joined(List<String> parts) => switch (parts.length) {
    0 => '',
    1 => parts.single,
    _ => _t.loansAnd(
      parts.sublist(0, parts.length - 1).join(_t.commonListSeparator),
      parts.last,
    ),
  };

  static String filter(LoanFilter f) => switch (f) {
    LoanFilter.all => _t.loansFilterAll,
    LoanFilter.active => _t.loansFilterActive,
    LoanFilter.overdue => _t.loansFilterOverdue,
    LoanFilter.settled => _t.loansFilterSettled,
  };

  /// What a side says when nothing on it is shown.
  static String nothing(LoanDirection d, LoanFilter f, {String query = ''}) {
    final typed = query.trim();
    if (typed.isNotEmpty) return _t.loansNoOneHere(typed);
    final lent = d == LoanDirection.lent;
    return switch (f) {
      LoanFilter.overdue => _t.loansNoneOverdue,
      LoanFilter.settled => _t.loansNoneSettled,
      LoanFilter.active => lent ? _t.loansNoneOwesYou : _t.loansNoneYouOwe,
      LoanFilter.all => lent ? _t.loansNoneLent : _t.loansNoneBorrowed,
    };
  }

  // ── One loan ───────────────────────────────────────────────────────────

  /// The figure a loan is listed by: what is still owed, else what was
  /// repaid, else what was let go.
  static double figure(LoanLedger l) => l.loan.isCancelled
      ? l.original
      : l.outstanding > 0
      ? l.outstanding
      : l.repaid > 0
      ? l.repaid
      : l.writtenOff;

  /// "₹4,500 left", the amount to stress.
  static LoudWords standing(LoanLedger l) {
    final amount = money(figure(l), l.loan.currency);
    final text = l.loan.isCancelled
        ? amount
        : l.outstanding > 0
        ? _t.loanLeft(amount)
        : l.repaid > 0
        ? _t.loanRepaidAmount(amount)
        : _t.loanLetGoAmount(amount);
    return (text: text, loud: amount);
  }

  /// Where it stands in time: "4 days late, due Sat 5 Dec", "Due Sun 20
  /// Dec, in 11 days", "Settled Thu 12 Nov".
  static LoudWords due(LoanLedger l) {
    final today = l.today;
    switch (l.status) {
      case LoanStatus.cancelled:
        return (
          text: _t.loanCancelledOn(day(l.loan.cancelledAt!, today)),
          loud: null,
        );
      case LoanStatus.settled:
        return (text: _t.loanSettledOn(day(l.lastDate, today)), loud: null);
      case LoanStatus.overdue:
        final late = _t.loanDaysLate(-l.daysUntilDue!);
        return (
          text: _t.loanLateDue(late, day(l.loan.dueDate!, today)),
          loud: late,
        );
      case LoanStatus.active:
        final due = l.loan.dueDate;
        if (due == null) return (text: _t.loanNoDueDate, loud: null);
        final days = l.daysUntilDue!;
        final aside = isSetAside(l);
        final text = days == 0
            ? _t.loanDueToday
            : aside
            ? _t.loanDue(day(due, today))
            : _t.loanDueInDays(days, day(due, today));
        return (text: aside ? _t.loanAlsoSetAside(text) : text, loud: null);
    }
  }

  /// Why a repayment goes to another budget than the one it would: that one
  /// doesn't cover its date. Null when it goes where it would.
  static String? movedBudget(
    LoanBudgets? budgets, {
    required String? wanted,
    required String? used,
  }) {
    if (wanted == used) return null;
    final from = budgets?.byId(wanted);
    final to = budgets?.byId(used);
    return from == null || to == null
        ? null
        : L10n.current.loanWhyMoved(from.name, to.name);
  }

  static bool isSetAside(LoanLedger l) =>
      l.isOpen && !l.loan.isLent && l.loan.setAsideBudgetId != null;

  /// "₹3,000 of ₹10,000 repaid".
  static String ofRepaid(LoanLedger l) => _t.loanOfRepaid(
    money(l.repaid, l.loan.currency),
    money(l.original, l.loan.currency),
  );

  /// The words beside the page's big figure.
  static String figureWord(LoanLedger l) {
    final lent = l.loan.isLent;
    return switch (l.status) {
      LoanStatus.cancelled =>
        lent ? _t.loanLentCancelled : _t.loanBorrowedCancelled,
      LoanStatus.settled => l.repaid > 0 ? _t.loanRepaidWord : _t.loanLetGoWord,
      _ => lent ? _t.loanStillToComeBack : _t.loanStillToPayBack,
    };
  }

  /// "Rahul repaid", "You repaid".
  static String repaidBy(Loan loan) => loan.isLent
      ? _t.loanTheyRepaid(first(loan.person.name))
      : _t.loanYouRepaid;

  /// "Fri 20 Nov, from November": the day and the budget money left or
  /// reached.
  static String movement(Loan loan, LoanEntry e, String? budget, DateTime now) {
    final on = dayOrToday(e.date, now);
    if (e.kind == LoanEntryKind.writtenOff) return _t.loanNoMoneyMoved(on);
    if (budget == null) return _t.loanDayNoBudget(on);
    final left = loan.isLent == (e.kind == LoanEntryKind.principal);
    return left ? _t.loanDayFrom(on, budget) : _t.loanDayInto(on, budget);
  }

  /// "Due back Sun 20 Dec", "Pay back by …", "Was due …", "No due date".
  static String dueTitle(LoanDirection d, DateTime? due, DateTime today) {
    if (due == null) return _t.loanNoDueDate;
    final on = day(due, today);
    if (calendarDaysBetween(today, due) < 0) return _t.loanWasDue(on);
    return d == LoanDirection.lent ? _t.loanDueBack(on) : _t.loanPayBackBy(on);
  }

  /// "In 11 days"; null once it has passed (the page says how late).
  static String? dueSub(LoanDirection d, DateTime? due, DateTime today) {
    if (due == null) {
      return d == LoanDirection.lent ? _t.loanWheneverSuits : _t.loanWhenAsked;
    }
    final days = calendarDaysBetween(today, due);
    if (days < 0) return null;
    return days == 0 ? _t.loanThatsToday : _t.loanInDays(days);
  }

  /// Whether borrowing or lending, the budget's side of a chip: "From
  /// December", "Into December", "No budget".
  static String budgetChip(String? name, {required bool leaves}) => name == null
      ? _t.loanNoBudget
      : leaves
      ? _t.loanFromBudget(name)
      : _t.loanIntoBudget(name);

  // ── What a change does ─────────────────────────────────────────────────

  /// "Today’s amount", or "… in Personal" for a budget that isn't the
  /// active one.
  static String todayLabel(LoanBudgetChange c, LoanBudgets b) =>
      c.budget.id == b.activeId
      ? _t.loanTodaysAmount
      : _t.loanTodaysAmountIn(c.budget.name);

  static String daily(double v, String currency) =>
      LineCopy.safeFull(v, currency);

  /// The end of a notice: "Today’s amount is ₹413.63.", or how short it
  /// leaves a budget.
  static String tail(List<LoanBudgetChange> changes, LoanBudgets b) => [
    for (final c in changes)
      if (c.shortBy > 0)
        _t.loanTailShort(c.budget.name, money(c.shortBy, c.budget.currency))
      else if (daily(c.before.dailySafeToSpend, c.budget.currency) !=
          daily(c.after.dailySafeToSpend, c.budget.currency))
        c.budget.id == b.activeId
            ? _t.loanTailToday(
                daily(c.after.dailySafeToSpend, c.budget.currency),
              )
            : _t.loanTailBudget(
                c.budget.name,
                daily(c.after.dailySafeToSpend, c.budget.currency),
              ),
  ].join(' ');
}
