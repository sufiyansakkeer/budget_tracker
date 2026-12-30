import '../../../../core/dates/calendar_dates.dart';
import '../entities/loan.dart';
import 'loan_ledger.dart';

/// Which reminder a day is.
enum LoanReminderKind { before, onTheDay, late }

/// When a loan reminds, at [hour] local time: the days before it is due it
/// was given, the day itself, and once the day after. Pure.
abstract final class LoanReminders {
  static const int hour = 9;

  /// The most reminders one loan ever has.
  static const int max = 3;

  /// Every reminder [ledger] has, sent ones included. None when it is off,
  /// settled or cancelled, or without a due date.
  static List<({DateTime at, LoanReminderKind kind})> of(LoanLedger ledger) {
    final Loan loan = ledger.loan;
    final due = loan.dueDate;
    if (!loan.reminderEnabled || !ledger.isOpen || due == null) return const [];
    return onDays(due, offsetDays: loan.reminderOffsetDays);
  }

  /// The reminders of a due date.
  static List<({DateTime at, LoanReminderKind kind})> onDays(
    DateTime due, {
    int offsetDays = 1,
  }) {
    DateTime at(int days) {
      final day = due.dateOnly.addDays(days);
      return DateTime(day.year, day.month, day.day, hour);
    }

    return [
      if (offsetDays > 0) (at: at(-offsetDays), kind: LoanReminderKind.before),
      (at: at(0), kind: LoanReminderKind.onTheDay),
      (at: at(1), kind: LoanReminderKind.late),
    ];
  }

  /// The first of [reminders] after [now], or null when all were sent.
  static DateTime? next(
    List<({DateTime at, LoanReminderKind kind})> reminders,
    DateTime now,
  ) {
    for (final r in reminders) {
      if (r.at.isAfter(now)) return r.at;
    }
    return null;
  }
}
