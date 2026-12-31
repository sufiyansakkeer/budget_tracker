import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// What changed against the stretch before: the bold sentence and the rest.
typedef ReportChange = ({String lead, String rest, bool less});

/// A piece of a sentence ([ReportCopy.figureParts]): words, or the place
/// of figure [figure] (its [text] is then empty).
typedef FigurePart = ({String text, int? figure});

/// Wording for the Reports screen, built only from figures the report
/// already carries, in the app's language (lib/l10n/). The English is
/// verbatim from docs/design/design-spec.md §3.4 and §6; curly quotes are
/// deliberate (the chart and table labels keep the spec's straight
/// apostrophe).
///
/// A sentence whose figure is drawn in its own style ("November closed
/// **₹1,240** under") is one message: the widget passes [slot] for the
/// figure and splits the result with [figureParts], so each language puts
/// the figure where its word order needs it.
abstract final class ReportCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  // ── Figures inside a sentence ─────────────────────────────────────────

  /// Stands in for figure [i] in a sentence (a private-use character no
  /// text holds).
  static String slot(int i) => String.fromCharCode(_slot0 + i);
  static const int _slot0 = 0xE000;
  static const int _slots = 8;

  /// [marked] (a sentence built with [slot]s) as its words and figures, in
  /// reading order.
  static List<FigurePart> figureParts(String marked) {
    final parts = <FigurePart>[];
    final words = StringBuffer();
    for (final unit in marked.codeUnits) {
      final i = unit - _slot0;
      if (i >= 0 && i < _slots) {
        if (words.isNotEmpty) parts.add((text: words.toString(), figure: null));
        words.clear();
        parts.add((text: '', figure: i));
      } else {
        words.writeCharCode(unit);
      }
    }
    if (words.isNotEmpty) parts.add((text: words.toString(), figure: null));
    return parts;
  }

  // ── Budget periods (spec §3.4 items 2–3) ──────────────────────────────

  /// "December budget", under the title.
  static String budgetLine(String name) => _t.reportBudgetLine(name);

  /// "Make Personal active" (the one other running budget: it says what
  /// the tap does), else "Switch budget".
  static String switchTo(String? name) =>
      name == null ? _t.reportSwitchBudget : _t.reportMakeActive(name);

  /// Said once another budget has been made active from Reports.
  static String nowActive(String name) => _t.reportNowActive(name);

  static String get budgetPeriods => _t.reportBudgetPeriods;

  /// Under a budget period's name: "Ended 30 Nov", "Day 9 of 30",
  /// "Starts 1 Jan".
  static String periodMeta({
    required DateTime start,
    required DateTime end,
    required DateTime today,
  }) {
    final day = today.dateOnly;
    if (day.isAfter(end.dateOnly)) {
      return _t.reportEndedOn(AppDates.dayMonth(end));
    }
    if (day.isBefore(start.dateOnly)) {
      return _t.reportStartsOnDate(AppDates.dayMonth(start));
    }
    final n = calendarDaysBetween(start.dateOnly, day) + 1;
    final total = calendarDaysBetween(start.dateOnly, end.dateOnly) + 1;
    return _t.reportDayOf('$n', '$total');
  }

  static String get otherDates => _t.reportOtherDates;

  /// The link when a calendar stretch is shown: "Other dates: This week".
  static String otherDatesShowing(String what) =>
      _t.reportOtherDatesShowing(what);
  static String get otherDatesIntro => _t.reportOtherDatesIntro;
  static String get thisWeek => _t.reportThisWeek;
  static String get last30Days => _t.reportLast30Days;
  static String get thisMonth => _t.reportThisMonth;
  static String get earlierBudgets => _t.reportEarlierBudgets;

  /// "October and before, one at a time".
  static String earlierBudgetsSub(String newest) =>
      _t.reportEarlierBudgetsSub(newest);
  static String get customDates => _t.reportCustomDates;
  static String get customDatesSub => _t.reportCustomDatesSub;
  static String get customShort => _t.reportCustomShort;

  /// "Mon 7 – Wed 9 Dec · ₹1,560 spent".
  static String stretchSub(String dates, String? spent) =>
      spent == null ? dates : _t.reportStretchSpent(dates, spent);

  // ── An ended budget (its outcome first) ───────────────────────────────

  /// "November closed ₹1,240 under" ("over").
  static String closed(String name, String amount, BalanceReading reading) =>
      switch (reading) {
        BalanceReading.over => _t.reportClosedOver(name, amount),
        BalanceReading.under => _t.reportClosedUnder(name, amount),
        BalanceReading.left => _t.closeClosedLeft(name, amount),
        BalanceReading.short => _t.closeClosedShort(name, amount),
      };

  /// An ended budget's result: "₹1,240 under", "₹300 left".
  static String balance(String amount, BalanceReading reading) =>
      switch (reading) {
        BalanceReading.over => _t.reportResultOver(amount),
        BalanceReading.under => _t.reportResultUnder(amount),
        BalanceReading.left => _t.reportResultLeft(amount),
        BalanceReading.short => _t.planShort(amount),
      };

  /// "Spent ₹26,760", the track's left label.
  static String spentLabel(String amount) => _t.reportSpentAmount(amount);

  /// A key entry under the budget track: "Spent ₹6,000".
  static String keyEntry(String label, String value) =>
      _t.reportKeyEntry(label, value);

  /// A day's or a budget's result: "₹1,240 under", "₹93.34 over", and for
  /// today, still running, "₹568.18 left".
  static String result(
    String amount, {
    required bool over,
    bool today = false,
  }) => over
      ? _t.reportResultOver(amount)
      : (today ? _t.reportResultLeft(amount) : _t.reportResultUnder(amount));

  /// "Spent of ₹28,000".
  static String spentOf(String budget) => _t.reportSpentOf(budget);
  static String get days => _t.reportDays;

  /// "24 under, 6 over".
  static String daysSplit(int under, int over) =>
      _t.reportDaysSplit('$under', '$over');

  /// "bills set aside (₹2,070) not counted".
  static String averageWithoutBills(String bills) =>
      _t.reportAverageWithoutBills(bills);

  /// "₹1,140 less than October".
  static String budgetChange(
    String amount, {
    required bool less,
    required bool same,
    required String previous,
  }) => rankChange(amount, less: less, same: same, previous: previous);

  static String get daysItWentOver => _t.reportDaysItWentOver;
  static String get noDayOver => _t.reportNoDayOver;

  /// "6 of 30 days went over; these three by the most." (the rows have
  /// arrows, so no "Tap one" sentence). [shown] is how many are listed (the three by the
  /// most, `ReportDaysOver.shown`).
  static String daysOverIntro(int over, int total, int shown) => over == 0
      ? _t.reportEveryDayWithin(total)
      : over > shown
      ? _t.reportDaysOverIntroTop(total, '$over')
      : _t.reportDaysOverIntro(total, '$over');

  /// "See all 30 days".
  static String seeAllDays(int total) => _t.reportSeeAllDays(total);

  /// "December is running".
  static String isRunning(String name) => _t.reportIsRunning(name);

  /// "₹30,000 to 30 Dec. Today’s Safe Spending is ₹826.66, worked out from
  /// December alone; November’s ₹1,240 isn’t added."
  static String handOver({
    required String amount,
    required DateTime end,
    required String? today,
    required String active,
    required String ended,
    required String result,
    required BalanceReading reading,
  }) {
    final date = AppDates.dayMonth(end);
    if (today == null) return _t.reportHandOver(amount, date);
    return switch (reading) {
      BalanceReading.over => _t.reportHandOverOver,
      BalanceReading.short => _t.reportHandOverShort,
      _ => _t.reportHandOverUnder,
    }(amount, date, today, active, ended, result);
  }

  /// "See December".
  static String see(String name) => _t.reportSee(name);

  /// "December starts Tue 15 Dec": a budget that hasn't started.
  static String startsOn(String name, DateTime start) =>
      _t.reportStartsOn(name, AppDates.weekdayMonth(start));

  /// What a budget that hasn't started will run with, and what fills in
  /// then: "₹31,000 to Thu 14 Jan 2027, ₹1,000 a day. Day by day and Where
  /// it went fill in from then."
  static String notStartedMessage({
    required String amount,
    required DateTime end,
    required String daily,
    required DateTime today,
  }) => _t.reportNotStartedMessage(
    amount,
    AppDates.weekday(end, now: today),
    daily,
  );

  /// The hand-over from an ended budget to one that hasn't started:
  /// "₹31,000 to Thu 14 Jan 2027, ₹1,000 a day from then. November’s ₹600
  /// isn’t added."
  static String handOverToStart({
    required String amount,
    required DateTime end,
    required String daily,
    required DateTime today,
    required String ended,
    required String result,
    required BalanceReading reading,
  }) {
    final date = AppDates.weekday(end, now: today);
    return switch (reading) {
      BalanceReading.over => _t.reportHandOverToStartOver,
      BalanceReading.short => _t.reportHandOverToStartShort,
      _ => _t.reportHandOverToStartUnder,
    }(amount, date, daily, ended, result);
  }

  // ── A running budget ──────────────────────────────────────────────────

  /// "₹6,000 spent of ₹30,000 so far".
  static String spentOfSoFar(String amount, String budget) =>
      _t.reportSpentOfSoFar(amount, budget);

  /// Said for a budget's track: "Of ₹30,000: Spent ₹6,000, Bills due …".
  static String trackSpoken(String budget, List<String> parts) =>
      _t.reportTrackSpoken(budget, parts.join(_t.commonListSeparator));

  /// Said for an ended budget's track: "Of ₹28,000: spent ₹26,760, ₹1,240
  /// under".
  static String outcomeSpoken(String budget, String spent, String left) =>
      _t.reportOutcomeSpoken(budget, spent, left);

  // ── A day, opened from its row ────────────────────────────────────────

  /// Said after a day row's figures.
  static String get openDayHint => _t.reportOpenDayHint;

  /// "Show all 9 days".
  static String showAllDays(int n) => _t.reportShowAllDays(n);

  /// "Wed 9 Dec".
  static String dayTitle(DateTime d) => AppDates.weekdayMonth(d);

  /// "₹300 of ₹868.18".
  static String amountOf(String spent, String target) =>
      _t.reportAmountOf(spent, target);

  /// "₹300 of ₹868.18 · ₹568.18 left".
  static String daySub(String spent, String target, String result) =>
      _t.reportDaySub(spent, target, result);
  static String get nothingThatDay => _t.reportNothingThatDay;

  // ── Export and empty ──────────────────────────────────────────────────

  /// "Making the PDF…", while an export is being made.
  static String making(String kind) => _t.reportMaking(kind);

  /// "No expenses in 1 – 9 Dec".
  static String emptyTitle(String span) => _t.reportEmptyTitle(span);
  static String get emptyMessage => _t.reportEmptyMessage;
  static String get addExpense => _t.reportAddExpense;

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
      ? _t.reportRecordedOver(what, over, target)
      : _t.reportRecordedLeft(what, left ?? '', target);

  // ── Headline ──────────────────────────────────────────────────────────

  /// "₹6,000 spent, 1 – 9 Dec".
  static String spentIn(String amount, DateTime start, DateTime end) =>
      _t.reportSpentIn(amount, span(start, end));

  /// "Daily average" (a fact's label).
  static String get dailyAverage => _t.reportDailyAverage;

  /// "Daily average ₹712.50 over 8 finished days." (the engine's average
  /// over the finished days, [finishedDays]); otherwise the report's own
  /// average, which divides by every one of [days]: "Daily average ₹693.33
  /// over 9 days, today included."
  static String average(
    String amount, {
    int? finishedDays,
    int days = 0,
    bool withToday = false,
  }) => finishedDays != null
      ? _t.reportAverageOverFinished(finishedDays, amount)
      : withToday
      ? _t.reportAverageOverDaysToday(days, amount)
      : _t.reportAverageOverDays(days, amount);

  /// "21 expenses in December." (the budget the report covers).
  static String expensesIn(int count, String? budget) => budget == null
      ? _t.reportExpensesCount(count)
      : _t.reportExpensesIn(count, budget);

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
        ? _t.reportSameAsLine(previous)
        : less
        ? _t.reportLessThanLine(difference, previous)
        : _t.reportMoreThanLine(difference, previous),
    rest: [
      if (fell != null) _t.reportFellMost(fell.name, fell.amount),
      if (rose != null) _t.reportRoseMost(rose.name, rose.amount),
    ].join(' '),
    less: less,
  );

  // ── Day by day ────────────────────────────────────────────────────────

  static String get dayByDay => _t.reportDayByDay;

  /// The chart's labels in place (the spec): "That day’s amount" over the
  /// thick line's end, "Today, so far" beside today's dashed stop; the
  /// table's key above it, "That day’s amount" (its end mark) and "Past
  /// it: over".
  static String get thatDaysAmount => _t.reportThatDaysAmount;
  static String get tableKeyOver => _t.reportTableKeyOver;

  static String get legendTarget => _t.reportLegendTarget;
  static String get legendUnder => _t.reportLegendUnder;
  static String get legendOver => _t.reportLegendOver;
  static String get legendToday => _t.reportLegendToday;

  static String get tableLabel => _t.reportTableLabel;
  static String get tableDay => _t.reportTableDay;
  static String get tableSpentOf => _t.reportTableSpentOf;
  static String get tableResult => _t.reportTableResult;

  /// "Day of December"; "Date" when the days span months.
  static String dayAxis(List<DateTime> days) {
    if (days.isEmpty) return _t.commonDate;
    final first = days.first;
    final oneMonth = days.every(
      (d) => d.year == first.year && d.month == first.month,
    );
    return oneMonth
        ? _t.reportDayOfMonth(AppDates.monthName(first))
        : _t.commonDate;
  }

  /// The chart's label (spec §3.4): "Spent each day against that day's
  /// Safe Spending. Over on 1 and 3 December, under on the other finished
  /// days; today in progress. The table below lists every value."
  static String chartLabel({
    required List<DateTime> overDays,
    required int underDays,
    required bool todayInProgress,
  }) {
    final middle = _chartMiddle(overDays, underDays, todayInProgress);
    return middle == null
        ? _t.reportChartLabelPlain
        : _t.reportChartLabel(middle);
  }

  /// Which days went over and which didn't; null with no day to speak of.
  static String? _chartMiddle(
    List<DateTime> overDays,
    int underDays,
    bool todayInProgress,
  ) {
    String? middle;
    if (overDays.isNotEmpty) {
      final days = _dayList(overDays);
      middle = underDays > 0
          ? _t.reportChartOverUnder(days)
          : _t.reportChartOver(days);
    } else if (underDays > 0) {
      middle = _t.reportChartUnderAll;
    }
    if (todayInProgress) {
      middle = middle == null
          ? _t.reportChartToday
          : _t.reportChartWithToday(middle);
    }
    return middle;
  }

  /// The label of a chart two budgets share: [chartLabel]'s sentences,
  /// without the last when no table lists the days ([listedBelow]), then
  /// "November is the grey line behind it." ([behind]).
  static String compareLabel({
    required List<DateTime> overDays,
    required int underDays,
    required bool todayInProgress,
    required String? behind,
    required bool listedBelow,
  }) {
    final middle = _chartMiddle(overDays, underDays, todayInProgress);
    return [
      if (middle == null)
        _t.reportChartLabelPlain
      else if (listedBelow)
        _t.reportChartLabel(middle)
      else
        _t.reportChartLabelShort(middle),
      if (behind != null) _t.reportChartBehind(behind),
    ].join(' ');
  }

  /// The day axis two budgets share: "Day of the budget".
  static String get dayOfBudget => _t.reportDayOfBudget;

  /// A running budget's line behind another: "December so far".
  static String soFar(String name) => _t.reportSoFar(name);

  /// "1 and 3 December", "1, 3 and 5 December", "30 November and 2
  /// December".
  static String _dayList(List<DateTime> days) {
    final first = days.first;
    final oneMonth = days.every(
      (d) => d.year == first.year && d.month == first.month,
    );
    final parts = [
      for (final d in days)
        // "d MMMM": the spoken day without a year.
        oneMonth ? '${d.day}' : AppDates.spokenDayMonth(d),
    ];
    final joined = parts.length == 1
        ? parts.single
        : _t.reportListAnd(
            parts.sublist(0, parts.length - 1).join(_t.commonListSeparator),
            parts.last,
          );
    return oneMonth
        ? _t.reportDaysInMonth(joined, AppDates.monthName(first))
        : joined;
  }

  /// "Wed 9".
  static String rowDay(DateTime d) =>
      _t.reportRowDay(AppDates.weekdayShort(d), '${d.day}');

  /// The month's full name ("December"). AppDates has no full month name
  /// yet; this follows intl's default locale as it did before.

  // ── Forecast ──────────────────────────────────────────────────────────

  /// "About ₹3,425 free on 30 Dec" ("short" when below 0).
  static String about(String amount, DateTime end, {required bool short}) {
    final date = AppDates.dayMonth(end);
    return short
        ? _t.reportAboutShort(amount, date)
        : _t.reportAboutFree(amount, date);
  }

  /// Under "About ₹3,425 free on 30 Dec": "if you keep your average of
  /// ₹712.50 a day." The one hedge the forecast needs.
  static String forecastNote(String average) => _t.reportForecastNote(average);

  // ── Where it went ─────────────────────────────────────────────────────

  static String get whereItWent => _t.reportWhereItWent;

  /// "₹220 less than 22 – 30 Nov"; "The same as 22 – 30 Nov".
  static String rankChange(
    String amount, {
    required bool less,
    required bool same,
    required String previous,
  }) => same
      ? _t.reportSameAs(previous)
      : less
      ? _t.reportLessThan(amount, previous)
      : _t.reportMoreThan(amount, previous);

  /// "Show the top 5", "Show all 8 categories".
  static String showTop(int n) => _t.reportShowTop(n);
  static String showAllCategories(int n) => _t.reportShowAllCategories(n);
  static String get showsTheseExpenses => _t.reportShowsTheseExpenses;

  /// A ranked category as a screen reader says it: "1, Food, ₹2,400, 40%
  /// of spending, 6 expenses, ₹220 less than 22 – 30 Nov".
  static String rankSpoken({
    required int rank,
    required String name,
    required String amount,
    required int percent,
    required int count,
    String? change,
  }) => change == null
      ? _t.reportRankSemantics(count, '$rank', name, amount, '$percent')
      : _t.reportRankSemanticsChange(
          count,
          '$rank',
          name,
          amount,
          '$percent',
          change,
        );

  /// "₹2,400 · 6 expenses", under a category's sheet title.
  static String categorySheetSub(String amount, int count) =>
      _t.reportCategorySheetSub(count, amount);

  // ── Daily columns ─────────────────────────────────────────────────────

  static String get noSpendingYet => _t.reportNoSpendingYet;

  /// "Highest Wed 9 Dec · ₹1,200".
  static String highest(String date, String amount) =>
      _t.reportHighest(date, amount);

  /// "Daily spending over 9 days, average ₹600 a day, highest Wed 9 Dec,
  /// ₹1,200".
  static String dailySpending(
    int days,
    String average, {
    ({String date, String amount})? highest,
  }) => highest == null
      ? _t.reportDailySpendingLabel(days, average)
      : _t.reportDailySpendingLabelHighest(
          days,
          average,
          highest.date,
          highest.amount,
        );
  static String get noDayChosen => _t.reportNoDayChosen;

  /// The dashed line's own label: "Average ₹753.33"; under the chart at
  /// large text, "Average ₹753.33 a day".
  static String averageLabel(String amount) => _t.reportAverageLabel(amount);
  static String averageADay(String amount) => _t.reportAverageADay(amount);

  // ── The page ──────────────────────────────────────────────────────────

  static String get title => _t.commonReports;
  static String get noBudgetTitle => _t.reportNoBudgetTitle;
  static String get noBudgetMessage => _t.reportNoBudgetMessage;
  static String get chooseBudget => _t.reportChooseBudget;
  static String get showThisMonth => _t.reportShowThisMonth;
  static String get loadFailedMessage => _t.reportLoadFailedMessage;
  static String get budgetUnreadable => _t.reportBudgetUnreadable;
  static String get staleBudget => _t.reportStaleBudget;
  static String get staleReport => _t.reportStaleReport;
  static String get staleMessage => _t.reportStaleMessage;
  static String get tryAgain => _t.commonTryAgain;
  static String get apply => _t.commonApply;
  static String get loading => _t.reportLoading;
  static String get buildFailed => _t.reportBuildFailed;

  // ── The app bar ─────────────────────────────────────────────────────

  static String get export => _t.reportExport;
  static String get exportCsv => _t.reportExportCsv;
  static String get exportPdf => _t.reportExportPdf;

  /// How an export went ([kind] is "CSV" or "PDF").
  static String exportShared(String kind) => _t.reportExportShared(kind);
  static String exportSaved(String kind) => _t.reportExportSaved(kind);
  static String exportHandedOff(String kind) => _t.reportExportHandedOff(kind);
  static String exportCancelled(String kind) => _t.reportExportCancelled(kind);
  static String exportFailed(String kind) => _t.reportExportFailed(kind);

  // ── Shared ────────────────────────────────────────────────────────────

  /// "22 – 30 Sep", "28 Sep – 4 Oct", or one day ("30 Sep"). Inside a
  /// report the period line states the year, so a year shows only when the
  /// span crosses one ("29 Dec 2025 – 4 Jan 2026").
  static String span(DateTime start, DateTime end) =>
      AppDates.span(start, end, now: end);
}
