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

  /// The note field's label and placeholder.
  static const noteLabel = 'What was it?';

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
  /// midnight."
  static String note(SafeToSpendEntity before) =>
      'Outlined: this expense. Today’s amount stays '
      '${LineCopy.safeFull(before.dailySafeToSpend, before.currency)} '
      'until midnight.';

  /// What the preview's live region says: "What this expense does: ₹318.18
  /// left today, was ₹568.18. Tomorrow, about ₹883.33."
  static String spokenPreview(
    SafeToSpendEntity before,
    SafeToSpendEntity after, {
    required bool hasDraft,
  }) {
    final next = after.tomorrowIfNoMoreSpending;
    final parts = StringBuffer(
      '$previewLabel: ${figure(after)} ${words(after)}',
    );
    if (hasDraft) parts.write(', ${was(before)}');
    parts.write('.');
    if (next != null) {
      parts.write(
        ' $tomorrow, about ${LineCopy.safeFull(next, after.currency)}.',
      );
    }
    return CurrencyFormatter.forSpeech(parts.toString());
  }

  /// The snackbar after an add: "Dinner ₹250 added. Left today ₹318.18"
  /// (the figure bold), or "… added. ₹131.82 over today" when over, or
  /// "Dinner ₹250 added" when today's figure isn't known (another day,
  /// another budget). [title] is the note, or the category's name.
  static ({String lead, String? figure, String? tail}) added({
    required String title,
    required double amount,
    required String? currency,
    SafeToSpendEntity? after,
  }) {
    final lead =
        '${title.isEmpty ? '' : '$title '}'
        '${AppMoney.format(amount, currency: currency)} added';
    if (after == null) return (lead: lead, figure: null, tail: null);
    if (after.overToday > 0) {
      return (
        lead: '$lead. ',
        figure: LineCopy.amount(after.overToday, after.currency),
        tail: ' $overToday',
      );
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

  /// Where the Add sheet saves: "To December, 1–30 Dec", the name bold.
  static ({String lead, String tail, String spoken}) savesTo(
    String budget,
    String dates,
  ) => (lead: 'To ', tail: ', $dates', spoken: 'Saves to $budget, $dates');

  static const changeBudget = 'Choose another budget';
  static const budgetSheetTitle = 'Save to which budget?';
  static const budgetSheetSub =
      'Each budget is worked out on its own. These run today.';

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
