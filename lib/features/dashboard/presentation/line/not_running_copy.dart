import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import 'line_copy.dart';

/// The words on Home when no budget is running: none yet, one that hasn't
/// started, and one that has ended (the spec's empty-state screens).
abstract final class NotRunningCopy {
  // ── Shared ───────────────────────────────────────────────────────────────

  static const String undo = 'Undo';
  static const String createFailed = 'Couldn’t create the budget. Try again.';
  static const String startFailed = 'Couldn’t start the budget. Try again.';
  static const String undoFailed = 'Couldn’t undo that. Try again.';
  static const String runningToday = 'Running today';
  static const String ownAmount = 'Its own amount';
  static const String today = 'today';
  static const String aDay = 'a day';

  /// "Electricity", "Electricity and Netflix", "Broadband, Electricity and
  /// Netflix".
  static String andList(List<String> names) => switch (names.length) {
    0 => '',
    1 => names.first,
    _ => '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}',
  };

  /// "1 to 31 Dec", "15 Nov to 14 Dec".
  static String range(DateTime start, DateTime end) =>
      start.month == end.month && start.year == end.year
      ? '${start.day} to ${AppDates.dayMonth(end)}'
      : '${AppDates.dayMonth(start)} to ${AppDates.dayMonth(end)}';

  static String days(int n) => n == 1 ? '1 day' : '$n days';

  /// "today", "tomorrow", "in 3 days".
  static String whenIn(int n) => switch (n) {
    0 => 'today',
    1 => 'tomorrow',
    _ => 'in $n days',
  };

  /// A running budget's row: "1 to 31 Dec, On track".
  static String runningSub(DateTime start, DateTime end, String? status) =>
      status == null ? range(start, end) : '${range(start, end)}, $status';

  static String runningSpoken(
    String name,
    double daily,
    String code,
    String? status, {
    required bool makeActive,
  }) => CurrencyFormatter.forSpeech(
    '$name runs today: ${LineCopy.safeFull(daily, code)} safe today'
    '${status == null ? '' : ', $status'}. '
    '${makeActive ? 'Make it your active budget' : 'Open budget'}.',
  );

  // ── No budget yet ────────────────────────────────────────────────────────

  static const String noBudget = 'No budget yet';
  static const String noneActive = 'No active budget';
  static String noneActiveSpoken(List<String> running) =>
      'No active budget. ${andList(running)} '
      '${running.length == 1 ? 'runs' : 'run'} today. Switch budget';
  static const String wouldBeKicker = 'Today’s Safe Spending would be';
  static const String kicker = 'Today’s Safe Spending';
  static const String enterAmount =
      'Enter an amount to see Today’s Safe Spending here.';
  static const String workedOutFrom =
      'Worked out from what you have and the days until your next pay.';
  static const String howMuch = 'How much do you have until your next pay?';
  static const String amountLabel = 'Amount';
  static const String amountHint = 'Money you have now';
  static const String addMoneyFirst = 'Add the money you have first';

  /// Start with an amount at or over MoneyMath's largest amount.
  static const String tooMuch = 'That’s more than Monivo can hold';
  static const String nextPay = 'Next pay arrives';

  /// Under "Next pay arrives": what the payday picked decides.
  static const String paydaySetsEnd =
      'The budget starts today and ends the day before your pay.';
  static const String pickDate = 'Pick a date';
  static const String whenPaid = 'When does your next pay arrive?';
  static const String startBudget = 'Start budget';
  static const String moreOptions = 'More options';
  static const String restore = 'Restore from a backup';
  static const String restoreFailed = 'Couldn’t restore that backup.';
  static const String useOne = 'Or use a budget you have';

  /// "₹20,000 over 23 days, today to Thu 31 Dec. Bills, …"
  static String overDays(String total, int days, DateTime end) =>
      '$total over ${NotRunningCopy.days(days)}, today to '
      '${AppDates.weekdayMonth(end)}. Bills, money kept aside and a savings '
      'goal can be added next.';

  /// "₹28,000 less ₹2,200 of bills, over 23 days, today to Thu 31 Dec."
  static String lessBills(String total, String bills, int days, DateTime end) =>
      '$total less $bills of bills, over ${NotRunningCopy.days(days)}, today '
      'to ${AppDates.weekdayMonth(end)}.';

  /// Under the amount when it comes from an archived budget: the bills
  /// linked to it move over; [notLinked] ones (linked to no budget that
  /// sets them aside) are disclosed, never set aside.
  static String fromArchived(
    String name,
    List<String> bills, {
    List<String> notLinked = const [],
  }) {
    final one = notLinked.length == 1;
    return 'From $name, now archived.'
        '${bills.isEmpty ? '' : ' Its unpaid bills move to the new budget: ${andList(bills)}.'}'
        '${notLinked.isEmpty ? '' : ' ${andList(notLinked)} ${one ? 'isn’t' : 'aren’t'} linked, so ${one ? 'it isn’t' : 'they aren’t'} set aside.'}';
  }

  static String wouldBe(String figure) =>
      'Today’s Safe Spending would be $figure, fixed until midnight.';

  /// After Start: "December budget started."
  static String budgetStarted(String name) => '$name budget started.';

  // ── Hasn't started ───────────────────────────────────────────────────────

  static const String notStarted = 'Not started';
  static String startsFrom(DateTime start) =>
      'From ${AppDates.weekdayMonth(start)}, if nothing changes. Not for '
      'today.';
  static String firstDaySpoken({
    required String name,
    required DateTime start,
    required int inDays,
    required String figure,
  }) => CurrencyFormatter.forSpeech(
    'Not started. $name starts ${AppDates.longWeekday(start)}, '
    '${whenIn(inDays)}. Its first day’s Safe Spending: $figure, if nothing '
    'changes. Not for today. Show how it’s worked out.',
  );
  static const String freeToSpend = 'free to spend';
  static const String noneRunsToday = 'No budget runs today.';
  static String notCounted(DateTime start, String name) =>
      ' What you spend before ${AppDates.weekdayMonth(start)} isn’t counted '
      'in $name.';
  static const String startTodayTitle = 'Start it today instead?';
  static String startTodayWhy(int days, String daily) =>
      'From today it runs ${NotRunningCopy.days(days)}, at about $daily a '
      'day. Spending from today would count in it.';
  static const String seeWhatChanges = 'See what changes';
  static String startTodaySheet(String name) => 'Start $name today?';
  static const String asPlanned = 'As planned';
  static const String fromToday = 'From today';
  static String about(String daily) => 'about $daily';
  static String countsFromToday(String name) =>
      'What you spend from today counts in $name. The amount stays the '
      'same, over more days.';
  static String startNamedToday(String name) => 'Start $name today';
  static String keepStart(DateTime start) =>
      'Keep ${AppDates.weekdayMonth(start)}';
  static String startedToday(String name) => '$name starts today.';
  static String startsOn(String name, DateTime start) =>
      '$name starts ${AppDates.weekdayMonth(start)}';
  static String aDayFromThen(String figure) =>
      '$figure a day from then, if nothing changes. Not for today.';

  /// Another budget that runs today: "Personal runs today: ₹170.90 safe
  /// today."
  static String runsToday(String name, String figure) =>
      '$name runs today: $figure safe today.';

  // ── Has ended ────────────────────────────────────────────────────────────

  static String endedOn(String name, DateTime end) =>
      '$name ended ${AppDates.weekdayMonth(end)}';
  static String endedLeft(String left, {required bool savingsMet}) =>
      savingsMet ? '$left left, savings goal met' : '$left left';
  static String endedOver(String over) => '$over over';
  static String endedSpoken(String title, String result) =>
      CurrencyFormatter.forSpeech('$title, $result. Show how it went.');
  static String howItWent(String name) => 'How $name went';
  static const String spent = 'Spent';
  static const String keptAside = 'Kept aside';
  static const String stillThere = 'Still there';
  static const String savingsGoal = 'Savings goal';
  static const String met = 'Met';
  static const String notSpent = 'Not spent';
  static const String over = 'Over';
  static const String overWhy =
      'Kept aside and the savings goal were spent too';
  static String readyToStart(String name) => '$name is ready to start';
  static String sameAgain(String ended) =>
      '$ended again, from the day after it ended. One tap starts it, with '
      'Undo.';
  static String sameAgainOver(String ended, String over) =>
      '$ended ran $over over. This is $ended again; change the amount first '
      'if you need to.';
  static const String amount = 'Amount';
  static const String dates = 'Dates';
  static const String billsSetAside = 'Bills set aside';
  static const String keptAndSavings = 'Kept aside, savings goal';
  static String wouldStart(
    String name,
    String figure,
    int bills,
  ) => CurrencyFormatter.forSpeech(
    '$name would start at $figure a day'
    '${bills == 0 ? '' : ', with its ${bills == 1 ? 'bill' : '$bills bills'} set aside'}.',
  );
  static String billsFirst(List<String> names, String sum, String month) =>
      '${andList(names)} ($sum) ${names.length == 1 ? 'is' : 'are'} due in '
      '$month, so ${names.length == 1 ? 'it’s' : 'they’re'} set aside first.';

  /// After the bills it sets aside: the ones linked to no budget, which
  /// the next period leaves alone. "Netflix isn’t linked, so it isn’t set
  /// aside."
  static String notSetAside(List<String> names) {
    final one = names.length == 1;
    return ' ${andList(names)} ${one ? 'isn’t' : 'aren’t'} linked, so '
        '${one ? 'it isn’t' : 'they aren’t'} set aside.';
  }

  static String tabCounted(String tab, DateTime day) =>
      ' $tab settles up ${AppDates.dayMonth(day)} and is already counted.';
  static String start(String name) => 'Start $name';
  static String startAsItIs(String name) => 'Start $name as it is';

  /// The start button while the start runs: "Starting December…".
  static String starting(String name) => 'Starting $name…';
  static const String changeFirst = 'Change something first';
  static const String changeAmountFirst = 'Change the amount first';
  static String started(String name) => '$name started.';
}
