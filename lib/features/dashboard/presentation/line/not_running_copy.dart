import 'package:intl/intl.dart';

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
  static const String howMuch = 'How much is your budget?';
  static const String amountIs = 'The amount is';
  static const String inTotal = 'In total';
  static const String perDay = 'A day';
  static const String hintTotal = 'Type the whole amount for the budget.';
  static const String hintDay = 'Type what you can spend each day.';
  static const String whenEnds = 'When does it end?';
  static String endOfMonth(DateTime end) => 'End of ${_monthLong.format(end)}';
  static String endSub(DateTime end, int days) =>
      '${AppDates.weekdayMonth(end)}, ${NotRunningCopy.days(days)}';
  static const String thirtyDays = '30 days';
  static String toDay(DateTime end) => 'to ${AppDates.weekdayMonth(end)}';
  static const String otherDate = 'Other date';
  static const String chooseLastDay = 'Choose the last day';
  static const String yourHome = 'Your Home, once it’s created';
  static const String asYouType = 'Today’s amount appears here as you type.';
  static const String create = 'Create budget';
  static const String moreOptions = 'More options';
  static const String useOne = 'Or use a budget you have';
  static const String billsFromBefore = 'Bills from before.';
  static const String beforeBills = 'Before bills.';

  static String savedAs(String name) =>
      'Saved as “$name”, starting today. The name, currency, kept aside and '
      'savings goal are in More options.';

  static String overDays(String total, int days, DateTime end) =>
      '$total over ${NotRunningCopy.days(days)}, to '
      '${AppDates.weekdayMonth(end)}.';

  static String perDayTimes(String perDay, int days, String total) =>
      '$perDay a day × ${NotRunningCopy.days(days)} = $total, the budget '
      'amount.';

  static String wouldBe(String figure) =>
      'Today’s Safe Spending would be $figure, fixed until midnight.';

  static String looseBefore(List<String> names, String sum, DateTime by) =>
      ' ${andList(names)} ($sum, due by ${AppDates.dayMonth(by)}) '
      '${names.length == 1 ? 'isn’t' : 'aren’t'} in any budget yet. Once '
      'it’s created, one tap sets ${names.length == 1 ? 'it' : 'them'} aside.';

  static String looseAfter(List<String> names, String sum, String today) =>
      ' ${andList(names)} ($sum) ${names.length == 1 ? 'isn’t' : 'aren’t'} '
      'set aside yet. Set ${names.length == 1 ? 'it' : 'them'} aside once '
      'it’s created and today becomes $today.';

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
  static String tabCounted(String tab, DateTime day) =>
      ' $tab settles up ${AppDates.dayMonth(day)} and is already counted.';
  static String start(String name) => 'Start $name';
  static String startAsItIs(String name) => 'Start $name as it is';
  static const String changeFirst = 'Change something first';
  static const String changeAmountFirst = 'Change the amount first';
  static String started(String name) => '$name started.';

  static final DateFormat _monthLong = DateFormat('MMMM');
}
