import 'package:intl/intl.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';

/// What changed against the stretch before: the bold sentence and the rest.
typedef ReportChange = ({String lead, String rest, bool less});

/// Wording for the Reports screen, built only from figures the report
/// already carries. Its strings are verbatim from docs/design/design-spec.md
/// §3.4 and §6; curly quotes are deliberate (the chart and table labels
/// keep the spec's straight apostrophe).
abstract final class ReportCopy {
  // ── Budget periods (spec §3.4 items 2–3) ──────────────────────────────

  /// "December budget", under the title.
  static String budgetLine(String name) => '$name budget';

  /// "Make Personal active" (the one other running budget: it says what
  /// the tap does), else "Switch budget".
  static String switchTo(String? name) =>
      name == null ? 'Switch budget' : 'Make $name active';

  /// Said once another budget has been made active from Reports.
  static String nowActive(String name) =>
      '$name is now your active budget. Today follows it.';

  static const String budgetPeriods = 'Budget period';

  /// Under a budget period's name: "Ended 30 Nov", "Day 9 of 30",
  /// "Starts 1 Jan".
  static String periodMeta({
    required DateTime start,
    required DateTime end,
    required DateTime today,
  }) {
    final day = today.dateOnly;
    if (day.isAfter(end.dateOnly)) return 'Ended ${AppDates.dayMonth(end)}';
    if (day.isBefore(start.dateOnly)) {
      return 'Starts ${AppDates.dayMonth(start)}';
    }
    final n = calendarDaysBetween(start.dateOnly, day) + 1;
    final total = calendarDaysBetween(start.dateOnly, end.dateOnly) + 1;
    return 'Day $n of $total';
  }

  static const String otherDates = 'Other dates';

  /// The link when a calendar stretch is shown: "Other dates: This week".
  static String otherDatesShowing(String what) => 'Other dates: $what';
  static const String otherDatesIntro =
      'Reports follow your budgets. Pick any other stretch of days here.';
  static const String thisWeek = 'This week';
  static const String last30Days = 'Last 30 days';
  static const String earlierBudgets = 'Earlier budgets';

  /// "October and before, one at a time".
  static String earlierBudgetsSub(String newest) =>
      '$newest and before, one at a time';
  static const String customDates = 'Custom dates…';
  static const String customDatesSub = 'Any start and end';
  static const String customShort = 'Custom dates';

  /// "Mon 7 – Wed 9 Dec · ₹1,560 spent".
  static String stretchSub(String dates, String? spent) =>
      spent == null ? dates : '$dates · $spent spent';

  // ── An ended budget (its outcome first) ───────────────────────────────

  /// "November closed " + "₹1,240" + " under".
  static String closed(String name) => '$name closed ';
  static String closedWord({required bool over}) => over ? ' over' : ' under';

  /// "Spent ₹26,760", the track's left label.
  static String spentLabel(String amount) => 'Spent $amount';

  /// "₹1,240 under", the track's right label.
  static String leftLabel(String amount, {required bool over}) =>
      '$amount ${over ? 'over' : 'under'}';

  /// "Spent of ₹28,000".
  static String spentOf(String budget) => 'Spent of $budget';
  static const String days = 'Days';

  /// "24 under, 6 over".
  static String daysSplit(int under, int over) => '$under under, $over over';

  /// "bills set aside (₹2,070) not counted".
  static String averageWithoutBills(String bills) =>
      'bills set aside ($bills) not counted';

  /// "₹1,140 less than October".
  static String budgetChange(
    String amount, {
    required bool less,
    required bool same,
    required String previous,
  }) => rankChange(amount, less: less, same: same, previous: previous);

  static const String daysItWentOver = 'The days it went over';
  static const String noDayOver = 'No day went over';

  /// "6 of 30 days went over; these three by the most. Tap one to see
  /// what was bought."
  static String daysOverIntro(int over, int total, int shown) => over == 0
      ? 'Every one of the $total days stayed within its Safe Spending.'
      : '$over of $total ${total == 1 ? 'day' : 'days'} went over'
            '${over > shown ? '; these ${_count(shown)} by the most' : ''}. '
            'Tap one to see what was bought.';

  /// "See all 30 days".
  static String seeAllDays(int total) => 'See all $total days';

  static String _count(int n) => switch (n) {
    2 => 'two',
    3 => 'three',
    _ => '$n',
  };

  /// "December is running".
  static String isRunning(String name) => '$name is running';

  /// "₹30,000 to 30 Dec. Today’s Safe Spending is ₹826.66, worked out from
  /// December alone; November’s ₹1,240 isn’t added."
  static String handOver({
    required String amount,
    required DateTime end,
    required String? today,
    required String active,
    required String ended,
    required String result,
    required bool over,
  }) =>
      '$amount to ${AppDates.dayMonth(end)}.'
      '${today == null ? '' : ' Today’s Safe Spending is $today, worked out '
                'from $active alone; $ended’s $result '
                '${over ? 'over isn’t taken off' : 'isn’t added'}.'}';

  /// "See December".
  static String see(String name) => 'See $name';

  /// "December starts Tue 15 Dec": a budget that hasn't started.
  static String startsOn(String name, DateTime start) =>
      '$name starts ${AppDates.weekdayMonth(start)}';

  /// "₹31,000 to Thu 14 Jan 2027, ₹1,000 a day": what a budget that hasn't
  /// started will run with.
  static String startsWith({
    required String amount,
    required DateTime end,
    required String daily,
    required DateTime today,
  }) => '$amount to ${AppDates.weekday(end, now: today)}, $daily a day';

  /// Under a budget that hasn't started: what fills in, and when.
  static const String fillsInFromThen =
      'Day by day and Where it went fill in from then.';

  /// The hand-over from an ended budget to one that hasn't started:
  /// "₹31,000 to Thu 14 Jan 2027, ₹1,000 a day from then. November’s ₹600
  /// isn’t added."
  static String handOverToStart({
    required String startsWith,
    required String ended,
    required String result,
    required bool over,
  }) =>
      '$startsWith from then. $ended’s $result '
      '${over ? 'over isn’t taken off' : 'isn’t added'}.';

  // ── A running budget ──────────────────────────────────────────────────

  /// "₹6,000" + " spent of ₹30,000 so far".
  static String spentOfSoFar(String budget) => ' spent of $budget so far';

  // ── A day, opened from its row ────────────────────────────────────────

  /// Said after a day row's figures.
  static const String openDayHint = 'Opens the day’s expenses';

  /// "Show all 9 days".
  static String showAllDays(int n) => 'Show all $n days';

  /// "Wed 9 Dec".
  static String dayTitle(DateTime d) =>
      '${shortWeekday(d.weekday)} ${AppDates.dayMonth(d)}';

  /// "₹300 of ₹868.18 · ₹568.18 left".
  static String daySub(String spent, String target, String result) =>
      '$spent of $target · $result';
  static const String nothingThatDay = 'Nothing was recorded that day.';

  // ── Export and empty ──────────────────────────────────────────────────

  /// "Making the PDF…", while an export is being made.
  static String making(String kind) => 'Making the $kind…';

  /// "No expenses in 1 – 9 Dec".
  static String emptyTitle(String span) => 'No expenses in $span';
  static const String emptyMessage =
      'Day by day and Where it went fill in as you add expenses.';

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
      'Each dot is what you spent that day. The thick line is that day’s '
      'Safe Spending. In the table, each day’s bar fills up to its end mark; '
      'anything past the mark is over.';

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

  // ── The app bar ─────────────────────────────────────────────────────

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
