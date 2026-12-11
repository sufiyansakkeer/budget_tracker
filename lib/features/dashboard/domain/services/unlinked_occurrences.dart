import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import 'bill_occurrence_enumerator.dart';

/// The occurrences behind [budget]'s "not linked" disclosure: each due date
/// up to the period end (overdue ones included while it runs, from its
/// start before it has started) of a bill in [budget]'s currency that no
/// budget sets aside. Read-only; Home lists them in Coming up (the overdue
/// and today's ones) and as not-linked stops on the line (the rest).
///
/// The decision is [BillOccurrenceEnumerator]'s, never restated here: the
/// bills come from [BillOccurrenceEnumerator.billsNotSetAside] (the ones
/// `forBudget` counts in `unlinked`), and each of their due dates is put to
/// the same method as a one-off copy due that day, so an occurrence the
/// linked budget does set aside (a bill linked to another running budget)
/// is left out.
///
/// [budgetsById] should hold every known budget, archived ones included,
/// as the engine reads them.
List<(DateTime, BillEntity)> unlinkedOccurrences({
  required BillOccurrenceEnumerator enumerator,
  required BudgetEntity budget,
  required List<BillEntity> bills,
  required Map<String, BudgetEntity> budgetsById,
  required DateTime today,
}) {
  bool notSetAside(BillEntity bill) => enumerator
      .billsNotSetAside(
        budget: budget,
        bills: [bill],
        budgetsById: budgetsById,
        today: today,
      )
      .isNotEmpty;

  final end = budget.endDate.dateOnly;
  final result = <(DateTime, BillEntity)>[];
  for (final bill in enumerator.billsNotSetAside(
    budget: budget,
    bills: bills,
    budgetsById: budgetsById,
    today: today,
  )) {
    if (bill.currency != budget.currency) continue;
    for (final due in enumerator.dueDatesUntil(bill, end)) {
      final occurrence = bill.copyWith(dueDate: due, isRecurring: false);
      if (notSetAside(occurrence)) result.add((due, bill));
    }
  }
  return result;
}
