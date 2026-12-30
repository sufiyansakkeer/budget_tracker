import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import 'line_copy.dart';

/// The words on Home when no budget is running: none yet, one that hasn't
/// started, and one that has ended (the spec's empty-state screens).
abstract final class NotRunningCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  // ── Shared ───────────────────────────────────────────────────────────────

  static String get undo => _t.commonUndo;
  static String get createFailed => _t.homeCreateFailed;
  static String get startFailed => _t.homeStartFailed;
  static String get undoFailed => _t.homeUndoFailed;
  static String get runningToday => _t.homeRunningToday;
  static String get ownAmount => _t.homeOwnAmount;
  static String get today => _t.lineToday;
  static String get aDay => _t.homeADay;

  /// "Electricity", "Electricity and Netflix", "Broadband, Electricity and
  /// Netflix".
  static String andList(List<String> names) => switch (names.length) {
    0 => '',
    1 => names.first,
    _ => _t.homeListAnd(
      names.sublist(0, names.length - 1).join(_t.commonListSeparator),
      names.last,
    ),
  };

  /// "1 to 31 Dec", "15 Nov to 14 Dec".
  static String range(DateTime start, DateTime end) => _t.homeRange(
    start.month == end.month && start.year == end.year
        ? '${start.day}'
        : AppDates.dayMonth(start),
    AppDates.dayMonth(end),
  );

  static String days(int n) => _t.homeDaysValue(n);

  /// "today", "tomorrow", "in 3 days".
  static String whenIn(int n) => switch (n) {
    0 => _t.lineToday,
    1 => _t.homeWhenTomorrow,
    _ => _t.homeInNDays(n),
  };

  /// A running budget's row: "1 to 31 Dec, On track".
  static String runningSub(DateTime start, DateTime end, String? status) =>
      status == null
      ? range(start, end)
      : _t.homeRangeStatus(range(start, end), status);

  static String runningSpoken(
    String name,
    double daily,
    String code,
    String? status, {
    required bool makeActive,
  }) {
    final amount = LineCopy.safeFull(daily, code);
    final action = makeActive ? _t.homeMakeItActive : _t.homeOpenBudget;
    return CurrencyFormatter.forSpeech(
      status == null
          ? _t.homeRunningSpoken(name, amount, action)
          : _t.homeRunningSpokenStatus(name, amount, status, action),
    );
  }

  // ── No budget yet ────────────────────────────────────────────────────────

  static String get noBudget => _t.homeNoBudget;
  static String get noneActive => _t.homeNoneActive;
  static String noneActiveSpoken(List<String> running) =>
      _t.homeNoneActiveSpoken(running.length, andList(running));
  static String get wouldBeKicker => _t.homeWouldBeKicker;
  static String get kicker => _t.homeTodaysSafe;
  static String get enterAmount => _t.homeEnterAmount;
  static String get workedOutFrom => _t.homeWorkedOutFrom;
  static String get howMuch => _t.homeHowMuch;
  static String get amountLabel => _t.commonAmount;
  static String get amountHint => _t.homeAmountHint;
  static String get addMoneyFirst => _t.homeAddMoneyFirst;

  /// Start with an amount at or over MoneyMath's largest amount.
  static String get tooMuch => _t.homeTooMuch;
  static String get nextPay => _t.homeNextPay;

  /// Under "Next pay arrives": what the payday picked decides.
  static String get paydaySetsEnd => _t.homePaydaySetsEnd;
  static String get pickDate => _t.homePickDate;
  static String get whenPaid => _t.homeWhenPaid;
  static String get startBudget => _t.homeStartBudget;
  static String get moreOptions => _t.homeMoreOptions;
  static String get restore => _t.homeRestore;
  static String get restoreFailed => _t.homeRestoreFailed;
  static String get useOne => _t.homeUseOne;

  /// "₹20,000 over 23 days, today to Thu 31 Dec. Bills, …"
  static String overDays(String total, int days, DateTime end) =>
      _t.homeOverDays(days, total, AppDates.weekdayMonth(end));

  /// "₹28,000 less ₹2,200 of bills, over 23 days, today to Thu 31 Dec."
  static String lessBills(String total, String bills, int days, DateTime end) =>
      _t.homeLessBills(days, total, bills, AppDates.weekdayMonth(end));

  /// [lessBills] when some of it pays borrowed money back.
  static String lessSetAside(
    String total,
    String amount,
    int days,
    DateTime end,
  ) => _t.homeLessSetAside(days, total, amount, AppDates.weekdayMonth(end));

  /// Under the amount when it comes from an archived budget: the bills
  /// linked to it move over; [notLinked] ones (linked to no budget that
  /// sets them aside) are disclosed, never set aside.
  static String fromArchived(
    String name,
    List<String> bills, {
    List<String> notLinked = const [],
  }) {
    return [
      _t.homeFromArchived(name),
      if (bills.isNotEmpty) _t.homeArchivedBillsMove(andList(bills)),
      if (notLinked.isNotEmpty)
        _t.homeNotLinkedNotSetAside(notLinked.length, andList(notLinked)),
    ].join(' ');
  }

  static String wouldBe(String figure) => _t.homeWouldBe(figure);

  /// After Start: "December budget started."
  static String budgetStarted(String name) => _t.homeBudgetStarted(name);

  // ── Hasn't started ───────────────────────────────────────────────────────

  static String get notStarted => _t.statusNotStarted;
  static String startsFrom(DateTime start) =>
      _t.homeStartsFrom(AppDates.weekdayMonth(start));
  static String firstDaySpoken({
    required String name,
    required DateTime start,
    required int inDays,
    required String figure,
  }) => CurrencyFormatter.forSpeech(
    _t.homeFirstDaySpoken(
      name,
      AppDates.longWeekday(start),
      whenIn(inDays),
      figure,
    ),
  );
  static String get freeToSpend => _t.homeFreeToSpendLower;
  static String get noneRunsToday => _t.homeNoneRunsToday;

  /// Follows [noneRunsToday] in one paragraph, so it starts with a space.
  static String notCounted(DateTime start, String name) =>
      ' ${_t.homeNotCounted(AppDates.weekdayMonth(start), name)}';
  static String get startTodayTitle => _t.homeStartTodayTitle;
  static String startTodayWhy(int days, String daily) =>
      _t.homeStartTodayWhy(days, daily);
  static String get seeWhatChanges => _t.homeSeeWhatChanges;
  static String startTodaySheet(String name) => _t.homeStartTodaySheet(name);
  static String get asPlanned => _t.homeAsPlanned;
  static String get fromToday => _t.homeFromToday;
  static String about(String daily) => _t.homeAbout(daily);
  static String countsFromToday(String name) => _t.homeCountsFromToday(name);
  static String startNamedToday(String name) => _t.homeStartNamedToday(name);
  static String keepStart(DateTime start) =>
      _t.homeKeepStart(AppDates.weekdayMonth(start));
  static String startedToday(String name) => _t.homeStartsToday(name);
  static String startsOn(String name, DateTime start) =>
      _t.homeStartsOn(name, AppDates.weekdayMonth(start));
  static String aDayFromThen(String figure) => _t.homeADayFromThen(figure);

  /// Another budget that runs today: "Personal runs today: ₹170.90 safe
  /// today."
  static String runsToday(String name, String figure) =>
      _t.homeRunsToday(name, figure);

  /// The not-started line, said once: "December runs Tuesday 1 December to
  /// Thursday 31 December, starting in 3 days."
  static String runsStarting(
    String name,
    DateTime start,
    DateTime end,
    int n,
  ) => _t.homeRunsStarting(
    name,
    AppDates.longWeekday(start),
    AppDates.longWeekday(end),
    whenIn(n),
  );

  // ── Has ended ────────────────────────────────────────────────────────────

  static String endedOn(String name, DateTime end) =>
      _t.homeEndedOn(name, AppDates.weekdayMonth(end));
  static String endedLeft(String left, {required bool savingsMet}) =>
      savingsMet ? _t.homeEndedLeftMet(left) : _t.homeEndedLeft(left);
  static String endedOver(String over) => _t.homeEndedOver(over);
  static String endedSpoken(String title, String result) =>
      CurrencyFormatter.forSpeech(_t.homeEndedSpoken(title, result));
  static String howItWent(String name) => _t.homeHowItWent(name);
  static String get spent => _t.homeSpent;
  static String get keptAside => _t.homeKeptAside;
  static String get stillThere => _t.homeStillThere;
  static String get savingsGoal => _t.homeSavingsGoal;
  static String get met => _t.homeMet;
  static String get notSpent => _t.homeNotSpent;
  static String get over => _t.homeOver;
  static String get overWhy => _t.homeOverWhy;
  static String readyToStart(String name) => _t.homeReadyToStart(name);
  static String sameAgain(String ended) => _t.homeSameAgain(ended);
  static String sameAgainOver(String ended, String over) =>
      _t.homeSameAgainOver(ended, over);
  static String get amount => _t.commonAmount;
  static String get dates => _t.homeDates;
  static String get billsSetAside => _t.homeBillsSetAside;
  static String get keptAndSavings => _t.homeKeptAndSavings;
  static String wouldStart(String name, String figure, int bills) =>
      CurrencyFormatter.forSpeech(
        bills == 0
            ? _t.homeWouldStart(name, figure)
            : _t.homeWouldStartBills(bills, name, figure),
      );
  static String billsFirst(List<String> names, String sum, String month) =>
      _t.homeBillsFirst(names.length, andList(names), sum, month);

  /// After the bills it sets aside: the ones linked to no budget, which
  /// the next period leaves alone. "Netflix isn’t linked, so it isn’t set
  /// aside." Follows another sentence, so it starts with a space.
  static String notSetAside(List<String> names) =>
      ' ${_t.homeNotLinkedNotSetAside(names.length, andList(names))}';

  /// Follows another sentence, so it starts with a space.
  static String tabCounted(String tab, DateTime day) =>
      ' ${_t.homeTabCounted(tab, AppDates.dayMonth(day))}';
  static String start(String name) => _t.homeStart(name);
  static String startAsItIs(String name) => _t.homeStartAsItIs(name);

  /// The start button while the start runs: "Starting December…".
  static String starting(String name) => _t.homeStarting(name);
  static String get changeFirst => _t.homeChangeFirst;
  static String get changeAmountFirst => _t.homeChangeAmountFirst;
  static String started(String name) => _t.homeStarted(name);

  /// The ended budget's next period on its line, said once: "December’s
  /// line, Tuesday 1 December to Thursday 31 December."
  static String nextLine(String name, DateTime start, DateTime end) =>
      _t.homeNextLineSemantics(
        name,
        AppDates.longWeekday(start),
        AppDates.longWeekday(end),
      );
  static String get startNewPeriod => _t.homeStartNewPeriod;
}
