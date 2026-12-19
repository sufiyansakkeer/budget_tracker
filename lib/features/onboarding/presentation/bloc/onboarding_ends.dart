import 'package:equatable/equatable.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../l10n/l10n.dart';
import 'onboarding_state.dart';

/// The named ends the Dates step offers under its figure (the spec, T-04:
/// "Pick an end, or drag the line"). Each sets a real end; a drag or − / +
/// clears the pick, so a row never claims a length the line doesn't have.
enum OnboardingEnd {
  /// The last day of the start's month (or the next month's, when that
  /// would be too short).
  monthEnd,

  /// Start + 30 days: 31 days, both ends counted (the default).
  month,

  /// Three calendar months: the day before the same date three months on.
  threeMonths,

  /// The day before the next payday ([OnboardingPayday]).
  payday,
}

/// The day pay usually arrives: a day of the month (1–31; a shorter month
/// uses its last day), or the last working day (Monday to Friday; holidays
/// aren't known). Kept on the onboarding draft only.
class OnboardingPayday extends Equatable {
  /// 1–31, or null for the last working day.
  final int? dayOfMonth;

  const OnboardingPayday.on(int day) : dayOfMonth = day;

  const OnboardingPayday.lastWorkingDay() : dayOfMonth = null;

  bool get isLastWorkingDay => dayOfMonth == null;

  /// This payday in [month] of [year] ([month] may run past 12).
  DateTime inMonth(int year, int month) {
    final last = DateTime(year, month + 1, 0);
    final day = dayOfMonth;
    if (day != null) {
      return DateTime(last.year, last.month, day > last.day ? last.day : day);
    }
    var d = last;
    while (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
      d = d.addDays(-1);
    }
    return d;
  }

  /// "Paid on the 7th", "Paid on the last working day".
  String get rule => isLastWorkingDay
      ? L10n.current.onboardingPaidOnLastWorkingDay
      : L10n.current.onboardingPaidOn(dayOf(dayOfMonth!));

  /// The day of the month as [rule] says it: an English ordinal ("7th"),
  /// the plain number in the other languages.
  static String dayOf(int n) =>
      L10n.current.localeName == 'en' ? ordinal(n) : '$n';

  /// 1st, 2nd, 3rd, 4th … 11th, 12th, 13th … 21st, 22nd, 23rd … 31st.
  static String ordinal(int n) {
    final teen = n % 100 >= 11 && n % 100 <= 13;
    final suffix = teen
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$n$suffix';
  }

  @override
  List<Object?> get props => [dayOfMonth];
}

/// Where a payday puts the end: the payday the budget runs to, its end (the
/// day before), its length, and the payday it skipped as too soon, if any.
class PaydayPlan {
  final DateTime payday;
  final DateTime end;
  final int days;

  /// The first payday after the start, when the period to it would be
  /// shorter than the app allows ([OnboardingState.shortestDays]): the
  /// budget runs to the payday after, and the sheet says so.
  final DateTime? skipped;

  const PaydayPlan({
    required this.payday,
    required this.end,
    required this.days,
    this.skipped,
  });
}

/// The ends' arithmetic, from a start and today (pure, so the bloc and the
/// screen agree).
abstract final class OnboardingEnds {
  /// The last day of the start's month, or of a later month when the
  /// period to it would be shorter than [minDays].
  static DateTime monthEnd(DateTime start, int minDays) {
    final s = start.dateOnly;
    var end = DateTime(s.year, s.month + 1, 0);
    while (calendarDaysBetween(s, end) + 1 < minDays) {
      end = DateTime(end.year, end.month + 2, 0);
    }
    return end;
  }

  /// The day before the same date three months on (a shorter month uses
  /// its last day): 9 Dec → Mon 8 Mar.
  static DateTime threeMonths(DateTime start) {
    final s = start.dateOnly;
    final last = DateTime(s.year, s.month + 4, 0);
    final day = s.day > last.day ? last.day : s.day;
    return DateTime(last.year, last.month, day).addDays(-1);
  }

  /// The day before the first payday after [start] that leaves at least
  /// [minDays]; a payday on or before the start counts from the next
  /// month.
  static PaydayPlan paydayPlan(
    OnboardingPayday payday,
    DateTime start,
    int minDays,
  ) {
    final s = start.dateOnly;
    var month = s.month;
    var p = payday.inMonth(s.year, month);
    if (!p.isAfter(s)) p = payday.inMonth(s.year, ++month);
    DateTime? skipped;
    while (calendarDaysBetween(s, p) < minDays) {
      skipped ??= p;
      p = payday.inMonth(s.year, ++month);
    }
    return PaydayPlan(
      payday: p,
      end: p.addDays(-1),
      days: calendarDaysBetween(s, p),
      skipped: skipped,
    );
  }

  /// The end [pick] sets from [start] on [today], or null when it can't
  /// (no payday yet, or an end outside the limits).
  static DateTime? endFor(
    OnboardingEnd pick,
    DateTime start,
    DateTime today, {
    OnboardingPayday? payday,
  }) {
    final s = start.dateOnly;
    final minDays = _shortest(s, today);
    final end = switch (pick) {
      OnboardingEnd.monthEnd => monthEnd(s, minDays),
      OnboardingEnd.month => s.addDays(30),
      OnboardingEnd.threeMonths => threeMonths(s),
      OnboardingEnd.payday =>
        payday == null ? null : paydayPlan(payday, s, minDays).end,
    };
    if (end == null) return null;
    return OnboardingState.dateErrorFor(s, end, today) == null ? end : null;
  }

  static int _shortest(DateTime start, DateTime today) =>
      OnboardingState(startDate: start, endDate: start).shortestDaysOn(today);
}
