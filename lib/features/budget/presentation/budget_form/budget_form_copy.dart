import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../dashboard/presentation/line/not_running_copy.dart';

/// The budget form's words (the spec, PRODUCT terms).
abstract final class BudgetFormCopy {
  static const String newTitle = 'New budget';
  static const String editTitle = 'Edit budget';
  static const String nextTitle = 'Next period';

  static const String name = 'Name';
  static const String nameHint = 'e.g. Personal, Trip, Wedding';
  static const String total = 'Total amount';
  static const String daily = 'Amount a day';
  static const String byDay = 'Work it out from a daily amount';
  static const String byTotal = 'Enter the total instead';
  static const String savedAsTotal = 'Saved as the budget amount';

  static const String dates = 'Dates';
  static const String starts = 'Starts';
  static const String ends = 'Ends';
  static const String to = 'to';

  static const String keptAside = 'Kept aside';
  static const String savingsGoal = 'Savings goal';
  static const String notSet = 'Not set';
  static const String setAsideHint =
      'Both optional. Set aside first, so they aren’t in the daily amount.';

  static const String look = 'Look and notes';
  static const String lookHint =
      'Optional. Helps you tell budgets apart in lists.';
  static const String notes = 'Notes';
  static const String notesHint = 'Anything to remember about this budget';

  static const String create = 'Create budget';
  static const String save = 'Save changes';

  /// "10 days, the first and last included"; "30 days, like December".
  static String days(int n, {String? like}) => like != null
      ? '${NotRunningCopy.days(n)}, like $like'
      : n == 1
      ? '1 day'
      : '$n days, the first and last included';

  /// Under the dates of a next period whose own dates have passed: "From
  /// today, as long as Summer 2026: 92 days. Its next dates, 1 Sep – 1 Dec,
  /// have passed." A budget of about a month runs a month from today.
  static String restarted({
    required String name,
    required int days,
    required bool sameLength,
    required String passed,
  }) =>
      '${sameLength ? 'From today, as long as $name: $days days.' : 'From today, a month, like $name.'} '
      'Its next dates, $passed, have passed.';

  /// "Copied from December: the amount, currency, set-asides and look. The
  /// dates carry on from its end."
  static String copiedFrom(String name, {bool fromToday = false}) =>
      'Copied from $name: the amount, currency, set-asides and look. The '
      '${fromToday ? 'dates start today.' : 'dates carry on from its end.'}';

  /// What's folded under "Look and notes".
  static String lookSummary({
    required String? icon,
    required String? colour,
    required bool note,
    String? sameAs,
  }) {
    final parts = [?icon, ?colour, if (note) 'a note'];
    final what = parts.isEmpty
        ? 'No icon, colour or note'
        : NotRunningCopy.andList(parts);
    final cap = '${what[0].toUpperCase()}${what.substring(1)}';
    return sameAs == null
        ? cap
        : 'Same as $sameAs: ${cap[0].toLowerCase()}'
              '${cap.substring(1)}';
  }

  // The preview card.
  static const String regionLabel = 'What this budget gives';
  static const String kickerToday = 'Today’s Safe Spending';
  static const String kickerAfter = 'Today’s Safe Spending after saving';
  static const String kickerFirstDay = 'Its first day’s Safe Spending';
  static const String today = 'today';
  static const String aDay = 'a day';
  static const String leftToday = 'Left today';
  static const String tomorrow = 'Tomorrow';
  static String about(String v) => 'About $v';
  static String was(String v) => 'was $v';
  static const String waitAmount =
      'Add the amount to see what this budget gives a day.';
  static const String waitDates = 'Pick an end after the start to see it.';
  static const String waitCurrency = 'Shown once the currency can be saved.';
  static const String cantWorkOut =
      'Today’s Safe Spending can’t be worked out for this budget right now.';
  static const String billsUnavailable =
      'Bills couldn’t be read, so none are set aside here yet.';

  /// "₹13,000 free to spend over 10 days" (after the figure).
  static String freeOver(int days) =>
      ' free to spend over ${NotRunningCopy.days(days)}';
  static const String setAsidesTakeAll = ' short';

  /// An archived budget's preview: as its page, no engine figures.
  static const String archived =
      'Archived, so it has no Today’s Safe Spending. Unarchive it to record '
      'expenses again.';

  /// "Ended Mon 30 Nov. It has no Today’s Safe Spending."
  static String ended(DateTime end) =>
      'Ended ${AppDates.weekdayMonth(end)}, so it has no Today’s Safe '
      'Spending.';

  /// The bills in the dates no budget sets aside: disclosed, not deducted.
  static String notLinked(
    List<({String title, String due, DateTime first})> b,
  ) {
    if (b.length == 1) {
      final one = b.single;
      return '${one.title} ${one.due}, due ${AppDates.weekdayMonth(one.first)}, '
          'isn’t set aside by any budget. Link it in Plan → Bills if this '
          'budget should pay it.';
    }
    return '${NotRunningCopy.andList([for (final x in b) '${x.title} ${x.due}'])} '
        'fall in its dates. No budget sets them aside yet, so they aren’t '
        'taken from this amount.';
  }

  /// The bold part of [notLinked]: the bills and what falls due.
  static String notLinkedLead(
    List<({String title, String due, DateTime first})> b,
  ) => NotRunningCopy.andList([for (final x in b) '${x.title} ${x.due}']);

  // Whether a new budget will be the active one, said before saving.
  static String becomesActive({required bool startsToday}) => startsToday
      ? 'Starts today, so it becomes your active budget.'
      : 'Runs today, so it becomes your active budget.';
  static const String becomesActiveNoneRuns =
      'No budget runs today, so it becomes your active budget.';

  /// "Starts Fri 18 Dec, so December stays your active budget. You can make
  /// Trip to Goa active then."
  static String staysActive({
    required DateTime start,
    required bool future,
    required String active,
    required String name,
    required bool next,
  }) {
    if (!future) return '$active stays your active budget.';
    final lead =
        'Starts ${AppDates.weekdayMonth(start)}, so $active stays '
        'your active budget';
    if (next) return '$lead for now.';
    final who = name.trim().isEmpty ? 'this budget' : name.trim();
    return '$lead. You can make $who active then.';
  }

  // Notices, each under the field it is about.
  static const String currencyLocked = 'Currency can’t change';
  static const String relabelTitle = 'Expenses keep their amounts';
  static const String billsLeftOut = 'Some bills left out';
  static const String notTodayTitle = 'This budget won’t run today';
  static const String notTodayBody =
      'It’s your active budget, so Home will have no Today’s Safe Spending '
      'until a budget runs today.';
  static const String excludedBody =
      'They stay in this budget but won’t count toward Spent, Left in this '
      'budget or Today’s Safe Spending.';

  /// Spoken figures, with the currency said in words.
  static String spoken(String s) => CurrencyFormatter.forSpeech(s);
}
