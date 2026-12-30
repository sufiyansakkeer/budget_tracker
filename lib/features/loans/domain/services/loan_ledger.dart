import 'package:equatable/equatable.dart';

import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../entities/loan.dart';
import '../entities/loan_entry.dart';

/// Where a loan stands. Always worked out, never stored.
enum LoanStatus { active, overdue, settled, cancelled }

/// One loan with its entries and everything worked out from them.
///
/// Outstanding = original − repaid − let go, in the currency's integer
/// units.
class LoanLedger extends Equatable {
  final Loan loan;

  /// Every movement, oldest first, the original amount before anything else
  /// on its day.
  final List<LoanEntry> entries;
  final double original;
  final double repaid;
  final double writtenOff;

  /// Never below zero.
  final double outstanding;
  final LoanStatus status;

  /// The day it was worked out for.
  final DateTime today;

  const LoanLedger._({
    required this.loan,
    required this.entries,
    required this.original,
    required this.repaid,
    required this.writtenOff,
    required this.outstanding,
    required this.status,
    required this.today,
  });

  factory LoanLedger.build({
    required Loan loan,
    required List<LoanEntry> entries,
    required DateTime today,
  }) {
    final money = MoneyMath.forCurrency(loan.currency);
    int total(LoanEntryKind kind) => money.sumUnits([
      for (final e in entries)
        if (e.kind == kind) e.amount,
    ]);
    final originalU = total(LoanEntryKind.principal);
    final repaidU = total(LoanEntryKind.repayment);
    final writtenOffU = total(LoanEntryKind.writtenOff);
    final leftU = originalU - repaidU - writtenOffU;
    final day = today.dateOnly;
    final due = loan.dueDate;
    final sorted = [...entries]
      ..sort((a, b) {
        final byDay = a.date.dateOnly.compareTo(b.date.dateOnly);
        if (byDay != 0) return byDay;
        final byKind = (a.kind == LoanEntryKind.principal ? 0 : 1).compareTo(
          b.kind == LoanEntryKind.principal ? 0 : 1,
        );
        if (byKind != 0) return byKind;
        final byMade = a.createdAt.compareTo(b.createdAt);
        return byMade != 0 ? byMade : a.id.compareTo(b.id);
      });
    return LoanLedger._(
      loan: loan,
      entries: List.unmodifiable(sorted),
      original: money.toAmount(originalU),
      repaid: money.toAmount(repaidU),
      writtenOff: money.toAmount(writtenOffU),
      outstanding: money.toAmount(leftU < 0 ? 0 : leftU),
      status: loan.isCancelled
          ? LoanStatus.cancelled
          : leftU <= 0
          ? LoanStatus.settled
          : due != null && due.dateOnly.isBefore(day)
          ? LoanStatus.overdue
          : LoanStatus.active,
      today: day,
    );
  }

  /// The original amount's entry.
  LoanEntry get principal =>
      entries.firstWhere((e) => e.kind == LoanEntryKind.principal);

  /// Money paid back and money let go, oldest first.
  List<LoanEntry> get repayments => [
    for (final e in entries)
      if (e.kind != LoanEntryKind.principal) e,
  ];

  bool get hasRepayments => entries.length > 1;

  /// Something is still owed.
  bool get isOpen =>
      status == LoanStatus.active || status == LoanStatus.overdue;

  /// Days until the due date (negative once it has passed); null without
  /// one.
  int? get daysUntilDue =>
      loan.dueDate == null ? null : calendarDaysBetween(today, loan.dueDate!);

  /// The day of the last movement: when a settled loan was settled.
  DateTime get lastDate => entries.last.date;

  /// How much of the original is repaid, 0 to 1.
  double get repaidShare => original <= 0 ? 0 : repaid / original;

  /// What was still owed right after [entry].
  double outstandingAfter(LoanEntry entry) {
    final money = MoneyMath.forCurrency(loan.currency);
    var units = 0;
    for (final e in entries) {
      units += e.kind == LoanEntryKind.principal
          ? money.toUnits(e.amount)
          : -money.toUnits(e.amount);
      if (e.id == entry.id) break;
    }
    return money.toAmount(units);
  }

  /// Every budget money left or reached, or that keeps some aside.
  Set<String> get budgetIds => {
    for (final e in entries) ?e.budgetId,
    ?loan.setAsideBudgetId,
  };

  /// This loan with other details or entries (what a form would save).
  LoanLedger copyWith({Loan? loan, List<LoanEntry>? entries}) =>
      LoanLedger.build(
        loan: loan ?? this.loan,
        entries: entries ?? this.entries,
        today: today,
      );

  @override
  List<Object?> get props => [loan, entries, today];
}
