import '../../../../core/dates/calendar_dates.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../pay_later/domain/entities/pay_later_tab.dart';

/// What a stop on the line stands for (spec §2.2).
///
/// The order is the order stops on the same day are listed in.
enum LineStopKind {
  /// A bill linked to this budget: set aside (deducted in B).
  bill,

  /// Borrowed money due back, set aside as a bill is.
  loan,

  /// A pay-later settle-up: already counted, never changes the safe amount.
  tab,

  /// A bill in the budget's currency that no budget sets aside for:
  /// disclosed, not deducted.
  notLinked,

  /// The last day of the period.
  end;

  /// Whether its shape sits on the line, in place of its day's tick.
  bool get isOnLine => this == bill || this == loan || this == tab;
}

/// One stop on the line's day axis. Pure data; the words for it live in the
/// copy classes.
class LineStop {
  /// The stop's date (time of day stripped).
  final DateTime day;
  final LineStopKind kind;

  /// Bill title or tab name; empty for [LineStopKind.end].
  final String title;

  /// In the budget's currency; `null` for tabs and the end.
  final double? amount;

  /// Bill, loan or tab id; `null` for the end.
  final String? id;

  const LineStop({
    required this.day,
    required this.kind,
    required this.title,
    this.amount,
    this.id,
  });

  @override
  bool operator ==(Object other) =>
      other is LineStop &&
      other.day == day &&
      other.kind == kind &&
      other.title == title &&
      other.amount == amount &&
      other.id == id;

  @override
  int get hashCode => Object.hash(day, kind, title, amount, id);

  @override
  String toString() =>
      'LineStop(${day.toIso8601String().substring(0, 10)}, ${kind.name}, '
      '$title, $amount, $id)';
}

/// The stops after today, up to and including the period end, sorted by day
/// (then by [LineStopKind] order). Reads the engine result; changes nothing.
///
/// - Linked commitments → [LineStopKind.bill] (title from [billsById] when
///   the bill is there, else the occurrence's own title), or
///   [LineStopKind.loan] for borrowed money to pay back.
/// - [unlinkedOccurrences] in the budget's currency → [LineStopKind.notLinked].
/// - [settleUps] of tabs in the budget's currency → [LineStopKind.tab].
/// - One [LineStopKind.end] at the period end.
///
/// When bills could not be read (`commitmentsAvailable == false`) there are
/// no bill and no not-linked stops (spec §4, error row); loans stay.
List<LineStop> buildLineStops({
  required SafeToSpendEntity entity,
  required Map<String, BillEntity> billsById,
  required List<(DateTime, BillEntity)> unlinkedOccurrences,
  required List<(PayLaterTab, DateTime)> settleUps,
}) {
  final today = entity.today.dateOnly;
  final end = entity.endDate.dateOnly;
  bool onLine(DateTime day) => day.isAfter(today) && !day.isAfter(end);

  final stops = <LineStop>[];

  for (final c in entity.commitments) {
    final day = c.dueDate.dateOnly;
    if (c.isOverdue || !onLine(day)) continue;
    stops.add(
      LineStop(
        day: day,
        kind: c.isLoan ? LineStopKind.loan : LineStopKind.bill,
        title: billsById[c.billId]?.title ?? c.title,
        amount: c.amount,
        id: c.loanId ?? c.billId,
      ),
    );
  }
  if (entity.commitmentsAvailable) {
    for (final (date, bill) in unlinkedOccurrences) {
      final day = date.dateOnly;
      if (bill.currency != entity.currency || !onLine(day)) continue;
      stops.add(
        LineStop(
          day: day,
          kind: LineStopKind.notLinked,
          title: bill.title,
          amount: bill.amount,
          id: bill.id,
        ),
      );
    }
  }

  for (final (tab, date) in settleUps) {
    final day = date.dateOnly;
    if (tab.currency != entity.currency || !onLine(day)) continue;
    stops.add(
      LineStop(day: day, kind: LineStopKind.tab, title: tab.name, id: tab.id),
    );
  }

  if (onLine(end)) {
    stops.add(LineStop(day: end, kind: LineStopKind.end, title: ''));
  }

  // Stable sort: same-day, same-kind stops keep their input order.
  final indexed = stops.indexed.toList()
    ..sort((a, b) {
      final byDay = a.$2.day.compareTo(b.$2.day);
      if (byDay != 0) return byDay;
      final byKind = a.$2.kind.index.compareTo(b.$2.kind.index);
      if (byKind != 0) return byKind;
      return a.$1.compareTo(b.$1);
    });
  return [for (final (_, stop) in indexed) stop];
}

/// The [unlinkedOccurrences] the line can't hold because it starts
/// tomorrow: the ones due today and the overdue ones, in the budget's
/// currency, as not-linked stops on their own day, oldest first. Home lists
/// them in Coming up instead (an overdue one as Overdue). Empty when bills
/// could not be read.
List<LineStop> unlinkedBeforeLine({
  required SafeToSpendEntity entity,
  required List<(DateTime, BillEntity)> unlinkedOccurrences,
}) {
  if (!entity.commitmentsAvailable) return const [];
  final today = entity.today.dateOnly;
  final stops = [
    for (final (date, bill) in unlinkedOccurrences)
      if (bill.currency == entity.currency && !date.dateOnly.isAfter(today))
        LineStop(
          day: date.dateOnly,
          kind: LineStopKind.notLinked,
          title: bill.title,
          amount: bill.amount,
          id: bill.id,
        ),
  ];
  // Stable: same-day stops keep their input order.
  final indexed = stops.indexed.toList()
    ..sort((a, b) {
      final byDay = a.$2.day.compareTo(b.$2.day);
      return byDay != 0 ? byDay : a.$1.compareTo(b.$1);
    });
  return [for (final (_, stop) in indexed) stop];
}
