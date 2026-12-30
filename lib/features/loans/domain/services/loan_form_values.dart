import 'package:equatable/equatable.dart';

import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../entities/loan.dart';
import '../entities/loan_entry.dart';
import '../usecases/manage_loan_usecase.dart';
import 'loan_budgets.dart';
import 'loan_ledger.dart';
import 'loan_set_aside.dart';

/// The quick answers to when a loan is due.
enum LoanDueChoice { none, week, end, pick }

/// What the loan form holds, and what follows from it: which budget the
/// money names, whether it can be set aside, and the loan it would make.
/// Pure; every answer changes through [change], which keeps the rest
/// possible.
class LoanFormValues extends Equatable {
  /// Made once when the form opens.
  final String id;

  /// The loan being edited; null for a new one.
  final LoanLedger? original;
  final LoanDirection direction;
  final double amount;
  final String currency;
  final DateTime date;
  final DateTime? due;

  /// The budget the money left or reached; null = no budget.
  final String? budgetId;

  /// No budget was chosen, rather than none being possible.
  final bool wantsNoBudget;

  /// Set aside when a budget can keep it ([asideBudget]).
  final bool aside;
  final String personName;
  final String contact;
  final String note;
  final bool remind;
  final int remindDays;

  const LoanFormValues._({
    required this.id,
    this.original,
    required this.direction,
    this.amount = 0,
    required this.currency,
    required this.date,
    this.due,
    this.budgetId,
    this.wantsNoBudget = false,
    this.aside = true,
    this.personName = '',
    this.contact = '',
    this.note = '',
    this.remind = false,
    this.remindDays = 1,
  });

  /// A new loan: today, from the budget in use, no due date.
  factory LoanFormValues.blank(
    LoanBudgets budgets, {
    required String id,
    required LoanDirection direction,
    required String currency,
  }) {
    final date = budgets.today.dateOnly;
    return LoanFormValues._(
      id: id,
      direction: direction,
      currency: currency,
      date: date,
      budgetId: budgets.fitting(
        budgets.activeId,
        currency: currency,
        date: date,
      ),
    );
  }

  factory LoanFormValues.of(LoanLedger ledger, LoanBudgets budgets) {
    final loan = ledger.loan;
    return LoanFormValues._(
      id: loan.id,
      original: ledger,
      direction: loan.direction,
      amount: ledger.original,
      currency: loan.currency,
      date: ledger.principal.date.dateOnly,
      due: loan.dueDate?.dateOnly,
      budgetId: ledger.principal.budgetId,
      wantsNoBudget: ledger.principal.budgetId == null,
      aside: loan.wantsSetAside,
      personName: loan.person.name,
      contact: loan.person.contact ?? '',
      note: loan.note ?? '',
      remind: loan.reminderEnabled,
      remindDays: loan.reminderOffsetDays,
    );
  }

  bool get isLent => direction == LoanDirection.lent;

  /// Direction and currency are fixed once part of it is settled.
  bool get isLocked => original?.hasRepayments ?? false;

  /// Already repaid or let go: the amount can't go below it.
  double get settled {
    final l = original;
    if (l == null) return 0;
    final money = MoneyMath.forCurrency(l.loan.currency);
    return money.toAmount(
      money.toUnits(l.repaid) + money.toUnits(l.writtenOff),
    );
  }

  // ── Dates ──────────────────────────────────────────────────────────────

  /// The latest day the money can have moved: today, the first repayment,
  /// or a due date already past.
  DateTime latestDate(LoanBudgets budgets) => [
    budgets.today.dateOnly,
    if (isLocked) original!.repayments.first.date.dateOnly,
    ?due,
  ].reduce((a, b) => b.isBefore(a) ? b : a);

  DateTime dueInAWeek(LoanBudgets budgets) => budgets.today.dateOnly.addDays(7);

  /// The active budget, when its last day is a due date to offer.
  BudgetEntity? endBudget(LoanBudgets budgets) {
    final active = budgets.byId(budgets.activeId);
    return active != null &&
            active.currency == currency &&
            active.endDate.dateOnly.isAfter(budgets.today.dateOnly)
        ? active
        : null;
  }

  /// The last day of [endBudget], else a month from today.
  DateTime dueAtEnd(LoanBudgets budgets) {
    final end = endBudget(budgets)?.endDate;
    if (end != null) return end.dateOnly;
    final today = budgets.today;
    final last = DateTime(today.year, today.month + 2, 0);
    final sameDay = DateTime(today.year, today.month + 1, today.day);
    return sameDay.isAfter(last) ? last : sameDay;
  }

  /// The answer [due] matches. [tapped] settles it when two answers fall
  /// on one day.
  LoanDueChoice dueChoice(LoanBudgets budgets, {LoanDueChoice? tapped}) {
    final day = due;
    if (day == null) return LoanDueChoice.none;
    final matches = [
      if (day == dueInAWeek(budgets)) LoanDueChoice.week,
      if (day == dueAtEnd(budgets)) LoanDueChoice.end,
      LoanDueChoice.pick,
    ];
    return matches.contains(tapped) ? tapped! : matches.first;
  }

  // ── Budgets ────────────────────────────────────────────────────────────

  /// The budget that can keep money aside for it; null when none can. The
  /// one already keeping it stays while nothing it hangs on changed.
  BudgetEntity? asideBudget(LoanBudgets budgets) {
    final keeping = _keeping(budgets);
    if (keeping != null && !budgets.hasEnded(keeping)) return keeping;
    return LoanSetAside.budgetFor(
      direction: direction,
      currency: currency,
      dueDate: due,
      budgets: budgets.budgets,
      today: budgets.today,
      preferred: [original?.loan.setAsideBudgetId, budgetId, budgets.activeId],
      from: budgetId,
    );
  }

  /// The budget keeping it now, while it still can and nothing it hangs on
  /// changed.
  BudgetEntity? _keeping(LoanBudgets budgets) {
    final was = original?.loan;
    if (was == null || was.dueDate?.dateOnly != due) return null;
    final budget = budgets.byId(was.setAsideBudgetId);
    return budget != null &&
            LoanSetAside.canKeep(
              budget,
              direction: direction,
              currency: currency,
              dueDate: due,
            )
        ? budget
        : null;
  }

  /// What is stored: an ended budget stays named until another takes over.
  String? asideId(LoanBudgets budgets) =>
      aside ? (_keeping(budgets) ?? asideBudget(budgets))?.id : null;

  // ── Changes ────────────────────────────────────────────────────────────

  /// These values with some changed. A new date or currency can rule the
  /// budget out: the one in use takes its place.
  LoanFormValues change(
    LoanBudgets budgets, {
    LoanDirection? direction,
    double? amount,
    String? currency,
    DateTime? date,
    DateTime? Function()? due,
    String? Function()? budgetId,
    bool? aside,
    String? personName,
    String? contact,
    String? note,
    bool? remind,
    int? remindDays,
  }) {
    final next = _with(
      direction: direction,
      amount: amount,
      currency: currency,
      date: date?.dateOnly,
      due: due == null ? null : () => due()?.dateOnly,
      budgetId: budgetId,
      wantsNoBudget: budgetId == null ? null : budgetId() == null,
      aside: aside,
      personName: personName,
      contact: contact,
      note: note,
      remind: remind,
      remindDays: remindDays,
    );
    if (date == null && currency == null || next.wantsNoBudget) return next;
    final was = original;
    final asStored =
        was != null &&
        next.date == was.principal.date.dateOnly &&
        next.currency == was.loan.currency &&
        next.budgetId == was.principal.budgetId;
    if (asStored) return next;
    return next._with(
      budgetId: () => budgets.fitting(
        next.budgetId ?? budgets.activeId,
        currency: next.currency,
        date: next.date,
      ),
    );
  }

  LoanFormValues _with({
    LoanDirection? direction,
    double? amount,
    String? currency,
    DateTime? date,
    DateTime? Function()? due,
    String? Function()? budgetId,
    bool? wantsNoBudget,
    bool? aside,
    String? personName,
    String? contact,
    String? note,
    bool? remind,
    int? remindDays,
  }) => LoanFormValues._(
    id: id,
    original: original,
    direction: direction ?? this.direction,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    date: date ?? this.date,
    due: due == null ? this.due : due(),
    budgetId: budgetId == null ? this.budgetId : budgetId(),
    wantsNoBudget: wantsNoBudget ?? this.wantsNoBudget,
    aside: aside ?? this.aside,
    personName: personName ?? this.personName,
    contact: contact ?? this.contact,
    note: note ?? this.note,
    remind: remind ?? this.remind,
    remindDays: remindDays ?? this.remindDays,
  );

  // ── What it makes ──────────────────────────────────────────────────────

  LoanDraft draft(LoanBudgets budgets) => LoanDraft(
    id: id,
    direction: direction,
    amount: amount,
    currency: currency,
    date: date,
    budgetId: budgetId,
    personName: personName,
    contact: contact,
    dueDate: due,
    note: note,
    setAsideBudgetId: asideId(budgets),
    wantsSetAside: aside,
    reminderEnabled: remind && due != null,
    reminderOffsetDays: remindDays,
  );

  /// The loan as it would be saved, for the figures it changes.
  LoanLedger ledger(LoanBudgets budgets) {
    final now = budgets.today;
    final was = original;
    return LoanLedger.build(
      loan: Loan(
        id: id,
        person: LoanPerson(
          id: was?.loan.person.id ?? id,
          name: personName.trim(),
          createdAt: now,
          updatedAt: now,
        ),
        direction: direction,
        currency: currency,
        dueDate: due,
        setAsideBudgetId: asideId(budgets),
        wantsSetAside: aside,
        createdAt: was?.loan.createdAt ?? now,
        updatedAt: now,
      ),
      entries: [
        LoanEntry(
          id: '${id}_principal',
          loanId: id,
          kind: LoanEntryKind.principal,
          amount: amount,
          date: date,
          budgetId: budgetId,
          createdAt: now,
          updatedAt: now,
        ),
        ...?was?.repayments,
      ],
      today: now,
    );
  }

  @override
  List<Object?> get props => [
    id,
    original,
    direction,
    amount,
    currency,
    date,
    due,
    budgetId,
    wantsNoBudget,
    aside,
    personName,
    contact,
    note,
    remind,
    remindDays,
  ];
}
