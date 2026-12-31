// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get commonClose => 'Close';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonToday => 'Today';

  @override
  String get commonKeepEditing => 'Keep editing';

  @override
  String get commonListSeparator => ', ';

  @override
  String get homeRowsLabel => 'Today’s expenses, in the platform’s order';

  @override
  String get homeNothingYet => 'Nothing spent yet today.';

  @override
  String get homeInAll => 'in all';

  @override
  String homeRowSemantics(String title, String time, String amount) {
    return '$title, $time, $amount. Open';
  }

  @override
  String homeEarlierTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier today',
    );
    return '$_temp0';
  }

  @override
  String homeEarlierFrom(String time) {
    return 'from $time';
  }

  @override
  String homeEarlierSemantics(int count, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier expenses today, $sum in all. Open the list',
      one: '$count earlier expense today, $sum in all. Open the list',
    );
    return '$_temp0';
  }

  @override
  String homeEarlierSheetTitle(int count, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier today, $sum in all',
    );
    return '$_temp0';
  }

  @override
  String get homeNoticeText => 'Bills couldn’t load.';

  @override
  String get homeBillsMissingHere =>
      'Bills couldn’t load, so only pay later tabs are listed.';

  @override
  String get homeNotLinkedTitle => 'Bills not linked';

  @override
  String get homeNoticeAlert =>
      'Bills couldn’t be loaded, so they aren’t included. Today’s amount may be too high.';

  @override
  String get homeHowWorkedOut => 'How it’s worked out';

  @override
  String get homeUnavailable => 'Unavailable';

  @override
  String get homeSameAsYesterday => 'Same as yesterday.';

  @override
  String homeUpFromYesterday(String amount) {
    return 'Up $amount from yesterday.';
  }

  @override
  String homeDownFromYesterday(String amount) {
    return 'Down $amount from yesterday.';
  }

  @override
  String homeClosedUnder(String day, String amount) {
    return '$day closed $amount under.';
  }

  @override
  String homeClosedOver(String day, String amount) {
    return '$day closed $amount over.';
  }

  @override
  String get homeComingUpTitle => 'Coming up';

  @override
  String get homeSetAside => 'Set aside';

  @override
  String get homeSettleUpWord => 'Settle up';

  @override
  String get homeOwed => 'Owed';

  @override
  String get homeAnyTime => 'Pay later, any time';

  @override
  String get homeTabOverdueSub =>
      'A settle-up day has passed. Already counted: the purchases came out of your budget when you bought them';

  @override
  String get homeNotSetAside => 'Not set aside';

  @override
  String get homeOverdue => 'Overdue';

  @override
  String get homeDueToday => 'Due today';

  @override
  String get homeOpenBill => 'Open bill';

  @override
  String get homeOpenTab => 'Open tab';

  @override
  String get homeOverdueSub =>
      'Overdue. Still set aside, so today’s amount already allows for it';

  @override
  String get homeDueTodaySub =>
      'Due today. Set aside, so today’s amount already allows for it';

  @override
  String homeComingUpCount(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count by $date',
    );
    return '$_temp0';
  }

  @override
  String homeNothingDue(String date) {
    return 'Nothing due by $date.';
  }

  @override
  String homeSpentAmount(String amount) {
    return '$amount spent';
  }

  @override
  String get homeSpentTodayTitle => 'Spent today';

  @override
  String get homeNothingYetShort => 'Nothing yet';

  @override
  String homeInDays(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date, in $count days',
    );
    return '$_temp0';
  }

  @override
  String homeTomorrowOn(String date) {
    return '$date, tomorrow';
  }

  @override
  String homeDaysAgo(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date, $count days ago',
      one: '$date, $count day ago',
    );
    return '$_temp0';
  }

  @override
  String homeOpenDetails(String state) {
    return '$state. Open details';
  }

  @override
  String get homeRecordAgainTitle => 'Record again';

  @override
  String homeRecordAgainFailed(String title) {
    return 'Couldn’t record $title. Try again.';
  }

  @override
  String homeRecordedSpoken(int count) {
    return 'Recorded. $count today';
  }

  @override
  String homeRecordedToday(int count) {
    return '$count today';
  }

  @override
  String homeRecordAgainSemantics(String title, String amount) {
    return 'Record $title, $amount, now';
  }

  @override
  String homeRecordAgainSemanticsTab(String title, String amount, String tab) {
    return 'Record $title, $amount, on the $tab tab, now';
  }

  @override
  String homeAlreadyRecorded(int count) {
    return 'Already recorded $count today';
  }

  @override
  String get homeTomorrowAbout => 'Tomorrow and every day after, about';

  @override
  String get homeTomorrowIfNothingMore => 'If nothing more today';

  @override
  String homeTomorrowWithMore(String step) {
    return 'With $step more today';
  }

  @override
  String homeBudgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count budgets',
    );
    return '$_temp0';
  }

  @override
  String homeTitleBarSemantics(String name) {
    return '$name budget. Switch budget';
  }

  @override
  String homeTitleBarSemanticsMany(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name budget, one of $count budgets. Switch budget',
    );
    return '$_temp0';
  }

  @override
  String homeMoreBy(int count, String date, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more by $date: $names',
    );
    return '$_temp0';
  }

  @override
  String get homeEditExpense => 'Edit expense';

  @override
  String get homePaidNow => 'Paid now';

  @override
  String get homePaidNowSub => 'Part of today’s spending';

  @override
  String get homeOnTabSub =>
      'Already counted: it came out of today when you bought it';

  @override
  String get homeBillSub =>
      'Upcoming bill. Set aside, so today’s amount already allows for it';

  @override
  String get homeTabSub =>
      'Already counted: the purchases came out of your budget when you bought them';

  @override
  String get homeNotLinkedSub =>
      'Not linked to a budget, so it is not set aside. Paying it will come out of what you spend that day';

  @override
  String get homeLinkBills => 'Link bills';

  @override
  String homeLinkBill(String bill, String budget) {
    return 'Link $bill to $budget';
  }

  @override
  String homeLinkEffectStays(String amount) {
    return 'Linking sets it aside. Today’s amount stays $amount.';
  }

  @override
  String homeLinkEffectMoves(String before, String after) {
    return 'Linking sets it aside. Today’s amount $before → $after.';
  }

  @override
  String homeLinkEffectSpoken(String before, String after) {
    return 'Linking sets it aside. Today’s amount goes from $before to $after.';
  }

  @override
  String homeBillLinked(String bill, String amount, String budget) {
    return '$bill $amount linked to $budget';
  }

  @override
  String homeBillUnlinked(String bill) {
    return '$bill unlinked';
  }

  @override
  String get homeLinkFailed => 'Couldn’t link the bill. Try again.';

  @override
  String homeExpenseWhen(String time) {
    return 'Today, $time';
  }

  @override
  String homeOnTab(String tab) {
    return 'Pay later, $tab';
  }

  @override
  String homeSettleUp(String tab) {
    return 'Settle up $tab';
  }

  @override
  String homeMarkPaid(String amount) {
    return 'Mark paid $amount';
  }

  @override
  String get homePaid => 'Paid';

  @override
  String get homeChangeAmountOrDate => 'Change amount or date';

  @override
  String get homeChangeAmount => 'Change amount';

  @override
  String get homeNotLinkedOverdueSub =>
      'Overdue. Not linked to a budget, so it is not set aside. Paying it comes out of what you spend that day';

  @override
  String get homePaidOn => 'Paid on';

  @override
  String homePaidOnDueDay(String date) {
    return '$date, its due day';
  }

  @override
  String get homePaidToday => 'Paid today';

  @override
  String homePaidOnDate(String date) {
    return 'Paid $date';
  }

  @override
  String homeFromBudgetSetAside(String when, String budget) {
    return '$when from $budget, where it’s set aside.';
  }

  @override
  String homeTodayStays(String amount) {
    return 'Today’s amount stays $amount.';
  }

  @override
  String homeTodayBecomesWas(String amount, String was) {
    return 'Today’s amount becomes $amount, was $was.';
  }

  @override
  String get homeDraftToday => 'Paid today, it comes out of today.';

  @override
  String homeDatedEffect(int count, String date, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Paid on $date, it counts as that day’s spending, shared over the $count days left: today’s amount becomes $amount.',
    );
    return '$_temp0';
  }

  @override
  String homePaidSub(String when, String amount, String budget) {
    return '$when, $amount from $budget';
  }

  @override
  String homeBillPaid(String title, String amount) {
    return '$title paid, $amount.';
  }

  @override
  String homeBillPaidDated(String title, String amount, String date) {
    return '$title paid, $amount, dated $date.';
  }

  @override
  String homeSettleEffect(String amount) {
    return 'Pays the whole $amount today. Today’s amount doesn’t change.';
  }

  @override
  String get homeSettledSub => 'Settled today, nothing owed';

  @override
  String get homeSettled => 'Settled';

  @override
  String get homePayFailed => 'Couldn’t record it. Try again.';

  @override
  String homeForecastFree(String margin, String date, String average) {
    return 'About $margin free on $date if you keep your average of $average a day.';
  }

  @override
  String homeForecastShort(String margin, String date, String average) {
    return 'About $margin short on $date if you keep your average of $average a day.';
  }

  @override
  String get homeWorkingNote =>
      'Today’s amount is fixed until midnight. Spending today moves Left today and tomorrow’s amount.';

  @override
  String get homeSpentSoFar => 'Spent so far';

  @override
  String get homeLeftInBudget => 'Left in this budget';

  @override
  String get homeBills => 'Bills';

  @override
  String get homeKeptAside => 'Kept aside';

  @override
  String get homeSavingsGoal => 'Savings goal';

  @override
  String get homeFreeToSpend => 'Free to spend';

  @override
  String get homeFreeToSpendNoBills => 'Free to spend, bills not included';

  @override
  String get homeSpentTodayBack =>
      'Spent today (added back, so today’s amount stays fixed)';

  @override
  String get homeTodaysSafe => 'Today’s Safe Spending';

  @override
  String homeBudgetLine(String name) {
    return '$name budget';
  }

  @override
  String homeBillLine(String title, String date) {
    return '$title, due $date';
  }

  @override
  String homeDaysDivisor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left, today included',
      one: '$count day left, today included',
    );
    return '$_temp0';
  }

  @override
  String homeDaysInPeriod(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days, from its first',
      one: '$count day, from its first',
    );
    return '$_temp0';
  }

  @override
  String get homeFirstDaysSafe => 'First day’s Safe Spending';

  @override
  String homeDaysValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String get homeLoadFailedTitle => 'Couldn’t load Today';

  @override
  String get homeLoadFailedMessage =>
      'Your budgets and expenses are still on this device. Try again in a moment.';

  @override
  String get homeHideDetails => 'Hide details';

  @override
  String get homeShowDetails => 'Show details';

  @override
  String homeSafeToday(String amount) {
    return '$amount safe today';
  }

  @override
  String homeMakeActive(String name) {
    return 'Make $name active';
  }

  @override
  String get homeOpenBudget => 'Open budget';

  @override
  String get todayUnavailableTitle => 'Can’t be worked out right now';

  @override
  String get todayUnavailableTryingAgain => 'Trying again…';

  @override
  String get todayUnavailableWhy =>
      'This budget’s figures couldn’t be read, so there’s no amount for today. Expenses you add are still saved.';

  @override
  String todayUnavailableWhyNamed(String owner, String name) {
    return '$owner figures couldn’t be read, so there’s no amount for today. Expenses you add are still saved.';
  }

  @override
  String todayUnavailableTriedAt(String time) {
    return 'Tried again at $time. Still can’t be worked out.';
  }

  @override
  String get statusOnTrack => 'On track';

  @override
  String get statusSpendCarefully => 'Spend carefully';

  @override
  String get statusOverToday => 'Over today\'s amount';

  @override
  String get statusAtRisk => 'At risk';

  @override
  String get statusOvercommitted => 'Overcommitted';

  @override
  String get statusOverBudget => 'Over budget';

  @override
  String get statusNotStarted => 'Not started';

  @override
  String get statusEnded => 'Ended';

  @override
  String get statusOverOnLastDay =>
      'Today is the last day of the period, so no later day shares the overspend.';

  @override
  String get lineToday => 'today';

  @override
  String lineFixedLine(String symbol) {
    return 'Today’s Safe Spending in $symbol, fixed until midnight';
  }

  @override
  String get lineLeftToday => 'left today';

  @override
  String get lineOverToday => 'over today';

  @override
  String get lineClosedLead => 'Closed';

  @override
  String get lineClosedTail => 'under';

  @override
  String get lineClosedOverTail => 'over';

  @override
  String lineThenDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Then $count days',
      one: 'Then $count day',
    );
    return '$_temp0';
  }

  @override
  String get lineLastDay => 'Last day';

  @override
  String get lineMarkDay => '1 mark = 1 day';

  @override
  String get lineMarkWeek => '1 mark = 1 week';

  @override
  String get lineBillsUnavailableTitle => 'Bills unavailable';

  @override
  String get lineBillsUnavailableSub => 'Amount may be high';

  @override
  String get lineAllOffTomorrow => 'All of it comes off tomorrow’s amount.';

  @override
  String lineAllOffTomorrowLeaving(String next) {
    return 'All of it comes off tomorrow’s amount, leaving about $next.';
  }

  @override
  String lineStripShared(int count, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Shared by the next $count days: about $each less each.',
    );
    return '$_temp0';
  }

  @override
  String lineStripSharedTomorrow(int count, String each, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Shared by the next $count days: about $each less each, tomorrow about $next.',
    );
    return '$_temp0';
  }

  @override
  String lineShareSentence(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The overspend is shared by the next $count days.',
      one: 'The overspend is shared by the next $count day.',
    );
    return '$_temp0';
  }

  @override
  String lineShareSentenceTomorrow(int count, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The overspend is shared by the next $count days, so tomorrow is about $next.',
      one:
          'The overspend is shared by the next $count day, so tomorrow is about $next.',
    );
    return '$_temp0';
  }

  @override
  String get lineStopEnd => 'end';

  @override
  String lineStopNotSetAside(String date) {
    return '$date, not set aside';
  }

  @override
  String lineStopTab(String owner, String name) {
    return '$owner tab';
  }

  @override
  String lineSheetEnd(String date) {
    return '$date, end of period';
  }

  @override
  String lineOfAmount(String amount) {
    return 'of $amount';
  }

  @override
  String get addNeedsBudgetTitle => 'Expenses are saved to a budget';

  @override
  String get addNeedsBudget =>
      'That’s how Monivo takes them off Today’s Safe Spending. Set one up on Today first: the money you have and when you’re paid next.';

  @override
  String get addSetUpOnToday => 'Set up on Today';

  @override
  String get addTitle => 'New expense';

  @override
  String get addDescriptionLabel => 'Description';

  @override
  String get addOptional => '(optional)';

  @override
  String get addNoteLabel => 'What was it?';

  @override
  String get addClearDescription => 'Clear description';

  @override
  String get addDescriptionCleared => 'Description cleared';

  @override
  String get addUsedBefore => 'Used before';

  @override
  String get addUsedBeforeEmpty => 'Descriptions you use often will show here.';

  @override
  String get addLoadingUsedBefore => 'Loading descriptions used before';

  @override
  String addSuggestion(String text, String category) {
    return '$text, $category';
  }

  @override
  String addSuggestionsShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count used before, under the box',
      one: '$count used before, under the box',
    );
    return '$_temp0';
  }

  @override
  String addAsLastTime(String category) {
    return '$category, as last time';
  }

  @override
  String addClearedWords(String category) {
    return '$category cleared: the words changed';
  }

  @override
  String addClearedWithDescription(String category) {
    return '$category cleared with the description';
  }

  @override
  String addUsually(String text, String category) {
    return '$text is usually $category.';
  }

  @override
  String addSwitchTo(String category) {
    return 'Switch to $category';
  }

  @override
  String addCharacterLimit(int max) {
    return 'That’s the $max-character limit';
  }

  @override
  String addCharactersLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count characters left',
    );
    return '$_temp0';
  }

  @override
  String get addTapToChangeAmount => 'Tap to change the amount';

  @override
  String get addCategories => 'Category, most used first';

  @override
  String get addMore => 'More';

  @override
  String get addAllCategories => 'All categories';

  @override
  String get addPaid => 'Paid';

  @override
  String get addPaidNow => 'Now';

  @override
  String get addPaidLater => 'Pay later';

  @override
  String get addMoreDetails => 'More details';

  @override
  String get addPreviewLabel => 'What this expense does';

  @override
  String get addTomorrow => 'Tomorrow';

  @override
  String get addYesterday => 'Yesterday';

  @override
  String get addSpokenToday => 'today';

  @override
  String get addSpokenYesterday => 'yesterday';

  @override
  String addDateChipLabel(String day) {
    return 'Date: $day. Change date';
  }

  @override
  String get addAmountEmpty => 'Amount, empty';

  @override
  String addAmountSpoken(String amount) {
    return 'Amount $amount';
  }

  @override
  String addSave(String amount) {
    return 'Add $amount';
  }

  @override
  String get addExpense => 'Add expense';

  @override
  String addWas(String amount) {
    return 'was $amount';
  }

  @override
  String addWasOver(String amount) {
    return 'was $amount over';
  }

  @override
  String addAbout(String amount) {
    return 'About $amount';
  }

  @override
  String get addPastToday => 'Past today’s amount.';

  @override
  String get addThisExpense => 'this expense';

  @override
  String get addBackUnder => 'Back within today’s amount.';

  @override
  String addSpokenWords(String figure, String words) {
    return '$figure $words.';
  }

  @override
  String addSpokenWordsWas(String figure, String words, String was) {
    return '$figure $words, $was.';
  }

  @override
  String addSpokenTomorrow(String amount) {
    return 'Tomorrow, about $amount';
  }

  @override
  String addAdded(String amount) {
    return '$amount added';
  }

  @override
  String addAddedTitled(String title, String amount) {
    return '$title $amount added';
  }

  @override
  String get addThenLeftToday => '. Left today ';

  @override
  String addDeleted(String amount) {
    return '$amount deleted';
  }

  @override
  String addDeletedTitled(String title, String amount) {
    return '$title $amount deleted';
  }

  @override
  String addDeletedTwo(String first, String second) {
    return '$first and $second deleted';
  }

  @override
  String addDeletedTwoTotal(String first, String second, String total) {
    return '$first and $second $total deleted';
  }

  @override
  String addDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses deleted',
    );
    return '$_temp0';
  }

  @override
  String addDeletedCountTotal(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses deleted, $total',
    );
    return '$_temp0';
  }

  @override
  String addBackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses are back',
    );
    return '$_temp0';
  }

  @override
  String addBack(String amount) {
    return '$amount is back';
  }

  @override
  String addBackTitled(String title, String amount) {
    return '$title $amount is back';
  }

  @override
  String addMoved(String amount, String to) {
    return '$amount moved to $to';
  }

  @override
  String addMovedTitled(String title, String amount, String to) {
    return '$title $amount moved to $to';
  }

  @override
  String get addSavesToLead => 'To ';

  @override
  String addSavesToTail(String dates) {
    return ', $dates';
  }

  @override
  String addSavesToSpoken(String budget, String dates) {
    return 'Saves to $budget, $dates';
  }

  @override
  String get addChangeBudget => 'Choose another budget';

  @override
  String get addBudgetSheetTitle => 'Save to which budget?';

  @override
  String get addBudgetSheetSub =>
      'Each budget is worked out on its own. These run today.';

  @override
  String addEndedOn(String budget, String date) {
    return 'Your $budget budget ended on $date';
  }

  @override
  String get addStartNewPeriod => 'Start new budget period';

  @override
  String addToDayIn(String budget) {
    return 'Add to a $budget day';
  }

  @override
  String addStartsOn(String budget, String date) {
    return '$budget starts on $date';
  }

  @override
  String addStartToday(String budget) {
    return 'Start $budget today';
  }

  @override
  String addAddInstead(String budget) {
    return 'Add to $budget instead';
  }

  @override
  String get addAddElsewhere => 'Add to another budget instead';

  @override
  String addWhereShouldGo(String amount) {
    return 'Where should $amount go?';
  }

  @override
  String addAboutADay(String daily, String date) {
    return 'About $daily a day, to $date';
  }

  @override
  String get addDateHelp => 'Expense date';

  @override
  String get addChooseTab => 'Choose a tab for this purchase.';

  @override
  String get addDiscardTitle => 'Discard this expense?';

  @override
  String get addDiscardMessage => 'What you entered hasn\'t been saved.';

  @override
  String get addDiscard => 'Discard';

  @override
  String get addLoadFailedTitle => 'Couldn\'t load';

  @override
  String get addLoadFailedMessage =>
      'Your budget and categories are still on this device. Try again.';

  @override
  String get addLoadingCategories => 'Loading categories';

  @override
  String get addOnePoint => 'One decimal point only';

  @override
  String get addDigitsOnly => 'Digits only';

  @override
  String addWholeDigitsAtMost(int count) {
    return '$count digits at most';
  }

  @override
  String addDecimalsAtMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count decimals at most',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsPrivacyTitle => 'What stays on this phone';

  @override
  String get settingsPrivacyWhat =>
      'Your budgets, expenses, bills and settings are stored only on this device, and everything works without an internet connection.';

  @override
  String get settingsPrivacyNotes =>
      '• No account is needed\n• No personal or financial data is collected or sent anywhere\n• The app makes two kinds of network request, and neither carries any of your data: each time it opens, and when you tap \"Check for updates\", it asks GitHub for the latest release version; the currency converter fetches exchange rates from Frankfurter';

  @override
  String get settingsCurrencyScope =>
      'Default for new budgets and Pay later tabs';

  @override
  String get settingsCurrencyTitle => 'Currency';

  @override
  String get settingsOpenExpenseFailed =>
      'Couldn\'t open this expense. Try again.';

  @override
  String get settingsMoveExpenseFailed =>
      'Couldn\'t move this expense. Try again.';

  @override
  String get settingsImportTitle => 'Import this data file?';

  @override
  String get settingsImportMessage =>
      'Its records join yours. Where both have a copy, the newer one is kept.';

  @override
  String get settingsImport => 'Import';

  @override
  String get settingsLoadFailedTitle => 'Couldn\'t load settings';

  @override
  String get settingsLoadFailedMessage =>
      'Your settings are still on this device. Try again in a moment.';

  @override
  String get settingsYourData => 'Your data';

  @override
  String get settingsCheckRecords => 'Check records for broken links';

  @override
  String get settingsBackUp => 'Back up';

  @override
  String get settingsNeverBackedUp => 'Never backed up';

  @override
  String settingsLastBackedUp(String when) {
    return 'Last backed up $when';
  }

  @override
  String get settingsBackUpSub => 'Everything, in one file you keep';

  @override
  String get settingsExport => 'Export all data';

  @override
  String get settingsExportSub => 'A spreadsheet (CSV) or a data file (JSON)';

  @override
  String get settingsImportOrRestore => 'Import or restore';

  @override
  String get settingsImportOrRestoreSub =>
      'Add data from a file, or restore a backup';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsRemindersToggle => 'Morning and evening reminders';

  @override
  String get settingsRemindersSub =>
      'Today\'s Safe Spending, then a look back at the day';

  @override
  String get settingsMorning => 'Morning';

  @override
  String get settingsMorningSub =>
      'Today\'s Safe Spending for each running budget';

  @override
  String get settingsEvening => 'Evening';

  @override
  String get settingsEveningSub => 'A nudge to review the day';

  @override
  String get settingsLookAndFeel => 'Look and feel';

  @override
  String get settingsThemeAndPalette => 'Theme and palette';

  @override
  String settingsThemeValue(String theme, String palette) {
    return '$theme, $palette';
  }

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsVibration => 'Vibration';

  @override
  String get settingsVibrationSub =>
      'A light tap when you choose, save or reach the end of a list';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsLanguageSystemSub => 'This phone’s language';

  @override
  String get settingsLanguageSheetSub => 'Amounts and dates keep their digits.';

  @override
  String settingsLanguageChosen(String language) {
    return '$language, chosen';
  }

  @override
  String get settingsMoney => 'Money';

  @override
  String get settingsCurrencyRow => 'Currency for new budgets';

  @override
  String get settingsCurrencyRowSub => 'And new Pay later tabs';

  @override
  String get settingsCategories => 'Categories';

  @override
  String get settingsCategoriesSub => 'Add your own, rename or archive';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsPrivacyRowSub =>
      'All of it. None of your data is sent anywhere.';

  @override
  String get settingsTools => 'Tools';

  @override
  String settingsConvertLastUsed(String name) {
    return 'Last used: $name';
  }

  @override
  String get settingsConvertSub => 'Any currency, at the day’s reference rate';

  @override
  String get settingsWidget => 'Home-screen widget';

  @override
  String get settingsWidgetAdded => 'On your home screen';

  @override
  String get settingsWidgetNotAdded => 'Not added';

  @override
  String get settingsWidgetSub => 'Today’s amount without opening Monivo';

  @override
  String get settingsWidgetStepsTitle => 'Add the widget';

  @override
  String get settingsWidgetSteps =>
      'Touch and hold your home screen, tap Add widget (iPhone: +), find Monivo.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsCheckUpdates => 'Check for updates';

  @override
  String get settingsNoReleasePage => 'This update has no release page.';

  @override
  String get settingsReleasePageFailed =>
      'Couldn\'t open the release page. Try again.';

  @override
  String settingsUpdateOut(String version) {
    return '$version is out. Nothing installs by itself.';
  }

  @override
  String get settingsCheckingUpdates => 'Checking for updates…';

  @override
  String get settingsUpToDate => 'Up to date';

  @override
  String get settingsCheckFailed => 'Couldn\'t check for updates';

  @override
  String settingsGetVersion(String version) {
    return 'Get $version';
  }

  @override
  String get settingsLicenses => 'Open source licenses';

  @override
  String get settingsAuthenticating => 'Authenticating...';

  @override
  String get settingsAppLock => 'App lock';

  @override
  String get settingsAppLockNoLock =>
      'Fingerprint, face or screen lock. This phone has none set up yet.';

  @override
  String settingsAppLockSub(int seconds) {
    return 'Fingerprint, face or screen lock. Locks after $seconds seconds away.';
  }

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonDiscard => 'Discard';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonDone => 'Done';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String get commonTomorrow => 'Tomorrow';

  @override
  String get commonPaid => 'Paid';

  @override
  String get commonBudget => 'Budget';

  @override
  String get commonCategory => 'Category';

  @override
  String get commonCategories => 'Categories';

  @override
  String get commonBills => 'Bills';

  @override
  String get commonAmount => 'Amount';

  @override
  String get commonDate => 'Date';

  @override
  String get commonNote => 'Note';

  @override
  String get commonDescription => 'Description';

  @override
  String get commonSpending => 'Spending';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonPlan => 'Plan';

  @override
  String get commonReports => 'Reports';

  @override
  String get commonChange => 'Change';

  @override
  String get commonNotNow => 'Not now';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonOk => 'OK';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonSave => 'Save';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonLater => 'Later';

  @override
  String get commonKeep => 'Keep';

  @override
  String get billCategoryRent => 'Rent';

  @override
  String get billCategoryUtilities => 'Utilities';

  @override
  String get billCategoryElectricity => 'Electricity';

  @override
  String get billCategoryWater => 'Water';

  @override
  String get billCategoryInternet => 'Internet';

  @override
  String get billCategoryPhone => 'Phone';

  @override
  String get billCategoryEmi => 'EMI';

  @override
  String get billCategoryInsurance => 'Insurance';

  @override
  String get billCategorySubscription => 'Subscription';

  @override
  String get billCategoryEducation => 'Education';

  @override
  String get billCategoryHealthcare => 'Healthcare';

  @override
  String get billCategoryGovernment => 'Government';

  @override
  String get billCategoryCreditCard => 'Credit Card';

  @override
  String get billCategoryOther => 'Other';

  @override
  String get repeatOneTime => 'One-time';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get repeatYearly => 'Yearly';

  @override
  String get billsFilterAll => 'All';

  @override
  String get billsFilterOverdue => 'Overdue';

  @override
  String get billsFilterDueSoon => 'Due soon';

  @override
  String get billsFilterLater => 'Later';

  @override
  String get billsFilterPaid => 'Paid';

  @override
  String get billsFilterRecurring => 'Recurring';

  @override
  String get billsFilterNotLinked => 'Not linked';

  @override
  String get billStatusPaid => 'Paid';

  @override
  String get billStatusOverdue => 'Overdue';

  @override
  String get billStatusDueToday => 'Due today';

  @override
  String get billStatusUpcoming => 'Upcoming';

  @override
  String get billDueDateRequired => 'Choose a due date.';

  @override
  String get billIntervalTooSmall => 'Recurrence interval must be at least 1';

  @override
  String get billReminderOffsetNegative => 'Reminder offset cannot be negative';

  @override
  String get billNotFound => 'Bill not found';

  @override
  String get billIdEmpty => 'Bill id cannot be empty';

  @override
  String get billBudgetNotFound => 'Budget not found';

  @override
  String get billAlreadyPaid => 'This bill is already paid';

  @override
  String get billAmountAboveZero => 'Enter an amount above zero';

  @override
  String get billPaymentAfterToday => 'A payment can\'t be dated after today';

  @override
  String billNoRunningBudgetIn(String currency) {
    return 'No running budget in $currency to record this payment';
  }

  @override
  String billExpenseNote(String title) {
    return 'Bill: $title';
  }

  @override
  String get billReminderChannelName => 'Bill Reminders';

  @override
  String get billReminderChannelDescription =>
      'Reminders for upcoming and overdue bills';

  @override
  String get billMarkPaid => 'Mark paid';

  @override
  String get billReminderDueTodayTitle => 'Bill due today';

  @override
  String billReminderDueTodayBody(String title, String amount) {
    return 'Your $title bill of $amount is due today.';
  }

  @override
  String get billReminderDueTomorrowTitle => 'Bill due tomorrow';

  @override
  String billReminderDueTomorrowBody(String title, String amount) {
    return '$title bill of $amount is due tomorrow.';
  }

  @override
  String get billReminderUpcomingTitle => 'Upcoming bill';

  @override
  String billReminderUpcomingBody(int count, String title, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$title bill of $amount is due in $count days.',
    );
    return '$_temp0';
  }

  @override
  String get billAdded => 'Bill added';

  @override
  String get billUpdated => 'Bill updated';

  @override
  String get billDeleted => 'Bill deleted';

  @override
  String get billMarkedPaid => 'Bill marked as paid';

  @override
  String get billMarkedUnpaid => 'Bill marked as unpaid';

  @override
  String get billSaveFailed => 'Couldn\'t save the bill. Try again.';

  @override
  String get billSaveChangesFailed => 'Couldn\'t save your changes. Try again.';

  @override
  String get billDeleteFailed => 'Couldn\'t delete the bill. Try again.';

  @override
  String get billMarkPaidFailed =>
      'Couldn\'t mark the bill as paid. Try again.';

  @override
  String get billPayFailed => 'Couldn\'t pay the bill. Try again.';

  @override
  String get billMarkUnpaidFailed =>
      'Couldn\'t mark the bill as unpaid. Try again.';

  @override
  String get billUndoFailed => 'Couldn\'t undo that. Try again.';

  @override
  String get billsLoadFailedRetry => 'Couldn\'t load your bills. Try again.';

  @override
  String get billOpenFailed => 'Couldn\'t open this bill. Try again.';

  @override
  String billAddedStaysUnpaid(String amount, String budget, String title) {
    return '$amount added to $budget. $title stays unpaid.';
  }

  @override
  String billMarkedPaidExpenseAdded(String budget) {
    return 'Marked paid. Expense added to $budget.';
  }

  @override
  String billAmountAddedHead(String title, String amount) {
    return '$title $amount added. ';
  }

  @override
  String billPaidHead(String title, String amount) {
    return '$title paid, $amount. ';
  }

  @override
  String billPaidNoticeWords(String words) {
    return '$words.';
  }

  @override
  String billIsBack(String title) {
    return '$title is back';
  }

  @override
  String get billPaymentUndone => 'Payment undone';

  @override
  String get billDeletedSinceReminder => 'This bill was deleted.';

  @override
  String get categoryNameEmpty => 'Name cannot be empty';

  @override
  String categoryNameTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Name must be $count characters or fewer',
    );
    return '$_temp0';
  }

  @override
  String get categoryChooseIcon => 'Choose an icon';

  @override
  String get categoryUnknownIcon => 'Unknown icon';

  @override
  String get categoryChooseColour => 'Choose a colour';

  @override
  String get categoryColourFormat => 'Colour must be #RRGGBB';

  @override
  String get categoryNotFound => 'Category not found';

  @override
  String get categoryBuiltInNoDelete =>
      'Built-in categories can be archived but not deleted';

  @override
  String get categoryNameTaken => 'A category with this name already exists';

  @override
  String get categoryKeepOne => 'Keep at least one category available';

  @override
  String categoryAddedNamed(String name) {
    return '\"$name\" added';
  }

  @override
  String categoryUpdatedNamed(String name) {
    return '\"$name\" updated';
  }

  @override
  String categoryArchivedQuoted(String name) {
    return '\"$name\" archived';
  }

  @override
  String categoryUnarchived(String name) {
    return '$name unarchived';
  }

  @override
  String categoryArchived(String name) {
    return '$name archived';
  }

  @override
  String get categoryDeleted => 'Category deleted';

  @override
  String get categorySaveFailed => 'Couldn\'t save the category. Try again.';

  @override
  String get categoryChangeFailed =>
      'Couldn\'t change the category. Try again.';

  @override
  String get categoryDeleteFailed =>
      'Couldn\'t delete the category. Try again.';

  @override
  String get categoriesLoadFailedRetry =>
      'Couldn\'t load your categories. Try again.';

  @override
  String get billNotLinked => 'Not linked';

  @override
  String get billPickerHelper => 'Set aside from this budget until it\'s paid';

  @override
  String billBudgetArchived(String name) {
    return '$name · archived';
  }

  @override
  String billBudgetEnded(String name) {
    return '$name · ended';
  }

  @override
  String billsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '$count bill',
    );
    return '$_temp0';
  }

  @override
  String billsAmountUnpaid(String amount) {
    return '$amount unpaid';
  }

  @override
  String billsAmountPaid(String amount) {
    return '$amount paid';
  }

  @override
  String billPaidDate(String date) {
    return 'Paid $date';
  }

  @override
  String get billPaidToday => 'Paid today';

  @override
  String billDaysOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days overdue',
      one: '$count day overdue',
    );
    return '$_temp0';
  }

  @override
  String get billDueTomorrow => 'Due tomorrow';

  @override
  String billDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Due in $count days',
    );
    return '$_temp0';
  }

  @override
  String billDueInWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Due in $count weeks',
    );
    return '$_temp0';
  }

  @override
  String billDueOn(String date) {
    return 'Due $date';
  }

  @override
  String get billRowSetAside => 'set aside';

  @override
  String get billRowNotLinked => 'not linked';

  @override
  String get billRowLinked => 'linked';

  @override
  String get billRowNotSetAside => 'not set aside';

  @override
  String billOverdueSince(String day) {
    return 'Overdue since $day';
  }

  @override
  String billTodayDay(String day) {
    return 'Today, $day';
  }

  @override
  String billTomorrowDay(String day) {
    return 'Tomorrow, $day';
  }

  @override
  String billDayInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day, in $count days',
    );
    return '$_temp0';
  }

  @override
  String billRowSpoken(String title, String amount, String when) {
    return '$title, $amount, $when. Open bill';
  }

  @override
  String billRowSpokenWord(
    String title,
    String amount,
    String when,
    String word,
  ) {
    return '$title, $amount, $when, $word. Open bill';
  }

  @override
  String billMarkPaidSpoken(String title, String amount) {
    return 'Mark paid: $title, $amount';
  }

  @override
  String get billMarkPaidTitle => 'Mark as paid?';

  @override
  String billMarkPaidRepeats(String title, String repeat) {
    String _temp0 = intl.Intl.selectLogic(repeat, {
      'weekly': 'weekly',
      'monthly': 'monthly',
      'yearly': 'yearly',
      'other': 'one-time',
    });
    return '\"$title\" will be marked paid and its due date moves to the next $_temp0 occurrence.';
  }

  @override
  String billMarkPaidOnce(String title) {
    return '\"$title\" will be marked as paid.';
  }

  @override
  String billDueMovesNext(String repeat) {
    String _temp0 = intl.Intl.selectLogic(repeat, {
      'weekly': 'weekly',
      'monthly': 'monthly',
      'yearly': 'yearly',
      'other': 'one-time',
    });
    return 'Its due date moves to the next $_temp0 occurrence.';
  }

  @override
  String billPaidOutsideTitle(String name) {
    return 'Paid outside $name?';
  }

  @override
  String billPaidOutsideMessage(String title, String amount, String name) {
    return '$title won\'t be recorded as an expense. Use this only if the $amount didn\'t come from $name.';
  }

  @override
  String billPaidOutsideFallback(String amount) {
    return 'Free to spend goes up by $amount and today\'s amount rises with it.';
  }

  @override
  String get billFreeToSpend => 'Free to spend';

  @override
  String get billTodaysAmount => 'Today’s amount';

  @override
  String get billNextDue => 'Next due';

  @override
  String billNextDueOn(String day) {
    return 'Next due $day';
  }

  @override
  String billFactUnchanged(String label, String value) {
    return '$label: $value, unchanged';
  }

  @override
  String billFactFromTo(String label, String from, String to) {
    return '$label: from $from to $to';
  }

  @override
  String get billMarkUnpaidTitle => 'Mark unpaid?';

  @override
  String get billMarkUnpaid => 'Mark unpaid';

  @override
  String billUnpaidUnknown(String title) {
    return '\"$title\" will go back to unpaid. Any expense recorded when it was marked paid will be deleted.';
  }

  @override
  String billUnpaidKeeps(String title) {
    return '\"$title\" will go back to unpaid. Expenses already recorded for it are kept.';
  }

  @override
  String billUnpaidOne(String title, String note, String amount, String date) {
    return '\"$title\" will go back to unpaid and the expense \"$note\" ($amount, $date) recorded for it will be deleted.';
  }

  @override
  String billUnpaidMany(int count, String title, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$title\" will go back to unpaid and the $count expenses recorded for it ($amount) will be deleted.',
    );
    return '$_temp0';
  }

  @override
  String get billTitle => 'Bill';

  @override
  String get billEditTooltip => 'Edit bill';

  @override
  String get billBackToBillsTooltip => 'Back to Bills';

  @override
  String get billBudgetGone => 'A budget that no longer exists';

  @override
  String get billBudgetUnnamed => 'A budget';

  @override
  String get billDeleteTitle => 'Delete this bill?';

  @override
  String billDeleteMessage(String title) {
    return '\"$title\" and its scheduled reminders will be removed. Expenses you already recorded are kept.';
  }

  @override
  String get billUpdatedShort => 'Updated';

  @override
  String get billFinishFailed => 'Couldn\'t finish that. Try again.';

  @override
  String get billOpenFailedTitle => 'Couldn\'t open this bill';

  @override
  String get billOpenFailedMessage =>
      'It\'s still on this device. Try again in a moment.';

  @override
  String get billMayBeDeleted => 'It may have been deleted.';

  @override
  String get billBackToBills => 'Back to bills';

  @override
  String get billEffectNoExpense => 'Marked paid, no expense recorded';

  @override
  String billEffectToday(String figure, String words) {
    return 'Came out of today: $figure $words';
  }

  @override
  String billEffectFromSetAside(String budget) {
    return 'From what $budget set aside';
  }

  @override
  String billEffectFromSetAsideStays(String budget, String amount) {
    return 'From what $budget set aside. Today’s amount stays $amount.';
  }

  @override
  String billEffectRecordedIn(String budget) {
    return 'Recorded in $budget';
  }

  @override
  String billThenDate(String date) {
    return 'Then $date';
  }

  @override
  String get billThenWords => 'The next one appears when this is paid';

  @override
  String get repeatOneTimeWord => 'one-time';

  @override
  String get repeatWeeklyWord => 'weekly';

  @override
  String get repeatMonthlyWord => 'monthly';

  @override
  String get repeatYearlyWord => 'yearly';

  @override
  String repeatEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count weeks',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count months',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count years',
    );
    return '$_temp0';
  }

  @override
  String billDetailsSub(String category, String repeats) {
    return '$category, $repeats';
  }

  @override
  String billDetailsSubFrom(String category, String repeats, String budget) {
    return '$category, $repeats from $budget';
  }

  @override
  String get billNotLinkedNotSetAside => 'Not linked, so not set aside';

  @override
  String billDueAfterBudgetEnds(String budget) {
    return 'Due after $budget ends, so not set aside yet';
  }

  @override
  String get billNotSetAside => 'Not set aside';

  @override
  String get billLineLabel => 'Payments and the next due date';

  @override
  String get billHistoryFailed => 'Couldn\'t load payment history.';

  @override
  String billSetAsideUntilPaid(String budget) {
    return 'Set aside from $budget until it’s paid';
  }

  @override
  String get billNothingMoreDue => 'Nothing more due';

  @override
  String get billOneTimeBill => 'A one-time bill';

  @override
  String get billPaidFrom => 'Paid from';

  @override
  String get billDueTime => 'Due time';

  @override
  String get billTheDefault => 'the default';

  @override
  String get billReminder => 'Reminder';

  @override
  String get billOff => 'Off';

  @override
  String get billOnDueDate => 'On the due date';

  @override
  String billDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '$count day before',
    );
    return '$_temp0';
  }

  @override
  String get billDeleteBill => 'Delete bill';

  @override
  String billAddedOn(String date) {
    return 'Added $date';
  }

  @override
  String billDueDayToday(String day) {
    return 'Due $day, today';
  }

  @override
  String billDueDayTomorrow(String day) {
    return 'Due $day, tomorrow';
  }

  @override
  String billDueDayInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Due $day, in $count days',
    );
    return '$_temp0';
  }

  @override
  String get billPaidOutsideThisBudget => 'Paid outside this budget';

  @override
  String get billMarkPaidNoExpense => 'Mark paid without an expense';

  @override
  String billEarlierPayments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier payments',
      one: '$count earlier payment',
    );
    return '$_temp0';
  }

  @override
  String billSinceDate(String date) {
    return 'Since $date';
  }

  @override
  String billPayNoBudgetReason(String currency) {
    return 'No running budget in $currency can record it as an expense, so it\'s marked paid without one.';
  }

  @override
  String billPayTodayLeft(String amount) {
    return '$amount left';
  }

  @override
  String billPayTodayOver(String amount) {
    return '$amount over';
  }

  @override
  String get billPaidOnHelp => 'Paid on';

  @override
  String billPayNoBudgetCovers(String currency, String day) {
    return 'No budget in $currency covers $day. Pick another day.';
  }

  @override
  String get billPayEnterAmount => 'Enter the amount paid.';

  @override
  String get billPayTooLarge => 'That amount is too large.';

  @override
  String get billPayRecordFailed => 'Couldn\'t record it. Try again.';

  @override
  String get billPayAddExpenseTitle => 'Add an expense';

  @override
  String billPayTitle(String title) {
    return 'Pay $title';
  }

  @override
  String billPayRecordsAsExpense(String amount) {
    return 'Records $amount as an expense';
  }

  @override
  String billStaysUnpaid(String title) {
    return '$title stays unpaid.';
  }

  @override
  String billStaysUnpaidSetAside(String title) {
    return '$title stays unpaid and set aside.';
  }

  @override
  String billStaysUnpaidOverdue(String title) {
    return '$title stays unpaid and overdue.';
  }

  @override
  String billPayInstead(String title) {
    return 'Pay $title instead';
  }

  @override
  String billPaysOverdueSince(String title, String day) {
    return 'Pays $title, overdue since $day';
  }

  @override
  String billPaysDue(String title, String day) {
    return 'Pays $title, due $day';
  }

  @override
  String billSetAsideIn(String budget, String amount) {
    return 'Set aside in $budget · $amount';
  }

  @override
  String get billNotLinkedToBudget =>
      'Not linked to a budget, so not set aside';

  @override
  String billLinkedNotSetAside(String budget) {
    return 'Linked to $budget, but not set aside there';
  }

  @override
  String get billRecordPlainInstead => 'Record as a plain expense instead';

  @override
  String billThenPlainSpending(String amount, String stays) {
    return '$amount is then plain spending; $stays';
  }

  @override
  String billThenOutOfToday(String amount, String today, String stays) {
    return '$amount then comes out of today ($today); $stays';
  }

  @override
  String get billFromPlain => 'as plain spending';

  @override
  String get billFromWhereSetAside => 'where it’s set aside';

  @override
  String get billFromNotLinked => 'not linked, so not set aside';

  @override
  String get billFromNotSetAsideThere => 'not set aside there';

  @override
  String get billFrom => 'From';

  @override
  String get billChangeBudget => 'Change budget';

  @override
  String billNoteSetAsideSame(String budget, String today) {
    return 'Paid from what $budget set aside, so today’s amount stays $today.';
  }

  @override
  String billNoteMore(
    String amount,
    String budget,
    String extra,
    String today,
    String was,
  ) {
    return 'The whole $amount comes out of $budget. Only the extra $extra lowers today’s amount: $today, was $was.';
  }

  @override
  String billNoteLess(
    String amount,
    String budget,
    String spare,
    String today,
    String was,
  ) {
    return 'The whole $amount comes out of $budget. The $spare not needed raises today’s amount: $today, was $was.';
  }

  @override
  String billNotePastDay(String day, String budget, String today) {
    return 'Paid on $day, so it counts in $budget’s spending but not in today’s: today’s amount is $today.';
  }

  @override
  String billEffectUnchangedTail(String words) {
    return '$words, unchanged: it was set aside';
  }

  @override
  String billEffectMore(String amount) {
    return '$amount more than set aside · ';
  }

  @override
  String billEffectLess(String amount) {
    return '$amount less than set aside · ';
  }

  @override
  String billEffectWhyPlain(String words) {
    return '$words: a plain expense';
  }

  @override
  String billEffectWhyNotLinked(String words, String title) {
    return '$words: $title isn’t linked';
  }

  @override
  String billEffectWhyNotSetAside(String words, String budget) {
    return '$words: not set aside in $budget';
  }

  @override
  String billPayAddAmount(String amount) {
    return 'Add $amount';
  }

  @override
  String billPayMarkPaidAmount(String amount) {
    return 'Mark paid $amount';
  }

  @override
  String billPayAmountChange(String amount) {
    return '$amount. Change amount';
  }

  @override
  String get billPayTapToChange => 'tap to change';

  @override
  String billPreviewSpokenUnchanged(String figure, String words) {
    return 'What this payment does: $figure $words, unchanged.';
  }

  @override
  String billPreviewSpokenWas(String figure, String words, String was) {
    return 'What this payment does: $figure $words, $was.';
  }

  @override
  String billPreviewSpokenTomorrow(String about) {
    return 'Tomorrow, $about.';
  }

  @override
  String get billUnchanged => 'unchanged';

  @override
  String get billThisPayment => 'this payment';

  @override
  String get billNoteFromTodayPlain =>
      'As it’s a plain expense, it comes out of today like any expense.';

  @override
  String billNoteFromTodayNotLinked(String title) {
    return 'As $title isn’t linked, it comes out of today like any expense.';
  }

  @override
  String billNoteFromTodayNotSetAside(String budget) {
    return 'As $budget didn’t set it aside, it comes out of today like any expense.';
  }

  @override
  String get billPayFrom => 'Pay from';

  @override
  String get billPayFromSetAside =>
      'Where it’s set aside. Today’s amount only moves if you paid a different amount.';

  @override
  String billPayFromNotSetAside(String budget) {
    return 'Not set aside there, so it counts as $budget’s spending.';
  }

  @override
  String get billsInfoTitle => 'Bills & reminders';

  @override
  String get billsInfoWhat =>
      'Payments you want to remember, such as rent, utilities or subscriptions. Link a bill to a budget and its amount is set aside from that budget until it\'s paid.';

  @override
  String get billsInfoHow =>
      'Bills are listed by when they are due against your active budget:\nDue by its end: unpaid bills due on or before the day it ends, overdue ones first. The line under the heading adds up what is set aside and what isn\'t, per currency.\nAfter it: unpaid bills due after it ends. A budget only sets aside what is due within its dates, so these are not set aside yet.\nPaid: bills marked paid.\n\nEach bill says in words whether it is set aside, linked or not linked.';

  @override
  String get billsInfoNotes =>
      '• A bill due today is not overdue; it becomes overdue from the next day\n• Bills due within the next 7 days, and overdue ones, carry Mark paid. Paying a bill records it as an expense, like adding one: paid from the budget that set it aside, today\'s amount stays as it was unless you paid a different amount\n• Marking a recurring bill as paid moves its due date to the next occurrence\n• Right after a bill is marked paid or deleted, Undo puts it back as it was, and removes the expense the payment recorded\n• Reminders are optional per bill: a notification on the due date or a set number of days before. Notifications must be allowed on your device';

  @override
  String get billsLoadFailedTitle => 'Couldn\'t load your bills';

  @override
  String get billsLoadFailedMessage =>
      'Your bills are still on this device. Try again in a moment.';

  @override
  String get billsEmptyTitle => 'No bills yet';

  @override
  String get billsEmptyMessage =>
      'Add rent, utilities, subscriptions and other payments. New bills are linked to your active budget, so they are set aside before today\'s amount is worked out.';

  @override
  String get billsNewBill => 'New bill';

  @override
  String get billsAddBill => 'Add bill';

  @override
  String get billsAddBillTooltip => 'Add a new bill';

  @override
  String get billsNoMatchTitle => 'No matching bills';

  @override
  String billsNoMatchMessage(String query) {
    return 'Nothing matches \"$query\".';
  }

  @override
  String get billsClearSearch => 'Clear search';

  @override
  String get billsSearch => 'Search bills';

  @override
  String get billsCloseSearch => 'Close search';

  @override
  String billsSearchCount(int total, int shown, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown of $total bills match “$query”',
      one: '$shown of $total bill matches “$query”',
    );
    return '$_temp0';
  }

  @override
  String billsSearchCountSplit(
    int total,
    int shown,
    String query,
    int toPay,
    int paid,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other:
          '$shown of $total bills match “$query”: $toPay to pay, $paid already paid',
      one:
          '$shown of $total bill matches “$query”: $toPay to pay, $paid already paid',
    );
    return '$_temp0';
  }

  @override
  String get billsSectionUnpaid => 'Unpaid';

  @override
  String billsDueBy(String date) {
    return 'Due by $date';
  }

  @override
  String billsAfterBudget(String budget) {
    return 'After $budget';
  }

  @override
  String billsAfterLinked(String date) {
    return 'Linked, but due after $date, so not set aside yet.';
  }

  @override
  String billsAfterNotLinked(String date) {
    return 'Due after $date, so not set aside yet.';
  }

  @override
  String billsPaidIn(String budget) {
    return 'Paid in $budget';
  }

  @override
  String get billsPaidBefore => 'Paid before';

  @override
  String billsOfItOverdue(String amount) {
    return '$amount of it overdue';
  }

  @override
  String get billsShowFewer => 'Show fewer';

  @override
  String billsShowAllPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show all $count paid',
    );
    return '$_temp0';
  }

  @override
  String billNextDueSentence(String day) {
    return 'Next due $day.';
  }

  @override
  String billWhenFrom(String when, String budget) {
    return '$when · from $budget';
  }

  @override
  String get billsLoading => 'Loading bills';

  @override
  String get billDiscardChangesTitle => 'Discard changes?';

  @override
  String get billDiscardTitle => 'Discard this bill?';

  @override
  String get billChangesNotSaved => 'Your changes haven\'t been saved.';

  @override
  String get billEntryNotSaved => 'What you entered hasn\'t been saved.';

  @override
  String billAmountInCurrency(String currency, String budget) {
    return 'Amount is in $currency, the currency of $budget';
  }

  @override
  String billChangeCurrencyTitle(String currency) {
    return 'Change this bill to $currency?';
  }

  @override
  String billChangeCurrencyEmpty(String currency) {
    return 'A bill is set aside only from a budget in its own currency. Enter the amount in $currency.';
  }

  @override
  String billChangeCurrencyAmount(String amount, String currency) {
    return 'The amount $amount will mean $currency $amount. Edit the amount if that\'s wrong.';
  }

  @override
  String billChangeTo(String currency) {
    return 'Change to $currency';
  }

  @override
  String get billIntervalHint => 'Enter how often it repeats, 1 or more.';

  @override
  String get billDueDate => 'Due date';

  @override
  String get billSaved => 'Saved';

  @override
  String get billNameLabel => 'Bill name';

  @override
  String get billNameHint => 'Rent, internet…';

  @override
  String get billCurrencySubtitle => 'The currency of this bill';

  @override
  String get billMoreOptions => 'Reminder, category and note';

  @override
  String get billSaveChanges => 'Save changes';

  @override
  String get billCommonBillsLabel =>
      'Common bills: fills the name and category';

  @override
  String get billDue => 'Due';

  @override
  String get billPickDate => 'Pick a date';

  @override
  String get billRepeats => 'Repeats';

  @override
  String get repeatOnce => 'Once';

  @override
  String get billPickDueToSeeNext => 'Pick a due date to see the next ones.';

  @override
  String get billPickDue => 'Pick a due date.';

  @override
  String billOnceOn(String date) {
    return 'Once, on $date.';
  }

  @override
  String billEveryWeekday(String weekday) {
    return 'Every $weekday';
  }

  @override
  String billOnTheDayOfMonth(String ordinal, String day) {
    return 'On the $ordinal';
  }

  @override
  String billEveryDayMonth(String date) {
    return 'Every $date';
  }

  @override
  String billRepeatHint(
    String lead,
    String first,
    String second,
    String third,
  ) {
    return '$lead: $first, then $second, $third.';
  }

  @override
  String get billSetAsideFromLabel => 'Set aside from';

  @override
  String get billLoadingBudgets => 'Loading budgets';

  @override
  String get billBudgetsLoadFailed => 'Couldn\'t load your budgets.';

  @override
  String get billBudgetsLoadFailedKeeps =>
      'Couldn\'t load your budgets. The bill keeps its budget.';

  @override
  String get billNoBudgetToLink => 'No budget to link';

  @override
  String get billNoBudgetToLinkMessage =>
      'No budget is running or upcoming. You can link this bill later.';

  @override
  String billBudgetsEndOn(int count, String names, String date, String who) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names end on $date, before $who is due.',
      one: '$names ends on $date, before $who is due.',
    );
    return '$_temp0';
  }

  @override
  String billBudgetsEnd(int count, String names, String who) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names end, before $who is due.',
      one: '$names ends, before $who is due.',
    );
    return '$_temp0';
  }

  @override
  String get billTheBill => 'the bill';

  @override
  String billNamesAnd(String rest, String last) {
    return '$rest and $last';
  }

  @override
  String billCurrencyMismatch(String budget, String currency) {
    return '$budget uses $currency, so this bill isn\'t set aside until it\'s in $currency.';
  }

  @override
  String get billEffectEmpty =>
      'Add the amount and due date to see what this bill does to today\'s amount.';

  @override
  String get billNotSetAsideYet => 'Not set aside yet.';

  @override
  String billAfterEndCantHold(String due, String budget, String end) {
    return '$due is after $budget ends on $end, so $budget can’t hold it back.';
  }

  @override
  String billTodayStays(String amount) {
    return 'Today’s amount stays $amount.';
  }

  @override
  String billSetAsideFromLead(String budget) {
    return 'Set aside from $budget.';
  }

  @override
  String billHeldFromStart(String amount, String date, String budget) {
    return '$amount is held back from $date, when $budget starts. Today’s amount doesn’t change.';
  }

  @override
  String billHeldUntilPaid(String amount) {
    return '$amount is held back until it’s paid.';
  }

  @override
  String billHeldPerDay(int count, String amount, String perDay) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$amount is held back until it’s paid, $perDay a day over the $count days left.',
      one:
          '$amount is held back until it’s paid, $perDay a day over the $count day left.',
    );
    return '$_temp0';
  }

  @override
  String billNoBudgetCoversYet(String due, String title) {
    return 'No budget covers $due yet. When you start the next budget period, link $title to it.';
  }

  @override
  String billNoBudgetCoversYetIt(String due) {
    return 'No budget covers $due yet. When you start the next budget period, link it to it.';
  }

  @override
  String get billNoLongerSetAside => 'No longer set aside.';

  @override
  String get billNotSetAsideDot => 'Not set aside.';

  @override
  String billStopsHolding(String budget, String amount) {
    return '$budget stops holding back $amount.';
  }

  @override
  String billNotHeldAnywhere(String amount) {
    return '$amount isn’t held back from any budget, so it comes out of the day you pay it.';
  }

  @override
  String get billOverToday => 'Over today';

  @override
  String get billLeftToday => 'Left today';

  @override
  String billAbout(String amount) {
    return 'About $amount';
  }

  @override
  String billEffectBecomes(String label, String was, String now) {
    return '$label, $was, becomes $now';
  }

  @override
  String get billNoReminder => 'No reminder';

  @override
  String billReminderAt(String when, String time) {
    return 'Reminder $when at $time';
  }

  @override
  String get billReminderTimePassed => 'Reminder time passed';

  @override
  String billDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get billCategoryFromName => 'category from the name';

  @override
  String get billRemindMe => 'Remind me';

  @override
  String get billDefault => 'Default';

  @override
  String get billNoteHint => 'Account number, provider, anything useful';

  @override
  String repeatUnitWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'weeks',
      one: 'week',
    );
    return '$_temp0';
  }

  @override
  String repeatUnitMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'months',
      one: 'month',
    );
    return '$_temp0';
  }

  @override
  String repeatUnitYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'years',
      one: 'year',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeeksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonthsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYearsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years',
    );
    return '$_temp0';
  }

  @override
  String get billTheDayBefore => 'The day before';

  @override
  String get billOneWeekBefore => '1 week before';

  @override
  String get billOnTheDay => 'On the day';

  @override
  String get billRepeatsEvery => 'Repeats every';

  @override
  String billRepeatEveryLabel(String unit) {
    return 'Repeat every … $unit';
  }

  @override
  String get billReminderPassed =>
      'This reminder time has passed, so it won\'t be sent.';

  @override
  String get categoriesInfoWhat =>
      'Every expense has one category. The Add sheet and Spending’s By category use them.';

  @override
  String get categoriesInfoHow =>
      'Built-in categories come with the app: rename them or change their icon, but they can’t be deleted. A category you add can be deleted while no expense uses it.';

  @override
  String get categoriesInfoNotes =>
      '• Archiving hides a category when adding. Its expenses keep it and still count in Spending\n• Unarchive an archived category at any time\n• At least one category always stays available';

  @override
  String categoryDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get categoryDeleteMessage =>
      'No expense uses it. This can’t be undone.';

  @override
  String get categoryDeleteDiscards => 'Your unsaved changes go with it.';

  @override
  String get categoriesLoading => 'Loading categories';

  @override
  String get categoriesLoadFailedTitle => 'Couldn\'t load your categories';

  @override
  String get categoriesLoadFailedMessage =>
      'They are still on this device. Try again in a moment.';

  @override
  String get categoriesNew => 'New category';

  @override
  String get categoriesAvailable => 'Available';

  @override
  String get categoriesArchived => 'Archived';

  @override
  String get categoriesArchivedNote =>
      'Hidden when adding. Past expenses keep them.';

  @override
  String categoryUnarchiveNamed(String name) {
    return 'Unarchive $name';
  }

  @override
  String get categoryUnarchive => 'Unarchive';

  @override
  String get categoryIconPreview => 'How it will look in Spending';

  @override
  String get categoryIconYourCategory => 'Your category';

  @override
  String categoryIconChosen(String icon) {
    return '$icon chosen. Pick another to change it.';
  }

  @override
  String get categoryIconLetterHint =>
      'Until you choose an icon, it shows the first letter.';

  @override
  String get categoryIconTypeHint =>
      'Type a name and icons that fit it come first.';

  @override
  String get categoryIconFind => 'Find an icon';

  @override
  String get categoryIconClearFind => 'Clear the search';

  @override
  String categoryIconFits(String name) {
    return 'Fits “$name”';
  }

  @override
  String categoryIconFound(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of $total',
    );
    return '$_temp0';
  }

  @override
  String categoryIconNoneFound(String query) {
    return 'No icon for “$query”';
  }

  @override
  String get categoryIconKindTravel => 'Getting around';

  @override
  String get categoryIconKindFood => 'Food and drink';

  @override
  String get categoryIconKindHome => 'Home and bills';

  @override
  String get categoryIconKindShopping => 'Shopping and going out';

  @override
  String get categoryIconKindHealth => 'Health and care';

  @override
  String get categoryIconKindMoney => 'Money, work and study';

  @override
  String get categoryIconRoute => 'Travel';

  @override
  String get categoryIconAutoRickshaw => 'Auto-rickshaw';

  @override
  String get categoryIconHealth => 'Health';

  @override
  String categoryIconAdded(String name) {
    return '$name added. It’s now in New expense’s categories.';
  }

  @override
  String get categoryDiscardChangesTitle => 'Discard changes?';

  @override
  String get categoryDiscardTitle => 'Discard this category?';

  @override
  String get categoryChangesNotSaved => 'Your changes haven\'t been saved.';

  @override
  String get categoryEntryNotSaved => 'What you entered hasn\'t been saved.';

  @override
  String categoryArchiveUnderOldNameIcon(String name) {
    return '$name will be archived under its old name and icon.';
  }

  @override
  String categoryArchiveUnderOldName(String name) {
    return '$name will be archived under its old name.';
  }

  @override
  String categoryArchiveUnderOldIcon(String name) {
    return '$name will be archived under its old icon.';
  }

  @override
  String get categoryArchiveWithoutSaving => 'Archive without saving?';

  @override
  String get categoryArchive => 'Archive';

  @override
  String categoryCanDelete(String name) {
    return 'No expense uses $name, so it can be deleted.';
  }

  @override
  String categoryBuiltInArchive(String name) {
    return 'Built-in categories can’t be deleted. Archive hides $name when adding; its expenses keep it.';
  }

  @override
  String categoryUsedArchive(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name has $count expenses, so it can’t be deleted. Archive hides it when adding; its expenses keep it.',
      one:
          '$name has $count expense, so it can’t be deleted. Archive hides it when adding; its expenses keep it.',
    );
    return '$_temp0';
  }

  @override
  String categoryDeleteNamed(String name) {
    return 'Delete $name';
  }

  @override
  String categoryArchiveNamed(String name) {
    return 'Archive $name';
  }

  @override
  String get categoryEdit => 'Edit category';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryEditNameAndIcon => 'Edit name and icon';

  @override
  String categoryNameOf(String name) {
    return 'Name of $name';
  }

  @override
  String get categoryIcon => 'Icon';

  @override
  String get categorySaveChanges => 'Save changes';

  @override
  String get categoryAdd => 'Add category';

  @override
  String get categoryNotUsedYet => 'Not used yet';

  @override
  String categoryUsedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used by $count expenses',
      one: 'Used by $count expense',
    );
    return '$_temp0';
  }

  @override
  String get categoryCustomSpoken => 'custom';

  @override
  String get categoryCustomBadge => 'Custom';

  @override
  String categoryInUse(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '\"$name\" is used by $count expenses. Archive it instead.',
      one: '\"$name\" is used by $count expense. Archive it instead.',
    );
    return '$_temp0';
  }

  @override
  String get planTabPayLater => 'Pay later';

  @override
  String planActiveRange(String start, String end) {
    return 'Active budget, $start to $end';
  }

  @override
  String planBudgetAmount(String amount) {
    return '$amount budget';
  }

  @override
  String planRecorded(
    String title,
    String amount,
    String spent,
    String free,
    String daily,
  ) {
    return '$title $amount recorded. Spent is now $spent and Free to spend $free. Today’s amount stays $daily.';
  }

  @override
  String planRecordedNoTitle(
    String amount,
    String spent,
    String free,
    String daily,
  ) {
    return '$amount recorded. Spent is now $spent and Free to spend $free. Today’s amount stays $daily.';
  }

  @override
  String planRecordedShort(
    String title,
    String amount,
    String spent,
    String short,
    String daily,
  ) {
    return '$title $amount recorded. Spent is now $spent and Free to spend is $short short. Today’s amount stays $daily.';
  }

  @override
  String planRecordedShortNoTitle(
    String amount,
    String spent,
    String short,
    String daily,
  ) {
    return '$amount recorded. Spent is now $spent and Free to spend is $short short. Today’s amount stays $daily.';
  }

  @override
  String planLeftInBudget(String amount) {
    return '$amount left in this budget';
  }

  @override
  String planOverBudget(String amount) {
    return '$amount over this budget';
  }

  @override
  String get planSpent => 'Spent';

  @override
  String get planBillsDue => 'Bills due';

  @override
  String get planKeptAside => 'Kept aside';

  @override
  String get planSavingsGoal => 'Savings goal';

  @override
  String get planFreeToSpend => 'Free to spend';

  @override
  String get planFreeToSpendNoBills => 'Free to spend, bills not included';

  @override
  String get planUnavailable => 'Unavailable';

  @override
  String get planNone => 'None';

  @override
  String get planNotSet => 'Not set';

  @override
  String get planUnavailableLower => 'unavailable';

  @override
  String get planNoneLower => 'none';

  @override
  String get planNotSetLower => 'not set';

  @override
  String planShort(String amount) {
    return '$amount short';
  }

  @override
  String planTrackLabel(
    String budget,
    String spent,
    String bills,
    String kept,
    String savings,
    String free,
  ) {
    return 'Of $budget: spent $spent, bills due $bills, kept aside $kept, savings goal $savings, free to spend $free';
  }

  @override
  String planTrackLabelNoBills(
    String budget,
    String spent,
    String bills,
    String kept,
    String savings,
    String free,
  ) {
    return 'Of $budget: spent $spent, bills due $bills, kept aside $kept, savings goal $savings, free to spend, bills not included $free';
  }

  @override
  String get planHowWorkedOut => 'How it’s worked out';

  @override
  String get planFreeToSpendADay => 'Free to spend a day';

  @override
  String get planNotActiveTitle => 'Not your active budget';

  @override
  String planNotActive(String active, String name) {
    return 'Today and Spending follow $active. Make $name active to follow it there and add expenses to it.';
  }

  @override
  String planNotActiveNoActive(String name) {
    return 'Today and Spending follow the active budget. Make $name active to follow it there and add expenses to it.';
  }

  @override
  String planDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left, today included',
      one: '$count day left, today included',
    );
    return '$_temp0';
  }

  @override
  String get planEditBudget => 'Edit budget';

  @override
  String get planStartNewPeriod => 'Start new budget period';

  @override
  String get planPaidEarly => 'Paid early? Start new budget period';

  @override
  String get planOtherBudgets => 'Other budgets';

  @override
  String get planAllBudgets => 'All budgets';

  @override
  String get planNoOtherBudgets => 'No other budget is running or coming up.';

  @override
  String planOtherAmount(String amount) {
    return '$amount, worked out on its own';
  }

  @override
  String get planADay => 'a day';

  @override
  String planAmountADay(String amount) {
    return '$amount a day';
  }

  @override
  String planOwedOnTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' owed on $count tabs',
      one: ' owed on $count tab',
    );
    return '$_temp0';
  }

  @override
  String planMonthMeta(String month, String added, String paid) {
    return 'In $month you added $added and paid $paid. Nothing is overdue.';
  }

  @override
  String planMonthMetaOverdue(
    String month,
    String added,
    String paid,
    String overdue,
  ) {
    return 'In $month you added $added and paid $paid. $overdue is overdue.';
  }

  @override
  String get planTabsLabel => 'Tabs';

  @override
  String get planAlreadyCountedWhenBought => 'Already counted when bought';

  @override
  String planTabKind(String category, String rhythm) {
    return '$category, settles $rhythm';
  }

  @override
  String get planTabFoodDining => 'Food and dining';

  @override
  String get planTabGroceries => 'Groceries';

  @override
  String get planTabShopping => 'Shopping';

  @override
  String get planTabPersonal => 'Personal';

  @override
  String get planTabOther => 'Other';

  @override
  String get planRhythmWhenAsked => 'when asked';

  @override
  String get planRhythmEveryDay => 'every day';

  @override
  String planRhythmEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count days',
      one: 'every $count day',
    );
    return '$_temp0';
  }

  @override
  String get planRhythmMonthly => 'monthly';

  @override
  String get planRhythmManual => 'on a day you pick';

  @override
  String planBranchLabel(String name) {
    return '$name: what is owed, in date order, ending at its settle-up';
  }

  @override
  String planFromBefore(String month) {
    return 'From before $month';
  }

  @override
  String get planOwedAtStart => 'Owed when the period began';

  @override
  String planPurchaseSub(String day, String category) {
    return '$day, $category';
  }

  @override
  String planNoPurchases(String month) {
    return 'No purchases in $month';
  }

  @override
  String get planNothingAdded => 'Nothing added this period';

  @override
  String get planSettleUp => 'Settle up';

  @override
  String planSettleUpFor(String tab) {
    return 'Settle up, $tab';
  }

  @override
  String planSettleUpAmount(String amount) {
    return 'Settle up $amount';
  }

  @override
  String planSettleUpForAmount(String tab, String amount) {
    return 'Settle up, $tab, $amount';
  }

  @override
  String planSettledNotice(String tab, String amount) {
    return '$tab settled, $amount.';
  }

  @override
  String get planPaidOff => 'Paid off';

  @override
  String planSettleToday(String day) {
    return '$day, today';
  }

  @override
  String planSettleTomorrow(String day) {
    return '$day, tomorrow';
  }

  @override
  String planSettleInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day, in $count days',
      one: '$day, in $count day',
    );
    return '$_temp0';
  }

  @override
  String planOverdue(String amount) {
    return '$amount is overdue.';
  }

  @override
  String get planNoDay => 'Owed, no settle-up day';

  @override
  String get planPayWhenAsked => 'Pay when asked';

  @override
  String get planSetDate => 'Set your next settle-up date';

  @override
  String get planInCredit => 'In credit';

  @override
  String get planPaidAhead => 'Paid ahead';

  @override
  String get planSettled => 'Settled';

  @override
  String get planNothingOwed => 'Nothing owed';

  @override
  String get planNewTab => 'New tab';

  @override
  String get budgetStillOnDevice =>
      'It\'s still on this device. Try again in a moment.';

  @override
  String budgetFailedTryAgain(String message) {
    return '$message Try again.';
  }

  @override
  String budgetNowActive(String name) {
    return '$name is now your active budget';
  }

  @override
  String get budgetActivateFailed => 'Couldn\'t make this budget active.';

  @override
  String budgetArchiveBillsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count unpaid bills paid from it will no longer be set aside until you link them to another budget.',
      one:
          '$count unpaid bill paid from it will no longer be set aside until you link it to another budget.',
    );
    return '$_temp0';
  }

  @override
  String get budgetArchiveTitle => 'Archive this budget?';

  @override
  String budgetArchiveMessage(String name) {
    return '\"$name\" will be archived; its expenses are kept.';
  }

  @override
  String get budgetArchive => 'Archive';

  @override
  String get budgetUnarchive => 'Unarchive';

  @override
  String get budgetArchived => 'Budget archived';

  @override
  String budgetArchivedSwitched(String name) {
    return 'Budget archived. $name is now active.';
  }

  @override
  String get budgetArchiveFailed => 'Couldn\'t archive the budget.';

  @override
  String budgetUnarchived(String name) {
    return '$name unarchived';
  }

  @override
  String get budgetUnarchiveFailed => 'Couldn\'t unarchive the budget.';

  @override
  String budgetCopyName(String name) {
    return '$name (Copy)';
  }

  @override
  String budgetCreatedNamed(String name) {
    return 'Created \"$name\"';
  }

  @override
  String get budgetDuplicateFailed => 'Couldn\'t duplicate the budget.';

  @override
  String budgetDeleteTabsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count purchases on Pay later tabs will be removed from their tabs; any money paid on them moves to other purchases or stays as credit.',
      one:
          '$count purchase on a Pay later tab will be removed from its tab; any money paid on it moves to other purchases or stays as credit.',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteBillsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills paid from it will become not linked.',
      one: '$count bill paid from it will become not linked.',
    );
    return '$_temp0';
  }

  @override
  String get budgetDeleteNoNext =>
      'Home will have no budget until you create one.';

  @override
  String budgetDeleteSwitchTo(String name) {
    return 'Home will switch to \"$name\".';
  }

  @override
  String get budgetDeleted => 'Budget deleted';

  @override
  String budgetDeletedSwitched(String name) {
    return 'Budget deleted. $name is now active.';
  }

  @override
  String get budgetDeleteFailed => 'Couldn\'t delete the budget.';

  @override
  String get budgetMoreActions => 'More actions';

  @override
  String get budgetDuplicate => 'Duplicate';

  @override
  String get budgetReferenceTitle => 'Dinner';

  @override
  String get budgetMakeActiveSpoken => 'Make this the active budget';

  @override
  String get budgetAddExpense => 'Add expense';

  @override
  String get budgetLoadFailedTitle => 'Couldn\'t load this budget';

  @override
  String get budgetNotFound => 'Budget not found';

  @override
  String get budgetNotFoundMessage => 'It may have been deleted.';

  @override
  String get budgetBackToBudgets => 'Back to budgets';

  @override
  String get budgetArchiveActiveTitle => 'Archive your active budget?';

  @override
  String budgetArchiveActiveMessage(String name) {
    return '\"$name\" will be archived; its expenses are kept. Today and Spending keep following it until you choose another budget, and Today shows no Today\'s Safe Spending for an archived budget.';
  }

  @override
  String budgetArchiveAndSwitch(String name) {
    return 'Archive and switch to $name';
  }

  @override
  String get budgetDuplicateTitle => 'Duplicate budget';

  @override
  String get budgetDuplicateNameLabel => 'New budget name';

  @override
  String budgetDuplicateSameDates(String dates) {
    return 'Same dates: $dates. To carry on after it ends, use Start new budget period instead.';
  }

  @override
  String get budgetStartTodayInstead => 'Start it today instead';

  @override
  String budgetUnderAtClose(String amount) {
    return '$amount under at the close';
  }

  @override
  String budgetOverAtClose(String amount) {
    return '$amount over at the close';
  }

  @override
  String get budgetAverageADay => 'Average a day';

  @override
  String get budgetNotLinked => 'Not linked';

  @override
  String get budgetTodaysSafe => 'Today’s Safe Spending';

  @override
  String budgetRan(String dates) {
    return 'Ran $dates.';
  }

  @override
  String budgetStartsIn(String when, String range) {
    return 'Starts $when. Runs $range.';
  }

  @override
  String budgetOverIts(String days) {
    return 'over its $days';
  }

  @override
  String budgetNextWithSetAsides(
    String next,
    String amount,
    String owner,
    String name,
  ) {
    return '$next: $amount, with $owner set-asides and unpaid bills.';
  }

  @override
  String budgetNextWithBills(
    String next,
    String amount,
    String owner,
    String name,
  ) {
    return '$next: $amount, with $owner unpaid bills.';
  }

  @override
  String get budgetStartsTodayUnless =>
      'Starts today unless you pick another day.';

  @override
  String get budgetYouPickStart => 'You pick when it starts.';

  @override
  String budgetFreeFrom(String amount, String date) {
    return '$amount free to spend from $date';
  }

  @override
  String budgetTodayFollows(String name, String day) {
    return 'Today follows $name from $day.';
  }

  @override
  String budgetStartsOn(String name, String day) {
    return '$name starts $day.';
  }

  @override
  String budgetStaysUntilEnds(String active, String name, String day) {
    return '$active stays active until it ends. Today follows $name from $day.';
  }

  @override
  String budgetStaysActive(String active) {
    return '$active stays your active budget.';
  }

  @override
  String budgetBillOnDate(String title, String date) {
    return '$title $date';
  }

  @override
  String budgetNotLinkedSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills, not set aside',
      one: '$count bill, not set aside',
    );
    return '$_temp0';
  }

  @override
  String budgetFirstDaySub(String date) {
    return 'on $date, if nothing changes before then';
  }

  @override
  String budgetClosedTrackOver(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return 'Of $budget: spent $spent, then $left over when $name closed';
  }

  @override
  String budgetClosedTrackLeft(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return 'Of $budget: spent $spent, then $left left when $name closed';
  }

  @override
  String budgetNotStartedTrack(
    String budget,
    String date,
    String bills,
    String kept,
    String savings,
    String free,
  ) {
    return 'Of $budget, from $date: bills due $bills, kept aside $kept, savings goal $savings, then $free free to spend, drawn dashed because it has not started';
  }

  @override
  String get budgetForecastNotRunning =>
      'The forecast starts once the budget is running.';

  @override
  String budgetStartsDay(String date) {
    return 'Starts $date';
  }

  @override
  String budgetEndedDay(String date) {
    return 'Ended $date';
  }

  @override
  String get budgetArchivedLabel => 'Archived';

  @override
  String get budgetCantWorkOut => 'Can’t be worked out';

  @override
  String get budgetSomeCant => 'Some figures can’t be worked out';

  @override
  String get budgetTryingAgain => 'Trying again…';

  @override
  String budgetTriedAt(String time) {
    return 'Tried again at $time. Still can’t be worked out.';
  }

  @override
  String budgetCantWorkOutWhy(String owner, String name) {
    return 'Bills due, Free to spend and Today’s Safe Spending need $owner figures, and they couldn’t be read. The rest is what was recorded.';
  }

  @override
  String budgetRanFromTo(String start, String end) {
    return 'Ran $start to $end';
  }

  @override
  String budgetRunsFromTo(String start, String end) {
    return 'Runs $start to $end';
  }

  @override
  String budgetFromTo(String start, String end) {
    return '$start to $end';
  }

  @override
  String budgetExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '$count expense',
    );
    return '$_temp0';
  }

  @override
  String get budgetNothingSetAside => 'Nothing is set aside from it.';

  @override
  String budgetExpensesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its $count expenses are kept and nothing is set aside from it.',
      one: 'Its $count expense is kept and nothing is set aside from it.',
    );
    return '$_temp0';
  }

  @override
  String get budgetUnarchiveToRecord =>
      'Unarchive it to record expenses again.';

  @override
  String get budgetReportsKeepsIt => 'Reports keeps it under Earlier budgets.';

  @override
  String budgetUnarchiveName(String name) {
    return 'Unarchive $name';
  }

  @override
  String budgetSeeInReports(String name) {
    return 'See $name in Reports';
  }

  @override
  String budgetTrackOver(String budget, String spent, String left) {
    return 'Of $budget: spent $spent, then $left over';
  }

  @override
  String budgetTrackLeft(String budget, String spent, String left) {
    return 'Of $budget: spent $spent, then $left left';
  }

  @override
  String budgetUnknownTrack(
    String budget,
    String spent,
    String kept,
    String savings,
  ) {
    return 'Of $budget: spent $spent, kept aside $kept, savings goal $savings. Bills due and free to spend can’t be worked out';
  }

  @override
  String get budgetFormNewTitle => 'New budget';

  @override
  String get budgetFormNextTitle => 'Next period';

  @override
  String get budgetFormName => 'Name';

  @override
  String get budgetFormNameHint => 'e.g. Personal, Trip, Wedding';

  @override
  String get budgetFormTotal => 'Total amount';

  @override
  String get budgetFormDaily => 'Amount a day';

  @override
  String get budgetFormByDay => 'Work it out from a daily amount';

  @override
  String get budgetFormByTotal => 'Enter the total instead';

  @override
  String get budgetFormSavedAsTotal => 'Saved as the budget amount';

  @override
  String get budgetFormDates => 'Dates';

  @override
  String get budgetFormStarts => 'Starts';

  @override
  String get budgetFormEnds => 'Ends';

  @override
  String get budgetFormTo => 'to';

  @override
  String get budgetFormSetAsideHint =>
      'Both optional. Set aside first, so they aren’t in the daily amount.';

  @override
  String get budgetFormLook => 'Look and notes';

  @override
  String get budgetFormLookHint =>
      'Optional. Helps you tell budgets apart in lists.';

  @override
  String get budgetFormNotes => 'Notes';

  @override
  String get budgetFormNotesHint => 'Anything to remember about this budget';

  @override
  String get budgetFormCreate => 'Create budget';

  @override
  String get budgetFormSave => 'Save changes';

  @override
  String budgetFormDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days, the first and last included',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String budgetFormDaysLike(String days, String name) {
    return '$days, like $name';
  }

  @override
  String budgetFormRestartedSame(int count, String name, String passed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'From today, as long as $name: $count days. Its next dates, $passed, have passed.',
    );
    return '$_temp0';
  }

  @override
  String budgetFormRestartedMonth(String name, String passed) {
    return 'From today, a month, like $name. Its next dates, $passed, have passed.';
  }

  @override
  String budgetFormCopiedFrom(String name) {
    return 'Copied from $name: the amount, currency, set-asides and look. The dates carry on from its end.';
  }

  @override
  String budgetFormCopiedFromToday(String name) {
    return 'Copied from $name: the amount, currency, set-asides and look. The dates start today.';
  }

  @override
  String budgetFormIconName(String name) {
    return '$name icon';
  }

  @override
  String budgetFormColourName(String name) {
    return '$name colour';
  }

  @override
  String get budgetFormANote => 'a note';

  @override
  String get budgetFormLookNothing => 'No icon, colour or note';

  @override
  String budgetFormSameAs(String name, String what) {
    return 'Same as $name: $what';
  }

  @override
  String get budgetFormRegionLabel => 'What this budget gives';

  @override
  String get budgetFormKickerAfter => 'Today’s Safe Spending after saving';

  @override
  String get budgetFormKickerFirstDay => 'Its first day’s Safe Spending';

  @override
  String get budgetFormTodayWord => 'today';

  @override
  String budgetFormFigureToday(String amount) {
    return '$amount today';
  }

  @override
  String get budgetFormLeftToday => 'Left today';

  @override
  String budgetFormAbout(String amount) {
    return 'About $amount';
  }

  @override
  String budgetFormWas(String amount) {
    return 'was $amount';
  }

  @override
  String get budgetFormWaitAmount =>
      'Add the amount to see what this budget gives a day.';

  @override
  String get budgetFormWaitDates => 'Pick an end after the start to see it.';

  @override
  String get budgetFormWaitCurrency => 'Shown once the currency can be saved.';

  @override
  String get budgetFormCantWorkOut =>
      'Today’s Safe Spending can’t be worked out for this budget right now.';

  @override
  String get budgetFormBillsUnavailable =>
      'Bills couldn’t be read, so none are set aside here yet.';

  @override
  String budgetFormFreeOver(String amount, String days) {
    return '$amount free to spend over $days';
  }

  @override
  String budgetFormDraftTrack(String track, String days) {
    return '$track, over $days, one mark a day';
  }

  @override
  String get budgetFormArchived =>
      'Archived, so it has no Today’s Safe Spending. Unarchive it to record expenses again.';

  @override
  String budgetFormEnded(String date) {
    return 'Ended $date, so it has no Today’s Safe Spending.';
  }

  @override
  String budgetFormNotLinkedOne(String bill, String date) {
    return '$bill, due $date, isn’t set aside by any budget. Link it in Plan → Bills if this budget should pay it.';
  }

  @override
  String budgetFormNotLinkedMany(String bills) {
    return '$bills fall in its dates. No budget sets them aside yet, so they aren’t taken from this amount.';
  }

  @override
  String get budgetFormStartsTodayActive =>
      'Starts today, so it becomes your active budget.';

  @override
  String get budgetFormRunsTodayActive =>
      'Runs today, so it becomes your active budget.';

  @override
  String get budgetFormNoneRunsActive =>
      'No budget runs today, so it becomes your active budget.';

  @override
  String budgetFormStaysForNow(String day, String active) {
    return 'Starts $day, so $active stays your active budget for now.';
  }

  @override
  String budgetFormStaysThisBudget(String day, String active) {
    return 'Starts $day, so $active stays your active budget. You can make this budget active then.';
  }

  @override
  String budgetFormStaysMakeActive(String day, String active, String name) {
    return 'Starts $day, so $active stays your active budget. You can make $name active then.';
  }

  @override
  String get budgetFormCurrencyLocked => 'Currency can’t change';

  @override
  String get budgetFormRelabelTitle => 'Expenses keep their amounts';

  @override
  String get budgetFormBillsLeftOut => 'Some bills left out';

  @override
  String get budgetFormNotTodayTitle => 'This budget won’t run today';

  @override
  String get budgetFormNotTodayBody =>
      'It’s your active budget, so Home will have no Today’s Safe Spending until a budget runs today.';

  @override
  String get budgetFormExcludedBody =>
      'They stay in this budget but won’t count toward Spent, Left in this budget or Today’s Safe Spending.';

  @override
  String budgetFormDateSpoken(String label, String date) {
    return '$label $date. Change';
  }

  @override
  String budgetFormDateSpokenError(String label, String date, String error) {
    return '$label $date. $error Change';
  }

  @override
  String get budgetFormDiscardChanges => 'Discard changes?';

  @override
  String get budgetFormDiscardNew => 'Discard this budget?';

  @override
  String get budgetFormChangesNotSaved => 'Your changes haven\'t been saved.';

  @override
  String get budgetFormEntryNotSaved => 'What you entered hasn\'t been saved.';

  @override
  String budgetFormRelabelAll(String currency) {
    return 'The expenses in this budget keep their amounts and will be counted in $currency. Nothing is converted.';
  }

  @override
  String budgetFormRelabel(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The $count expenses in this budget keep their amounts and will be counted in $currency. Nothing is converted.',
      one:
          'The $count expense in this budget keep their amounts and will be counted in $currency. Nothing is converted.',
    );
    return '$_temp0';
  }

  @override
  String budgetFormChangeCurrencyTitle(String currency) {
    return 'Change currency to $currency?';
  }

  @override
  String budgetFormChangeCurrencyMessage(
    String relabel,
    String example,
    String after,
    String from,
    String currency,
  ) {
    return '$relabel An expense of $example will read $after. To keep these amounts in $from, start a new budget in $currency instead.';
  }

  @override
  String get budgetFormChangeCurrency => 'Change currency';

  @override
  String budgetFormKeepCurrency(String currency) {
    return 'Keep $currency';
  }

  @override
  String budgetFormSumDaily(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount a day × $count days',
      one: '$amount a day × $count day',
    );
    return '$_temp0';
  }

  @override
  String budgetFormSumKept(String amount) {
    return '$amount kept aside';
  }

  @override
  String budgetFormSumSavings(String amount) {
    return '$amount savings';
  }

  @override
  String budgetFormOutsideDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses fall outside these dates',
      one: '$count expense falls outside these dates',
    );
    return '$_temp0';
  }

  @override
  String budgetFormSetAsideAll(String total, String of) {
    return 'Together these set aside $total of $of, so nothing will be free to spend.';
  }

  @override
  String budgetFormBillsOtherCurrency(int count, String codes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count linked bills are in $codes and won\'t be counted until you update them.',
      one:
          '$count linked bill is in $codes and won\'t be counted until you update it.',
    );
    return '$_temp0';
  }

  @override
  String get budgetFormStartDateHelp => 'Budget start date';

  @override
  String get budgetFormEndDateHelp => 'Budget end date';

  @override
  String budgetFormKeepCurrencyToSave(String currency) {
    return 'Keep this budget in $currency to save.';
  }

  @override
  String get budgetFormCreatedActive => 'Budget created and made active';

  @override
  String get budgetFormUpdated => 'Budget updated';

  @override
  String get budgetFormCreated => 'Budget created';

  @override
  String get budgetFormSaveFailed => 'Couldn\'t save your changes. Try again.';

  @override
  String get budgetFormCreateFailed =>
      'Couldn\'t create the budget. Try again.';

  @override
  String budgetFormActivateFailed(String name) {
    return 'Couldn\'t make $name active. Try again from its details.';
  }

  @override
  String get budgetFormOpenFailed => 'Couldn\'t open this budget';

  @override
  String get budgetFormStartBudget => 'Start budget';

  @override
  String budgetFormStartNamed(String name) {
    return 'Start $name';
  }

  @override
  String get budgetFormCurrencySheet => 'The currency of this budget';

  @override
  String get budgetFormNothingFree => 'Nothing free to spend';

  @override
  String get budgetNewChangeAmount => 'Change amount or set-asides';

  @override
  String get budgetNewBillsSetAside => 'Bills set aside';

  @override
  String get budgetNewUnavailable =>
      'Couldn’t work out the new period. Try again in a moment.';

  @override
  String budgetNewAskStarts(String name, String date) {
    return '$name starts $date. When does the new period start?';
  }

  @override
  String budgetNewAskEnded(String name, String date) {
    return '$name ended $date. When does the new period start?';
  }

  @override
  String budgetNewAskRuns(String name, String date) {
    return '$name runs until $date. When does the new period start?';
  }

  @override
  String budgetNewAfter(String name, String date) {
    return 'After $name, $date';
  }

  @override
  String budgetNewToday(String date) {
    return 'Today, $date';
  }

  @override
  String budgetNewFromDayAfter(String date, String name) {
    return 'From $date, the day after $name';
  }

  @override
  String budgetNewAsPlanned(String date) {
    return 'On $date, as planned';
  }

  @override
  String budgetNewKeepsLast(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name keeps its last $count days.',
      one: '$name keeps its last day.',
    );
    return '$_temp0';
  }

  @override
  String budgetNewEndsEarly(String name, String date, String next) {
    return '$name ends $date. Anything you add today goes to $next.';
  }

  @override
  String budgetNewEndsEarlyLeft(
    String name,
    String date,
    String left,
    String next,
  ) {
    return '$name ends $date with $left left. Anything you add today goes to $next.';
  }

  @override
  String budgetNewEndsEarlyOver(
    String name,
    String date,
    String left,
    String next,
  ) {
    return '$name ends $date with $left over. Anything you add today goes to $next.';
  }

  @override
  String budgetNewCoversSince(String name) {
    return 'It covers the days since $name ended.';
  }

  @override
  String budgetNewRuns(String start, String end) {
    return 'It runs $start – $end.';
  }

  @override
  String budgetNewNothingChanges(String date) {
    return 'Nothing changes. It starts $date.';
  }

  @override
  String budgetNewDayAfterEnded(String name) {
    return 'The day after $name ended.';
  }

  @override
  String budgetNewSetUpFor(String name, String date) {
    return 'Set up $name for $date';
  }

  @override
  String budgetNewStartToday(String name) {
    return 'Start $name today';
  }

  @override
  String budgetNewKeep(String date) {
    return 'Keep $date';
  }

  @override
  String budgetNewMonthAfter(String name) {
    return 'the month after $name';
  }

  @override
  String budgetNewSameSetAsides(String name) {
    return 'same set-asides as $name';
  }

  @override
  String budgetNewSameAs(String name) {
    return 'same as $name';
  }

  @override
  String budgetNewSpan(String start, String end) {
    return '$start – $end';
  }

  @override
  String budgetNewOnDay(String date) {
    return 'on $date';
  }

  @override
  String budgetNewFigureSpoken(String label, String figure, String when) {
    return '$label $figure $when';
  }

  @override
  String budgetNewSetUp(String name, String date) {
    return '$name is set up for $date.';
  }

  @override
  String get budgetTargetAboveZero => 'Enter an amount above zero.';

  @override
  String budgetTargetBelowMax(String max) {
    return 'Budget amount must be less than $max.';
  }

  @override
  String get budgetTargetZeroOrMore => 'Enter an amount of zero or more.';

  @override
  String budgetTargetNotAboveBudget(String amount) {
    return 'Can\'t be more than the budget amount, $amount.';
  }

  @override
  String get budgetTargetSaved => 'Today\'s Safe Spending updated.';

  @override
  String budgetTargetSavedToday(String today) {
    return 'Today\'s Safe Spending updated. Today $today.';
  }

  @override
  String budgetTargetSavedTomorrow(String today, String tomorrow) {
    return 'Today\'s Safe Spending updated. Today $today, from tomorrow about $tomorrow.';
  }

  @override
  String get budgetTargetNoChange => 'No change';

  @override
  String budgetTargetUpADay(String amount) {
    return '+$amount a day';
  }

  @override
  String budgetTargetDownADay(String amount) {
    return '−$amount a day';
  }

  @override
  String budgetTargetMoreFromTomorrow(String amount) {
    return '$amount more a day from tomorrow';
  }

  @override
  String budgetTargetLessFromTomorrow(String amount) {
    return '$amount less a day from tomorrow';
  }

  @override
  String get budgetTargetSavingsHelp =>
      'Money you want left unspent at the end';

  @override
  String get budgetTargetKeptHelp =>
      'Money in this budget you don\'t want counted';

  @override
  String get budgetTargetAmount => 'Budget amount';

  @override
  String budgetTargetWas(String amount) {
    return 'Was $amount';
  }

  @override
  String get budgetTargetEndDate => 'End date';

  @override
  String budgetTargetEndWas(String date, String was) {
    return '$date, was $was';
  }

  @override
  String budgetTargetEndMoreDays(String date) {
    return '$date · More days lower today\'s amount';
  }

  @override
  String get budgetTargetSaveFailed => 'Couldn\'t save the change';

  @override
  String get budgetTargetNumbersKept =>
      'Your numbers are still here. Try again.';

  @override
  String get budgetTargetApplying => 'Applying…';

  @override
  String get budgetTargetTitle => 'Change Today\'s Safe Spending';

  @override
  String get budgetTargetOverBudgetTail => ', Over budget';

  @override
  String budgetTargetRowSame(String label, String amount) {
    return '$label: $amount, unchanged';
  }

  @override
  String budgetTargetRowChange(String label, String from, String to) {
    return '$label: from $from to $to';
  }

  @override
  String budgetTargetRowChangeOver(String label, String from, String to) {
    return '$label: from $from to $to, Over budget';
  }

  @override
  String get budgetTargetFromTomorrow => 'From tomorrow';

  @override
  String get budgetTargetADay => 'A day';

  @override
  String get budgetIconPersonal => 'Personal';

  @override
  String get budgetIconFamily => 'Family';

  @override
  String get budgetIconVacation => 'Vacation';

  @override
  String get budgetIconWedding => 'Wedding';

  @override
  String get budgetIconBusiness => 'Business';

  @override
  String get budgetIconTravel => 'Travel';

  @override
  String get budgetIconHome => 'Home';

  @override
  String get budgetColourPlum => 'Plum';

  @override
  String get budgetColourBerry => 'Berry';

  @override
  String get budgetColourBrown => 'Brown';

  @override
  String get budgetColourMoss => 'Moss';

  @override
  String get budgetColourPetrol => 'Petrol';

  @override
  String get budgetColourSlate => 'Slate';

  @override
  String get budgetLastDay => 'Last day';

  @override
  String budgetDaysMoreEach(String amount) {
    return '+$amount each';
  }

  @override
  String budgetDaysLessEach(String amount) {
    return '−$amount each';
  }

  @override
  String budgetDaysMoreEachSpoken(String amount) {
    return '$amount more each day';
  }

  @override
  String budgetDaysLessEachSpoken(String amount) {
    return '$amount less each day';
  }

  @override
  String budgetDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '$count day left',
    );
    return '$_temp0';
  }

  @override
  String budgetAlreadyRunning(String name, String dates) {
    return '$name is already running, $dates.';
  }

  @override
  String budgetCarriesOn(String name, String dates) {
    return '$name carries on from it, $dates.';
  }

  @override
  String budgetOpenNamed(String name) {
    return 'Open $name';
  }

  @override
  String budgetOverOf(String amount, String total) {
    return '$amount over $total';
  }

  @override
  String budgetLeftOf(String amount, String total) {
    return '$amount left of $total';
  }

  @override
  String get budgetCarryOnHint =>
      'Start a new budget period to carry on with the same amount and set-asides.';

  @override
  String budgetEndedOn(String name, String date) {
    return '$name ended $date';
  }

  @override
  String get budgetNoSafeUntilRuns =>
      'Today shows no Today\'s Safe Spending until a budget runs today.';

  @override
  String get budgetRowToSpend => 'to spend';

  @override
  String get budgetRowOver => 'over';

  @override
  String get budgetRowLeft => 'left';

  @override
  String budgetRowToSpendSpoken(String amount) {
    return '$amount to spend';
  }

  @override
  String budgetRowOverSpoken(String amount) {
    return '$amount over';
  }

  @override
  String budgetRowLeftSpoken(String amount) {
    return '$amount left';
  }

  @override
  String get budgetActive => 'Active';

  @override
  String get budgetActiveNotStarted => 'Active, not started';

  @override
  String get budgetActiveEnded => 'Active, ended';

  @override
  String get budgetActiveArchived => 'Active, archived';

  @override
  String budgetRowMeta(String dates, String when) {
    return '$dates, $when';
  }

  @override
  String get budgetListStillOnDevice =>
      'They\'re still on this device. Try again in a moment.';

  @override
  String get budgetLoading => 'Loading budgets';

  @override
  String get budgetListLoadFailed => 'Couldn\'t load your budgets';

  @override
  String get budgetListEmptyTitle => 'No budgets yet';

  @override
  String get budgetListEmptyMessage =>
      'A budget has its own amount and dates. Create one to start tracking your spending.';

  @override
  String get budgetListRunningToday => 'Running today';

  @override
  String get budgetListStartingLater => 'Starting later';

  @override
  String get budgetListEnded => 'Ended';

  @override
  String get budgetCreateNewSpoken => 'Create a new budget';

  @override
  String budgetListArchivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Archived budgets ($count)',
    );
    return '$_temp0';
  }

  @override
  String budgetListShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show all $count',
    );
    return '$_temp0';
  }

  @override
  String budgetStartMonthFrom(String month, String name) {
    return 'Start $month from $name';
  }

  @override
  String get budgetSwitchTitle => 'Switch budget';

  @override
  String get budgetSwitchSubtitle =>
      'Today and Spending follow the active budget.';

  @override
  String get budgetManage => 'Manage';

  @override
  String get budgetSelectorFailedSpoken =>
      'Couldn\'t load your budget. Tap to try again';

  @override
  String get budgetChoose => 'Choose a budget';

  @override
  String budgetSelectorSpoken(String name, String dates) {
    return 'Active budget $name, $dates. Tap to switch budget';
  }

  @override
  String get budgetSelectorFailed => 'Couldn\'t load your budget';

  @override
  String get budgetTapToRetry => 'Tap to try again';

  @override
  String get budgetNoneSelected => 'No active budget selected';

  @override
  String get budgetArchiveInstead => 'Archive instead';

  @override
  String get budgetArchiveWhy => 'Archive keeps every expense and has Undo.';

  @override
  String budgetDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String budgetDeleteTitleExpenses(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $name and its $count expenses?',
      one: 'Delete $name and its $count expense?',
    );
    return '$_temp0';
  }

  @override
  String get budgetDeleteRangeTo => ' to ';

  @override
  String budgetDeleteSpent(String amount, String dates) {
    return '$amount spent from $dates. Reports lose this period. This can\'t be undone.';
  }

  @override
  String get budgetTabLoadFailedMessage =>
      'Your budgets and expenses are still on this device. Try again in a moment.';

  @override
  String get budgetTabEmptyTitle => 'Create your first budget';

  @override
  String get budgetTabEmptyMessage =>
      'A budget works out Today\'s Safe Spending and keeps every expense in context.';

  @override
  String get budgetPickerEmpty => 'You have no budgets yet.';

  @override
  String get budgetNotStarted => 'Not started';

  @override
  String get budgetDetailsTooltip => 'Budget details';

  @override
  String budgetMoneyMapTitle(String amount) {
    return 'Where the $amount is';
  }

  @override
  String get budgetUndoRefused =>
      'You’ve added expenses to it. Delete the budget from Plan if you need to.';

  @override
  String budgetCurrencyLocked(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count purchases in this budget are on Pay later tabs in $currency. Move them to another $currency budget or take them off their tab first.',
      one:
          '$count purchase in this budget is on a Pay later tab in $currency. Move it to another $currency budget or take it off its tab first.',
    );
    return '$_temp0';
  }

  @override
  String get budgetNameEmpty => 'Budget name cannot be empty.';

  @override
  String get budgetAmountNotPositive =>
      'Budget amount must be greater than zero.';

  @override
  String get budgetEndBeforeStart => 'End date must be after the start date.';

  @override
  String get budgetSetAsideNegative => 'This can\'t be negative.';

  @override
  String get budgetSetAsideTooBig =>
      'This can\'t be more than the budget amount.';

  @override
  String onboardingDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String onboardingRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String onboardingRangeFromToday(String end) {
    return 'Today to $end';
  }

  @override
  String onboardingRangeFromTodayInSentence(String end) {
    return 'today to $end';
  }

  @override
  String onboardingEndValue(String date, String days) {
    return '$date, $days';
  }

  @override
  String get onboardingADay => 'a day';

  @override
  String get onboardingInTotal => 'in total';

  @override
  String get onboardingLeftToday => 'left today';

  @override
  String onboardingADayFrom(String date) {
    return 'a day from $date';
  }

  @override
  String onboardingFigureADay(String amount) {
    return '$amount a day';
  }

  @override
  String onboardingFigureInTotal(String amount) {
    return '$amount in total';
  }

  @override
  String onboardingFigureLeftToday(String amount) {
    return '$amount left today';
  }

  @override
  String onboardingFigureADayFrom(String amount, String date) {
    return '$amount a day from $date';
  }

  @override
  String onboardingSentence(String text) {
    return '$text.';
  }

  @override
  String onboardingSpokenParts(String first, String second, String third) {
    return '$first. $second. $third';
  }

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingProgressLabel => 'Setting up your budget';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Step $step of $count';
  }

  @override
  String onboardingStepShort(int step, int count) {
    return '$step of $count';
  }

  @override
  String get onboardingWelcomeHeadline => 'See what you can spend today.';

  @override
  String get onboardingWelcomeDescription =>
      'Monivo splits your budget evenly across its days. What you don’t spend moves on to the days after.';

  @override
  String get onboardingWelcomePrivate =>
      'No account needed. It all stays on this phone.';

  @override
  String get onboardingWelcomeSampleLabel => 'Today’s share of a sample budget';

  @override
  String onboardingWelcomeImage(String total, String days, String daily) {
    return 'Say you have $total for $days, drawn as a tangerine cut into days. Today’s share is taken out and drawn as today’s bar: $total divided by $days is $daily, all of it left today.';
  }

  @override
  String onboardingWelcomeSum(String total, String days) {
    return 'Say you have $total for $days.';
  }

  @override
  String get onboardingPlayAgain => 'Play again';

  @override
  String get onboardingSetUpMyBudget => 'Set up my budget';

  @override
  String get onboardingRestoring => 'Restoring…';

  @override
  String get onboardingRestoreFromBackup => 'Restore from backup';

  @override
  String get onboardingAmountHeading => 'How much is your budget?';

  @override
  String get onboardingAmountModeGroup => 'The amount is';

  @override
  String get onboardingAmountInTotal => 'In total';

  @override
  String get onboardingAmountADay => 'A day';

  @override
  String get onboardingNoAmount => 'No amount yet';

  @override
  String get onboardingAmountHintTotal =>
      'Type the whole amount for the budget.';

  @override
  String get onboardingAmountHintDay => 'Type what you can spend each day.';

  @override
  String get onboardingAmountHintFix =>
      'Fix the amount above to see what’s left today.';

  @override
  String get onboardingAmountBarEmpty =>
      'Home’s bar, empty until there is an amount.';

  @override
  String onboardingAmountBarDrawn(String bar) {
    return '$bar, drawn as Home will show it.';
  }

  @override
  String get onboardingAmountChooseNext => 'You choose the days next.';

  @override
  String get onboardingAmountChangeNext => 'You can change the days next.';

  @override
  String onboardingAmountFallbackCurrency(String symbol) {
    return 'Showing Indian rupees. Tap $symbol to pick yours.';
  }

  @override
  String get onboardingAmountOnePoint => 'One decimal point only';

  @override
  String get onboardingAmountTwelveDigits => '12 digits at most';

  @override
  String get onboardingAmountDigitsOnly => 'Digits only';

  @override
  String onboardingAmountDecimalsAtMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count decimals at most',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAmountHoldHint =>
      'Hold delete to clear the whole amount.';

  @override
  String onboardingAmountCurrencyKey(String name) {
    return 'Currency: $name. Change';
  }

  @override
  String onboardingAmountTooSmall(String minor) {
    return 'That’s less than $minor a day. Enter a larger amount.';
  }

  @override
  String get onboardingCurrency => 'Currency';

  @override
  String onboardingAmountSubByDayPast(
    String typed,
    String start,
    String total,
    String left,
  ) {
    return '$typed a day from $start makes $total, spread over the $left left.';
  }

  @override
  String onboardingAmountSubPast(String total, String left, String end) {
    return '$total over the $left left, to $end.';
  }

  @override
  String onboardingAmountSubTotal(String total, String days, String range) {
    return '$total for $days, $range.';
  }

  @override
  String onboardingAmountSubTotalByDay(
    String total,
    String days,
    String range,
  ) {
    return '$total in total for $days, $range.';
  }

  @override
  String get onboardingDatesHeading => 'When does it end?';

  @override
  String get onboardingDatesMovedBoth =>
      'Start and end moved a day at midnight.';

  @override
  String get onboardingDatesMovedStart => 'Start moved a day at midnight.';

  @override
  String get onboardingDatesSetAmountFirst =>
      'Go back and set an amount first.';

  @override
  String onboardingDatesByDayPast(
    String per,
    String days,
    String left,
    String daily,
  ) {
    return '$per a day for $days. With $left left, that’s $daily a day from today.';
  }

  @override
  String onboardingDatesByDay(String per, String days) {
    return '$per a day for $days';
  }

  @override
  String onboardingDatesSpreadFrom(String total, String days, String start) {
    return '$total spread over $days from $start';
  }

  @override
  String onboardingDatesSpreadLeft(String total, String left) {
    return '$total spread over the $left left, today included';
  }

  @override
  String onboardingDatesSpread(String total, String days) {
    return '$total spread over $days, today included';
  }

  @override
  String get onboardingDatesOnlyToday =>
      'Only today is left, so all of it is today’s.';

  @override
  String onboardingDatesOnlyLeft(String left, int count) {
    return 'Only $left of $count are left.';
  }

  @override
  String onboardingDatesSpeechTotal(String figure, String range) {
    return '$figure in total. $range.';
  }

  @override
  String onboardingDatesSpeechDay(String figure, String range) {
    return '$figure a day. $range.';
  }

  @override
  String onboardingEndOfMonth(String month) {
    return 'End of $month';
  }

  @override
  String onboardingWeeksExactly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks exactly',
      one: '$count week exactly',
    );
    return '$_temp0';
  }

  @override
  String onboardingWeeksAndDays(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks and $days',
      one: '$count week and $days',
    );
    return '$_temp0';
  }

  @override
  String get onboardingStartsToday => 'Starts today';

  @override
  String get onboardingStartsTomorrow => 'Starts tomorrow';

  @override
  String get onboardingStarts => 'Starts';

  @override
  String get onboardingStartedYesterday => 'Started yesterday';

  @override
  String get onboardingStarted => 'Started';

  @override
  String onboardingStartLineRelative(String lead, String date) {
    return '$lead, $date';
  }

  @override
  String onboardingStartLine(String lead, String date) {
    return '$lead $date';
  }

  @override
  String onboardingChangeStart(String lead, String date) {
    return 'Change the start date, $lead $date';
  }

  @override
  String get onboardingDayEarlier => 'A day earlier';

  @override
  String get onboardingDayLater => 'A day later';

  @override
  String get onboardingEndsLabel => 'Pick an end, or drag the line';

  @override
  String get onboardingEndAMonth => 'A month';

  @override
  String get onboardingEndThreeMonths => 'Three months';

  @override
  String get onboardingEndDayBeforePayday => 'Day before payday';

  @override
  String get onboardingChangePayday => 'Change payday';

  @override
  String get onboardingSetPayday => 'Set payday';

  @override
  String get onboardingSetPaydayLabel => 'Day before payday, set your payday';

  @override
  String get onboardingOpensSheet => 'Opens a sheet';

  @override
  String onboardingEndMeta(String date, String days) {
    return '$date · $days';
  }

  @override
  String get onboardingEndDate => 'End date';

  @override
  String get onboardingPaidOnLastWorkingDay => 'Paid on the last working day';

  @override
  String onboardingPaidOn(String ordinal) {
    return 'Paid on the $ordinal';
  }

  @override
  String get onboardingPaydaySubtitle =>
      'Which day does your pay usually arrive? The budget ends the day before.';

  @override
  String get onboardingPayDay => 'Pay day';

  @override
  String get onboardingLastWorkingDay => 'Last working day';

  @override
  String onboardingEndOn(String date) {
    return 'End on $date';
  }

  @override
  String onboardingPaydayLengthFigure(String days, String figure, String word) {
    return '$days, $figure $word';
  }

  @override
  String onboardingPaydaySkippedAfterStart(
    String payday,
    String end,
    String length,
  ) {
    return '$payday is the day after the start, too soon for a budget, so it runs to the payday after: ends $end, $length.';
  }

  @override
  String onboardingPaydaySkippedTomorrow(
    String payday,
    String end,
    String length,
  ) {
    return '$payday is tomorrow, too soon for a budget, so it runs to the payday after: ends $end, $length.';
  }

  @override
  String onboardingPaydaySkippedIn(
    String payday,
    String away,
    String end,
    String length,
  ) {
    return '$payday is in $away, too soon for a budget, so it runs to the payday after: ends $end, $length.';
  }

  @override
  String onboardingPaydayNext(String payday, String end, String length) {
    return 'Next payday $payday. Ends $end, $length.';
  }

  @override
  String onboardingPaydayNextLastWorking(
    String payday,
    String month,
    String end,
    String length,
  ) {
    return 'Next payday $payday, the last working day of $month. Ends $end, $length. Holidays aren’t known, so check it.';
  }

  @override
  String get onboardingStartDateTitle => 'Start date';

  @override
  String get onboardingStartDateSubtitle =>
      'Pick the first day. The end moves with it.';

  @override
  String onboardingStartOn(String date) {
    return 'Start on $date';
  }

  @override
  String get onboardingCalendarToday => 'today';

  @override
  String get onboardingCalendarStart => 'start';

  @override
  String get onboardingCalendarEnd => 'end';

  @override
  String get onboardingCalendarNotAvailable => 'not available';

  @override
  String get onboardingReadyHeading => 'Check your budget, then create it';

  @override
  String get onboardingReadyAmount => 'Amount';

  @override
  String get onboardingReadyDays => 'Days';

  @override
  String get onboardingReadyName => 'Name';

  @override
  String get onboardingCreateBudget => 'Create budget';

  @override
  String get onboardingReadyNoAmountLine =>
      'Add an amount to see today’s figure.';

  @override
  String get onboardingReadyAmountReason =>
      'Add an amount first: tap Amount to add one.';

  @override
  String get onboardingReadyDaysReason =>
      'A budget needs at least 2 days: tap Days to change them.';

  @override
  String onboardingReadyFixedNotStarted(String date) {
    return 'From $date, fixed each day until midnight';
  }

  @override
  String onboardingReadyHeroToday(String amount) {
    return 'Today’s Safe Spending: $amount today';
  }

  @override
  String onboardingReadyAmountByDay(String day, String total) {
    return '$day a day, $total in total';
  }

  @override
  String onboardingReadyDaysLeft(int left, int count) {
    return '$left of $count days left';
  }

  @override
  String onboardingReadyDaysWords(String count, String start, String end) {
    return '$count, $start to $end';
  }

  @override
  String onboardingReadyCurrencyWords(String name, String code) {
    return '$name ($code)';
  }

  @override
  String onboardingReadyCreatedNotStarted(
    String name,
    String amount,
    String date,
  ) {
    return '$name created. $amount a day from $date.';
  }

  @override
  String onboardingReadyCreated(String name, String amount) {
    return '$name created. Today’s Safe Spending is $amount.';
  }

  @override
  String onboardingReadyRowLabel(String term, String value) {
    return '$term: $value. Change';
  }

  @override
  String onboardingReadyNameHint(String name) {
    return 'If you leave it empty, it’s called “$name”.';
  }

  @override
  String get onboardingCompleteDetails => 'Please complete all budget details';

  @override
  String get onboardingCreateFailed =>
      'Couldn\'t create your budget. Try again.';

  @override
  String get onboardingRestoreFinishFailed =>
      'Backup restored, but couldn\'t finish setting up. Try again.';

  @override
  String get onboardingEndTooSoon =>
      'The end has to be at least a day after the start.';

  @override
  String get onboardingYearLongest => 'A year is the longest.';

  @override
  String get onboardingAlreadyOver =>
      'These dates are already over. Pick an end from today on.';

  @override
  String get onboardingStartOutOfRange =>
      'Pick a start from a month ago to a year ahead.';

  @override
  String get onboardingShortestNote => '2 days is the shortest.';

  @override
  String get onboardingBeforeTodayNote => 'It can’t end before today.';

  @override
  String get lockHeading => 'Monivo is locked';

  @override
  String get lockWithFingerprint =>
      'Unlock with your fingerprint to see today’s amount.';

  @override
  String get lockWithFace => 'Unlock with your face to see today’s amount.';

  @override
  String get lockWithBiometrics =>
      'Unlock with your fingerprint or face to see today’s amount.';

  @override
  String get lockWithPasscode =>
      'Unlock with your passcode to see today’s amount.';

  @override
  String get lockWithScreenLock =>
      'Unlock with your phone’s screen lock (PIN, pattern or password) to see today’s amount.';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockNotUnlocked => 'Not unlocked. Tap Unlock to try again.';

  @override
  String get lockNoScreenLock =>
      'This phone has no screen lock or fingerprint set up, so Monivo can\'t confirm it\'s you. Set up a screen lock in your phone\'s settings, then tap Unlock.';

  @override
  String get lockLockedOut =>
      'Too many attempts. Unlock your phone with its PIN or password, then tap Unlock.';

  @override
  String get lockCheckFailed =>
      'Couldn\'t confirm it\'s you. Tap Unlock to try again.';

  @override
  String get navMain => 'Main';

  @override
  String get navDragHint => 'Drag along the dock to switch';

  @override
  String get navAddExpense => 'Add expense';

  @override
  String get coreLoading => 'Loading';

  @override
  String get coreLoadingHome => 'Loading Home';

  @override
  String get coreLoadingExpenses => 'Loading expenses';

  @override
  String get coreSaved => 'Saved';

  @override
  String get coreClearAmount => 'Clear amount';

  @override
  String get coreDecimalPoint => 'Decimal point';

  @override
  String get coreDeleteDigit => 'Delete digit';

  @override
  String get coreDeleteHold => 'Delete (hold to clear)';

  @override
  String get coreUndone => 'Undone';

  @override
  String coreAboutThing(String title) {
    return 'About $title';
  }

  @override
  String get coreInfoWhat => 'What is this?';

  @override
  String get coreInfoHow => 'How is it calculated?';

  @override
  String get coreInfoExample => 'Example';

  @override
  String get coreInfoGoodToKnow => 'Good to know';

  @override
  String get coreNotificationsOn =>
      'Notifications are on. Reminders will arrive.';

  @override
  String get coreNotificationsBlocked => 'Notifications are blocked for Monivo';

  @override
  String get coreRemindersNeedOn =>
      'Reminders won\'t arrive until notifications are on.';

  @override
  String get coreRemindersNeedAllow =>
      'Reminders won\'t arrive until you allow notifications.';

  @override
  String get coreOpenNotificationSettings => 'Open notification settings';

  @override
  String get coreAllowNotifications => 'Allow notifications';

  @override
  String get coreSetUpScreenLock => 'Set up screen lock';

  @override
  String get coreOpenSettings => 'Open Settings';

  @override
  String get corePasscodeHint =>
      'Turn on a passcode in Settings, Face ID & Passcode.';

  @override
  String get coreCurrencyDollars => 'dollars';

  @override
  String get coreCurrencyEuros => 'euros';

  @override
  String get coreCurrencyPounds => 'pounds';

  @override
  String get coreCurrencyYen => 'yen';

  @override
  String get coreCurrencyRupees => 'rupees';

  @override
  String get coreCurrencyYenName => 'Yen';

  @override
  String get termsRemainingBudget => 'Remaining budget';

  @override
  String get termsNotStarted => 'Not started';

  @override
  String get termsMakeActive => 'Make active';

  @override
  String get validationAmountEmpty => 'Enter an amount.';

  @override
  String get validationAmountInvalid => 'Enter a valid number.';

  @override
  String get validationAmountNotPositive =>
      'Enter an amount greater than zero.';

  @override
  String validationAmountTooLarge(String max) {
    return 'Enter an amount less than $max.';
  }

  @override
  String validationTooManyDecimals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Use up to $count decimal places.',
      one: 'Use up to $count decimal place.',
    );
    return '$_temp0';
  }

  @override
  String validationNoDecimals(String currency) {
    return '$currency has no decimals.';
  }

  @override
  String validationPastedWhole(String currency, String figure) {
    return '$currency has no decimals, so it’s $figure.';
  }

  @override
  String get validationPastedNothing => 'No amount in that text.';

  @override
  String get validationPastedTooMany => 'Copy just the amount.';

  @override
  String validationPastedOtherCurrency(String name, String own) {
    return 'That’s in $name. Type it in $own.';
  }

  @override
  String validationPastedOtherCurrencyOr(String name, String own) {
    return 'That’s in $name. Type it in $own, or';
  }

  @override
  String get validationConvertIt => 'convert it';

  @override
  String validationConvertItLabel(String digits, String name) {
    return 'Convert $digits $name';
  }

  @override
  String get validationBudgetNameEmpty => 'Give your budget a name.';

  @override
  String get validationBillNameEmpty => 'Give the bill a name.';

  @override
  String validationNameTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Keep the name under $max characters.',
    );
    return '$_temp0';
  }

  @override
  String validationNoteTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Keep the note under $max characters.',
    );
    return '$_temp0';
  }

  @override
  String get validationEndBeforeStart =>
      'The end date must be after the start date.';

  @override
  String get validationCategoryMissing => 'Choose a category.';

  @override
  String get validationDateMissing => 'Choose a date.';

  @override
  String get validationDateInFuture => 'The date can\'t be in the future.';

  @override
  String homeListAnd(String items, String last) {
    return '$items and $last';
  }

  @override
  String homeRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String homeRangeStatus(String range, String status) {
    return '$range, $status';
  }

  @override
  String get homeWhenTomorrow => 'tomorrow';

  @override
  String homeInNDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
    );
    return '$_temp0';
  }

  @override
  String get homeCreateFailed => 'Couldn’t create the budget. Try again.';

  @override
  String get homeStartFailed => 'Couldn’t start the budget. Try again.';

  @override
  String get homeUndoFailed => 'Couldn’t undo that. Try again.';

  @override
  String get homeRunningToday => 'Running today';

  @override
  String get homeOwnAmount => 'Its own amount';

  @override
  String get homeADay => 'a day';

  @override
  String homeRunningSpoken(String name, String amount, String action) {
    return '$name runs today: $amount safe today. $action.';
  }

  @override
  String homeRunningSpokenStatus(
    String name,
    String amount,
    String status,
    String action,
  ) {
    return '$name runs today: $amount safe today, $status. $action.';
  }

  @override
  String get homeMakeItActive => 'Make it your active budget';

  @override
  String get homeNoBudget => 'No budget yet';

  @override
  String get homeNoneActive => 'No active budget';

  @override
  String homeNoneActiveSpoken(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No active budget. $names run today. Switch budget',
      one: 'No active budget. $names runs today. Switch budget',
    );
    return '$_temp0';
  }

  @override
  String get homeWouldBeKicker => 'Today’s Safe Spending would be';

  @override
  String get homeEnterAmount =>
      'Enter an amount to see Today’s Safe Spending here.';

  @override
  String get homeWorkedOutFrom =>
      'Worked out from what you have and the days until your next pay.';

  @override
  String get homeHowMuch => 'How much do you have until your next pay?';

  @override
  String get homeAmountHint => 'Money you have now';

  @override
  String get homeAddMoneyFirst => 'Add the money you have first';

  @override
  String get homeTooMuch => 'That’s more than Monivo can hold';

  @override
  String get homeNextPay => 'Next pay arrives';

  @override
  String get homePaydaySetsEnd =>
      'The budget starts today and ends the day before your pay.';

  @override
  String get homePickDate => 'Pick a date';

  @override
  String get homeWhenPaid => 'When does your next pay arrive?';

  @override
  String get homeStartBudget => 'Start budget';

  @override
  String get homeMoreOptions => 'More options';

  @override
  String get homeRestore => 'Restore from a backup';

  @override
  String get homeRestoreFailed => 'Couldn’t restore that backup.';

  @override
  String get homeUseOne => 'Or use a budget you have';

  @override
  String homeOverDays(int count, String total, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$total over $count days, today to $end. Bills, money kept aside and a savings goal can be added next.',
      one:
          '$total over $count day, today to $end. Bills, money kept aside and a savings goal can be added next.',
    );
    return '$_temp0';
  }

  @override
  String homeLessBills(int count, String total, String bills, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$total less $bills of bills, over $count days, today to $end.',
      one: '$total less $bills of bills, over $count day, today to $end.',
    );
    return '$_temp0';
  }

  @override
  String homeFromArchived(String name) {
    return 'From $name, now archived.';
  }

  @override
  String homeArchivedBillsMove(String bills) {
    return 'Its unpaid bills move to the new budget: $bills.';
  }

  @override
  String homeNotLinkedNotSetAside(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names aren’t linked, so they aren’t set aside.',
      one: '$names isn’t linked, so it isn’t set aside.',
    );
    return '$_temp0';
  }

  @override
  String homeWouldBe(String figure) {
    return 'Today’s Safe Spending would be $figure, fixed until midnight.';
  }

  @override
  String homeBudgetStarted(String name) {
    return '$name budget started.';
  }

  @override
  String homeStartsFrom(String date) {
    return 'From $date, if nothing changes. Not for today.';
  }

  @override
  String homeFirstDaySpoken(
    String name,
    String date,
    String when,
    String figure,
  ) {
    return 'Not started. $name starts $date, $when. Its first day’s Safe Spending: $figure, if nothing changes. Not for today. Show how it’s worked out.';
  }

  @override
  String get homeFreeToSpendLower => 'free to spend';

  @override
  String get homeNoneRunsToday => 'No budget runs today.';

  @override
  String homeNotCounted(String date, String name) {
    return 'What you spend before $date isn’t counted in $name.';
  }

  @override
  String get homeStartTodayTitle => 'Start it today instead?';

  @override
  String homeStartTodayWhy(int count, String daily) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'From today it runs $count days, at about $daily a day. Spending from today would count in it.',
      one:
          'From today it runs $count day, at about $daily a day. Spending from today would count in it.',
    );
    return '$_temp0';
  }

  @override
  String get homeSeeWhatChanges => 'See what changes';

  @override
  String homeStartTodaySheet(String name) {
    return 'Start $name today?';
  }

  @override
  String get homeAsPlanned => 'As planned';

  @override
  String get homeFromToday => 'From today';

  @override
  String homeAbout(String amount) {
    return 'about $amount';
  }

  @override
  String homeCountsFromToday(String name) {
    return 'What you spend from today counts in $name. The amount stays the same, over more days.';
  }

  @override
  String homeStartNamedToday(String name) {
    return 'Start $name today';
  }

  @override
  String homeKeepStart(String date) {
    return 'Keep $date';
  }

  @override
  String homeStartsToday(String name) {
    return '$name starts today.';
  }

  @override
  String homeStartsOn(String name, String date) {
    return '$name starts $date';
  }

  @override
  String homeADayFromThen(String figure) {
    return '$figure a day from then, if nothing changes. Not for today.';
  }

  @override
  String homeRunsToday(String name, String figure) {
    return '$name runs today: $figure safe today.';
  }

  @override
  String homeRunsStarting(String name, String start, String end, String when) {
    return '$name runs $start to $end, starting $when.';
  }

  @override
  String homeEndedOn(String name, String date) {
    return '$name ended $date';
  }

  @override
  String homeEndedLeft(String left) {
    return '$left left';
  }

  @override
  String homeEndedLeftMet(String left) {
    return '$left left, savings goal met';
  }

  @override
  String homeEndedOver(String over) {
    return '$over over';
  }

  @override
  String homeEndedSpoken(String title, String result) {
    return '$title, $result. Show how it went.';
  }

  @override
  String homeHowItWent(String name) {
    return 'How $name went';
  }

  @override
  String get homeSpent => 'Spent';

  @override
  String get homeStillThere => 'Still there';

  @override
  String get homeMet => 'Met';

  @override
  String get homeNotSpent => 'Not spent';

  @override
  String get homeOver => 'Over';

  @override
  String get homeOverWhy => 'Kept aside and the savings goal were spent too';

  @override
  String homeReadyToStart(String name) {
    return '$name is ready to start';
  }

  @override
  String homeSameAgain(String ended) {
    return '$ended again, from the day after it ended. One tap starts it, with Undo.';
  }

  @override
  String homeSameAgainOver(String ended, String over) {
    return '$ended ran $over over. This is $ended again; change the amount first if you need to.';
  }

  @override
  String get homeDates => 'Dates';

  @override
  String get homeBillsSetAside => 'Bills set aside';

  @override
  String get homeKeptAndSavings => 'Kept aside, savings goal';

  @override
  String homeWouldStart(String name, String figure) {
    return '$name would start at $figure a day.';
  }

  @override
  String homeWouldStartBills(int count, String name, String figure) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name would start at $figure a day, with its $count bills set aside.',
      one: '$name would start at $figure a day, with its bill set aside.',
    );
    return '$_temp0';
  }

  @override
  String homeBillsFirst(int count, String names, String sum, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names ($sum) are due in $month, so they’re set aside first.',
      one: '$names ($sum) is due in $month, so it’s set aside first.',
    );
    return '$_temp0';
  }

  @override
  String homeTabCounted(String tab, String date) {
    return '$tab settles up $date and is already counted.';
  }

  @override
  String homeStart(String name) {
    return 'Start $name';
  }

  @override
  String homeStartAsItIs(String name) {
    return 'Start $name as it is';
  }

  @override
  String homeStarting(String name) {
    return 'Starting $name…';
  }

  @override
  String get homeChangeFirst => 'Change something first';

  @override
  String get homeChangeAmountFirst => 'Change the amount first';

  @override
  String homeStarted(String name) {
    return '$name started.';
  }

  @override
  String homeNextLineSemantics(String name, String start, String end) {
    return '$name’s line, $start to $end.';
  }

  @override
  String get homeStartNewPeriod => 'Start new budget period';

  @override
  String get homeReasonBillsUnavailable =>
      'Bills couldn\'t be loaded, so they aren\'t included. Today\'s amount may be too high.';

  @override
  String homeReasonOverBudget(String amount) {
    return 'You\'ve spent $amount more than this budget\'s amount.';
  }

  @override
  String homeReasonOvercommitted(String amount) {
    return 'Bills and money set aside are $amount more than what\'s left in this budget.';
  }

  @override
  String homeReasonOverToday(String amount) {
    return 'You\'ve spent $amount more than today\'s safe amount. Tomorrow\'s amount will be lower.';
  }

  @override
  String get homeReasonNothingFreeAfter =>
      'Nothing is free to spend after bills and money set aside.';

  @override
  String get homeReasonNothingLeft =>
      'Nothing is left to spend in this budget.';

  @override
  String homeReasonReduced(String amount) {
    return 'Today\'s amount is $amount lower because of bills and money set aside.';
  }

  @override
  String homeAtRiskShort(String average, String short) {
    return 'At your average so far ($average a day, not counting bill payments or today), this budget would end about $short short.';
  }

  @override
  String homeAtRiskKeptAndSavings(String average, String amount) {
    return 'At your average so far ($average a day, not counting bill payments or today), you\'d use about $amount of the money kept aside and your savings goal.';
  }

  @override
  String homeAtRiskSavings(String average, String amount) {
    return 'At your average so far ($average a day, not counting bill payments or today), you\'d use about $amount of your savings goal.';
  }

  @override
  String homeAtRiskKept(String average, String amount) {
    return 'At your average so far ($average a day, not counting bill payments or today), you\'d use about $amount of the money kept aside.';
  }

  @override
  String homeLessThanUnitAfter(String unit) {
    return 'Less than $unit a day is left after bills and money set aside.';
  }

  @override
  String homeLessThanUnit(String unit) {
    return 'Less than $unit a day is left in this budget.';
  }

  @override
  String homeBillPaymentsToday(String amount) {
    return 'Bill payments today ($amount) are already counted in your bills and don\'t use today\'s amount.';
  }

  @override
  String homeUnlinkedBills(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count upcoming bills ($total) aren\'t linked to a budget, so nothing is set aside for them.',
      one:
          '$count upcoming bill ($total) isn\'t linked to a budget, so nothing is set aside for it.',
    );
    return '$_temp0';
  }

  @override
  String homeCurrencyExcluded(int count, String codes, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count linked bills in $codes aren\'t included because this budget uses $currency.',
      one:
          '$count linked bill in $codes isn\'t included because this budget uses $currency.',
    );
    return '$_temp0';
  }

  @override
  String homeHeroSemanticsLeft(
    String amount,
    String status,
    String budget,
    String date,
    String spent,
    String left,
  ) {
    return 'Today\'s Safe Spending, $amount. $status. $budget, until $date. Spent today $spent, left today $left.';
  }

  @override
  String homeHeroSemanticsOver(
    String amount,
    String status,
    String budget,
    String date,
    String spent,
    String over,
  ) {
    return 'Today\'s Safe Spending, $amount. $status. $budget, until $date. Spent today $spent, over today $over.';
  }

  @override
  String homeTodayUsed(String percent) {
    return '$percent% of today\'s amount used';
  }

  @override
  String homeDayOfPeriod(String day, String total) {
    return 'Day $day of $total';
  }

  @override
  String homeDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
    );
    return '$_temp0';
  }

  @override
  String homeDaysLeftInclToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left, incl. today',
    );
    return '$_temp0';
  }

  @override
  String homeAmountOverTotal(String amount, String total) {
    return '$amount over $total';
  }

  @override
  String homeAmountLeftOfTotal(String amount, String total) {
    return '$amount left of $total';
  }

  @override
  String homeOverSpread(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'That\'s about $amount less on each of the next $count days.',
      one: 'That\'s about $amount less on each of the next $count day.',
    );
    return '$_temp0';
  }

  @override
  String homeTomorrowPreview(String amount) {
    return 'Spend nothing more today and tomorrow\'s amount is about $amount.';
  }

  @override
  String get homeBillsNotLoaded => 'Bills couldn\'t be loaded';

  @override
  String homePartBills(String amount) {
    return '$amount in bills';
  }

  @override
  String homePartKept(String amount) {
    return '$amount kept aside';
  }

  @override
  String homePartSavings(String amount) {
    return 'a $amount savings goal';
  }

  @override
  String get homeNothingSetAside => 'Nothing is set aside from this budget';

  @override
  String homeAfterParts(String parts) {
    return 'After $parts';
  }

  @override
  String homeUntilAfter(String date, String after) {
    return 'Until $date, $after';
  }

  @override
  String get homeReadyAfterFirst =>
      'Ready after your first expense in this budget.';

  @override
  String homeNeedsFirstAndDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Needs your first expense and $count more days.',
      one: 'Needs your first expense and $count more day.',
    );
    return '$_temp0';
  }

  @override
  String get homeReadyTomorrow => 'Ready tomorrow.';

  @override
  String homeReadyInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ready in $count more days.',
    );
    return '$_temp0';
  }

  @override
  String homeAmountShort(String amount) {
    return '$amount short';
  }

  @override
  String get homeBillsNotIncluded => 'Bills not included';

  @override
  String get homeBillsOtherCurrency => 'Bills in another currency';

  @override
  String get homePrimingTitleMorning =>
      'Get Today\'s Safe Spending each morning';

  @override
  String get homePrimingTitle => 'Get reminders from Monivo';

  @override
  String homePrimingMessageMorning(String time) {
    return 'Monivo sends it at $time and reminds you before bills are due. Allow notifications to get them.';
  }

  @override
  String get homePrimingMessage =>
      'Monivo reminds you before bills are due. Allow notifications to get them.';

  @override
  String get homePrimingAllow => 'Allow notifications';

  @override
  String get homePaceEven => 'Right on an even pace so far';

  @override
  String homePaceMore(String gap) {
    return 'About $gap more than an even pace by today';
  }

  @override
  String homePaceLess(String gap) {
    return 'About $gap less than an even pace by today';
  }

  @override
  String homePaceSemantics(
    String caption,
    String spent,
    String day,
    String total,
    String planned,
  ) {
    return 'Spending pace. $caption. Spent $spent by day $day of $total; an even pace would be $planned by today.';
  }

  @override
  String get homePaceTitle => 'Spending pace';

  @override
  String get homePaceEvenKey => 'Even pace';

  @override
  String lineSpentPiece(String amount) {
    return 'spent $amount';
  }

  @override
  String lineThisExpense(String amount) {
    return 'this expense $amount';
  }

  @override
  String lineAmountLeft(String amount) {
    return '$amount left';
  }

  @override
  String lineDrawnToScale(String safe) {
    return 'Today’s $safe drawn to scale';
  }

  @override
  String lineDrawnToScaleRow(String safe) {
    return 'Today’s $safe drawn to scale as the platform at the start of the line';
  }

  @override
  String lineNothingSpentYet(String head) {
    return '$head, nothing spent yet';
  }

  @override
  String lineThenOver(String amount) {
    return 'then $amount over, past the end of today’s amount';
  }

  @override
  String get linePastEnd => 'past the end of today’s amount';

  @override
  String lineThenDaysDaily(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Then $count days to $date, one mark per day',
      one: 'Then $count day to $date, one mark per day',
    );
    return '$_temp0';
  }

  @override
  String lineThenDaysWeekly(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Then $count days to $date, one mark per week',
      one: 'Then $count day to $date, one mark per week',
    );
    return '$_temp0';
  }

  @override
  String get lineTomorrowTakesAll => 'tomorrow takes all of the overspend';

  @override
  String lineSharedByAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'the overspend is shared by all $count of them',
    );
    return '$_temp0';
  }

  @override
  String get lineLastDayOfPeriod => 'Today is the last day of the period';

  @override
  String lineStripCompressed(int count, String over, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$over over today cut into $count pieces of about $each, one for each day after today, shortened to fit, not to scale',
      one:
          '$over over today cut into $count piece of about $each, one for each day after today, shortened to fit, not to scale',
    );
    return '$_temp0';
  }

  @override
  String lineStripScaled(int count, String over, String each, String magnify) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$over over today cut into $count pieces of about $each, one for each day after today, drawn at $magnify times the platform’s scale',
      one:
          '$over over today cut into $count piece of about $each, one for each day after today, drawn at $magnify times the platform’s scale',
    );
    return '$_temp0';
  }

  @override
  String get lineListboxLabel => 'Today’s expenses on the platform';

  @override
  String lineStopBillPart(String title, String amount) {
    return '$title $amount, set aside';
  }

  @override
  String lineStopNotLinkedPart(String title, String amount) {
    return '$title $amount, not set aside';
  }

  @override
  String lineStopTabPart(String title) {
    return '$title settle-up, already counted';
  }

  @override
  String lineStopTabList(String owner, String name) {
    return '$owner settle-up, already counted';
  }

  @override
  String get lineEndOfPeriod => 'end of the period';

  @override
  String lineListAndOxford(String items, String last) {
    return '$items, and $last';
  }

  @override
  String lineStopEndSemantics(String date) {
    return '$date, end of the period. Open details';
  }

  @override
  String lineStopEndWithSemantics(String date, String stops) {
    return '$date, end of the period: $stops. Open details';
  }

  @override
  String lineStopSemantics(String date, String stops) {
    return '$date: $stops. Open details';
  }

  @override
  String get closeSavingsMet => 'Savings goal met';

  @override
  String closeSavingsShort(String amount) {
    return 'Savings goal $amount short';
  }

  @override
  String closeClosedUnder(String name, String amount) {
    return '$name closed $amount under';
  }

  @override
  String closeRanOver(String name, String amount) {
    return '$name ran $amount over';
  }

  @override
  String get closeResultSavingsMet => 'savings goal met';

  @override
  String closeResultSavingsShort(String amount) {
    return 'savings goal $amount short';
  }

  @override
  String closeResultUnder(String amount) {
    return 'closed $amount under';
  }

  @override
  String closeResultOver(String amount) {
    return 'ran $amount over';
  }

  @override
  String closeRow(String name, String result) {
    return '$name: $result';
  }

  @override
  String closeRowSub(String date) {
    return 'Ended $date. Here until midnight, then in Reports.';
  }

  @override
  String closeRowSpoken(String name, String date, String result) {
    return '$name ended $date: $result. See how it went';
  }

  @override
  String get closeSeeDays => 'See day by day';

  @override
  String get closeLeftAtClose => 'left at the close';

  @override
  String get closeMoreNotSpent => 'more not spent';

  @override
  String get closeKeptAside => 'kept aside';

  @override
  String get closeSavingsGoal => 'savings goal';

  @override
  String get closeSpent => 'spent';

  @override
  String closeUnpaid(int count, String names, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names ($sum) weren’t marked paid, so they count as left.',
      one: '$names ($sum) wasn’t marked paid, so it counts as left.',
    );
    return '$_temp0';
  }

  @override
  String closeUnpaidOwed(int count, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They’re still owed, so $next sets them aside.',
      one: 'It’s still owed, so $next sets it aside.',
    );
    return '$_temp0';
  }

  @override
  String closeBillsInSpent(String amount) {
    return '$amount of it bills set aside';
  }

  @override
  String get closeSavingsSpentToo => 'The savings goal was spent too';

  @override
  String get closeKeptSpentToo => 'Kept aside was spent too';

  @override
  String closeBarWhole(String name, String amount) {
    return '$name’s $amount drawn to scale';
  }

  @override
  String closeBarOver(String whole, String over) {
    return '$whole: all of it spent, then $over over past the end';
  }

  @override
  String closeBarParts(String whole, String parts) {
    return '$whole: $parts';
  }

  @override
  String closeMoreNotSpentAmount(String amount) {
    return '$amount more not spent';
  }

  @override
  String closeNotSpentAmount(String amount) {
    return '$amount not spent';
  }

  @override
  String closeGoalByEnd(String goal) {
    return 'the $goal savings goal by the end';
  }

  @override
  String closeGoalPartByEnd(String part, String goal) {
    return '$part of the $goal savings goal by the end';
  }

  @override
  String closeMonthGoalShort(String name, String goal, String spent) {
    return '$name’s $goal savings goal, enlarged: $spent of it spent';
  }

  @override
  String closeMonthLeftByStop(String amount) {
    return '$amount of it left by the stop';
  }

  @override
  String closeMonthWhatLeft(String name) {
    return 'What $name left, enlarged';
  }

  @override
  String closeMonthThenGoal(String goal) {
    return 'then the $goal savings goal by the stop';
  }

  @override
  String closeDayUnder(String day, String amount) {
    return '$day closed $amount under';
  }

  @override
  String closeDayOver(String day, String amount) {
    return '$day closed $amount over';
  }

  @override
  String closeYesterdayUnder(String amount) {
    return 'Yesterday closed $amount under';
  }

  @override
  String closeYesterdayOver(String amount) {
    return 'Yesterday closed $amount over';
  }

  @override
  String get closeTodaySame => 'So today is the same.';

  @override
  String closeTodayMore(String amount) {
    return 'So today is $amount more.';
  }

  @override
  String closeTodayLess(String amount) {
    return 'So today is $amount less.';
  }

  @override
  String closeSince(String date) {
    return 'Since you last looked, $date';
  }

  @override
  String closeSpentOf(String spent, String target) {
    return '$spent of $target';
  }

  @override
  String closeQuietDay(String weekday, String day) {
    return '$weekday $day';
  }

  @override
  String closeQuietDayMonth(String weekday, String day, String month) {
    return '$weekday $day $month';
  }

  @override
  String closeQuietSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing recorded, so each closed with nothing spent.',
      one: 'Nothing recorded, so it closed with nothing spent.',
    );
    return '$_temp0';
  }

  @override
  String get closeAddForgotten => 'Add an expense from those days';

  @override
  String get closeGoesNote => 'These go once you record today’s first expense.';

  @override
  String get closeReviewDone =>
      'Today closes itself at midnight. Your first look tomorrow shows how it ended.';

  @override
  String get reviewLoadFailedTitle => 'Couldn’t load today';

  @override
  String get reviewLoadFailedMessage =>
      'Your budget and expenses are still on this device. Try again in a moment.';

  @override
  String get reviewNoneTitle => 'No budget is running today';

  @override
  String get reviewNoneMessage =>
      'The review follows the active budget while it runs.';

  @override
  String get reviewTitle => 'Today, reviewed';

  @override
  String reviewDateTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String reviewOverShared(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Today\'s $amount over comes out of the next $count days, so each gets a little less.',
      one:
          'Today\'s $amount over comes out of the next $count day, so each gets a little less.',
    );
    return '$_temp0';
  }

  @override
  String reviewLeftShared(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Today\'s $amount is shared by the next $count days, so each gets a little more.',
      one:
          'Today\'s $amount is shared by the next $count day, so each gets a little more.',
    );
    return '$_temp0';
  }

  @override
  String reviewToday(String amount) {
    return 'Today $amount';
  }

  @override
  String reviewAbout(String amount) {
    return 'About $amount';
  }

  @override
  String get reviewOutlinedEnd => 'the outlined end';

  @override
  String get reviewForgotTitle => 'Anything you forgot?';

  @override
  String get reviewAddFromToday => 'Add an expense from today';

  @override
  String get reviewNothingSpent => 'Nothing spent today.';

  @override
  String reviewBarOver(String spent, String over, String today) {
    return 'Today: $spent spent, $over over $today';
  }

  @override
  String reviewBarLeft(String spent, String left, String today) {
    return 'Today: $spent spent, $left left of $today';
  }

  @override
  String reviewFigureOver(String amount) {
    return '$amount over';
  }

  @override
  String reviewFigureLeft(String amount) {
    return '$amount left';
  }

  @override
  String reviewTomorrowMore(String amount, String change) {
    return 'Tomorrow about $amount, $change more than today';
  }

  @override
  String reviewTomorrowLess(String amount, String change) {
    return 'Tomorrow about $amount, $change less than today';
  }

  @override
  String get reviewTomorrowTitle => 'Tomorrow, if nothing more is spent today';

  @override
  String get insightWorthKnowing => 'Worth knowing';

  @override
  String get insightNoBudget =>
      'Set a budget amount to unlock spending insights for this period.';

  @override
  String insightGeneral(String spent, String total) {
    return 'You\'ve spent $spent of your $total budget.';
  }

  @override
  String insightBudgetOver(String name, String amount) {
    return '$name: you\'ve spent $amount over Today\'s Safe Spending.';
  }

  @override
  String insightBudgetNear(String name, String percent, String left) {
    return '$name is at $percent% of Today\'s Safe Spending ($left left today).';
  }

  @override
  String insightBudgetWeeklyOver(String name, String amount) {
    return '$name: this week\'s spending is $amount over its weekly share of the budget.';
  }

  @override
  String insightBudgetProgress(
    int count,
    String name,
    String percent,
    String total,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name has used $percent% of its $total budget with $count days remaining.',
      one:
          '$name has used $percent% of its $total budget with $count day remaining.',
    );
    return '$_temp0';
  }

  @override
  String insightOverBudget(String amount) {
    return 'You\'ve spent $amount more than this budget\'s total amount. There is no safe amount left to spend for the rest of this period.';
  }

  @override
  String insightProgress(int count, String percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You\'ve used $percent% of this budget with $count days left in its period.',
      one:
          'You\'ve used $percent% of this budget with $count day left in its period.',
    );
    return '$_temp0';
  }

  @override
  String insightForecastShort(String average, String amount) {
    return 'At your recent pace of about $average a day, this budget may end its period $amount short.';
  }

  @override
  String insightForecastShortProtected(String average, String amount) {
    return 'At your recent pace of about $average a day, this budget may end its period $amount short of what it needs for bills and money set aside.';
  }

  @override
  String insightForecastOk(String average, String amount) {
    return 'At your recent pace of about $average a day, this budget should end its period with about $amount free to spend.';
  }

  @override
  String insightForecastOkProtected(String average, String amount) {
    return 'At your recent pace of about $average a day, this budget should end its period with about $amount free to spend after bills and money set aside.';
  }

  @override
  String get insightWithin => 'You\'re within this budget. Keep it up!';

  @override
  String get linkBillsLoadBudgetFailed =>
      'Couldn\'t load this budget. Try again.';

  @override
  String get linkBillsLoadFailed => 'Couldn\'t load your bills. Try again.';

  @override
  String get linkBillsAllSetAside =>
      'Every upcoming bill is already set aside.';

  @override
  String linkBillsLinked(int count, String budget) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Linked $count bills to $budget.',
      one: 'Linked $count bill to $budget.',
    );
    return '$_temp0';
  }

  @override
  String get linkBillsFailed => 'Couldn\'t link the bills. Try again.';

  @override
  String linkBillsDue(String date, String amount) {
    return 'Due $date · $amount';
  }

  @override
  String linkBillsTitle(String budget) {
    return 'Link bills to $budget';
  }

  @override
  String get linkBillsSubtitle =>
      'Linked bills are set aside from this budget until they\'re paid.';

  @override
  String linkBillsOtherCurrency(String currency, String budgetCurrency) {
    return 'In $currency · this budget uses $budgetCurrency';
  }

  @override
  String get linkBillsSelect => 'Select bills to link';

  @override
  String linkBillsLinkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Link $count bills',
      one: 'Link $count bill',
    );
    return '$_temp0';
  }

  @override
  String activityAndList(String list, String last) {
    return '$list and $last';
  }

  @override
  String activityOrList(String list, String last) {
    return '$list or $last';
  }

  @override
  String get activitySearch => 'Search expenses';

  @override
  String get activitySearchHint => 'Name, category, #tag or amount';

  @override
  String get activityCloseSearch => 'Close search';

  @override
  String get activitySortAndFilter => 'Sort and filter';

  @override
  String activitySortAndFilterOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sort and filter, $count on',
    );
    return '$_temp0';
  }

  @override
  String get activityFilterByCategory => 'Filter by category';

  @override
  String get activityActiveFilters => 'Active filters';

  @override
  String get activityAll => 'All';

  @override
  String get activityFilter => 'Filter';

  @override
  String get activityMoreOptions => 'More options';

  @override
  String activityRemoveFilter(String name) {
    return 'Remove filter: $name';
  }

  @override
  String get activityFiltersSet => 'Filters set in Sort and filter';

  @override
  String get activityKindExpenses => 'Expenses';

  @override
  String get activityKindPayLater => 'Pay later';

  @override
  String get activityKindBudgets => 'Budgets';

  @override
  String get activityThisWeek => 'This week';

  @override
  String get activityLastWeek => 'Last week';

  @override
  String get activityThisMonth => 'This month';

  @override
  String get activityLastMonth => 'Last month';

  @override
  String get activityThisYear => 'This year';

  @override
  String get activityEarlier => 'Earlier';

  @override
  String get spendingByDay => 'By day';

  @override
  String get spendingByCategory => 'By category';

  @override
  String activitySince(String date) {
    return 'Since $date';
  }

  @override
  String activityUpTo(String value) {
    return 'Up to $value';
  }

  @override
  String activityOrMore(String amount) {
    return '$amount or more';
  }

  @override
  String activityFromDate(String date) {
    return 'From $date';
  }

  @override
  String activityToDate(String date) {
    return 'To $date';
  }

  @override
  String activityMin(String amount) {
    return 'Min $amount';
  }

  @override
  String activityMax(String amount) {
    return 'Max $amount';
  }

  @override
  String get activityWithReceipt => 'With a receipt';

  @override
  String get activityHasReceipt => 'Has receipt';

  @override
  String activityChipCount(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label, $count expenses',
      one: '$label, $count expense',
    );
    return '$_temp0';
  }

  @override
  String activityStatusLabel(String count, String sort) {
    return '$count. $sort';
  }

  @override
  String activityExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '$count expense',
    );
    return '$_temp0';
  }

  @override
  String activityCountShownOf(int total, int shown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown of $total expenses',
      one: '$shown of $total expense',
    );
    return '$_temp0';
  }

  @override
  String activityCountShownOfAmount(int total, int shown, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown of $total expenses, $amount',
      one: '$shown of $total expense, $amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountTagged(int count, String tags) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses tagged $tags',
      one: '$count expense tagged $tags',
    );
    return '$_temp0';
  }

  @override
  String activityCountTaggedAmount(int count, String tags, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses tagged $tags, $amount',
      one: '$count expense tagged $tags, $amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountOf(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses of $amount',
      one: '$count expense of $amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountOfAmount(int count, String amount, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses of $amount, $total in all',
      one: '$count expense of $amount, $total',
    );
    return '$_temp0';
  }

  @override
  String activityCountMatch(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses match “$query”',
      one: '$count expense matches “$query”',
    );
    return '$_temp0';
  }

  @override
  String activityCountMatchAmount(int count, String query, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses match “$query”, $amount',
      one: '$count expense matches “$query”, $amount',
    );
    return '$_temp0';
  }

  @override
  String get activityCountOnly => 'The only expense';

  @override
  String activityCountOnlyAmount(String amount) {
    return 'The only expense, $amount';
  }

  @override
  String activityCountAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count expenses',
    );
    return '$_temp0';
  }

  @override
  String activityCountAllAmount(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count expenses, $amount',
    );
    return '$_temp0';
  }

  @override
  String activitySortEveryDay(String sort) {
    return '$sort, every day together';
  }

  @override
  String get activitySortNewest => 'Newest first';

  @override
  String get activitySortOldest => 'Oldest first';

  @override
  String get activitySortHighest => 'Highest amount';

  @override
  String get activitySortLowest => 'Lowest amount';

  @override
  String get activitySortAToZ => 'A to Z';

  @override
  String get activitySortNewestHint => 'Days newest first';

  @override
  String get activitySortOldestHint => 'Days oldest first';

  @override
  String get activitySortHighestHint => 'One list, largest first';

  @override
  String get activitySortLowestHint => 'One list, smallest first';

  @override
  String get activityShowNone => 'No expenses match';

  @override
  String activityShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count expenses',
      one: 'Show $count expense',
    );
    return '$_temp0';
  }

  @override
  String activitySearchFiltersEmptyTitle(int filters, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      filters,
      locale: localeName,
      other: 'Nothing matches “$query” with these filters',
      one: 'Nothing matches “$query” with this filter',
    );
    return '$_temp0';
  }

  @override
  String activityNothingMatches(String query) {
    return 'Nothing matches “$query”.';
  }

  @override
  String activityNothingMatchesIn(String budget, String query) {
    return 'Nothing in $budget matches “$query”.';
  }

  @override
  String activityMatchWithoutFilter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count match without this filter.',
      one: '$count matches without this filter.',
    );
    return '$_temp0';
  }

  @override
  String activityMatchWithoutFilters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count match without these filters.',
      one: '$count matches without these filters.',
    );
    return '$_temp0';
  }

  @override
  String activityLeadSpent(String amount) {
    return '$amount spent';
  }

  @override
  String activityLeadSpentIn(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount spent in $count days',
      one: '$amount spent in $count day',
    );
    return '$_temp0';
  }

  @override
  String activityNotActive(String budget) {
    return 'Not the active budget. Today follows $budget.';
  }

  @override
  String get activityEachKeepsBudget => 'Each expense keeps its own budget';

  @override
  String activityBudgetShown(String name) {
    return 'Budget shown: $name. Change budget';
  }

  @override
  String activityMenuBudgetShown(String name) {
    return 'Budget shown: $name. Change budgets';
  }

  @override
  String activityMenuBudgetsShown(String names) {
    return 'Budgets shown: $names. Change budgets';
  }

  @override
  String get activityChooseBudgets => 'Choose budgets';

  @override
  String get activityNoActiveBudget => 'No active budget';

  @override
  String activityNowActive(String name) {
    return '$name is now active. Today follows it.';
  }

  @override
  String activityShowingOnly(String name) {
    return 'Showing $name only.';
  }

  @override
  String activityAcross(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Across $count budgets',
    );
    return '$_temp0';
  }

  @override
  String get activitySummary => 'Summary';

  @override
  String activitySummaryCountAverage(int count, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses · $average avg each',
      one: '$count expense · $average avg each',
    );
    return '$_temp0';
  }

  @override
  String get activityBudgetsLoadFailed =>
      'Couldn\'t load your budgets. Try again.';

  @override
  String get activityRefreshFailed =>
      'Couldn\'t refresh expenses. Try again in a moment.';

  @override
  String get activityLoadFailedTitle => 'Couldn\'t load expenses';

  @override
  String get activityLoadFailedMessage =>
      'Your expenses are still on this device. Try again in a moment.';

  @override
  String get activitySelectOneBudget =>
      'Select at least one budget to combine.';

  @override
  String activityDayTitleToday(String date) {
    return 'Today, $date';
  }

  @override
  String activityDayOf(String spent, String target) {
    return '$spent of $target';
  }

  @override
  String activityDayShownOf(String shown, String spent) {
    return '$shown shown of $spent spent';
  }

  @override
  String activityDayLeft(String amount) {
    return '$amount left';
  }

  @override
  String activityDayUnder(String amount) {
    return '$amount under';
  }

  @override
  String activityDayOver(String amount) {
    return '$amount over';
  }

  @override
  String activitySpentAmount(String amount) {
    return 'Spent $amount';
  }

  @override
  String activityItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get activityUncategorised => 'Uncategorised';

  @override
  String activityOnTab(String tab) {
    return 'Pay later, $tab';
  }

  @override
  String get activityAddedWhileLocked => 'Added while locked';

  @override
  String get activityRowLocked => 'added while locked';

  @override
  String get activityInfoAction => 'Expense and budget details';

  @override
  String get activityMoreActions => 'more actions';

  @override
  String activityCategoryAndTime(String category, String time) {
    return '$category, $time';
  }

  @override
  String activityRowBudget(String name) {
    return 'budget $name';
  }

  @override
  String activityRowTag(String tag) {
    return 'tag $tag';
  }

  @override
  String get activityRowReceipt => 'receipt attached';

  @override
  String activityPaidTab(String tab) {
    return 'Paid $tab';
  }

  @override
  String get activityPayLaterPayment => 'Pay later payment';

  @override
  String activityPayLaterPaymentAt(String time) {
    return 'Pay later payment · $time';
  }

  @override
  String get activityNotSpending => 'not spending';

  @override
  String activityPaidTabLabel(String tab, String amount) {
    return 'Paid $tab, $amount, a Pay later payment, not spending';
  }

  @override
  String activityPaidTabLabelAt(String tab, String amount, String time) {
    return 'Paid $tab, $amount, $time, a Pay later payment, not spending';
  }

  @override
  String activityBudgetStarted(String name) {
    return '$name started';
  }

  @override
  String activityBudgetEnded(String name) {
    return '$name ended';
  }

  @override
  String activityBudgetMarkerDetail(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount · $count days',
      one: '$amount · $count day',
    );
    return '$_temp0';
  }

  @override
  String get activityClearFilters => 'Clear filters';

  @override
  String get activityClearSearch => 'Clear search';

  @override
  String get activityNoExpensesTitle => 'No expenses yet';

  @override
  String get activityNoExpensesMessage =>
      'Record what you spend and it will show up here, grouped by day.';

  @override
  String get activityAddFirst => 'Add your first expense';

  @override
  String get activityNothingToShow => 'Nothing to show';

  @override
  String get activityNothingToShowMessage => 'Your expenses will appear here.';

  @override
  String get activityEmptySearch => 'Nothing matches this search';

  @override
  String get activityEmptySearchFilter =>
      'Nothing matches the search and filter';

  @override
  String get activityEmptySearchFilters =>
      'Nothing matches the search and filters';

  @override
  String get activityEmptyFilter => 'Nothing matches this filter';

  @override
  String get activityEmptyFilters => 'Nothing matches these filters';

  @override
  String activityInBudget(String budget) {
    return ' in $budget';
  }

  @override
  String get activityInTheseBudgets => ' in these budgets';

  @override
  String activityHidesSearch(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This search hides all $count expenses$where.',
      one: 'This search hides the only expense$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesSearchFilter(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The search and filter hide all $count expenses$where.',
      one: 'The search and filter hide the only expense$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesSearchFilters(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The search and filters hide all $count expenses$where.',
      one: 'The search and filters hide the only expense$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesFilter(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This filter hides all $count expenses$where.',
      one: 'This filter hides the only expense$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesFilters(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'These filters hide all $count expenses$where.',
      one: 'These filters hide the only expense$where.',
    );
    return '$_temp0';
  }

  @override
  String get activityBudgetsAlone =>
      'Budget starts and ends show only when no other filter or search is on.';

  @override
  String get activityNoBudgetMarkers => 'No budget started or ended.';

  @override
  String get activityWhatNoExpense => 'No expense';

  @override
  String get activityWhatNoBill => 'No bill payment';

  @override
  String activityWhatNoCategoryExpense(String category) {
    return 'No $category expense';
  }

  @override
  String activityWhatNoCategoryBill(String category) {
    return 'No $category bill payment';
  }

  @override
  String activityWhatBetween(String min, String max) {
    return ' between $min and $max';
  }

  @override
  String activityWhatAtLeast(String amount) {
    return ' of $amount or more';
  }

  @override
  String activityWhatAtMost(String amount) {
    return ' of $amount or less';
  }

  @override
  String activityWhatMatching(String query) {
    return ' matching “$query”';
  }

  @override
  String activityWhatTagged(String tags) {
    return ' tagged $tags';
  }

  @override
  String get activityWhatReceipt => ' with a receipt';

  @override
  String get activityWhatPaidLater => ' was paid later';

  @override
  String get activityWhatToday => ' today';

  @override
  String get activityWhatYesterday => ' yesterday';

  @override
  String get activityWhatThisWeek => ' this week';

  @override
  String get activityWhatLastWeek => ' last week';

  @override
  String get activityWhatThisMonth => ' this month';

  @override
  String get activityWhatLastMonth => ' last month';

  @override
  String get activityWhatThisYear => ' this year';

  @override
  String activityWhatOn(String date) {
    return ' on $date';
  }

  @override
  String activityWhatIn(String dates) {
    return ' in $dates';
  }

  @override
  String activityWhatSince(String date) {
    return ' since $date';
  }

  @override
  String activityWhatUpTo(String date) {
    return ' up to $date';
  }

  @override
  String get activityWhatNotBills => ', not counting bill payments';

  @override
  String get activityWhatEnd => '.';

  @override
  String get activityInfoCombinedTitle => 'Combined expenses';

  @override
  String get activityInfoCombinedWhat =>
      'One list showing the expenses of every budget you selected, so you can compare or review them together. Your budgets themselves are not merged: each keeps its own amount, period and Today\'s Safe Spending.';

  @override
  String get activityInfoCombinedHow =>
      'Expenses from the selected budgets are loaded into a single list, grouped by day and sorted the way you choose. The line under the chips counts and totals the expenses shown after search and filters.';

  @override
  String get activityInfoCombinedNotes =>
      '• Every expense still belongs to its original budget. The tag on each row shows which one\n• Tap the info icon on a row to see the expense\'s budget, category, amount, date and time\n• Only budgets that are not archived can be selected\n• Search, filters and sorting work across all selected budgets\n• Open the budget menu under the title to change the budgets or go back to your active budget';

  @override
  String get activityInfoWhat =>
      'Every expense in your active budget. By day puts them one day at a time on the line: each day says what was spent against that day’s amount and whether it ended under or over. By category ranks where the money went. Tap the budget’s name under the title to switch budget or view budgets together.';

  @override
  String get activityInfoHow =>
      'A day’s amount is that day’s Safe Spending: what was free to spend that morning shared over the days left. Under or over is that amount minus what the day spent. With a filter or search on, each day says how much of its spending is shown.';

  @override
  String get activityInfoNotes =>
      '• The category chips and Sort and filter narrow the list; the line under the chips says how many expenses are shown, and Clear filters ends it\n• Highest and lowest amount rank one list across every day\n• Each expense belongs to one budget and counts toward that budget’s Today’s Safe Spending\n• Swipe an expense left to delete it: it asks first, and Undo is offered for 4 seconds after\n• Press and hold an expense to edit, duplicate, move or delete it';

  @override
  String get spendingMixedCurrencies =>
      'These budgets are in different currencies, so their categories can’t be added up together.';

  @override
  String get spendingViewOne => 'View one budget';

  @override
  String get spendingShowsByDay => 'Shows them by day';

  @override
  String get spendingNotOverYet => 'Not over on any day so far';

  @override
  String spendingOverOnDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Over on $count days',
    );
    return '$_temp0';
  }

  @override
  String spendingOverOn(String days) {
    return 'Over on $days';
  }

  @override
  String get spendingDayByDay => 'Day by day';

  @override
  String spendingDayByDayLabel(String summary) {
    return 'Day by day, $summary';
  }

  @override
  String get activityInfoSheetTitle => 'Expense information';

  @override
  String get activityInfoSheetSub => 'This expense belongs to one budget only.';

  @override
  String get activityUnknownBudget => 'Unknown budget';

  @override
  String get activityTime => 'Time';

  @override
  String get activityNotSet => 'Not set';

  @override
  String get activityMenuArchived => 'Archived';

  @override
  String activityMenuDayOf(String day, String total, String date) {
    return 'Day $day of $total, ends $date';
  }

  @override
  String activityMenuStarts(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Starts $date, runs $count days',
      one: 'Starts $date, runs $count day',
    );
    return '$_temp0';
  }

  @override
  String activityMenuEnded(String date) {
    return 'Ended $date';
  }

  @override
  String get activityMenuAbout => 'About budgets and this list';

  @override
  String get activityMenuShownTitle => 'Shown on Spending';

  @override
  String get activityMenuActiveTitle => 'Active budget';

  @override
  String activityMenuShowsAll(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spending shows all $count. Today follows $name.',
      two: 'Spending shows both. Today follows $name.',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuFollowIt => 'Today and Spending follow it.';

  @override
  String get activityMenuOneList => 'One list on Spending';

  @override
  String get activityMenuShowOne => 'Show one only. Today follows that one.';

  @override
  String get activityMenuLoading => 'Loading your budgets…';

  @override
  String get activityMenuNeedsBudgets => 'Needs your budgets loaded';

  @override
  String get activityMenuChange => 'Change budgets';

  @override
  String get activityMenuTogether => 'View budgets together';

  @override
  String get activityMenuAddRemove => 'Add or remove a budget';

  @override
  String get activityMenuTwoOrMore => 'One list from two or more';

  @override
  String get activityMenuPeriods => 'Earlier periods and other dates';

  @override
  String get activityMenuPeriodsLine => 'Look back without changing Today';

  @override
  String get activityMenuManage => 'Manage budgets';

  @override
  String get activityMenuManageLine => 'Add, edit or archive';

  @override
  String get activityMenuTickOne => 'Tick one more budget';

  @override
  String activityMenuShowingThese(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Showing these $count now',
    );
    return '$_temp0';
  }

  @override
  String activityMenuShowTogether(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count budgets together',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuTogetherTitle => 'View together';

  @override
  String get activityMenuTogetherSub =>
      'Tick two or more. Each budget keeps its own amount and dates.';

  @override
  String get activityMenuLoadingBudgets => 'Loading budgets';

  @override
  String get activityMenuLoadFailed =>
      'Couldn\'t load your budgets. Nothing has changed.';

  @override
  String get activitySheetShow => 'Show';

  @override
  String get activitySheetWhen => 'When';

  @override
  String get activitySheetThisBudget => 'This budget';

  @override
  String get activitySheetDates => 'Dates…';

  @override
  String activitySheetDatesChange(String range) {
    return 'Dates: $range. Change';
  }

  @override
  String get activitySheetChooseDates => 'Choose dates';

  @override
  String get activitySheetAllCategories => 'All categories';

  @override
  String activitySheetCategoryChange(String name) {
    return 'Category: $name. Change';
  }

  @override
  String get activitySheetSort => 'Sort';

  @override
  String get activitySheetMoreFilters => 'More filters';

  @override
  String get activitySheetMoreFiltersValue => 'Amount, tags, receipt';

  @override
  String get activitySheetAtLeast => 'At least';

  @override
  String get activitySheetAtMost => 'At most';

  @override
  String get activitySheetTags => 'Tags';

  @override
  String get activitySheetReceiptOnly => 'Only with a receipt';

  @override
  String activitySheetLineLabel(String label, String value) {
    return '$label: $value';
  }

  @override
  String get activityDatesTapFirst => 'Tap the first day, then the last.';

  @override
  String activityDatesNone(String days) {
    return '$days · no expenses';
  }

  @override
  String activityDatesCount(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$days · $count expenses',
      one: '$days · $count expense',
    );
    return '$_temp0';
  }

  @override
  String get activityDatesHelp =>
      'Tap the first day, then the last. Days after today have no expenses yet.';

  @override
  String get activityDatesNoExpenses => 'No expenses on these days';

  @override
  String activityDatesDayToday(String day) {
    return '$day, today';
  }

  @override
  String activityDatesDayLater(String day) {
    return '$day, no expenses yet';
  }

  @override
  String get activityFilterFromDate => 'From date';

  @override
  String get activityFilterToDate => 'To date';

  @override
  String get activityFilterTitle => 'Filters';

  @override
  String get activityFilterReset => 'Reset';

  @override
  String get activityFilterDateRange => 'Date range';

  @override
  String get activityFilterFrom => 'From';

  @override
  String get activityFilterTo => 'To';

  @override
  String get activityFilterClearStart => 'Clear start date';

  @override
  String get activityFilterClearEnd => 'Clear end date';

  @override
  String get activityFilterAmountRange => 'Amount range';

  @override
  String get activityFilterMin => 'Min';

  @override
  String get activityFilterMax => 'Max';

  @override
  String get activityFilterTagHint => 'Add a tag, e.g. lunch';

  @override
  String get activityFilterAddTag => 'Add tag';

  @override
  String get activityFilterReceiptOnly => 'Only expenses with a receipt';

  @override
  String get expenseOpenFailed => 'Couldn\'t open this expense. Try again.';

  @override
  String get expenseChooseBudgetFirst =>
      'Choose a budget for this expense first.';

  @override
  String get expenseAdded => 'Expense added';

  @override
  String get expenseSaveFailed => 'Couldn\'t save the expense. Try again.';

  @override
  String get expenseUpdated => 'Expense updated';

  @override
  String get expenseChangesFailed => 'Couldn\'t save your changes. Try again.';

  @override
  String get expenseDeleteFailed => 'Couldn\'t delete the expense. Try again.';

  @override
  String get expenseDeleted => 'Expense deleted';

  @override
  String get expenseBack => 'Expense is back';

  @override
  String get expenseRestoreFailed =>
      'Couldn\'t restore the expense. Try again.';

  @override
  String get expenseNotFound => 'Expense not found';

  @override
  String get expenseIdEmpty => 'Expense id cannot be empty';

  @override
  String get expenseInvalidReceipt => 'Invalid receipt path';

  @override
  String expenseTooManyTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cannot add more than $count tags',
    );
    return '$_temp0';
  }

  @override
  String expenseTagTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags can be up to $count characters',
    );
    return '$_temp0';
  }

  @override
  String expenseTagLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can add up to $count tags',
    );
    return '$_temp0';
  }

  @override
  String expenseTagAlready(String tag) {
    return 'Already added as $tag';
  }

  @override
  String expenseRemoveTag(String tag) {
    return 'Remove tag $tag';
  }

  @override
  String get expenseAddTagHint => 'Add a tag';

  @override
  String get expenseFinishFailed => 'Couldn\'t finish that. Try again.';

  @override
  String get expenseEditTitle => 'Edit expense';

  @override
  String get expenseTitle => 'Expense';

  @override
  String get expenseBackToSpending => 'Back to Spending';

  @override
  String get expenseOpenFailedTitle => 'Couldn\'t open this expense';

  @override
  String get expenseOpenFailedMessage =>
      'It\'s still on this device. Try again in a moment.';

  @override
  String get expenseNotFoundMessage =>
      'It may have been deleted on another screen.';

  @override
  String get expenseBackToExpenses => 'Back to expenses';

  @override
  String expenseFromBudget(String budget) {
    return 'From $budget';
  }

  @override
  String expenseCategoryFromBudget(String category, String budget) {
    return '$category, from $budget';
  }

  @override
  String get expenseShareOfDay => 'Share of the day';

  @override
  String expenseShareValue(String percent, String amount) {
    return '$percent% of $amount';
  }

  @override
  String get expenseReceipt => 'Receipt';

  @override
  String get expensePaidBill => 'Paid bill';

  @override
  String expenseOnTab(String tab) {
    return 'On $tab';
  }

  @override
  String expenseTabPaidOf(String paid, String amount) {
    return 'paid $paid of $amount';
  }

  @override
  String get expenseDuplicate => 'Duplicate';

  @override
  String get expenseMoveToBudget => 'Move to another budget';

  @override
  String get expenseDeleteExpense => 'Delete expense';

  @override
  String expenseAddedOn(String date) {
    return 'Added $date';
  }

  @override
  String expenseAddedEdited(String date, String edited) {
    return 'Added $date, edited $edited';
  }

  @override
  String get expenseOpenPhoto => 'Open photo';

  @override
  String get expenseNotOnPhone => 'Not on this phone';

  @override
  String get expenseReceiptUnavailable => 'Receipt unavailable';

  @override
  String get expenseDuplicateHint =>
      'Start a new expense with the same details';

  @override
  String get expenseUndoHint => 'You can undo for a few seconds';

  @override
  String expenseDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get expenseDeleteTitleUnnamed => 'Delete this expense?';

  @override
  String expenseEffectTodaysAmount(String amount) {
    return 'Today’s amount becomes $amount.';
  }

  @override
  String expenseEffectOverToday(String amount) {
    return 'Over today becomes $amount.';
  }

  @override
  String expenseEffectLeftToday(String amount) {
    return 'Left today becomes $amount.';
  }

  @override
  String expenseFacts(String amount, String when) {
    return '$amount, $when.';
  }

  @override
  String expenseFactsTime(String amount, String when, String time) {
    return '$amount, $when at $time.';
  }

  @override
  String expenseFactsCategory(String amount, String category, String when) {
    return '$amount for $category, $when.';
  }

  @override
  String expenseFactsCategoryTime(
    String amount,
    String category,
    String when,
    String time,
  ) {
    return '$amount for $category, $when at $time.';
  }

  @override
  String get expenseNoOtherBudget => 'There is no other budget to move to.';

  @override
  String expenseMoveCurrency(String currency) {
    return 'Uses $currency. Amounts aren\'t converted, so this expense can\'t move here.';
  }

  @override
  String expenseMoveOutside(String date) {
    return 'This expense is dated $date, outside this period.';
  }

  @override
  String get expenseMoveTitle => 'Move to budget';

  @override
  String get expenseMoveRule =>
      'The expense date must fall inside the budget period, and the budget must use the same currency.';

  @override
  String expensePaidBillMoveHint(String title) {
    return 'Paid bill: $title. Moving it unlinks it from the bill.';
  }

  @override
  String get expensePaidBillMoveRowHint => 'Unlinks the bill. Can’t be undone.';

  @override
  String expenseBillStaysPaidIf(String title) {
    return 'If you delete or move this expense, $title stays paid.';
  }

  @override
  String expenseBillBackTodaysAmount(String amount, String figure) {
    return '$amount goes back to Free to spend and today’s amount becomes $figure.';
  }

  @override
  String expenseBillBackOverToday(String amount, String figure) {
    return '$amount goes back to Free to spend and over today becomes $figure.';
  }

  @override
  String expenseBillBackLeftToday(String amount, String figure) {
    return '$amount goes back to Free to spend and left today becomes $figure.';
  }

  @override
  String expenseBillStaysPaid(String title) {
    return '$title stays paid.';
  }

  @override
  String get expenseDateHelp => 'Expense date';

  @override
  String get expenseSelectDate => 'Select date';

  @override
  String expenseDateLabel(String value) {
    return 'Date, $value';
  }

  @override
  String expenseDateLabelError(String value, String error) {
    return 'Date, $value, $error';
  }

  @override
  String get expenseTimeHelp => 'Expense time';

  @override
  String get expenseSelectTime => 'Select time';

  @override
  String expenseTimeLabel(String value) {
    return 'Time, $value';
  }

  @override
  String expenseOutsidePeriod(String budget, String dates) {
    return 'Outside the $budget budget period ($dates).';
  }

  @override
  String get expenseCameraFailed =>
      'Couldn\'t open the camera. Check Monivo can use it.';

  @override
  String get expenseImageFailed => 'Couldn\'t attach that image. Try another.';

  @override
  String get expenseAttachReceipt => 'Attach a receipt';

  @override
  String get expenseTakePhoto => 'Take a photo';

  @override
  String get expenseFromGallery => 'Choose from gallery';

  @override
  String get expenseAddPhoto => 'Add photo';

  @override
  String get expenseKeptOnPhone => 'Kept on this phone only.';

  @override
  String get expenseReplace => 'Replace';

  @override
  String get expenseReceiptMissingTitle => 'This photo isn’t on this phone';

  @override
  String get expenseReceiptMissingMessage =>
      'It may have been deleted, or it came from another phone’s backup.';

  @override
  String get expenseRemoveReceipt => 'Remove receipt';

  @override
  String get expenseChooseAnother => 'Choose another';

  @override
  String get expenseReceiptRemoved => 'Receipt removed';

  @override
  String get expenseReceiptPhoto => 'Receipt photo';

  @override
  String get expenseChooseCategory => 'Choose a category';

  @override
  String get expenseFindCategory => 'Find a category';

  @override
  String get expenseNotUsedYet => 'Not used yet';

  @override
  String expenseCategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '$count category',
    );
    return '$_temp0';
  }

  @override
  String expenseCategoryCountRanked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories, most used first',
      one: '$count category, most used first',
    );
    return '$_temp0';
  }

  @override
  String expenseNoCategoryMatch(String query) {
    return 'No category matches “$query”';
  }

  @override
  String get expenseDiscardChangesTitle => 'Discard changes?';

  @override
  String get expenseDiscardChangesMessage =>
      'Your changes haven\'t been saved.';

  @override
  String expenseTabCurrency(String tab, String currency) {
    return '$tab is in $currency. Pick a budget in $currency, or another tab.';
  }

  @override
  String expenseCountInTitle(String currency) {
    return 'Count this in $currency?';
  }

  @override
  String expenseCountInMessage(String budget, String currency, String amount) {
    return '$budget uses $currency, so this expense will be counted as $amount there. The amount is not converted; check it is in $currency before saving.';
  }

  @override
  String expenseSaveIn(String currency) {
    return 'Save in $currency';
  }

  @override
  String get expenseGoBack => 'Go back';

  @override
  String get expenseChooseCategoryError =>
      'Choose a category for this expense.';

  @override
  String get expenseChooseBudgetError =>
      'Choose the budget this expense belongs to.';

  @override
  String get expenseChangesSaved => 'Changes saved';

  @override
  String get expenseSaveChanges => 'Save changes';

  @override
  String expenseDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String expenseWhenNoTime(String day) {
    return 'Date: $day, no time. Change';
  }

  @override
  String expenseWhenLabel(String value) {
    return 'Date and time: $value. Change';
  }

  @override
  String get expenseDateAndTime => 'Date and time';

  @override
  String get expenseNoTime => 'No time';

  @override
  String get expenseTapToChange => 'tap to change';

  @override
  String expenseWasTapToChange(String amount) {
    return 'was $amount · tap to change';
  }

  @override
  String get expenseCategoriesFailed => 'Couldn\'t load categories.';

  @override
  String get expenseDetails => 'Details';

  @override
  String get expenseBudgetsFailed => 'Couldn\'t load your budgets.';

  @override
  String get expenseCreateBudgetFirst =>
      'Create a budget before adding expenses.';

  @override
  String get expenseCreate => 'Create';

  @override
  String expenseBudgetDates(String dates) {
    return '$dates. Each budget is worked out on its own.';
  }

  @override
  String get expenseDifferentCurrency => 'Different currency';

  @override
  String expenseDifferentCurrencyMessage(String budget, String currency) {
    return '$budget uses $currency. The amount is not converted, so enter it in $currency.';
  }

  @override
  String get expenseBillNoTab => 'Bill payments can\'t go on a tab.';

  @override
  String get expenseWhichTab => 'Which tab';

  @override
  String expenseEarlierStays(String day, String budget, String amount) {
    return 'Spending on $day comes out of what’s left for the rest of $budget, so today’s amount stays $amount.';
  }

  @override
  String expenseEarlierDrops(
    int count,
    String day,
    String budget,
    String by,
    String change,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Spending on $day comes out of what’s left for the rest of $budget, so today’s amount drops by $by ($change over the $count days left).',
      one:
          'Spending on $day comes out of what’s left for the rest of $budget, so today’s amount drops by $by ($change over the $count day left).',
    );
    return '$_temp0';
  }

  @override
  String expenseEarlierRises(
    int count,
    String day,
    String budget,
    String by,
    String change,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Spending on $day comes out of what’s left for the rest of $budget, so today’s amount rises by $by ($change over the $count days left).',
      one:
          'Spending on $day comes out of what’s left for the rest of $budget, so today’s amount rises by $by ($change over the $count day left).',
    );
    return '$_temp0';
  }

  @override
  String get expenseTodaysAmount => 'Today’s amount';

  @override
  String get expenseOverToday => 'Over today';

  @override
  String get expenseLeftToday => 'Left today';

  @override
  String get expenseEarlierDay => 'An earlier day';

  @override
  String expenseWasArrow(String amount) {
    return '$amount →';
  }

  @override
  String expenseWasNow(String amount) {
    return 'was $amount, now';
  }

  @override
  String get expenseIconRestaurant => 'Restaurant';

  @override
  String get expenseIconFastFood => 'Fast food';

  @override
  String get expenseIconCafe => 'Café';

  @override
  String get expenseIconGroceries => 'Groceries';

  @override
  String get expenseIconShoppingCart => 'Shopping cart';

  @override
  String get expenseIconShoppingBag => 'Shopping bag';

  @override
  String get expenseIconClothes => 'Clothes';

  @override
  String get expenseIconFuel => 'Fuel';

  @override
  String get expenseIconCar => 'Car';

  @override
  String get expenseIconBus => 'Bus';

  @override
  String get expenseIconTrain => 'Train';

  @override
  String get expenseIconFlights => 'Flights';

  @override
  String get expenseIconHotel => 'Hotel';

  @override
  String get expenseIconHome => 'Home';

  @override
  String get expenseIconElectricity => 'Electricity';

  @override
  String get expenseIconWater => 'Water';

  @override
  String get expenseIconInternet => 'Internet';

  @override
  String get expenseIconPhone => 'Phone';

  @override
  String get expenseIconLaptop => 'Laptop';

  @override
  String get expenseIconSubscriptions => 'Subscriptions';

  @override
  String get expenseIconMovies => 'Movies';

  @override
  String get expenseIconMusic => 'Music';

  @override
  String get expenseIconGames => 'Games';

  @override
  String get expenseIconFitness => 'Fitness';

  @override
  String get expenseIconSpa => 'Spa';

  @override
  String get expenseIconHospital => 'Hospital';

  @override
  String get expenseIconMedicine => 'Medicine';

  @override
  String get expenseIconEducation => 'Education';

  @override
  String get expenseIconChildcare => 'Childcare';

  @override
  String get expenseIconPets => 'Pets';

  @override
  String get expenseIconGifts => 'Gifts';

  @override
  String get expenseIconCelebration => 'Celebration';

  @override
  String get expenseIconCharity => 'Charity';

  @override
  String get expenseIconRepairs => 'Repairs';

  @override
  String get expenseIconCleaning => 'Cleaning';

  @override
  String get expenseIconPayments => 'Payments';

  @override
  String get expenseIconReceipt => 'Receipt';

  @override
  String get expenseIconWallet => 'Wallet';

  @override
  String get expenseIconSavings => 'Savings';

  @override
  String get expenseIconWork => 'Work';

  @override
  String get expenseIconOther => 'Other';

  @override
  String get expenseIconGeneral => 'General';

  @override
  String get outsideWidgetEmpty =>
      'What you buy on two days or more shows here.';

  @override
  String outsideLockedItem(String amount, String category) {
    return '$amount $category';
  }

  @override
  String outsideRecordAgainSpokenLocked(String item) {
    return 'Record again, $item';
  }

  @override
  String outsideRecordAgainSpoken(String title, String amount) {
    return 'Record again, $title, $amount';
  }

  @override
  String outsideRecordAgainSpokenTab(String title, String amount, String tab) {
    return 'Record again, $title, $amount, on the $tab tab';
  }

  @override
  String outsideRecordAgainSpokenToday(String title, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Record again, $title, $amount. Already recorded $count today',
    );
    return '$_temp0';
  }

  @override
  String outsideRecordAgainSpokenTabToday(
    String title,
    String amount,
    String tab,
    int count,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Record again, $title, $amount, on the $tab tab. Already recorded $count today',
    );
    return '$_temp0';
  }

  @override
  String outsideAdded(String item) {
    return '$item added';
  }

  @override
  String outsideAddedOnTab(String item, String tab) {
    return '$item added, on $tab tab';
  }

  @override
  String outsideAddedIn(String item, String category) {
    return '$item added, in $category';
  }

  @override
  String outsideLockedAdded(String amount) {
    return '$amount added.';
  }

  @override
  String outsideAddedAgain(String title, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$title $amount added again ($count today)',
    );
    return '$_temp0';
  }

  @override
  String outsideAgain(String title) {
    return '$title again';
  }

  @override
  String outsideUndoSpokenLocked(String item) {
    return 'Undo $item';
  }

  @override
  String outsideUndoSpoken(String title, String amount) {
    return 'Undo $title $amount';
  }

  @override
  String get outsideNamesHidden => 'names hidden';

  @override
  String outsideRemoved(String title, String amount) {
    return '$title $amount removed';
  }

  @override
  String outsideRemovedAmount(String amount) {
    return '$amount removed';
  }

  @override
  String outsideSentenceEnd(String sentence) {
    return '$sentence.';
  }

  @override
  String outsideToBudget(String name) {
    return 'To $name';
  }

  @override
  String outsideLeftToday(String amount) {
    return '$amount left today';
  }

  @override
  String outsideOverToday(String amount) {
    return '$amount over today';
  }

  @override
  String outsideLeftWas(String left, String before) {
    return '$left, was $before';
  }

  @override
  String get outsideOverTitle => 'Over today’s amount';

  @override
  String outsideStaysToday(String amount) {
    return 'Today’s amount stays $amount';
  }

  @override
  String get outsideAddExpense => 'Add expense';

  @override
  String get outsideLocked => 'Locked';

  @override
  String get outsideSafeSpendingTitle => 'Today\'s Safe Spending';

  @override
  String get outsideOpenToSee => 'Open Monivo to see today\'s safe spending.';

  @override
  String get outsideLockScreenAddTitle => 'Add from the lock screen';

  @override
  String get outsideLockScreenAddOn =>
      'The Monivo tile adds without unlocking. It shows today’s figure only, never your history.';

  @override
  String get outsideLockScreenAddOff =>
      'The Monivo tile asks you to unlock first';

  @override
  String get outsideLockScreenAddBlocked => 'Turn App lock off to use this';

  @override
  String outsideAdding(String item) {
    return 'Adding $item…';
  }

  @override
  String outsideNotAdded(String item) {
    return '$item wasn’t added';
  }

  @override
  String get outsideWindowNoBudget =>
      'No budget is running. Set one up in Monivo.';

  @override
  String outsideWindowEnded(String name, String date) {
    return '$name ended on $date. Start its next period in Monivo.';
  }

  @override
  String outsideWindowNotStarted(String name, String date) {
    return '$name starts on $date.';
  }

  @override
  String get outsideStaleDay =>
      'This shortcut was for another day. Open Monivo to add it today.';

  @override
  String get outsideOpenMonivo => 'Open Monivo';

  @override
  String outsideTabNow(String tab, String amount) {
    return '$tab now $amount';
  }

  @override
  String outsideOverNote(String share, String amount) {
    return '$share, so tomorrow is about $amount.';
  }

  @override
  String get outsideUndoFailed => 'Couldn’t take it back. Try again.';

  @override
  String get outsideUnlock => 'Unlock';

  @override
  String get outsideSaveNoBudget =>
      'No budget is running today to save this to.';

  @override
  String tileOver(String amount) {
    return '$amount over';
  }

  @override
  String tileLeft(String amount) {
    return '$amount left';
  }

  @override
  String get tileTapToAdd => 'Tap to add';

  @override
  String tileSpoken(String rest) {
    return 'Monivo: $rest. Add an expense';
  }

  @override
  String get tileUnlockToAdd => 'Unlock to add';

  @override
  String get tileLockedSpoken => 'Monivo: add an expense. Unlocks first';

  @override
  String get tileStale => 'Tap to update';

  @override
  String get tileError => 'Couldn’t load';

  @override
  String get tileTapToOpen => 'Tap to open';

  @override
  String get tileErrorSpoken => 'Monivo: Couldn’t load. Opens Monivo';

  @override
  String get tileNoBudget => 'No budget';

  @override
  String get tileTapToSetUp => 'Tap to set up';

  @override
  String get tileNoBudgetSpoken =>
      'Monivo: no budget running. Opens Monivo to set one up';

  @override
  String tileStarts(String date) {
    return 'Starts $date';
  }

  @override
  String get tileStartsShort => 'Starts';

  @override
  String tileStartsSpoken(String name, String date) {
    return 'Monivo: $name starts $date. Opens Monivo';
  }

  @override
  String get tileEnded => 'Budget ended';

  @override
  String get tileEndedShort => 'Ended';

  @override
  String get tileTapToStart => 'Tap to start';

  @override
  String tileEndedSpoken(String name) {
    return 'Monivo: $name ended. Opens Monivo';
  }

  @override
  String get tileLockedOpenSpoken => 'Monivo: add an expense';

  @override
  String get tileStaleSpoken =>
      'Monivo: add an expense. Today’s figure shows after the app updates';

  @override
  String shortcutAdd(String title, String amount) {
    return 'Add $title $amount';
  }

  @override
  String get shortcutNewExpense => 'New expense';

  @override
  String get shortcutPinnedGone => 'Not in Monivo any more';

  @override
  String get shortcutLockedPinMessage => 'App lock is on. Open Monivo to add.';

  @override
  String shortcutNotAdded(String title) {
    return '$title wasn’t added.';
  }

  @override
  String get shortcutNotRunning => 'Its budget isn’t running today.';

  @override
  String get notifyTypedHint => 'Amount, then what';

  @override
  String get notifyNew => 'New';

  @override
  String get notifyConvert => 'Convert';

  @override
  String get notifyCheck => 'Check';

  @override
  String get notifyOther => 'Other';

  @override
  String get notifyPressToUndo => 'Press and hold to undo.';

  @override
  String notifyStatusNothing(String budget) {
    return '$budget · nothing spent yet.';
  }

  @override
  String notifyStatusSpent(String budget, String spent, String amount) {
    return '$budget · $spent spent of $amount.';
  }

  @override
  String notifyTitleSeveral(String budget, String rest) {
    return '$budget: $rest';
  }

  @override
  String notifyAdded(String item) {
    return '$item added.';
  }

  @override
  String notifyAddedOnTab(String item, String tab) {
    return '$item added, on $tab tab.';
  }

  @override
  String notifyAddedIn(String item, String category) {
    return '$item added, in $category.';
  }

  @override
  String notifyAddedTo(String item, String budget) {
    return '$item added to $budget.';
  }

  @override
  String notifyAddedToOnTab(String item, String budget, String tab) {
    return '$item added to $budget, on $tab tab.';
  }

  @override
  String notifyAddedToIn(String item, String budget, String category) {
    return '$item added to $budget, in $category.';
  }

  @override
  String notifyTomorrowAbout(String amount) {
    return 'Tomorrow about $amount.';
  }

  @override
  String notifyAskCategory(String item) {
    return '$item isn’t saved yet: which category?';
  }

  @override
  String notifyNoAmount(String typed) {
    return 'Nothing added: “$typed” has no amount. Reply like “120 lunch”.';
  }

  @override
  String notifyOtherCurrency(
    String budget,
    String currency,
    String typed,
    String typedCurrency,
    String sign,
  ) {
    return 'Nothing added: $budget is in $currency and “$typed” is $typedCurrency. Reply in $sign, or convert it in Monivo.';
  }

  @override
  String notifyTwoNumbers(String typed) {
    return 'Nothing added: “$typed” has two numbers. Check it in Quick add.';
  }

  @override
  String notifyNoDecimals(String currency) {
    return 'Nothing added: amounts in $currency have no decimals.';
  }

  @override
  String notifyTooPrecise(String currency, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nothing added: amounts in $currency have at most $count decimals.',
    );
    return '$_temp0';
  }

  @override
  String get notifyCurrencyInr => 'rupees';

  @override
  String get notifyCurrencyUsd => 'dollars';

  @override
  String get notifyCurrencyEur => 'euros';

  @override
  String get notifyCurrencyGbp => 'pounds';

  @override
  String get notifyCurrencyJpy => 'yen';

  @override
  String get notifyCurrencyAed => 'dirhams';

  @override
  String get notifyCurrencyOmr => 'rials';

  @override
  String get notifyCurrencyAud => 'Australian dollars';

  @override
  String get notifyCurrencyCad => 'Canadian dollars';

  @override
  String get notifyCurrencySgd => 'Singapore dollars';

  @override
  String get notifyTodayTitle => 'Today’s Safe Spending';

  @override
  String get notifyNoBudgetBody =>
      'No budget is running today. Open the app to check your budgets.';

  @override
  String notifyNotStarted(String name, String date) {
    return 'No budget is running today. $name starts on $date; a tap shows it.';
  }

  @override
  String notifyEndedTitle(String name) {
    return '$name ended';
  }

  @override
  String notifyEndedBody(String next) {
    return '$next is ready to start. Tap to open Today and start it.';
  }

  @override
  String get notifyUnavailableBody =>
      'Open Monivo to see today’s safe spending.';

  @override
  String get notifyChannelName => 'Budget Reminders';

  @override
  String get notifyChannelDescription =>
      'Daily Today\'s Safe Spending reminder and evening summary';

  @override
  String get notifyEveningTitle => 'Evening summary';

  @override
  String get notifyEveningUnavailable => 'Open Monivo to review today.';

  @override
  String get notifyBillsUnavailable => 'Bills unavailable: amount may be high.';

  @override
  String get notifyNoBudgetToday => 'No budget is running today.';

  @override
  String notifyEveningSpent(String budget, String spent, String amount) {
    return '$budget: spent $spent of $amount.';
  }

  @override
  String notifyEveningNothing(String budget) {
    return '$budget: nothing spent today.';
  }

  @override
  String notifyEndsAtMidnight(String budget) {
    return '$budget ends at midnight.';
  }

  @override
  String notifyBudgetLine(String budget, String value) {
    return '$budget: $value';
  }

  @override
  String notifyBudgetLineMayBeHigh(String budget, String value) {
    return '$budget: $value (may be high)';
  }

  @override
  String notifyMorningSame(String budget) {
    return '$budget · same as yesterday.';
  }

  @override
  String notifyMorningDown(String budget, String amount) {
    return '$budget · down from $amount yesterday.';
  }

  @override
  String notifyMorningUp(String budget, String amount) {
    return '$budget · up from $amount yesterday.';
  }

  @override
  String get notifyPerBudget => 'Today\'s Safe Spending per budget';

  @override
  String get notifyAnd => ' and ';

  @override
  String notifyEndedSeveral(String names) {
    return '$names ended';
  }

  @override
  String notifyEndedSavingsMet(String name) {
    return '$name ended: savings goal met';
  }

  @override
  String notifyEndedSavingsShort(String name, String amount) {
    return '$name ended: savings goal $amount short';
  }

  @override
  String notifyEndedUnder(String name, String amount) {
    return '$name ended $amount under';
  }

  @override
  String notifyEndedOver(String name, String amount) {
    return '$name ended $amount over';
  }

  @override
  String notifyReadyToStart(String next) {
    return '$next is ready to start.';
  }

  @override
  String get notifyOneTapOnToday => 'One tap on Today.';

  @override
  String notifyMorningTitle(String amount) {
    return 'Today you can spend $amount';
  }

  @override
  String notifyOverBudget(String budget, String amount) {
    return '$budget: you\'ve spent $amount more than this budget\'s amount. Nothing is free to spend today.';
  }

  @override
  String notifyOvercommitted(String budget, String amount) {
    return '$budget: bills and money set aside are $amount more than what\'s left. Nothing is free to spend today.';
  }

  @override
  String notifyNothingFreeAfter(String budget) {
    return '$budget: nothing is free to spend today after bills and money set aside.';
  }

  @override
  String notifyNothingFree(String budget) {
    return '$budget: nothing is free to spend today.';
  }

  @override
  String notifyOverBudgetShort(String amount) {
    return '$amount over budget';
  }

  @override
  String notifyShortBy(String amount) {
    return '$amount short';
  }

  @override
  String get notifyNothingFreeShort => 'nothing free to spend';

  @override
  String get widgetMayBeHigh => 'Amount may be high';

  @override
  String get widgetBillsUnavailable =>
      'Bills unavailable, so today\'s amount may be high.';

  @override
  String widgetSummary(String hero, String left, String days) {
    return '$hero $left, $days.';
  }

  @override
  String get widgetSafeToday => 'Safe today';

  @override
  String get widgetSpentToday => 'Spent today';

  @override
  String get widgetOverToday => 'Over today';

  @override
  String get widgetLeftToday => 'Left today';

  @override
  String get widgetNoBudgetTitle => 'No budget running';

  @override
  String get widgetNoBudgetBody => 'Open Monivo to start or choose a budget.';

  @override
  String widgetStart(String name) {
    return 'Start $name';
  }

  @override
  String get widgetErrorTitle => 'Couldn\'t load your budget';

  @override
  String get widgetErrorBody => 'Open Monivo and try again.';

  @override
  String get widgetErrorShort => 'Couldn\'t load';

  @override
  String reportBudgetLine(String name) {
    return '$name budget';
  }

  @override
  String get reportSwitchBudget => 'Switch budget';

  @override
  String reportMakeActive(String name) {
    return 'Make $name active';
  }

  @override
  String reportNowActive(String name) {
    return '$name is now your active budget. Today follows it.';
  }

  @override
  String get reportBudgetPeriods => 'Budget period';

  @override
  String reportEndedOn(String date) {
    return 'Ended $date';
  }

  @override
  String reportStartsOnDate(String date) {
    return 'Starts $date';
  }

  @override
  String reportDayOf(String day, String total) {
    return 'Day $day of $total';
  }

  @override
  String get reportOtherDates => 'Other dates';

  @override
  String reportOtherDatesShowing(String what) {
    return 'Other dates: $what';
  }

  @override
  String get reportOtherDatesIntro =>
      'Reports follow your budgets. Pick any other stretch of days here.';

  @override
  String get reportThisWeek => 'This week';

  @override
  String get reportLast30Days => 'Last 30 days';

  @override
  String get reportThisMonth => 'This month';

  @override
  String get reportEarlierBudgets => 'Earlier budgets';

  @override
  String reportEarlierBudgetsSub(String name) {
    return '$name and before, one at a time';
  }

  @override
  String get reportCustomDates => 'Custom dates…';

  @override
  String get reportCustomDatesSub => 'Any start and end';

  @override
  String get reportCustomShort => 'Custom dates';

  @override
  String reportStretchSpent(String dates, String spent) {
    return '$dates · $spent spent';
  }

  @override
  String reportClosedUnder(String name, String amount) {
    return '$name closed $amount under';
  }

  @override
  String reportClosedOver(String name, String amount) {
    return '$name closed $amount over';
  }

  @override
  String reportSpentAmount(String amount) {
    return 'Spent $amount';
  }

  @override
  String reportResultUnder(String amount) {
    return '$amount under';
  }

  @override
  String reportResultOver(String amount) {
    return '$amount over';
  }

  @override
  String reportResultLeft(String amount) {
    return '$amount left';
  }

  @override
  String reportSpentOf(String budget) {
    return 'Spent of $budget';
  }

  @override
  String get reportDays => 'Days';

  @override
  String reportDaysSplit(String under, String over) {
    return '$under under, $over over';
  }

  @override
  String reportAverageWithoutBills(String bills) {
    return 'bills set aside ($bills) not counted';
  }

  @override
  String get reportDaysItWentOver => 'The days it went over';

  @override
  String get reportNoDayOver => 'No day went over';

  @override
  String reportEveryDayWithin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every one of the $count days stayed within its Safe Spending.',
    );
    return '$_temp0';
  }

  @override
  String reportDaysOverIntro(int total, String over) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$over of $total days went over.',
      one: '$over of $total day went over.',
    );
    return '$_temp0';
  }

  @override
  String reportDaysOverIntroTop(int total, String over) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$over of $total days went over; these three by the most.',
      one: '$over of $total day went over; these three by the most.',
    );
    return '$_temp0';
  }

  @override
  String reportSeeAllDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count days',
    );
    return '$_temp0';
  }

  @override
  String reportShowAllDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show all $count days',
    );
    return '$_temp0';
  }

  @override
  String reportIsRunning(String name) {
    return '$name is running';
  }

  @override
  String reportHandOver(String amount, String date) {
    return '$amount to $date.';
  }

  @override
  String reportHandOverUnder(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  ) {
    return '$amount to $date. Today’s Safe Spending is $today, worked out from $active alone; $ended’s $result isn’t added.';
  }

  @override
  String reportHandOverOver(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  ) {
    return '$amount to $date. Today’s Safe Spending is $today, worked out from $active alone; $ended’s $result over isn’t taken off.';
  }

  @override
  String reportSee(String name) {
    return 'See $name';
  }

  @override
  String reportStartsOn(String name, String date) {
    return '$name starts $date';
  }

  @override
  String reportNotStartedMessage(String amount, String date, String daily) {
    return '$amount to $date, $daily a day. Day by day and Where it went fill in from then.';
  }

  @override
  String reportHandOverToStartUnder(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '$amount to $date, $daily a day from then. $ended’s $result isn’t added.';
  }

  @override
  String reportHandOverToStartOver(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '$amount to $date, $daily a day from then. $ended’s $result over isn’t taken off.';
  }

  @override
  String reportSpentOfSoFar(String amount, String budget) {
    return '$amount spent of $budget so far';
  }

  @override
  String reportTrackSpoken(String budget, String parts) {
    return 'Of $budget: $parts';
  }

  @override
  String reportOutcomeSpoken(String budget, String spent, String left) {
    return 'Of $budget: spent $spent, $left';
  }

  @override
  String get reportOpenDayHint => 'Opens the day’s expenses';

  @override
  String reportRowDay(String weekday, String day) {
    return '$weekday $day';
  }

  @override
  String reportAmountOf(String spent, String target) {
    return '$spent of $target';
  }

  @override
  String reportDaySub(String spent, String target, String result) {
    return '$spent of $target · $result';
  }

  @override
  String get reportNothingThatDay => 'Nothing was recorded that day.';

  @override
  String reportMaking(String kind) {
    return 'Making the $kind…';
  }

  @override
  String reportEmptyTitle(String span) {
    return 'No expenses in $span';
  }

  @override
  String get reportEmptyMessage =>
      'Day by day and Where it went fill in as you add expenses.';

  @override
  String get reportAddExpense => 'Add expense';

  @override
  String get reportNoBudgetTitle => 'No active budget';

  @override
  String get reportNoBudgetMessage =>
      'Reports follow your budgets. Choose or create one to see where its money went.';

  @override
  String get reportChooseBudget => 'Choose a budget';

  @override
  String get reportShowThisMonth => 'Show this month';

  @override
  String get reportLoadFailedMessage =>
      'Your expenses are still on this device. Try again in a moment.';

  @override
  String get reportBudgetUnreadable => 'Couldn\'t load your budget. Try again.';

  @override
  String get reportStaleBudget => 'Couldn\'t load your budget';

  @override
  String get reportStaleReport => 'Couldn\'t update the report';

  @override
  String get reportStaleMessage => 'This is the last report that loaded.';

  @override
  String get reportLoading => 'Loading reports';

  @override
  String get reportBuildFailed => 'Couldn\'t build this report';

  @override
  String reportExportShared(String kind) {
    return '$kind report shared.';
  }

  @override
  String reportExportSaved(String kind) {
    return '$kind report saved.';
  }

  @override
  String reportExportHandedOff(String kind) {
    return '$kind report sent to the share sheet.';
  }

  @override
  String reportExportCancelled(String kind) {
    return '$kind report not shared.';
  }

  @override
  String reportExportFailed(String kind) {
    return 'Couldn\'t export the $kind report. Try again.';
  }

  @override
  String get reportExport => 'Export CSV or PDF';

  @override
  String get reportExportCsv => 'Export CSV';

  @override
  String get reportExportPdf => 'Export PDF';

  @override
  String reportRecordedOver(String what, String over, String target) {
    return '$what recorded. Today is $over over its amount, which stays $target.';
  }

  @override
  String reportRecordedLeft(String what, String left, String target) {
    return '$what recorded. Today has $left left of its amount, which stays $target.';
  }

  @override
  String reportSpentIn(String amount, String dates) {
    return '$amount spent, $dates';
  }

  @override
  String get reportDailyAverage => 'Daily average';

  @override
  String reportAverageOverFinished(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Daily average $amount over $count finished days.',
      one: 'Daily average $amount over $count finished day.',
    );
    return '$_temp0';
  }

  @override
  String reportAverageOverDays(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Daily average $amount over $count days.',
      one: 'Daily average $amount over $count day.',
    );
    return '$_temp0';
  }

  @override
  String reportAverageOverDaysToday(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Daily average $amount over $count days, today included.',
      one: 'Daily average $amount over $count day, today included.',
    );
    return '$_temp0';
  }

  @override
  String reportExpensesIn(int count, String budget) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses in $budget.',
      one: '$count expense in $budget.',
    );
    return '$_temp0';
  }

  @override
  String reportExpensesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses.',
      one: '$count expense.',
    );
    return '$_temp0';
  }

  @override
  String reportSameAs(String previous) {
    return 'The same as $previous';
  }

  @override
  String reportLessThan(String amount, String previous) {
    return '$amount less than $previous';
  }

  @override
  String reportMoreThan(String amount, String previous) {
    return '$amount more than $previous';
  }

  @override
  String reportSameAsLine(String previous) {
    return 'The same as $previous.';
  }

  @override
  String reportLessThanLine(String amount, String previous) {
    return '$amount less than $previous.';
  }

  @override
  String reportMoreThanLine(String amount, String previous) {
    return '$amount more than $previous.';
  }

  @override
  String reportFellMost(String name, String amount) {
    return '$name fell the most, $amount less.';
  }

  @override
  String reportRoseMost(String name, String amount) {
    return '$name rose the most, $amount more.';
  }

  @override
  String get reportDayByDay => 'Day by day';

  @override
  String get reportLegendTarget => 'That day’s Safe Spending';

  @override
  String get reportLegendUnder => 'Under';

  @override
  String get reportLegendOver => 'Over';

  @override
  String get reportLegendToday => 'Today, so far';

  @override
  String get reportThatDaysAmount => 'That day’s amount';

  @override
  String get reportTableKeyOver => 'Past it: over';

  @override
  String get reportTableLabel =>
      'Day by day: spent, that day\'s amount and the result';

  @override
  String get reportTableDay => 'Day';

  @override
  String get reportTableSpentOf => 'Spent of that day’s amount';

  @override
  String get reportTableResult => 'Result';

  @override
  String reportDayOfMonth(String month) {
    return 'Day of $month';
  }

  @override
  String reportChartLabel(String middle) {
    return 'Spent each day against that day\'s Safe Spending. $middle. The table below lists every value.';
  }

  @override
  String get reportChartLabelPlain =>
      'Spent each day against that day\'s Safe Spending. The table below lists every value.';

  @override
  String reportChartLabelShort(String middle) {
    return 'Spent each day against that day\'s Safe Spending. $middle.';
  }

  @override
  String reportChartBehind(String name) {
    return '$name is the grey line behind it.';
  }

  @override
  String reportSoFar(String name) {
    return '$name so far';
  }

  @override
  String get reportDayOfBudget => 'Day of the budget';

  @override
  String reportChartOverUnder(String days) {
    return 'Over on $days, under on the other finished days';
  }

  @override
  String reportChartOver(String days) {
    return 'Over on $days';
  }

  @override
  String get reportChartUnderAll => 'Under on every finished day';

  @override
  String get reportChartToday => 'Today in progress';

  @override
  String reportChartWithToday(String clause) {
    return '$clause; today in progress';
  }

  @override
  String reportListAnd(String list, String last) {
    return '$list and $last';
  }

  @override
  String reportDaysInMonth(String days, String month) {
    return '$days $month';
  }

  @override
  String reportAboutFree(String amount, String date) {
    return 'About $amount free on $date';
  }

  @override
  String reportAboutShort(String amount, String date) {
    return 'About $amount short on $date';
  }

  @override
  String reportForecastNote(String average) {
    return 'if you keep your average of $average a day.';
  }

  @override
  String get reportWhereItWent => 'Where it went';

  @override
  String reportShowTop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show the top $count',
    );
    return '$_temp0';
  }

  @override
  String reportShowAllCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show all $count categories',
    );
    return '$_temp0';
  }

  @override
  String get reportShowsTheseExpenses => 'Shows these expenses';

  @override
  String reportRankSemantics(
    int count,
    String rank,
    String name,
    String amount,
    String percent,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rank, $name, $amount, $percent% of spending, $count expenses',
      one: '$rank, $name, $amount, $percent% of spending, $count expense',
    );
    return '$_temp0';
  }

  @override
  String reportRankSemanticsChange(
    int count,
    String rank,
    String name,
    String amount,
    String percent,
    String change,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$rank, $name, $amount, $percent% of spending, $count expenses, $change',
      one:
          '$rank, $name, $amount, $percent% of spending, $count expense, $change',
    );
    return '$_temp0';
  }

  @override
  String reportCategorySheetSub(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount · $count expenses',
      one: '$amount · $count expense',
    );
    return '$_temp0';
  }

  @override
  String get reportNoSpendingYet => 'No spending in this period yet';

  @override
  String reportHighest(String date, String amount) {
    return 'Highest $date · $amount';
  }

  @override
  String reportDailySpendingLabel(int count, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Daily spending over $count days, average $average a day',
      one: 'Daily spending over $count day, average $average a day',
    );
    return '$_temp0';
  }

  @override
  String reportDailySpendingLabelHighest(
    int count,
    String average,
    String date,
    String amount,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Daily spending over $count days, average $average a day, highest $date, $amount',
      one:
          'Daily spending over $count day, average $average a day, highest $date, $amount',
    );
    return '$_temp0';
  }

  @override
  String get reportNoDayChosen => 'No day chosen';

  @override
  String reportAverageLabel(String amount) {
    return 'Average $amount';
  }

  @override
  String reportAverageADay(String amount) {
    return 'Average $amount a day';
  }

  @override
  String reportKeyEntry(String label, String value) {
    return '$label $value';
  }

  @override
  String settingsDataExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '$count expense',
    );
    return '$_temp0';
  }

  @override
  String settingsDataBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '$count bill',
    );
    return '$_temp0';
  }

  @override
  String settingsDataBudgets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count budgets',
      one: '$count budget',
    );
    return '$_temp0';
  }

  @override
  String settingsDataPayLaterTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pay later tabs',
      one: '$count Pay later tab',
    );
    return '$_temp0';
  }

  @override
  String settingsDataTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tabs',
      one: '$count tab',
    );
    return '$_temp0';
  }

  @override
  String settingsDataCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '$count category',
    );
    return '$_temp0';
  }

  @override
  String settingsDataRowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '$count row',
    );
    return '$_temp0';
  }

  @override
  String settingsDataAnd(String rest, String last) {
    return '$rest and $last';
  }

  @override
  String settingsDataDaysTwo(String start, String end) {
    return '$start and $end';
  }

  @override
  String settingsDataDaysRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String settingsDataRow(String number) {
    return 'row $number';
  }

  @override
  String settingsDataRows(String list) {
    return 'rows $list';
  }

  @override
  String settingsDataRowsMore(String list, int count) {
    return 'rows $list and $count more';
  }

  @override
  String get settingsKindBudgets => 'Budgets';

  @override
  String get settingsKindExpenses => 'Expenses';

  @override
  String get settingsKindPayLaterTabs => 'Pay later tabs';

  @override
  String get restoreTitle => 'Restore this backup?';

  @override
  String get restoreBackUpFirst => 'Back up this phone first';

  @override
  String get restoreWithoutBackup => 'Restore without a backup';

  @override
  String get restoreReplaces =>
      'It replaces everything, settings too, except App lock.';

  @override
  String get restoreNotSaved =>
      'Backup not saved. Your data on this phone hasn’t changed.';

  @override
  String get restoreRestoring => 'Restoring…';

  @override
  String get restoreReplacingHead => 'Replacing…';

  @override
  String get restoreKeepOpen => 'Keep Monivo open.';

  @override
  String restoreStepSpoken(String stage) {
    return '$stage. Keep Monivo open.';
  }

  @override
  String get restoreRestoredTitle => 'Backup restored';

  @override
  String get restoreFailedTitle => 'Couldn’t restore this backup';

  @override
  String get restoreAppLockKept => 'App lock stayed as it was.';

  @override
  String get restoreNothingChanged => 'Nothing on this phone changed.';

  @override
  String restoreStillHas(String holds) {
    return 'It still has $holds.';
  }

  @override
  String get restoreOpenToday => 'Open Today';

  @override
  String get restoreChooseAgain => 'Choose the file again';

  @override
  String get restoreRestore => 'Restore';

  @override
  String get restoreStageReading => 'Reading the backup';

  @override
  String get restoreStageReplacing => 'Replacing your data';

  @override
  String get restoreStageFigures => 'Working out today’s figures';

  @override
  String restoreLostList(String list) {
    return '$list.';
  }

  @override
  String get restoreCouldntWrite =>
      'This phone couldn’t write the backup’s data.';

  @override
  String get restoreCouldntRead =>
      'The file couldn’t be read. It may have moved, or not finished downloading.';

  @override
  String get restoreNothingWasChanged => 'Nothing was changed.';

  @override
  String get restoreBackupFailed => 'Couldn’t create the backup. Try again.';

  @override
  String get restoreNone => 'None';

  @override
  String restoreDateTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String restoreFrom(String from) {
    return 'From $from.';
  }

  @override
  String get restoreNowHolds => 'This phone now holds the backup.';

  @override
  String get restoreNowMatches => 'This phone now matches the backup.';

  @override
  String restoreNowHoldsFrom(String from) {
    return 'This phone now holds the backup from $from.';
  }

  @override
  String restoreNowMatchesFrom(String from) {
    return 'This phone now matches the backup from $from.';
  }

  @override
  String get restoreHeadBefore => 'Before';

  @override
  String get restoreHeadPhone => 'On this phone';

  @override
  String get restoreHeadBackup => 'In the backup';

  @override
  String get restoreNewestExpense => 'Newest expense';

  @override
  String restoreRowSpoken(String label, String shown, String backup) {
    return '$label: $shown on this phone, $backup in the backup';
  }

  @override
  String restoreRowSpokenSame(String label, String shown, String before) {
    return '$label: $shown on this phone, was $before. Same as the backup';
  }

  @override
  String restoreRowSpokenTurned(
    String label,
    String shown,
    String before,
    String backup,
  ) {
    return '$label: $shown on this phone, was $before. $backup in the backup';
  }

  @override
  String get restoreOnlyHereLost => 'What is only on this phone would be lost';

  @override
  String restoreAddedAfterLost(String day) {
    return 'Everything added after $day would be lost';
  }

  @override
  String get restoreBackupSaved => 'Backup saved.';

  @override
  String get restoreBackupHandedOff => 'Backup sent to the share sheet.';

  @override
  String get restoreBackupShared => 'Backup shared.';

  @override
  String get restoreBackupSavedMessage =>
      'Restore can open it from where you saved it.';

  @override
  String get restoreBackupHandedOffMessage =>
      'Check it arrived where you sent it.';

  @override
  String get restoreBackupSharedMessage =>
      'Today’s data can come back from that file.';

  @override
  String get restoreProgress => 'Restoring your backup… Keep Monivo open.';

  @override
  String get restoreRefusedNewerTitle => 'This backup needs a newer Monivo';

  @override
  String get restoreRefusedExportTitle => 'This is an export, not a backup';

  @override
  String get restoreRefusedDamagedTitle => 'This file can’t be restored';

  @override
  String get restoreRefusedDamaged =>
      'It isn\'t a Monivo backup, or it is damaged.';

  @override
  String get restoreRefusedReadTitle => 'Couldn’t read this backup';

  @override
  String get restoreRefusedTryLater => 'Try again in a moment.';

  @override
  String get restoreUpdateMonivo => 'Update Monivo';

  @override
  String get backupNewerPlain =>
      'This backup is from a newer version of Monivo. Update Monivo, then restore it.';

  @override
  String backupNewerVersions(String made, String here) {
    return 'It was made with Monivo $made. This phone has $here. Update Monivo, then restore it.';
  }

  @override
  String get backupIsExport =>
      'This is a Monivo export, not a backup, so it can\'t replace your data. To add its records, use Import instead. Nothing was changed.';

  @override
  String get backupShareText => 'Monivo backup';

  @override
  String get exportShareText => 'Monivo export';

  @override
  String get settingsRecordsCheckUnavailable =>
      'The records check is unavailable.';

  @override
  String get settingsRecordsCheckFailed =>
      'Couldn\'t check your records. Try again.';

  @override
  String get settingsLoadFailed => 'Couldn\'t load your settings. Try again.';

  @override
  String get currencySaveFailed => 'Couldn\'t save the currency. Try again.';

  @override
  String get currencyCodeEmpty => 'Currency code cannot be empty.';

  @override
  String get settingsRemindersSaveFailed =>
      'Couldn\'t save your notification settings. Try again.';

  @override
  String get settingsRemindersNotScheduled =>
      'Settings saved, but reminders couldn\'t be scheduled. Check that Monivo may send notifications in your device settings.';

  @override
  String get settingsRemindersUpdated => 'Notifications updated.';

  @override
  String get settingsUnlockMonivo => 'Unlock Monivo';

  @override
  String get settingsLockConfirmOn => 'Confirm to enable biometric lock';

  @override
  String get settingsLockConfirmOff => 'Confirm to disable biometric lock';

  @override
  String get settingsLockStillOff =>
      'Not confirmed, so the app lock is still off.';

  @override
  String get settingsLockStillOn =>
      'Not confirmed, so the app lock is still on.';

  @override
  String get settingsLockSaveFailed =>
      'Couldn\'t save the app lock setting. Try again.';

  @override
  String get exportFailed => 'Couldn\'t export your data. Try again.';

  @override
  String get exportCsvSaved => 'Spreadsheet saved.';

  @override
  String get exportCsvShared => 'Spreadsheet shared.';

  @override
  String get exportCsvHandedOff =>
      'Spreadsheet sent to the share sheet. Check it arrived where you sent it.';

  @override
  String get exportCsvCancelled =>
      'Spreadsheet not sent. Nothing was kept on this phone.';

  @override
  String get exportJsonSaved => 'Data file saved.';

  @override
  String get exportJsonShared => 'Data file shared.';

  @override
  String get exportJsonHandedOff =>
      'Data file sent to the share sheet. Check it arrived where you sent it.';

  @override
  String get exportJsonCancelled =>
      'Data file not sent. Nothing was kept on this phone.';

  @override
  String settingsImportUndone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import undone. $count expenses taken back out.',
      one: 'Import undone. $count expense taken back out.',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportUndoFailed =>
      'Couldn\'t undo the import. Try again.';

  @override
  String get settingsImportInvalid =>
      'This file couldn\'t be imported. Use a CSV with date, amount and category columns, or a JSON file exported from Monivo.';

  @override
  String get settingsImportFailed => 'Couldn\'t import the file. Try again.';

  @override
  String get backupSavedInfo =>
      'Backup saved. Restore can open it from where you saved it.';

  @override
  String get backupHandedOffInfo =>
      'Backup sent to the share sheet. Check it arrived where you sent it.';

  @override
  String get backupNotSavedInfo =>
      'Backup not saved. Nothing was kept on this phone.';

  @override
  String get backupCreateFailed => 'Couldn\'t create the backup. Try again.';

  @override
  String get restoreDoneInfo => 'Backup restored.';

  @override
  String get restoreInvalidFile =>
      'This file isn\'t a Monivo backup, or it is damaged. Nothing was changed.';

  @override
  String get restoreFailedInfo => 'Couldn\'t restore the backup. Try again.';

  @override
  String get settingsBudgetAmountUpdated => 'Budget amount updated.';

  @override
  String get settingsBudgetAmountFailed =>
      'Couldn\'t change the budget amount. Try again.';

  @override
  String get settingsBudgetAmountZero =>
      'Budget amount must be greater than zero.';

  @override
  String settingsBudgetAmountTooLarge(String max) {
    return 'Budget amount must be less than $max.';
  }

  @override
  String get settingsNewPeriodStarted => 'New budget period started.';

  @override
  String get settingsNewPeriodFailed =>
      'Couldn\'t start a new budget period. Try again.';

  @override
  String get settingsImportData => 'Import data';

  @override
  String get settingsImportDataDetail =>
      'From a spreadsheet (CSV) or data file (JSON). Adds to what is here.';

  @override
  String get restoreFromBackup => 'Restore from backup';

  @override
  String get restoreFromBackupDetail =>
      'Replaces everything on this phone. You see what is in it first.';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportSubtitle =>
      'Creates a file to share, keep or open in another app.';

  @override
  String get exportCsvTitle => 'Spreadsheet (CSV)';

  @override
  String get exportCsvDetail =>
      'Your expenses, one row each, with date, time, amount, category, budget and note. Opens in Excel, Numbers or Google Sheets.';

  @override
  String get exportJsonTitle => 'Data file (JSON)';

  @override
  String get exportJsonDetail =>
      'All your data in one file: budgets, expenses, bills and Pay later tabs. Settings stay on this phone. Import adds it to what is on a phone; to replace everything, use Back up and Restore.';

  @override
  String get backupSheetSubtitle =>
      'One file with all your budgets, expenses, bills and settings. Keep it somewhere safe.';

  @override
  String get backupToDevice => 'Save to this device';

  @override
  String get backupToDeviceDetail =>
      'Choose a folder, such as Downloads or Files. Restore can open it from there.';

  @override
  String get backupShare => 'Share';

  @override
  String get backupShareDetail =>
      'Send it to Google Drive, email or another app, to keep a copy off this phone.';

  @override
  String get settingsCsvTitle => 'Import this file?';

  @override
  String settingsCsvSkipAlready(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are already in Monivo ($rows).',
      one: '$count is already in Monivo ($rows).',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipNoAmount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count have no amount ($rows).',
      one: '$count has no amount ($rows).',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipUnreadable(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count couldn’t be read ($rows).',
      one: '$count couldn’t be read ($rows).',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipCurrency(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count are in a currency none of your budgets use ($rows). Amounts are never converted.',
      one:
          '$count is in a currency none of your budgets use ($rows). Amounts are never converted.',
    );
    return '$_temp0';
  }

  @override
  String get settingsCsvNothingNew => 'Nothing new to import';

  @override
  String settingsCsvSpanTotal(String days, String total) {
    return '$days, $total in all';
  }

  @override
  String get settingsCsvInto => 'Into';

  @override
  String settingsCsvRowsWontCome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows won’t come in',
      one: '$count row won’t come in',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvRowsSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows will be skipped',
      one: '$count row will be skipped',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvRowsOutside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows outside its budget’s dates',
      one: '$count row outside its budget’s dates',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvOutsideKept(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rows: kept, but no budget counts them.',
      one: '$rows: kept, but no budget counts it.',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count expenses',
      one: 'Import $count expense',
    );
    return '$_temp0';
  }

  @override
  String get settingsCsvNewBudget => 'A new budget';

  @override
  String get settingsCsvSomeBudget => 'A budget';

  @override
  String settingsSentenceEnd(String text) {
    return '$text.';
  }

  @override
  String get settingsCsvCoverAll => 'Its dates cover every row.';

  @override
  String settingsCsvCoverSome(int covered, int count) {
    return 'Its dates cover $covered of $count rows.';
  }

  @override
  String settingsCsvInBudget(int count, String name) {
    return '$count in $name';
  }

  @override
  String settingsCsvAsFileSays(String list) {
    return '$list, as the file says.';
  }

  @override
  String get settingsCsvMadeForThese => 'Made for these expenses, this month.';

  @override
  String settingsCsvIntoChange(String title) {
    return 'Into $title. Change budget';
  }

  @override
  String settingsCsvIntoDetail(String title, String detail) {
    return 'Into $title. $detail';
  }

  @override
  String settingsCsvBudgetLine(String amount, String span) {
    return '$amount · $span';
  }

  @override
  String get settingsCsvDashTo => ' to ';

  @override
  String settingsCsvLeftMoves(String from, String to) {
    return 'Left today goes from $from to $to.';
  }

  @override
  String settingsCsvDayBeforeOver(String from, String to, String over) {
    return 'They’re dated before today, so Today’s Safe Spending goes from $from to $to, and today is $over over.';
  }

  @override
  String settingsCsvDayBeforeLeft(String from, String to, String left) {
    return 'They’re dated before today, so Today’s Safe Spending goes from $from to $to, leaving $left for today.';
  }

  @override
  String settingsCsvDayOver(String from, String to, String over) {
    return 'Today’s Safe Spending goes from $from to $to, and today is $over over.';
  }

  @override
  String settingsCsvDayLeft(String from, String to, String left) {
    return 'Today’s Safe Spending goes from $from to $to, leaving $left for today.';
  }

  @override
  String get settingsCsvImportInto => 'Import into';

  @override
  String get settingsCsvNeverConverted => 'Amounts are never converted.';

  @override
  String settingsCsvTargetLine(String line, int covered, int count) {
    return '$line. Its dates cover $covered of $count.';
  }

  @override
  String get settingsImportNothingNew => 'Nothing new to import.';

  @override
  String get settingsImportNewerKept =>
      'Where both had a copy, the newer one was kept.';

  @override
  String settingsImportExpensesImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses imported',
      one: '$count expense imported',
    );
    return '$_temp0';
  }

  @override
  String settingsImportExpensesTotal(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses $total imported',
      one: '$count expense $total imported',
    );
    return '$_temp0';
  }

  @override
  String settingsImportExpensesUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses updated',
      one: '$count expense updated',
    );
    return '$_temp0';
  }

  @override
  String settingsImportAdded(String list) {
    return '$list added';
  }

  @override
  String settingsImportUpdated(String list) {
    return '$list updated';
  }

  @override
  String settingsImportKindAdded(int count, String names) {
    return '$count added, $names.';
  }

  @override
  String settingsImportKindUpdated(int count, String names) {
    return '$count updated to a newer copy, $names.';
  }

  @override
  String settingsImportNamesMore(String list, int count) {
    return '$list and $count more';
  }

  @override
  String settingsImportGroupWords(String days, String amount) {
    return '$days, $amount';
  }

  @override
  String settingsImportAlready(int count) {
    return '$count already in Monivo';
  }

  @override
  String settingsImportAlreadyNoneNew(int count) {
    return '$count already in Monivo, none new';
  }

  @override
  String settingsImportUnreadable(int count) {
    return '$count couldn’t be read';
  }

  @override
  String settingsImportOtherCurrency(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are in a currency their budget doesn’t use',
      one: '$count is in a currency their budget doesn’t use',
    );
    return '$_temp0';
  }

  @override
  String settingsImportUpdatedNewer(int count) {
    return '$count updated to a newer copy';
  }

  @override
  String get settingsImportNewerDetail =>
      'The file’s copy was newer than yours.';

  @override
  String get settingsImportSameDetail =>
      'The same as yours, so they were left as they were.';

  @override
  String settingsImportSetAside(String bill, String amount, String budget) {
    return '$bill $amount is set aside from $budget.';
  }

  @override
  String settingsImportExpensesAdded(int count) {
    return '$count added.';
  }

  @override
  String settingsImportExpensesAddedInto(int count, String list) {
    return '$count added, $list.';
  }

  @override
  String settingsImportCategoriesReplaced(String words) {
    return 'Replaced by the file’s list. $words';
  }

  @override
  String settingsImportNotImported(int count) {
    return '$count not imported';
  }

  @override
  String settingsImportFrom(String file) {
    return 'From $file';
  }

  @override
  String settingsImportFromNewer(String file) {
    return 'From $file. Where both had a copy, the newer one was kept.';
  }

  @override
  String get settingsImportUndo => 'Undo this import';

  @override
  String settingsImportWhyDated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count are dated before today, so it changed at once.',
      one: 'It is dated before today, so it changed at once.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportWhyBill(String bill) {
    return '$bill is now set aside, so it changed at once.';
  }

  @override
  String get settingsImportWhyFile => 'The file changed it at once.';

  @override
  String settingsImportTodayOver(String amount) {
    return 'Today is $amount over.';
  }

  @override
  String settingsImportLeftToday(String amount) {
    return '$amount is left today.';
  }

  @override
  String settingsImportTodayTitle(String from, String to) {
    return 'Today’s Safe Spending $from → $to';
  }

  @override
  String settingsImportTodaySpoken(String from, String to, String detail) {
    return 'Today’s Safe Spending went from $from to $to. $detail';
  }

  @override
  String get settingsIntegrityTitle => 'Records check';

  @override
  String get settingsIntegrityAnExpense => 'An expense';

  @override
  String get settingsIntegrityABill => 'A bill';

  @override
  String get settingsIntegrityABillPayment => 'A bill payment';

  @override
  String get settingsIntegrityARepeat => 'A repeat';

  @override
  String get settingsIntegrityARecord => 'A record';

  @override
  String settingsIntegrityDated(String name, String date) {
    return '$name, $date';
  }

  @override
  String settingsIntegrityBillName(String name) {
    return '$name, bill';
  }

  @override
  String settingsIntegrityBudgetName(String name) {
    return '$name, budget';
  }

  @override
  String settingsIntegrityRepeatName(String name) {
    return '$name, repeating expense';
  }

  @override
  String get settingsIntegrityExpenseBudgetGone =>
      'Its budget was deleted, so no budget counts it.';

  @override
  String get settingsIntegrityExpenseCategoryGone =>
      'Its category was deleted. Choose another in the expense.';

  @override
  String get settingsIntegrityExpenseAmount =>
      'Its amount isn’t above zero, so totals can’t count it.';

  @override
  String get settingsIntegrityBudgetDates => 'It ends before it starts.';

  @override
  String get settingsIntegrityBudgetAmount => 'Its amount can’t be read.';

  @override
  String get settingsIntegrityBudgetSetAside =>
      'Its set-aside or savings goal is below zero.';

  @override
  String get settingsIntegrityBillAmount => 'Its amount isn’t above zero.';

  @override
  String get settingsIntegrityBillBudgetGone =>
      'Linked to a budget that was deleted, so it isn’t set aside.';

  @override
  String get settingsIntegrityBillCurrency =>
      'Its currency isn’t its budget’s, so it can’t be set aside.';

  @override
  String get settingsIntegrityBillPaymentLeft =>
      'It’s marked unpaid, but its payment is still recorded.';

  @override
  String get settingsIntegrityPaymentBillGone =>
      'Its bill was deleted. The payment stays in your history.';

  @override
  String get settingsIntegrityRepeatingCategoryGone =>
      'Its category was deleted.';

  @override
  String get settingsIntegrityUnknown =>
      'Something in it doesn’t match the rest of your records.';

  @override
  String get settingsIntegrityBackupNotSaved =>
      'Backup not saved. Nothing has changed.';

  @override
  String get settingsIntegrityBackedUp => 'Backed up just now';

  @override
  String get settingsIntegrityChecked => 'Checked just now';

  @override
  String get settingsIntegrityPassedTitle => 'Everything looks good';

  @override
  String get settingsIntegrityPassed =>
      'Budgets, expenses, bills and their links are all consistent.';

  @override
  String settingsIntegrityIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records need a look',
      one: '$count record needs a look',
    );
    return '$_temp0';
  }

  @override
  String get settingsIntegrityBackUpFirst =>
      'Back up before you fix them, so nothing is lost.';

  @override
  String settingsIntegrityMore(int count) {
    return '…and $count more';
  }

  @override
  String get settingsIntegrityMoved => 'Moved. A budget counts it now.';

  @override
  String get settingsIntegrityBackingUp => 'Backing up…';

  @override
  String get settingsIntegrityBackUpNow => 'Back up now';

  @override
  String get settingsIntegrityMove => 'Move to a budget';

  @override
  String get settingsIntegrityOpenExpense => 'Open expense';

  @override
  String get settingsIntegrityOpenBudget => 'Open budget';

  @override
  String get settingsIntegrityOpenBill => 'Open bill';

  @override
  String get themeSystemDetail => 'Follow device theme';

  @override
  String get themeLightDetail => 'Always use light theme';

  @override
  String get themeDarkDetail => 'Always use dark theme';

  @override
  String get paletteDefault => 'Default';

  @override
  String get paletteDefaultDetail => 'Tangerine & navy';

  @override
  String get paletteLilac => 'Lilac';

  @override
  String get paletteLilacDetail => 'Leaf green on lilac';

  @override
  String get paletteButter => 'Butter';

  @override
  String get paletteButterDetail => 'Ultramarine on butter';

  @override
  String get palettePool => 'Pool';

  @override
  String get palettePoolDetail => 'Grape on pool blue';

  @override
  String get palettePistachio => 'Pistachio';

  @override
  String get palettePistachioDetail => 'Raspberry on pistachio';

  @override
  String get paletteRose => 'Rose';

  @override
  String get paletteRoseDetail => 'Bottle green on rose';

  @override
  String get paletteTitle => 'Colour palette';

  @override
  String paletteUsePalette(String name) {
    return 'Use $name';
  }

  @override
  String paletteIsOn(String name) {
    return '$name is on';
  }

  @override
  String get paletteUseTheme => 'Use this theme';

  @override
  String get paletteHeading => 'Palette';

  @override
  String get themeHeading => 'Theme';

  @override
  String get themeLightWord => 'light';

  @override
  String get themeDarkWord => 'dark';

  @override
  String themeFollowsPhone(String mode) {
    return 'Follows your phone, $mode now.';
  }

  @override
  String paletteChipInUseSpoken(String name, String description) {
    return '$name palette, $description, in use';
  }

  @override
  String paletteChipSpoken(String name, String description) {
    return '$name palette, $description';
  }

  @override
  String palettePreviewSpoken(
    String name,
    String mode,
    String daily,
    String spent,
    String left,
    String bill,
    String billAmount,
    String periodSpent,
    String bills,
    String kept,
    String savings,
  ) {
    return 'Preview of Today in $name, $mode: $daily today, $spent spent and $left left on the line, $bill $billAmount set aside, and This budget: $periodSpent spent, bills $bills, kept aside $kept, savings goal $savings. Nothing changes until you tap Use';
  }

  @override
  String get palettePreviewBand => 'Preview, until you tap Use';

  @override
  String paletteYoursNow(String name) {
    return '$name, yours now';
  }

  @override
  String paletteCompareSpoken(String name) {
    return 'Compare with $name, your palette now';
  }

  @override
  String paletteCompareValue(int percent, String tried, String yours) {
    return '$percent% $tried, the rest $yours';
  }

  @override
  String get paletteTodayWord => 'today';

  @override
  String get paletteThisBudget => 'This budget';

  @override
  String get paletteSampleElectricity => 'Electricity';

  @override
  String get paletteSampleWater => 'Water';

  @override
  String get paletteSampleBudget => 'December';

  @override
  String get paletteSampleTea => 'Tea';

  @override
  String get paletteSampleLunch => 'Lunch';

  @override
  String get paletteSampleAuto => 'Auto';

  @override
  String get paletteColourSpent => 'spent';

  @override
  String get paletteColourBills => 'bills';

  @override
  String get paletteColourKept => 'kept aside';

  @override
  String get paletteColourSavings => 'savings goal';

  @override
  String get paletteColourOver => 'over';

  @override
  String get paletteShapeSpent => 'The ring still marks where spent ends.';

  @override
  String get paletteShapeBills => 'Bills still show as squares.';

  @override
  String get paletteShapeKept => 'Kept aside still shows as a diamond.';

  @override
  String get paletteShapeSavings => 'The savings goal still shows as a ring.';

  @override
  String get paletteShapeOver => 'Over still shows with a cross.';

  @override
  String paletteCloseNote(
    String mode,
    String name,
    String colour,
    String shape,
  ) {
    return 'In $mode, $name’s line is close to the $colour colour. $shape';
  }

  @override
  String get currencySearchHint => 'Search by name or code';

  @override
  String currencyNoMatch(String query) {
    return 'No currency matches \"$query\"';
  }

  @override
  String get currencyNotChosen => 'Not chosen';

  @override
  String get currencyChange => 'Change currency';

  @override
  String get updateOpenFailed =>
      'Couldn\'t open the release page. Tap Update to try again.';

  @override
  String get updateInvalidLink => 'This update\'s link isn\'t valid.';

  @override
  String get updateCopyLink => 'Copy link';

  @override
  String get updateLinkCopied => 'Link copied';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String get updateAvailableBody =>
      'A newer release is on GitHub. Update opens its page in your browser, where you can download and install it. Nothing is installed automatically.';

  @override
  String get updateCurrentVersion => 'Current version';

  @override
  String get updateLatestVersion => 'Latest version';

  @override
  String get updateWhatsNew => 'What\'s new';

  @override
  String get updateUpdate => 'Update';

  @override
  String get updateSkipVersion => 'Skip this version';

  @override
  String get converterTitle => 'Convert a price';

  @override
  String get converterConvert => 'Convert';

  @override
  String converterUseInExpense(String answer) {
    return 'Use $answer in a new expense';
  }

  @override
  String converterUse(String answer) {
    return 'Use $answer';
  }

  @override
  String get converterFrom => 'Convert from';

  @override
  String get converterTo => 'Convert to';

  @override
  String get converterListPartial =>
      'Connect to the internet to see every currency.';

  @override
  String converterCurrencyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count currencies',
    );
    return '$_temp0';
  }

  @override
  String converterExpenseNote(String source, String rate) {
    return '$source at $rate';
  }

  @override
  String converterAmountSpoken(String amount, String name) {
    return 'Amount $amount, $name';
  }

  @override
  String converterCurrencySpoken(String name) {
    return 'Currency: $name. Change';
  }

  @override
  String converterSwapSpoken(String from, String to) {
    return 'Swap: convert from $from to $to';
  }

  @override
  String converterIntoSpoken(String name) {
    return 'Into: $name. Change';
  }

  @override
  String converterIntoBudgetSpoken(String name) {
    return 'Into: $name, your budget’s currency. Change';
  }

  @override
  String get converterGettingRate => 'Getting today\'s rate…';

  @override
  String get converterGetRate => 'Get today\'s rate';

  @override
  String get converterTypeAmount => 'Type an amount';

  @override
  String converterIsAboutSpoken(String source, String answer) {
    return '$source is about $answer';
  }

  @override
  String get converterIsAbout => 'is about';

  @override
  String converterCantGoInto(String words, String word) {
    return '$words can’t go into a $word budget.';
  }

  @override
  String converterBudgetIsIn(String words, String word) {
    return 'Your budget is in $words, so a $word answer can’t be added as an expense.';
  }

  @override
  String converterShowIn(String words) {
    return 'Show in $words';
  }

  @override
  String converterRateFor(String rate, String one) {
    return '$rate for $one';
  }

  @override
  String get converterNoConnection =>
      'An internet connection is required to get the exchange rate for this currency pair.';

  @override
  String get converterTimeout =>
      'The exchange-rate service took too long to respond. Check your connection and try again.';

  @override
  String converterUnsupported(String base, String quote) {
    return 'The rate provider doesn\'t publish a rate for $base → $quote. Try a different currency.';
  }

  @override
  String get converterServiceDown =>
      'The exchange-rate service is temporarily unavailable. Please try again in a few minutes.';

  @override
  String get converterBadResponse =>
      'The exchange-rate service sent an unexpected response. Please try again later.';

  @override
  String get converterOfflineTitle => 'You\'re offline';

  @override
  String get converterFailedTitle => 'Couldn\'t get the rate';

  @override
  String converterFetchedAt(String day, String time) {
    return 'Fetched $day, $time';
  }

  @override
  String converterSavedAt(String day, String time) {
    return 'Saved $day, $time';
  }

  @override
  String converterDayTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get converterToday => 'today';

  @override
  String get converterYesterday => 'yesterday';

  @override
  String get converterSameCurrency => 'Same currency.';

  @override
  String get converterLeadOffline => 'Offline';

  @override
  String get converterLeadFailed => 'Couldn\'t update';

  @override
  String converterSavedShort(String day) {
    return 'Saved rate, $day.';
  }

  @override
  String converterSavedShortOld(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saved rate, $day, $count days old.',
      one: 'Saved rate, $day, $count day old.',
    );
    return '$_temp0';
  }

  @override
  String converterSavedLong(String lead, String day, String rate) {
    return '$lead. Saved rate of $day: $rate. Not a bank rate.';
  }

  @override
  String converterSavedLongOld(
    int count,
    String lead,
    String day,
    String rate,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$lead. Saved rate of $day, $count days old: $rate. Not a bank rate.',
      one: '$lead. Saved rate of $day, $count day old: $rate. Not a bank rate.',
    );
    return '$_temp0';
  }

  @override
  String converterRateShort(String day) {
    return 'Rate of $day. Not a bank rate.';
  }

  @override
  String converterRateLong(String rate, String day, String when) {
    return '$rate. Reference rate of $day, checked $when. Not a bank rate.';
  }

  @override
  String converterNoRateTitle(String word) {
    return 'No $word rate on this phone yet';
  }

  @override
  String get converterNoRateBody =>
      'Connect once to get today\'s rate. It is kept for when you are offline; an older rate shows its date.';

  @override
  String get tabletHomeShowMap => 'Show the budget’s map';

  @override
  String get tabletHomeHideMap => 'Hide the budget’s map';

  @override
  String get tabletHomeDetails => 'Details';

  @override
  String get payLaterToday => 'today';

  @override
  String get payLaterTomorrow => 'tomorrow';

  @override
  String payLaterSettleUpWhen(String when) {
    return 'Settle up $when';
  }

  @override
  String get payLaterArchived => 'Archived';

  @override
  String payLaterAmountOverdue(String amount) {
    return '$amount overdue';
  }

  @override
  String payLaterOwesSpoken(String amount) {
    return 'owes $amount';
  }

  @override
  String payLaterInCreditAmount(String amount) {
    return 'In credit $amount';
  }

  @override
  String payLaterInCreditSpoken(String amount) {
    return 'in credit $amount';
  }

  @override
  String get payLaterNothingYet => 'Nothing yet';

  @override
  String get payLaterOverdue => 'Overdue';

  @override
  String get payLaterPayWhenYouLike => 'Pay when you like';

  @override
  String get payLaterSomethingOverdue => 'Something is overdue';

  @override
  String get payLaterHomeNothingOwedSpoken =>
      'Pay later, nothing owed. Your tabs are settled';

  @override
  String get payLaterTabsSettled => 'Your tabs are settled';

  @override
  String payLaterNextSettleUp(String when) {
    return 'Next settle-up $when';
  }

  @override
  String payLaterHomeOwedSpoken(String amount) {
    return 'Pay later, owed $amount';
  }

  @override
  String get payLaterYouOwe => 'You owe';

  @override
  String get payLaterPurchase => 'Purchase';

  @override
  String get payLaterCouldntLoadTabs => 'Couldn\'t load your tabs.';

  @override
  String get payLaterLoadingTabs => 'Loading tabs';

  @override
  String get payLaterSelectorEmpty =>
      'A tab keeps track of what you owe a place that lets you pay later.';

  @override
  String get payLaterCreateFirstTab => 'Create your first tab';

  @override
  String get payLaterTab => 'Tab';

  @override
  String payLaterTabInCurrency(String tab, String currency) {
    return '$tab · In $currency';
  }

  @override
  String get payLaterCouldntSettle => 'Couldn\'t settle up. Try again.';

  @override
  String get payLaterCouldntUndo => 'Couldn\'t undo. Try again.';

  @override
  String payLaterSentences(String first, String second) {
    return '$first. $second';
  }

  @override
  String payLaterKindArchived(String kind) {
    return '$kind, archived';
  }

  @override
  String payLaterNothingOwedIn(String currency) {
    return 'Nothing owed in $currency';
  }

  @override
  String payLaterOwedAfter(String amount) {
    return 'Owed after: $amount';
  }

  @override
  String payLaterInCreditAfter(String amount) {
    return 'In credit after: $amount';
  }

  @override
  String payLaterTabUnarchived(String tab) {
    return '$tab unarchived';
  }

  @override
  String get payLaterCouldntUnarchive =>
      'Couldn\'t unarchive the tab. Try again.';

  @override
  String get payLaterTabNotFound => 'Tab not found';

  @override
  String get payLaterMayBeDeleted => 'It may have been deleted.';

  @override
  String get payLaterBackToPayLater => 'Back to Pay later';

  @override
  String get payLaterEditTab => 'Edit tab';

  @override
  String get payLaterMore => 'More';

  @override
  String get payLaterUnarchive => 'Unarchive';

  @override
  String get payLaterArchive => 'Archive';

  @override
  String get payLaterDeleteTab => 'Delete tab';

  @override
  String get payLaterSettleDatePassed =>
      'The last settle-up date has passed. Purchases since then aren\'t part of any settle-up until you pick the next date.';

  @override
  String get payLaterSetDate => 'Set date';

  @override
  String get payLaterArchivedOwes =>
      'This tab is archived but still owes money. It counts in your totals until settled.';

  @override
  String get payLaterArchivedCredit => 'This tab is archived but holds credit.';

  @override
  String get payLaterArchivedNoPurchases =>
      'Archived tabs can\'t take new purchases.';

  @override
  String get payLaterAddToTab => 'Add to tab';

  @override
  String get payLaterRecordPartPayment => 'Record a part payment';

  @override
  String payLaterPaymentOf(String amount) {
    return 'Payment of $amount';
  }

  @override
  String payLaterPaidOn(String day) {
    return 'Paid $day';
  }

  @override
  String get payLaterEditPayment => 'Edit payment';

  @override
  String get payLaterDeletePayment => 'Delete payment';

  @override
  String get payLaterDeletePaymentTitle => 'Delete this payment?';

  @override
  String payLaterOwedAgain(String amount, String tab) {
    return '$amount will be owed again on $tab.';
  }

  @override
  String get payLaterNothingOwedAgain => 'Nothing will be owed again.';

  @override
  String payLaterCreditGoesDown(String tab, String amount) {
    return '$tab\'s credit goes down by $amount.';
  }

  @override
  String payLaterStillOwes(String tab, String amount) {
    return '$tab still owes $amount. Settle it first, then archive it.';
  }

  @override
  String payLaterHoldsCredit(String tab, String amount) {
    return '$tab holds $amount in credit. Add a purchase to use it, or lower the payment that left it, then archive the tab.';
  }

  @override
  String get payLaterCantArchiveYet => 'Can\'t archive yet';

  @override
  String get payLaterDeleteTabTitle => 'Delete this tab?';

  @override
  String payLaterDeleteTabBody(String tab) {
    return '\"$tab\" has no purchases or payments, so nothing else changes.';
  }

  @override
  String get payLaterOwedWord => 'owed';

  @override
  String get payLaterInCreditWord => 'in credit';

  @override
  String get payLaterCouldntOpenTab => 'Couldn\'t open this tab.';

  @override
  String get payLaterDiscardChanges => 'Discard changes?';

  @override
  String get payLaterDiscardPayment => 'Discard this payment?';

  @override
  String get payLaterChangesNotSaved => 'Your changes haven\'t been saved.';

  @override
  String get payLaterEnteredNotSaved => 'What you entered hasn\'t been saved.';

  @override
  String get payLaterEnterAmountAboveZero => 'Enter an amount above zero.';

  @override
  String payLaterPaymentUpTo(String amount) {
    return 'This payment can be up to $amount.';
  }

  @override
  String payLaterYouOweOnTab(String amount) {
    return 'You owe $amount on this tab.';
  }

  @override
  String get payLaterPaidOnHelp => 'Paid on';

  @override
  String get payLaterPaymentUpdated => 'Payment updated';

  @override
  String get payLaterTabSettled => 'Tab settled';

  @override
  String get payLaterPaymentRecorded => 'Payment recorded';

  @override
  String get payLaterCouldntSavePayment =>
      'Couldn\'t save the payment. Try again.';

  @override
  String get payLaterCouldntRecordPayment =>
      'Couldn\'t record the payment. Try again.';

  @override
  String get payLaterRecordPayment => 'Record payment';

  @override
  String payLaterTabYouOwe(String tab, String amount) {
    return '$tab · You owe $amount';
  }

  @override
  String get payLaterPaidToday => 'Paid today';

  @override
  String get payLaterNoteOptional => 'Note (optional)';

  @override
  String get payLaterChooseWhatThisPays => 'Choose what this pays';

  @override
  String get payLaterOldestFirst =>
      'Otherwise the oldest purchases are paid first';

  @override
  String payLaterChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chosen',
      one: '$count chosen',
    );
    return '$_temp0';
  }

  @override
  String get payLaterSaveChanges => 'Save changes';

  @override
  String payLaterDayOwes(String day, String amount) {
    return '$day · owes $amount';
  }

  @override
  String get payLaterChargeLink => 'Total is different?';

  @override
  String get payLaterChargeTitle => 'Check the total';

  @override
  String get payLaterChargeFieldLabel => 'What they say you owe';

  @override
  String payLaterChargeThisTab(String amount) {
    return 'This tab $amount';
  }

  @override
  String get payLaterChargeDifference => 'Difference';

  @override
  String get payLaterChargeEmptyHint => 'Type the total they gave you.';

  @override
  String get payLaterChargeAddDifference => 'Add the difference';

  @override
  String payLaterChargeCounted(String category, String day) {
    return 'Counted as $category spending $day.';
  }

  @override
  String payLaterChargeOnDay(String day) {
    return 'on $day';
  }

  @override
  String get payLaterChargeChangeDate => 'Change the date';

  @override
  String get payLaterChargeDateHelp => 'Charged on';

  @override
  String payLaterChargeAlreadyOver(String before, String after) {
    return 'You\'re already over today: $before becomes $after.';
  }

  @override
  String payLaterChargeGoesOver(String zero, String over) {
    return 'Left today goes to $zero, and you\'re $over over today.';
  }

  @override
  String payLaterChargeLeftToday(String before, String after) {
    return 'Left today goes from $before to $after.';
  }

  @override
  String get payLaterChargeNoBudget =>
      'This charge needs a budget in the same currency as the tab.';

  @override
  String get payLaterChargeReasonLabel => 'What\'s it for? (optional)';

  @override
  String get payLaterChargeDelivery => 'Delivery';

  @override
  String get payLaterChargeService => 'Service charge';

  @override
  String get payLaterChargeOther => 'Other';

  @override
  String get payLaterChargeExtra => 'Extra charge';

  @override
  String payLaterChargeAdd(String amount) {
    return 'Add $amount charge';
  }

  @override
  String payLaterChargeAddAndSettle(String total) {
    return 'Add and settle up $total';
  }

  @override
  String get payLaterChargeBigWarning =>
      'That\'s more than double the tab. Check the total.';

  @override
  String get payLaterChargeTotalIsRight => 'The total is right';

  @override
  String get payLaterChargeCheckAmount => 'Check the amount';

  @override
  String get payLaterChargeBigChecked =>
      'More than double the tab. You\'ve checked it.';

  @override
  String payLaterChargeLess(String amount) {
    return '$amount less than the tab. A purchase may be wrong, or a payment wasn\'t recorded. Tap the wrong one to fix it.';
  }

  @override
  String get payLaterChargeShowPurchases => 'Show the purchases';

  @override
  String payLaterChargeRecordPayment(String amount) {
    return 'Record a $amount payment';
  }

  @override
  String get payLaterChargeKeepAsIs => 'Keep the tab as it is';

  @override
  String get payLaterChargeSame => 'Same as the tab. Nothing to change.';

  @override
  String get payLaterChargeAdding => 'Adding…';

  @override
  String get payLaterChargeSaveFailed =>
      'Couldn\'t add the charge. The tab hasn\'t changed. Try again.';

  @override
  String payLaterChargeAdded(String note, String tab, String owed) {
    return '$note added. $tab now owes $owed.';
  }

  @override
  String payLaterChargeAddedAndSettled(String note, String tab, String paid) {
    return '$note added and $tab settled: $paid. Undo takes back both.';
  }

  @override
  String payLaterChargeSettleFailed(String note) {
    return '$note added, but settling up didn\'t work. Try Settle up again.';
  }

  @override
  String payLaterChargeBridge(String extra) {
    return '$extra more than this tab. If something was added, add it as a charge first.';
  }

  @override
  String payLaterChargePayOnly(String owed) {
    return 'Pay $owed only';
  }

  @override
  String get payLaterNoTabsYet => 'No tabs yet';

  @override
  String get payLaterEmptyBody =>
      'A tab keeps track of what you owe a place that lets you pay later, like a cafeteria or a corner shop.';

  @override
  String get payLaterCreateTab => 'Create a tab';

  @override
  String get payLaterArchivedHasBalance => 'Archived, has a balance';

  @override
  String get payLaterArchivedTabs => 'Archived tabs';

  @override
  String payLaterArchivedNothingOwed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tabs with nothing owed',
      one: '$count tab with nothing owed',
    );
    return '$_temp0';
  }

  @override
  String payLaterArchivedStillOwe(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names are archived but still owe money. They count in your totals until settled.',
      one:
          '$names is archived but still owes money. It counts in your totals until settled.',
    );
    return '$_temp0';
  }

  @override
  String payLaterArchivedHoldCredit(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names are archived but hold credit, so they stay listed here.',
      one: '$names is archived but holds credit, so it stays listed here.',
    );
    return '$_temp0';
  }

  @override
  String payLaterNamesTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String get payLaterLoadingYourTabs => 'Loading your tabs';

  @override
  String get payLaterWhenAskedSub => 'No settle-up day, never overdue';

  @override
  String get payLaterMoreSubNew =>
      'Other days, another day of the month, or dates you pick';

  @override
  String get payLaterMoreSubEdit => 'Other days or dates you pick';

  @override
  String get payLaterMoreTitle => 'Something else';

  @override
  String get payLaterSectionSub =>
      'Each date is when something bought today is due.';

  @override
  String get payLaterRhythmWhenAsked => 'When asked';

  @override
  String get payLaterRhythmEveryDay => 'Every day';

  @override
  String get payLaterRhythmEveryWeek => 'Every week';

  @override
  String payLaterRhythmEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every $count day',
    );
    return '$_temp0';
  }

  @override
  String payLaterRhythmMonthlyOn(String ordinal) {
    return 'Every month on the $ordinal';
  }

  @override
  String get payLaterRhythmManual => 'On a date you pick';

  @override
  String get payLaterUseThisDate => 'Use this date';

  @override
  String payLaterUseRhythm(String rhythm) {
    return 'Use $rhythm';
  }

  @override
  String payLaterOverdueUpTo(String to, String since) {
    return 'Purchases up to $to would be overdue since $since.';
  }

  @override
  String payLaterOverdueOn(String to, String since) {
    return 'Purchases on $to would be overdue since $since.';
  }

  @override
  String payLaterOverdueFromTo(String from, String to, String since) {
    return 'Purchases from $from to $to would be overdue since $since.';
  }

  @override
  String get payLaterOffsetOnTheDay => 'on the day';

  @override
  String get payLaterOffsetDayBefore => 'the day before';

  @override
  String get payLaterOffsetWeekBefore => 'a week before';

  @override
  String payLaterOffsetDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '$count day before',
    );
    return '$_temp0';
  }

  @override
  String get payLaterOffsetLabelOnTheDay => 'On the day';

  @override
  String get payLaterOffsetLabelDayBefore => '1 day before';

  @override
  String get payLaterOffsetLabelWeekBefore => '1 week before';

  @override
  String payLaterOffsetLabelDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '$count day before',
    );
    return '$_temp0';
  }

  @override
  String get payLaterDiscardTab => 'Discard this tab?';

  @override
  String get payLaterTabSaved => 'Tab saved';

  @override
  String get payLaterTabAdded => 'Tab added';

  @override
  String get payLaterNoSettleDateSet => 'No settle-up date set';

  @override
  String payLaterNextWhen(String when) {
    return 'Next: $when';
  }

  @override
  String payLaterAsNow(String text) {
    return '$text, as now';
  }

  @override
  String get payLaterNoReminderWhenAsked =>
      'No settle-up day, so nothing to remind you about.';

  @override
  String get payLaterPickDateForReminder =>
      'Pick a settle-up date under Something else to get a reminder.';

  @override
  String get payLaterBeforeSettleDay => 'Before the settle-up day';

  @override
  String payLaterReminderSub(String day, String time, String offset) {
    return '$day, $time, $offset';
  }

  @override
  String get payLaterNoDefaultCategory => 'no default category';

  @override
  String payLaterNewPurchasesGoTo(String category) {
    return 'new purchases go to $category';
  }

  @override
  String get payLaterNoContact => 'no contact';

  @override
  String get payLaterContactSaved => 'contact saved';

  @override
  String get payLaterNoteSaved => 'note saved';

  @override
  String get payLaterFixedPurchases => 'Fixed: this tab has purchases.';

  @override
  String get payLaterFixedPayments => 'Fixed: this tab has payments.';

  @override
  String get payLaterFixedBoth => 'Fixed: this tab has purchases and payments.';

  @override
  String get payLaterNameError => 'Enter a name of 1 to 100 characters.';

  @override
  String get payLaterCurrency => 'Currency';

  @override
  String get payLaterCurrencyFixedOnce =>
      'Fixed once the tab has purchases or payments.';

  @override
  String get payLaterTabName => 'Tab name';

  @override
  String get payLaterTabNameHint => 'Office canteen, corner shop, a friend…';

  @override
  String get payLaterType => 'Type';

  @override
  String get payLaterMoreFold => 'Contact, note and defaults';

  @override
  String get payLaterAddTab => 'Add tab';

  @override
  String get payLaterNewPurchasesGoToLabel => 'New purchases go to';

  @override
  String get payLaterNoDefaultCategoryLabel => 'No default category';

  @override
  String get payLaterContact => 'Contact';

  @override
  String get payLaterContactHint => 'Phone, person or place';

  @override
  String get payLaterNote => 'Note';

  @override
  String get payLaterReminderComes => 'Reminder comes';

  @override
  String get payLaterKindEveryFewDays => 'Every few days';

  @override
  String get payLaterKindMonthDay => 'A day each month';

  @override
  String get payLaterKindPickDates => 'Dates I pick';

  @override
  String get payLaterKindOfRhythm => 'Kind of rhythm';

  @override
  String get payLaterUse => 'Use';

  @override
  String get payLaterDaysError => 'Enter a number of days from 1 to 365.';

  @override
  String get payLaterEvery => 'Every';

  @override
  String get payLaterDaysSuffix => 'days';

  @override
  String get payLaterStarting => 'Starting';

  @override
  String get payLaterMonthDayError => 'Choose a day of the month from 1 to 31.';

  @override
  String get payLaterDayOfMonth => 'Day of the month';

  @override
  String get payLaterSettleDate => 'Settle-up date';

  @override
  String get payLaterPickADate => 'Pick a date';

  @override
  String get payLaterHintDays => 'From 1 to 365.';

  @override
  String get payLaterHintMonth =>
      'From 1 to 31. Days 29 to 31 fall on the last day of shorter months.';

  @override
  String get payLaterHintPick =>
      'Nothing repeats: you pick each settle-up date.';

  @override
  String payLaterHintNext(String lead) {
    return '$lead Next settle-up: ';
  }

  @override
  String payLaterHintThen(String day) {
    return ', then $day';
  }

  @override
  String payLaterHintJoins(String rhythm) {
    return '. It joins the list as “$rhythm”, selected.';
  }

  @override
  String payLaterPreview(String name, String kind, String title, String sub) {
    return 'Preview: $name, $kind. $title, $sub';
  }

  @override
  String payLaterPreviewValue(
    String name,
    String kind,
    String title,
    String sub,
    String value,
  ) {
    return 'Preview: $name, $kind. $title, $sub, $value';
  }

  @override
  String get payLaterRemindMe => 'Remind me';

  @override
  String get payLaterImpactCheckFailed =>
      'Couldn\'t check this purchase\'s payments. Try again.';

  @override
  String get payLaterImpactDeleteFailed =>
      'Couldn\'t delete the expense. Try again.';

  @override
  String get payLaterImpactSaveFailed =>
      'Couldn\'t save your changes. Try again.';

  @override
  String get payLaterImpactDeleteTitle => 'Delete this purchase?';

  @override
  String get payLaterImpactSaveTitle => 'Save this change?';

  @override
  String payLaterImpactPaid(String amount) {
    return '$amount already paid on this purchase';
  }

  @override
  String payLaterImpactStays(String amount) {
    return '$amount stays paid';
  }

  @override
  String payLaterImpactKeepCredit(String paid, String stays, String amount) {
    return '$paid: $stays, and $amount will stay on the tab as credit.';
  }

  @override
  String payLaterImpactKeepMove(
    String paid,
    String stays,
    String amount,
    String towards,
  ) {
    return '$paid: $stays, and $amount will go towards $towards.';
  }

  @override
  String payLaterImpactKeepMoveCredit(
    String paid,
    String stays,
    String moved,
    String towards,
    String credit,
  ) {
    return '$paid: $stays, $moved will go towards $towards, and $credit will stay on the tab as credit.';
  }

  @override
  String payLaterImpactCreditOnly(String paid) {
    return '$paid will stay on the tab as credit.';
  }

  @override
  String payLaterImpactMoveOnly(String paid, String towards) {
    return '$paid will go towards $towards.';
  }

  @override
  String payLaterImpactMoveCredit(
    String paid,
    String moved,
    String towards,
    String credit,
  ) {
    return '$paid: $moved will go towards $towards, and $credit will stay on the tab as credit.';
  }

  @override
  String payLaterImpactNoUndo(String outcome) {
    return '$outcome You can\'t undo this.';
  }

  @override
  String payLaterTargetsMore(String first, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first and $count other purchases',
      one: '$first and $count other purchase',
    );
    return '$_temp0';
  }

  @override
  String payLaterYourDayPurchases(String day) {
    return 'your $day purchases';
  }

  @override
  String payLaterYourDayPurchase(String day) {
    return 'your $day purchase';
  }

  @override
  String payLaterYourNotePurchases(String note, String day) {
    return 'your \"$note\" purchases on $day';
  }

  @override
  String payLaterNoteOn(String note, String day) {
    return '\"$note\" on $day';
  }

  @override
  String get payLaterTabsStillHere =>
      'Your tabs are still on this device. Try again in a moment.';

  @override
  String get payLaterTabStillHere =>
      'It\'s still on this device. Try again in a moment.';

  @override
  String payLaterTabArchived(String tab) {
    return '$tab archived';
  }

  @override
  String get payLaterCouldntArchive => 'Couldn\'t archive the tab. Try again.';

  @override
  String get payLaterTabDeleted => 'Tab deleted';

  @override
  String get payLaterCouldntDeleteTab => 'Couldn\'t delete the tab. Try again.';

  @override
  String get payLaterPaymentDeleted => 'Payment deleted';

  @override
  String get payLaterCouldntDeletePayment =>
      'Couldn\'t delete the payment. Try again.';

  @override
  String get payLaterCouldntSaveTab => 'Couldn\'t save the tab. Try again.';

  @override
  String get payLaterCouldntOpenTabTitle => 'Couldn\'t open this tab';

  @override
  String get payLaterChooseCurrency => 'Choose a currency.';

  @override
  String get payLaterSettleDateNotPast =>
      'Choose a settle-up date that is today or later.';

  @override
  String get payLaterReminderRange =>
      'Choose a reminder from 0 to 7 days before.';

  @override
  String get payLaterOtherCurrency =>
      'This tab\'s figures are in another currency.';

  @override
  String get payLaterCurrencyCantChange =>
      'This tab already has purchases or payments, so its currency can\'t change.';

  @override
  String get payLaterSettleBeforeArchive =>
      'Settle this tab before archiving it. It still owes money or holds credit.';

  @override
  String get payLaterCantDeleteUsed =>
      'This tab has purchases or payments, so it can\'t be deleted. Archive it instead.';

  @override
  String get payLaterChosenNotOnTab =>
      'Some chosen purchases are not on this tab.';

  @override
  String get payLaterPaymentCantMove => 'A payment can\'t move to another tab.';

  @override
  String get payLaterPaymentOtherTab => 'This payment belongs to another tab.';

  @override
  String get payLaterPaymentNotFound => 'Payment not found';

  @override
  String get payLaterPaymentFutureDate =>
      'The payment date can\'t be after today.';

  @override
  String get payLaterMoreThanOwed => 'That\'s more than this tab owes.';

  @override
  String get payLaterTabArchivedPickAnother =>
      'This tab is archived. Pick another tab.';

  @override
  String get payLaterBudgetNotFound => 'Budget not found';

  @override
  String payLaterTabInOtherCurrency(String currency) {
    return 'This tab is in $currency. Pick a budget in $currency.';
  }

  @override
  String get payLaterBillNotOnTab =>
      'A bill payment can\'t go on a Pay later tab.';

  @override
  String get payLaterExpenseNotFound => 'Expense not found';

  @override
  String get payLaterReminderChannelName => 'Pay later reminders';

  @override
  String get payLaterReminderChannelDescription =>
      'Reminders before a tab\'s settle-up day';

  @override
  String get payLaterReminderTitle => 'Settle-up reminder';

  @override
  String payLaterReminderToday(String tab) {
    return '$tab: settle-up day';
  }

  @override
  String payLaterReminderInDays(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tab: settle-up in $count days',
      one: '$tab: settle-up in $count day',
    );
    return '$_temp0';
  }

  @override
  String get loanNotFound => 'This loan is no longer here.';

  @override
  String get loanEnterAmount => 'Enter an amount above zero.';

  @override
  String get loanNameError => 'Enter a name of up to 100 characters.';

  @override
  String get loanDateInFuture => 'The date can’t be in the future.';

  @override
  String get loanDueBeforeStart => 'The due date can’t be before the loan.';

  @override
  String get loanNothingOwed => 'Nothing is owed on this loan.';

  @override
  String loanTooMuch(String amount) {
    return 'Only $amount is still owed.';
  }

  @override
  String loanBelowRepaid(String amount) {
    return '$amount is already repaid or let go, so the loan can’t be less than that.';
  }

  @override
  String loanRepaymentBeforeStart(String date) {
    return 'A repayment can’t be before the loan itself, on $date.';
  }

  @override
  String loanStartAfterRepayment(String date) {
    return 'The first repayment was on $date, so the loan can’t be later than that.';
  }

  @override
  String get loanLockedByRepayments =>
      'This can’t change once something was repaid.';

  @override
  String get loanCantDeleteRepaid =>
      'This loan has repayments, so it can’t be deleted. Cancel it instead.';

  @override
  String get loanIsCancelled => 'This loan is cancelled. Bring it back first.';

  @override
  String get loanBudgetGone => 'That budget is no longer here.';

  @override
  String loanBudgetCurrency(String budget) {
    return '$budget uses another currency.';
  }

  @override
  String loanBudgetDates(String date, String budget, String range) {
    return '$date is outside $budget, which runs $range.';
  }

  @override
  String get loanSaveFailed => 'Couldn’t save this. Try again.';

  @override
  String budgetLoanCurrencyLocked(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count loan movements in this budget are in $currency, so its currency can\'t change.',
      one:
          '$count loan movement in this budget is in $currency, so its currency can\'t change.',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteLoansLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count payments for money lent or borrowed stay on their loans, no longer from a budget.',
      one:
          '$count payment for money lent or borrowed stays on its loan, no longer from a budget.',
    );
    return '$_temp0';
  }

  @override
  String closeClosedLeft(String name, String amount) {
    return '$name closed with $amount left';
  }

  @override
  String closeClosedShort(String name, String amount) {
    return '$name closed $amount short';
  }

  @override
  String closeResultLeft(String amount) {
    return 'closed with $amount left';
  }

  @override
  String closeResultShort(String amount) {
    return 'closed $amount short';
  }

  @override
  String lineStopLoanPart(String title, String amount) {
    return 'pay $title back $amount, set aside';
  }

  @override
  String homeReasonLoansShort(String amount) {
    return 'After money lent and paid back, this budget is $amount short.';
  }

  @override
  String homeAmountLeftBorrowed(String amount) {
    return '$amount left, with borrowed money';
  }

  @override
  String homePartLoans(String amount) {
    return '$amount to pay back';
  }

  @override
  String get homeLentAndBorrowed => 'Lent and borrowed';

  @override
  String get homeToPayBack => 'To pay back';

  @override
  String get homeOpenLoan => 'Open loan';

  @override
  String get homeLoanSub =>
      'Money you borrowed. Set aside, so today’s amount already allows for it';

  @override
  String homePayBackLine(String title, String date) {
    return 'Pay $title back, $date';
  }

  @override
  String notifyLoansShort(String budget, String amount) {
    return '$budget is $amount short after money lent and paid back. Nothing is free to spend today.';
  }

  @override
  String notifyEndedLeft(String name, String amount) {
    return '$name ended with $amount left';
  }

  @override
  String notifyEndedShort(String name, String amount) {
    return '$name ended $amount short';
  }

  @override
  String planTrackLent(String label, String amount) {
    return '$label, lent out $amount';
  }

  @override
  String budgetLeftAtClose(String amount) {
    return '$amount left at the close';
  }

  @override
  String budgetShortAtClose(String amount) {
    return '$amount short at the close';
  }

  @override
  String budgetClosedTrackShort(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return 'Of $budget: spent $spent, then $left short when $name closed';
  }

  @override
  String budgetNewEndsEarlyShort(
    String name,
    String date,
    String left,
    String next,
  ) {
    return '$name ends $date, $left short. Anything you add today goes to $next.';
  }

  @override
  String reportHandOverShort(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  ) {
    return '$amount to $date. Today’s Safe Spending is $today, worked out from $active alone; the $result $ended was short isn’t taken off.';
  }

  @override
  String reportHandOverToStartShort(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '$amount to $date, $daily a day from then. The $result $ended was short isn’t taken off.';
  }

  @override
  String get budgetRowShort => 'short';

  @override
  String budgetRowShortSpoken(String amount) {
    return '$amount short';
  }

  @override
  String settingsDataLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count loans',
      one: '$count loan',
    );
    return '$_temp0';
  }

  @override
  String get settingsKindLoans => 'Loans';

  @override
  String settingsImportLoansKept(String names) {
    return '$names stayed as it was: with the file’s repayments, more would be repaid than was lent.';
  }

  @override
  String get loansTab => 'Loans';

  @override
  String get loansOwedToYou => 'Owed to you';

  @override
  String get loansYouOwe => 'You owe';

  @override
  String loansOfLent(String amount) {
    return 'of $amount lent';
  }

  @override
  String loansOfBorrowed(String amount) {
    return 'of $amount borrowed';
  }

  @override
  String loansOverdueAmount(String amount) {
    return '$amount overdue';
  }

  @override
  String loansNext(String day) {
    return 'Next $day';
  }

  @override
  String get loansNextToday => 'Next is today';

  @override
  String get loansNothingSoon => 'Nothing due soon';

  @override
  String get loansWhichSide => 'Money lent or borrowed';

  @override
  String get loansMoneyLent => 'Money lent';

  @override
  String get loansMoneyBorrowed => 'Money borrowed';

  @override
  String get loansLend => 'Lend';

  @override
  String get loansBorrow => 'Borrow';

  @override
  String loansAnd(String first, String second) {
    return '$first and $second';
  }

  @override
  String get loansFilterShow => 'Show';

  @override
  String get loansFilterAll => 'All';

  @override
  String get loansFilterActive => 'Active';

  @override
  String get loansFilterOverdue => 'Overdue';

  @override
  String get loansFilterSettled => 'Settled';

  @override
  String loansFilterSpoken(int count, String filter) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$filter, $count loans',
      one: '$filter, $count loan',
    );
    return '$_temp0';
  }

  @override
  String loanLeft(String amount) {
    return '$amount left';
  }

  @override
  String loanRepaidAmount(String amount) {
    return '$amount repaid';
  }

  @override
  String loanLetGoAmount(String amount) {
    return '$amount let go';
  }

  @override
  String get loanNotCounted => 'not counted';

  @override
  String loanDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days late',
      one: '$count day late',
    );
    return '$_temp0';
  }

  @override
  String loanLateDue(String late, String day) {
    return '$late, due $day';
  }

  @override
  String loanDueInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Due $day, in $count days',
      one: 'Due $day, in $count day',
    );
    return '$_temp0';
  }

  @override
  String loanDue(String day) {
    return 'Due $day';
  }

  @override
  String get loanDueToday => 'Due today';

  @override
  String loanAlsoSetAside(String due) {
    return '$due · set aside';
  }

  @override
  String get loanNoDueDate => 'No due date';

  @override
  String loanSettledOn(String day) {
    return 'Settled $day';
  }

  @override
  String loanCancelledOn(String day) {
    return 'Cancelled $day';
  }

  @override
  String loanOfRepaid(String repaid, String original) {
    return '$repaid of $original repaid';
  }

  @override
  String get loanRecordRepayment => 'Record repayment';

  @override
  String loanRecordRepaymentFor(String name) {
    return 'Record repayment, $name';
  }

  @override
  String loansTodayStop(String day) {
    return 'Today, $day';
  }

  @override
  String get loansFinished => 'Finished';

  @override
  String get loansNoneOverdue => 'Nothing is overdue.';

  @override
  String get loansNoneSettled => 'Nothing settled yet.';

  @override
  String get loansNoneOwesYou => 'Nobody owes you anything.';

  @override
  String get loansNoneYouOwe => 'You owe nothing.';

  @override
  String get loansNoneLent => 'You haven’t lent anything.';

  @override
  String get loansNoneBorrowed => 'You haven’t borrowed anything.';

  @override
  String get loansSearch => 'Search loans by name';

  @override
  String get loansSearchHint => 'Search by name';

  @override
  String loansNoOne(String query) {
    return 'No one called “$query”.';
  }

  @override
  String loansNoOneHere(String query) {
    return 'No one called “$query” here.';
  }

  @override
  String get loansClearSearch => 'Clear search';

  @override
  String get loansEmptyTitle => 'Nothing lent or borrowed yet';

  @override
  String get loansEmptyBody =>
      'Keep track of money between you and someone else. It never counts as spending or income, but it does change what’s left in your budget.';

  @override
  String get loansILentMoney => 'I lent money';

  @override
  String get loansIBorrowedMoney => 'I borrowed money';

  @override
  String get loansErrorTitle => 'Your loans didn’t open';

  @override
  String get loansErrorBody =>
      'Nothing is lost: they’re saved on this phone. Your budget figures still count them.';

  @override
  String get loansLoading => 'Loading your loans';

  @override
  String get loanStillToComeBack => 'still to come back';

  @override
  String get loanStillToPayBack => 'still to pay back';

  @override
  String get loanRepaidWord => 'repaid';

  @override
  String get loanLetGoWord => 'let go';

  @override
  String get loanLentCancelled => 'lent, then cancelled';

  @override
  String get loanBorrowedCancelled => 'borrowed, then cancelled';

  @override
  String get loanGiveMoreTime => 'Give more time';

  @override
  String get loanChangeDate => 'Change the date';

  @override
  String get loanNewDueDate => 'New due date';

  @override
  String get loanLeftOut => 'Left out of every total';

  @override
  String get loanYouLent => 'You lent';

  @override
  String get loanYouBorrowed => 'You borrowed';

  @override
  String loanDayFrom(String day, String budget) {
    return '$day, from $budget';
  }

  @override
  String loanDayInto(String day, String budget) {
    return '$day, into $budget';
  }

  @override
  String loanDayNoBudget(String day) {
    return '$day, no budget';
  }

  @override
  String loanTheyRepaid(String name) {
    return '$name repaid';
  }

  @override
  String get loanYouRepaid => 'You repaid';

  @override
  String get loanNothingLeft => 'Nothing left';

  @override
  String get loanEarlier => 'Earlier repayments';

  @override
  String loanSpan(String first, String last) {
    return '$first to $last';
  }

  @override
  String get loanLetGo => 'Let go';

  @override
  String loanNoMoneyMoved(String day) {
    return '$day, no money moved';
  }

  @override
  String loanDueBack(String day) {
    return 'Due back $day';
  }

  @override
  String loanPayBackBy(String day) {
    return 'Pay back by $day';
  }

  @override
  String loanWasDue(String day) {
    return 'Was due $day';
  }

  @override
  String loanInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'In $count day',
    );
    return '$_temp0';
  }

  @override
  String get loanThatsToday => 'That’s today';

  @override
  String get loanWheneverSuits => 'Repaid whenever suits';

  @override
  String get loanWhenAsked => 'Pay back when asked';

  @override
  String loanSetAsideIn(String amount, String budget) {
    return '$amount set aside in $budget';
  }

  @override
  String loanRepaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repayments',
      one: '$count repayment',
    );
    return '$_temp0';
  }

  @override
  String loanDaysAfterLent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days after you lent it',
      one: '$count day after you lent it',
    );
    return '$_temp0';
  }

  @override
  String loanDaysAfterBorrowed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days after you borrowed it',
      one: '$count day after you borrowed it',
    );
    return '$_temp0';
  }

  @override
  String get loanSameDay => 'the same day';

  @override
  String loanRecordLeft(String amount) {
    return 'Record repayment, $amount left';
  }

  @override
  String loanReminderAt(String day, String time) {
    return '$day, $time';
  }

  @override
  String get loanReminderOff => 'Off';

  @override
  String loanLastReminder(String day) {
    return 'Last one sent $day';
  }

  @override
  String get loanContact => 'Contact';

  @override
  String get loanCopied => 'Copied';

  @override
  String loanAlsoOwesYou(String name, String amount) {
    return '$name also owes you $amount';
  }

  @override
  String loanYouAlsoOwe(String name, String amount) {
    return 'You also owe $name $amount';
  }

  @override
  String get loanEdit => 'Edit loan';

  @override
  String get loanMarkSettled => 'Mark as settled';

  @override
  String get loanCancel => 'Cancel loan';

  @override
  String get loanCancelHint => 'Stops counting it, keeps the history';

  @override
  String get loanDelete => 'Delete loan';

  @override
  String get loanDeleteHint => 'Added by mistake? This removes it';

  @override
  String get loanBringBack => 'Bring it back';

  @override
  String get loanBringBackHint => 'It counts in your budgets again';

  @override
  String get loanMore => 'More for this loan';

  @override
  String get loanBackToLoans => 'Back to loans';

  @override
  String get loanGoneTitle => 'Loan not found';

  @override
  String get loanGoneBody => 'It may have been deleted.';

  @override
  String get loanTodaysAmount => 'Today’s amount';

  @override
  String loanTodaysAmountIn(String budget) {
    return 'Today’s amount in $budget';
  }

  @override
  String get loanNoChange => 'no change';

  @override
  String loanBecomes(String label, String before, String after) {
    return '$label: $before becomes $after';
  }

  @override
  String loanStays(String label, String amount) {
    return '$label: stays $amount';
  }

  @override
  String loanWillBeShort(String budget, String amount) {
    return '$budget will be $amount short.';
  }

  @override
  String get loanCanStillSave => 'You can still save this.';

  @override
  String get loanCancelTitle => 'Cancel this loan?';

  @override
  String get loanCancelBody =>
      'It stays in your list with its full history, but nothing on it counts. You can bring it back.';

  @override
  String get loanKeepIt => 'Keep it';

  @override
  String get loanEndedRecord => 'Its record changes. It has ended';

  @override
  String get loanCountAgainTitle => 'Count it again?';

  @override
  String loanOwesAgain(String name, String amount) {
    return '$name will owe you $amount again.';
  }

  @override
  String loanYouOweAgain(String name, String amount) {
    return 'You’ll owe $name $amount again.';
  }

  @override
  String get loanLeaveIt => 'Leave it';

  @override
  String get loanCountAgain => 'Count it again';

  @override
  String get loanNew => 'New loan';

  @override
  String get loanILent => 'I lent';

  @override
  String get loanIBorrowed => 'I borrowed';

  @override
  String get loanWhichWay => 'Which way the money went';

  @override
  String get loanYouLentThis => 'You lent this';

  @override
  String get loanYouBorrowedThis => 'You borrowed this';

  @override
  String get loanFixed => 'Fixed, because part of it is settled';

  @override
  String get loanCashOnly =>
      'Cash only. A purchase to pay off goes in Pay later.';

  @override
  String loanFromBudget(String budget) {
    return 'From $budget';
  }

  @override
  String loanIntoBudget(String budget) {
    return 'Into $budget';
  }

  @override
  String get loanNoBudget => 'No budget';

  @override
  String get loanOn => 'On';

  @override
  String get loanLentTo => 'Lent to';

  @override
  String get loanBorrowedFrom => 'Borrowed from';

  @override
  String get loanPeople => 'People you’ve used before';

  @override
  String loanEffectLeaves(String budget) {
    return 'It leaves $budget, but it isn’t spending.';
  }

  @override
  String loanEffectAdds(String budget) {
    return 'It adds to $budget, but it isn’t income.';
  }

  @override
  String get loanEffectNone =>
      'No budget changes. The loan is still tracked here.';

  @override
  String loanEffectEnded(String budget) {
    return '$budget has ended. Only its record changes; today’s amount stays as it is.';
  }

  @override
  String get loanEffectNoChange => 'No budget changes.';

  @override
  String get loanInAWeek => 'In a week';

  @override
  String get loanInAMonth => 'In a month';

  @override
  String loanEndOf(String budget) {
    return 'End of $budget';
  }

  @override
  String get loanDueDate => 'Due date';

  @override
  String get loanSetItAside => 'Set it aside to repay';

  @override
  String loanSetItAsideSub(String budget, String day) {
    return 'Held back in $budget until $day, like a bill';
  }

  @override
  String get loanMoreTitle => 'Reminder, contact and note';

  @override
  String loanReminderOn(String day) {
    return 'Reminder $day';
  }

  @override
  String get loanRemindSub =>
      'Before it’s due, on the day, and once more if it’s late';

  @override
  String get loanRemindNeedsDate => 'Add a due date to get a reminder.';

  @override
  String get loanContactLabel => 'Phone or email (optional)';

  @override
  String get loanNoteLabel => 'Note (optional)';

  @override
  String get loanSaveLent => 'Save as lent';

  @override
  String get loanSaveBorrowed => 'Save as borrowed';

  @override
  String loanSaveLentAmount(String amount) {
    return 'Save $amount as lent';
  }

  @override
  String loanSaveBorrowedAmount(String amount) {
    return 'Save $amount as borrowed';
  }

  @override
  String get loanSaveChanges => 'Save changes';

  @override
  String get loanAddName => 'Add a name.';

  @override
  String get loanAddAmount => 'Add an amount.';

  @override
  String loanMinSettled(String amount) {
    return '$amount of it is already settled, so it can’t be less.';
  }

  @override
  String get loanDiscardNew => 'Discard this loan?';

  @override
  String get loanFormFailed => 'This didn’t open';

  @override
  String get loanFormFailedBody => 'Nothing is lost. Try again.';

  @override
  String loanNameRepays(String name) {
    return '$name repays';
  }

  @override
  String loanRepayName(String name) {
    return 'Repay $name';
  }

  @override
  String get loanEditRepayment => 'Edit repayment';

  @override
  String loanNameOwes(String name) {
    return '$name owes';
  }

  @override
  String get loanStillOwed => 'Still owed';

  @override
  String get loanLetRestGo => 'Let the rest go';

  @override
  String loanTooMuchThey(String amount, String name) {
    return 'That’s $amount more than $name still owes.';
  }

  @override
  String loanTooMuchYou(String amount, String name) {
    return 'That’s $amount more than you still owe $name.';
  }

  @override
  String loanUse(String amount) {
    return 'Use $amount';
  }

  @override
  String loanOnlyOwed(String amount) {
    return 'Only $amount was owed.';
  }

  @override
  String get loanWhyOwnMoney => 'Not income: it’s your own money coming back.';

  @override
  String loanWhyFromSetAside(String budget) {
    return 'Paid from what $budget set aside. Not spending.';
  }

  @override
  String loanWhyOtherPays(String budget, String holder) {
    return 'Paid by $budget, so $holder no longer holds it back.';
  }

  @override
  String get loanWhyGivingBack =>
      'Not spending: you’re giving back what you borrowed.';

  @override
  String loanWhyNoBudgetHeld(String holder) {
    return 'No budget pays this. $holder no longer holds it back.';
  }

  @override
  String loanWhyEnded(String budget) {
    return '$budget has ended, so today’s amount stays as it is.';
  }

  @override
  String loanWhyEndedHeld(String budget, String holder) {
    return '$budget has ended, so only its record changes. $holder no longer holds it back.';
  }

  @override
  String get loanWhyNoMoney => 'No money moves. The history stays.';

  @override
  String loanWhyNoMoneyHeld(String holder, String amount) {
    return 'No money moves. $holder no longer holds $amount back.';
  }

  @override
  String loanRecordAmount(String amount) {
    return 'Record $amount';
  }

  @override
  String loanRecordAndLetGo(String amount, String rest) {
    return 'Record $amount, let $rest go';
  }

  @override
  String loanLetAmountGo(String amount) {
    return 'Let $amount go';
  }

  @override
  String get loanRemoveRepayment => 'Remove this repayment';

  @override
  String get loanPaidOnHelp => 'Repaid on';

  @override
  String get loanDiscardRepayment => 'Discard this repayment?';

  @override
  String get loanSettleTitle => 'Settle this loan';

  @override
  String get loanWhatHappened => 'What happened';

  @override
  String loanTheyRepaidRest(String name) {
    return '$name repaid the rest';
  }

  @override
  String get loanIRepaidRest => 'I repaid the rest';

  @override
  String get loanRecordedAsRepayment => 'It’s recorded as a repayment';

  @override
  String get loanILetGo => 'I’m letting the rest go';

  @override
  String loanTheyLetGo(String name) {
    return '$name let the rest go';
  }

  @override
  String get loanSettledNoMoney => 'Settled without money moving';

  @override
  String get loanWhichBudgetLeave => 'Which budget did it leave?';

  @override
  String get loanWhichBudgetInto => 'Which budget did it go into?';

  @override
  String loanADayFor(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount a day for $count days',
      one: '$amount a day for $count day',
    );
    return '$_temp0';
  }

  @override
  String get loanBudgetEnded => 'This budget has ended';

  @override
  String get loanMoneyElsewhere =>
      'Money from somewhere else. Nothing changes.';

  @override
  String loanRecorded(String amount, String left) {
    return '$amount recorded. $left left.';
  }

  @override
  String loanRepaidFullThey(String name) {
    return '$name has repaid this loan in full.';
  }

  @override
  String get loanRepaidFullYou => 'You’ve repaid this loan in full.';

  @override
  String loanSettledLetGo(String amount) {
    return 'Settled. $amount let go.';
  }

  @override
  String loanSettledBoth(String amount, String rest) {
    return 'Settled. $amount repaid, $rest let go.';
  }

  @override
  String get loanRepaymentChanged => 'Repayment changed.';

  @override
  String get loanRepaymentRemoved => 'Repayment removed.';

  @override
  String get loanCancelledNotice => 'Loan cancelled. Its history is kept.';

  @override
  String get loanCountingAgain => 'Counting it again.';

  @override
  String get loanDeleted => 'Loan deleted.';

  @override
  String loanLentNotice(String amount, String name) {
    return '$amount lent to $name.';
  }

  @override
  String loanBorrowedNotice(String amount, String name) {
    return '$amount borrowed from $name.';
  }

  @override
  String get loanChangesSaved => 'Changes saved.';

  @override
  String loanNowDue(String day) {
    return 'Now due $day.';
  }

  @override
  String loanTailToday(String amount) {
    return 'Today’s amount is $amount.';
  }

  @override
  String loanTailBudget(String budget, String amount) {
    return '$budget is $amount a day.';
  }

  @override
  String loanTailShort(String budget, String amount) {
    return '$budget is $amount short.';
  }

  @override
  String loanPayoffMore(String amount, String day) {
    return '$amount more a day, to $day';
  }

  @override
  String loanPayoffLess(String amount, String day) {
    return '$amount less a day, to $day';
  }

  @override
  String loanPayoffMoreIn(String amount, String budget, String day) {
    return '$amount more a day in $budget, to $day';
  }

  @override
  String loanPayoffLessIn(String amount, String budget, String day) {
    return '$amount less a day in $budget, to $day';
  }

  @override
  String get loanReminderChannelName => 'Loan reminders';

  @override
  String get loanReminderChannelDescription =>
      'When money you lent or borrowed is due';

  @override
  String loanRemindBackTomorrow(String name) {
    return 'Due back tomorrow: $name';
  }

  @override
  String loanRemindBackToday(String name) {
    return 'Due back today: $name';
  }

  @override
  String loanRemindPayTomorrow(String name) {
    return 'Pay back tomorrow: $name';
  }

  @override
  String loanRemindPayToday(String name) {
    return 'Pay back today: $name';
  }

  @override
  String loanRemindLate(String name) {
    return 'One day late: $name';
  }

  @override
  String get loanRemindBodyLent =>
      'Repaid already? Record it. Or give more time.';

  @override
  String get loanRemindBodyBorrowed => 'Paid it back? Record it in Monivo.';

  @override
  String homeLessSetAside(int count, String total, String amount, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$total less $amount for bills and money to pay back, over $count days, today to $end.',
      one:
          '$total less $amount for bills and money to pay back, over $count day, today to $end.',
    );
    return '$_temp0';
  }

  @override
  String planTrackPayBack(String label, String amount) {
    return '$label, to pay back $amount';
  }

  @override
  String get loanOpenPayLater => 'Open Pay later';

  @override
  String loanOwesInAll(String name, String amount) {
    return '$name owes you $amount in all';
  }

  @override
  String loanYouOweInAll(String name, String amount) {
    return 'You owe $name $amount in all';
  }

  @override
  String loanWhyMoved(String wanted, String budget) {
    return '$wanted doesn’t cover this date, so $budget is used.';
  }

  @override
  String budgetFormOutsideLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count payments for money lent or borrowed fall outside these dates, so they no longer count here',
      one:
          '$count payment for money lent or borrowed falls outside these dates, so it no longer counts here',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteAsideLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It stops keeping money aside for $count loans you owe.',
      one: 'It stops keeping money aside for $count loan you owe.',
    );
    return '$_temp0';
  }
}
