import 'package:intl/intl.dart';

import '../../../../core/dates/date_range_format.dart';

/// What changed against the stretch before: the bold sentence and the rest.
typedef ReportChange = ({String lead, String rest, bool less});

/// Wording for the Reports screen, built only from figures the report
/// already carries. Its strings are verbatim from docs/design/design-spec.md
/// §3.4 and §6; curly quotes are deliberate (the chart and table labels
/// keep the spec's straight apostrophe).
abstract final class ReportCopy {
  // ── Recorded note (spec §5 demo 5) ────────────────────────────────────

  /// Said once an added expense lands in today: "Dinner out ₹700
  /// recorded. Today is ₹131.82 over its amount, which stays ₹868.18."
  /// (verbatim). Under: "Dinner ₹250 recorded. Today has ₹318.18 left of its
  /// amount, which stays ₹868.18." (invented). [what] is "Dinner out ₹700"
  /// (or "₹700" without a title); the figures come formatted.
  static String recordedNote({
    required String what,
    required String target,
    String? over,
    String? left,
  }) => over != null
      ? '$what recorded. Today is $over over its amount, which stays $target.'
      : '$what recorded. Today has $left left of its amount, which stays '
            '$target.';

  // ── Headline ──────────────────────────────────────────────────────────

  /// " spent, 1 – 9 Dec" after the total.
  static String spentIn(DateTime start, DateTime end) =>
      ' spent, ${span(start, end)}';

  static const String dailyAverage = 'Daily average ';

  /// " over 8 finished days." after the engine's average (the forecast's
  /// average over the finished days).
  static String overFinishedDays(int days) =>
      ' over $days finished ${days == 1 ? 'day' : 'days'}.';

  /// " over 9 days, today included." after the report's own average, which
  /// divides by every day of the range.
  static String overDays(int days, {required bool withToday}) =>
      ' over $days ${days == 1 ? 'day' : 'days'}'
      '${withToday ? ', today included' : ''}.';

  /// "21 expenses in December." (the budget the report covers).
  static String expensesIn(int count, String? budget) =>
      '$count ${count == 1 ? 'expense' : 'expenses'}'
      '${budget == null ? '' : ' in $budget'}.';

  /// "₹780 less than 22 – 30 Nov." then "Shopping fell the most, ₹360
  /// less. Health rose the most, ₹130 more." from [difference] (this
  /// period − the one before) and the categories that moved most.
  static ReportChange change({
    required String difference,
    required bool less,
    required bool same,
    required String previous,
    ({String name, String amount})? fell,
    ({String name, String amount})? rose,
  }) => (
    lead: same
        ? 'The same as $previous.'
        : '$difference ${less ? 'less' : 'more'} than $previous.',
    rest: [
      if (fell != null) '${fell.name} fell the most, ${fell.amount} less.',
      if (rose != null) '${rose.name} rose the most, ${rose.amount} more.',
    ].join(' '),
    less: less,
  );

  // ── Day by day ────────────────────────────────────────────────────────

  static const String dayByDay = 'Day by day';
  static const String dayByDayIntro =
      'Each stop is what you spent that day. The thick line is that day’s '
      'Safe Spending. In the table each day is a small platform: spent up '
      'to its buffer stop, an overrun past it.';

  static const String legendTarget = 'That day’s Safe Spending';
  static const String legendUnder = 'Under';
  static const String legendOver = 'Over';
  static const String legendToday = 'Today, so far';

  static const String tableLabel =
      "Day by day: spent, that day's amount and the result";
  static const String tableDay = 'Day';
  static const String tableSpentOf = 'Spent of that day’s amount';
  static const String tableResult = 'Result';
  static const String of = ' of ';
  static const String left = 'left';
  static const String under = 'under';
  static const String over = 'over';

  /// "Day of December"; "Date" when the days span months.
  static String dayAxis(List<DateTime> days) {
    if (days.isEmpty) return 'Date';
    final first = days.first;
    final oneMonth = days.every(
      (d) => d.year == first.year && d.month == first.month,
    );
    return oneMonth ? 'Day of ${_monthName.format(first)}' : 'Date';
  }

  /// The chart's label (spec §3.4): "Spent each day against that day's
  /// Safe Spending. Over on 1 and 3 December, under on the other finished
  /// days; today in progress. The table below lists every value."
  static String chartLabel({
    required List<DateTime> overDays,
    required int underDays,
    required bool todayInProgress,
  }) {
    final clauses = <String>[];
    if (overDays.isNotEmpty) {
      clauses.add(
        'Over on ${_dayList(overDays)}'
        '${underDays > 0 ? ', under on the other finished days' : ''}',
      );
    } else if (underDays > 0) {
      clauses.add('Under on every finished day');
    }
    var middle = clauses.join();
    if (todayInProgress) {
      middle = middle.isEmpty
          ? 'Today in progress'
          : '$middle; today in progress';
    }
    return "Spent each day against that day's Safe Spending. "
        '${middle.isEmpty ? '' : '$middle. '}'
        'The table below lists every value.';
  }

  /// "1 and 3 December", "1, 3 and 5 December", "30 November and 2
  /// December".
  static String _dayList(List<DateTime> days) {
    final first = days.first;
    final oneMonth = days.every(
      (d) => d.year == first.year && d.month == first.month,
    );
    final parts = [
      for (final d in days) oneMonth ? '${d.day}' : _dayMonthName.format(d),
    ];
    final joined = parts.length == 1
        ? parts.single
        : '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
    return oneMonth ? '$joined ${_monthName.format(first)}' : joined;
  }

  /// "Wed 9".
  static String rowDay(DateTime d) => '${shortWeekday(d.weekday)} ${d.day}';

  static final DateFormat _monthName = DateFormat('MMMM');
  static final DateFormat _dayMonthName = DateFormat('d MMMM');

  // ── Forecast ──────────────────────────────────────────────────────────

  /// "About " + "₹3,425" + " free on 30 Dec" ("short" when below 0).
  static const String about = 'About ';
  static String freeOn(DateTime end, {required bool short}) =>
      ' ${short ? 'short' : 'free'} on ${AppDates.dayMonth(end)}';

  /// "Forecast, a guide only. It assumes you keep your average of ₹712.50
  /// a day, and it never changes today’s amount."
  static String forecastNote(String average) =>
      'Forecast, a guide only. It assumes you keep your average of '
      '$average a day, and it never changes today’s amount.';

  // ── Where it went ─────────────────────────────────────────────────────

  static const String whereItWent = 'Where it went';

  /// "Bars are to scale. The comparison is with 22 – 30 Nov."
  static String whereSub(String? previous) =>
      'Bars are to scale.'
      '${previous == null ? '' : ' The comparison is with $previous.'}';

  /// "₹220 less than 22 – 30 Nov"; "The same as 22 – 30 Nov".
  static String rankChange(
    String amount, {
    required bool less,
    required bool same,
    required String previous,
  }) => same
      ? 'The same as $previous'
      : '$amount ${less ? 'less' : 'more'} than $previous';

  // ── Kept sections (decision D5) and the app bar ───────────────────────

  /// "Categories vs previous period" explained when "This budget" is
  /// compared with the start of the previous budget (invented copy).
  /// It doesn't say "the same number of days": when the previous budget
  /// was shorter, the stretch is shorter too.
  static const String comparisonWhatPreviousBudget =
      'Which categories you spent more or less on than at the start of your '
      'previous budget.';
  static const String comparisonHowPreviousBudget =
      'For every category: Change = This period − Previous period. The '
      'previous period is the start of your previous budget in the same '
      'currency, as many days as this one, or fewer if that budget was '
      'shorter. Categories are ordered by the size of the change, biggest '
      'first.';

  /// The category shares as areas, kept below "Where it went".
  static const String shares = 'Share of spending';
  static const String export = 'Export CSV or PDF';
  static const String exportCsv = 'Export CSV';
  static const String exportPdf = 'Export PDF';

  // ── Shared ────────────────────────────────────────────────────────────

  static const List<String> weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// "Mon" … "Sun" for a [DateTime.weekday] (1–7).
  static String shortWeekday(int weekday) =>
      weekdays[weekday - 1].substring(0, 3);

  /// "22 – 30 Sep", "28 Sep – 4 Oct", or one day ("30 Sep"). Inside a
  /// report the period line states the year, so a year shows only when the
  /// span crosses one ("29 Dec 2025 – 4 Jan 2026").
  static String span(DateTime start, DateTime end) =>
      AppDates.span(start, end, now: end);
}
