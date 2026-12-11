import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/presentation/line/line_copy.dart';

/// Every string on the New expense sheet, its preview and the "added"
/// snackbar (spec §3.2, §4, §5 demo 8, §6). Verbatim where the spec gives
/// the words; pure presentation: figures come formatted from what the
/// engine ([SafeToSpendEntity]) worked out.
abstract final class AddCopy {
  // With no budget: Home sets one up ("Set up on Today").
  static const String needsBudgetTitle = 'Expenses are saved to a budget';
  static const String needsBudget =
      'That’s how Monivo takes them off Today’s Safe Spending. Set one up on '
      'Today first: the money you have and when you’re paid next.';
  static const String setUpOnToday = 'Set up on Today';

  static const title = 'New expense';
  static const close = 'Close';

  /// The description field: its label on the border, and its placeholder.
  static const descriptionLabel = 'Description';
  static const optional = '(optional)';
  static const noteLabel = 'What was it?';
  static const clearDescription = 'Clear description';
  static const descriptionCleared = 'Description cleared';

  /// The past descriptions offered under the field.
  static const usedBefore = 'Used before';
  static const usedBeforeEmpty = 'Descriptions you use often will show here.';
  static const loadingUsedBefore = 'Loading descriptions used before';

  /// "Dinner, Food": a suggestion as a screen reader says it.
  static String suggestion(String text, String category) => '$text, $category';

  /// "2 used before, under the box": said once as the list opens.
  static String suggestionsShown(int n) =>
      n == 1 ? '1 used before, under the box' : '$n used before, under the box';

  /// The line under the field about the category a description chose.
  static String asLastTime(String category) => '$category, as last time';
  static String clearedWords(String category) =>
      '$category cleared: the words changed';
  static String clearedWithDescription(String category) =>
      '$category cleared with the description';
  static String usually(String text, String category) =>
      '$text is usually $category.';
  static String switchTo(String category) => 'Switch to $category';

  /// Under the field once fewer than 51 characters are left.
  static String charactersLeft(int n, int max) =>
      n == 0 ? 'That’s the $max-character limit' : '$n characters left';

  /// Under the amount while the keyboard is up.
  static const tapToChangeAmount = 'Tap to change the amount';

  static const categories = 'Category, most used first';
  static const more = 'More';
  static const allCategories = 'All categories';

  static const paid = 'Paid';
  static const paidNow = 'Now';
  static const paidLater = 'Pay later';

  static const moreDetails = 'More details';
  static const undo = 'Undo';

  /// The preview region's name (a polite live region).
  static const previewLabel = 'What this expense does';
  static const tomorrow = 'Tomorrow';
  static const leftToday = 'left today';
  static const overToday = 'over today';

  /// The date chip: "Today", "Yesterday", or "Wed 7 Oct".
  static String dateChip(DateTime date, DateTime today) {
    if (_sameDay(date, today)) return 'Today';
    if (_sameDay(date, DateTime(today.year, today.month, today.day - 1))) {
      return 'Yesterday';
    }
    return AppDates.weekday(date, now: today);
  }

  /// "Date: today. Change date".
  static String dateChipLabel(DateTime date, DateTime today) {
    final chip = dateChip(date, today);
    final spoken = chip == 'Today' || chip == 'Yesterday'
        ? chip.toLowerCase()
        : AppDates.spokenDay(date, now: today);
    return 'Date: $spoken. Change date';
  }

  /// "Amount ₹250", or "Amount, empty" before a digit is typed.
  static String amount(double value, String? currency, {required bool empty}) =>
      empty
      ? 'Amount, empty'
      : 'Amount ${AppMoney.spoken(value, currency: currency)}';

  /// "Add ₹250"; "Add expense" until there is an amount in a known
  /// currency.
  static String save(double value, String? currency) =>
      value > 0 && currency != null
      ? 'Add ${AppMoney.format(value, currency: currency)}'
      : 'Add expense';

  /// The bracket's figure for [after]: "₹318.18" left (floored) or
  /// "₹381.82" over.
  static String figure(SafeToSpendEntity after) => after.overToday > 0
      ? LineCopy.amount(after.overToday, after.currency)
      : LineCopy.safeFull(after.remainingToday, after.currency);

  /// "left today" / "over today".
  static String words(SafeToSpendEntity after) =>
      after.overToday > 0 ? overToday : leftToday;

  /// What today was before this expense: "was ₹568.18" or "was ₹131.82
  /// over".
  static String was(SafeToSpendEntity before) => before.overToday > 0
      ? 'was ${LineCopy.amount(before.overToday, before.currency)} over'
      : 'was ${LineCopy.safeFull(before.remainingToday, before.currency)}';

  /// "About ₹883.33": tomorrow's amount with this expense counted; null on
  /// the period's last day.
  static String? tomorrowFigure(SafeToSpendEntity after) {
    final t = after.tomorrowIfNoMoreSpending;
    return t == null ? null : 'About ${LineCopy.safeFull(t, after.currency)}';
  }

  /// "Outlined: this expense. Today’s amount stays ₹868.18 until
  /// midnight.", and once the draft takes today over ([after]), how the
  /// overspend is shared ([overShare]).
  static String note(SafeToSpendEntity before, {SafeToSpendEntity? after}) {
    final share = after == null ? null : overShare(after);
    return 'Outlined: this expense. Today’s amount stays '
        '${LineCopy.safeFull(before.dailySafeToSpend, before.currency)} '
        'until midnight.${share == null ? '' : ' $share'}';
  }

  /// Over today: "The overspend is shared by the next 21 days." ("All of
  /// it comes off tomorrow’s amount." with one day after today); null when
  /// not over, on the period's last day, or when the engine states no
  /// spread (tomorrow already at 0: CALCULATION_RULES §Tomorrow). As Home:
  /// the spread is said only while `overTodayPerRemainingDay` is set, over
  /// the days after today.
  static String? overShare(SafeToSpendEntity after) {
    final days = after.remainingDays - 1;
    if (after.overToday <= 0 ||
        days < 1 ||
        after.overTodayPerRemainingDay == null) {
      return null;
    }
    return days == 1
        ? 'All of it comes off tomorrow’s amount.'
        : 'The overspend is shared by the next $days days.';
  }

  /// Said once as the draft goes past today's amount: "Past today’s
  /// amount. The overspend is shared by the next 21 days."
  static String crossed(SafeToSpendEntity after) {
    final share = overShare(after);
    return 'Past today’s amount.${share == null ? '' : ' $share'}';
  }

  /// Said once as the draft comes back within today's amount.
  static const backUnder = 'Back within today’s amount.';

  /// What the words line says to a screen reader: "₹318.18 left today, was
  /// ₹568.18."
  static String spokenWords(
    SafeToSpendEntity before,
    SafeToSpendEntity after, {
    required bool hasDraft,
  }) => CurrencyFormatter.forSpeech(
    '${figure(after)} ${words(after)}'
    '${hasDraft ? ', ${was(before)}' : ''}.',
  );

  /// "Tomorrow, about ₹883.33"; null on the period's last day.
  static String? spokenTomorrow(SafeToSpendEntity after) {
    final next = after.tomorrowIfNoMoreSpending;
    if (next == null) return null;
    return CurrencyFormatter.forSpeech(
      '$tomorrow, about ${LineCopy.safeFull(next, after.currency)}',
    );
  }

  /// The snackbar after an add: "Dinner ₹250 added. Left today ₹318.18"
  /// (the figure bold), or only "Team lunch ₹700 added" when today is over
  /// (Home's words say "₹131.82 over today" right above it, and saving an
  /// add that goes over is an ordinary add) or today's figure isn't known
  /// (another day, another budget). [title] is the note, or the category's
  /// name.
  static ({String lead, String? figure, String? tail}) added({
    required String title,
    required double amount,
    required String? currency,
    SafeToSpendEntity? after,
  }) {
    final lead =
        '${title.isEmpty ? '' : '$title '}'
        '${AppMoney.format(amount, currency: currency)} added';
    if (after == null || after.overToday > 0) {
      return (lead: lead, figure: null, tail: null);
    }
    return (
      lead: '$lead. Left today ',
      figure: LineCopy.safeFull(after.remainingToday, after.currency),
      tail: null,
    );
  }

  /// The notice after a delete, worded like [added]: "Lunch ₹120
  /// deleted". [title] is the note, or the category's name.
  static String deleted({
    required String title,
    required double amount,
    required String? currency,
  }) =>
      '${title.isEmpty ? '' : '$title '}'
      '${AppMoney.format(amount, currency: currency)} deleted';

  /// The notice for deletes made while one Undo is up: one is [deleted];
  /// two by name, "Lunch and Auto to office ₹240 deleted"; from three on
  /// counted, "3 expenses deleted, ₹300". The total is left out when they
  /// are in different currencies.
  static String deletedMany(List<UndoneExpense> items) {
    if (items.length == 1) {
      final only = items.single;
      return deleted(
        title: only.title,
        amount: only.amount,
        currency: only.currency,
      );
    }
    final total = _total(items);
    final named =
        items.length == 2 && items.every((item) => item.title.isNotEmpty);
    if (named) {
      return '${items[0].title} and ${items[1].title}'
          '${total == null ? '' : ' $total'} deleted';
    }
    return '${items.length} expenses deleted'
        '${total == null ? '' : ', $total'}';
  }

  /// What came back after Undo: "Lunch ₹120 is back", or "2 expenses are
  /// back".
  static String back(List<UndoneExpense> items) {
    if (items.length != 1) return '${items.length} expenses are back';
    final only = items.single;
    return '${only.title.isEmpty ? '' : '${only.title} '}'
        '${AppMoney.format(only.amount, currency: only.currency)} is back';
  }

  /// The notice after a move, shaped like [added]: "Lunch ₹120 moved to
  /// Personal. Left today ₹688.18" (the figure bold). [after] is Today's
  /// Safe Spending of the budget it left; without it, or when that budget
  /// is over today, the words stop after the budget's name.
  static ({String lead, String? figure}) moved({
    required String title,
    required double amount,
    required String? currency,
    required String to,
    SafeToSpendEntity? after,
  }) {
    final lead =
        '${title.isEmpty ? '' : '$title '}'
        '${AppMoney.format(amount, currency: currency)} moved to $to';
    if (after == null || after.overToday > 0) {
      return (lead: lead, figure: null);
    }
    return (
      lead: '$lead. Left today ',
      figure: LineCopy.safeFull(after.remainingToday, after.currency),
    );
  }

  static String? _total(List<UndoneExpense> items) {
    final currency = items.first.currency;
    if (items.any((item) => item.currency != currency)) return null;
    final sum = items.fold<double>(0, (sum, item) => sum + item.amount);
    return AppMoney.format(sum, currency: currency);
  }

  /// Where the Add sheet saves: "To December, 1–30 Dec", the name bold.
  static ({String lead, String tail, String spoken}) savesTo(
    String budget,
    String dates,
  ) => (lead: 'To ', tail: ', $dates', spoken: 'Saves to $budget, $dates');

  static const changeBudget = 'Choose another budget';
  static const budgetSheetTitle = 'Save to which budget?';
  static const budgetSheetSub =
      'Each budget is worked out on its own. These run today.';

  // A budget that has ended: the product's name for what comes next, and
  // a day in it (the date picker opens on its last day).
  static String endedOn(String budget, DateTime end) =>
      'Your $budget budget ended on ${AppDates.day(end)}';
  static const startNewPeriod = 'Start new budget period';
  static String addToDayIn(String budget) => 'Add to a $budget day';

  // A budget that starts later: Home's two ways on, in the notice and in
  // the question Add asks.
  static String startsOn(String budget, DateTime start) =>
      '$budget starts on ${AppDates.day(start)}';
  static String startToday(String budget) => 'Start $budget today';
  static String addInstead(String budget) => 'Add to $budget instead';
  static const addElsewhere = 'Add to another budget instead';
  static String whereShouldGo(double value, String? currency) =>
      'Where should ${AppMoney.format(value, currency: currency)} go?';

  /// "About ₹837.83 a day, to 14 Jan": what starting today gives each day.
  static String aboutADay(String daily, DateTime end) =>
      'About $daily a day, to ${AppDates.day(end)}';
  static const keepEditing = 'Keep editing';

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// One expense an undo notice names: its note (or category's name), amount
/// and currency.
typedef UndoneExpense = ({String title, double amount, String? currency});
