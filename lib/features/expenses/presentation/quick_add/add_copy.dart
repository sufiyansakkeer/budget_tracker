import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../../l10n/l10n.dart';

/// Every string on the New expense sheet, its preview and the "added"
/// snackbar (spec §3.2, §4, §5 demo 8, §6). Verbatim where the spec gives
/// the words; pure presentation: figures come formatted from what the
/// engine ([SafeToSpendEntity]) worked out.
abstract final class AddCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  // With no budget: Home sets one up ("Set up on Today").
  static String get needsBudgetTitle => _t.addNeedsBudgetTitle;
  static String get needsBudget => _t.addNeedsBudget;
  static String get setUpOnToday => _t.addSetUpOnToday;

  static String get title => _t.addTitle;
  static String get close => _t.commonClose;

  /// The description field: its label on the border, and its placeholder.
  static String get descriptionLabel => _t.addDescriptionLabel;
  static String get optional => _t.addOptional;
  static String get noteLabel => _t.addNoteLabel;
  static String get clearDescription => _t.addClearDescription;
  static String get descriptionCleared => _t.addDescriptionCleared;

  /// The past descriptions offered under the field.
  static String get usedBefore => _t.addUsedBefore;
  static String get usedBeforeEmpty => _t.addUsedBeforeEmpty;
  static String get loadingUsedBefore => _t.addLoadingUsedBefore;

  /// "Dinner, Food": a suggestion as a screen reader says it.
  static String suggestion(String text, String category) =>
      _t.addSuggestion(text, category);

  /// "2 used before, under the box": said once as the list opens.
  static String suggestionsShown(int n) => _t.addSuggestionsShown(n);

  /// The line under the field about the category a description chose.
  static String asLastTime(String category) => _t.addAsLastTime(category);
  static String clearedWords(String category) => _t.addClearedWords(category);
  static String clearedWithDescription(String category) =>
      _t.addClearedWithDescription(category);
  static String usually(String text, String category) =>
      _t.addUsually(text, category);
  static String switchTo(String category) => _t.addSwitchTo(category);

  /// Under the field once fewer than 51 characters are left.
  static String charactersLeft(int n, int max) =>
      n == 0 ? _t.addCharacterLimit(max) : _t.addCharactersLeft(n);

  /// Under the amount while the keyboard is up.
  static String get tapToChangeAmount => _t.addTapToChangeAmount;

  static String get categories => _t.addCategories;
  static String get more => _t.addMore;
  static String get allCategories => _t.addAllCategories;

  static String get paid => _t.addPaid;
  static String get paidNow => _t.addPaidNow;
  static String get paidLater => _t.addPaidLater;

  static String get moreDetails => _t.addMoreDetails;
  static String get undo => _t.commonUndo;

  /// The preview region's name (a polite live region).
  static String get previewLabel => _t.addPreviewLabel;
  static String get tomorrow => _t.addTomorrow;
  static String get leftToday => _t.lineLeftToday;
  static String get overToday => _t.lineOverToday;

  /// The date chip: "Today", "Yesterday", or "Wed 7 Oct".
  static String dateChip(DateTime date, DateTime today) {
    if (_sameDay(date, today)) return _t.commonToday;
    if (_sameDay(date, DateTime(today.year, today.month, today.day - 1))) {
      return _t.addYesterday;
    }
    return AppDates.weekday(date, now: today);
  }

  /// "Date: today. Change date".
  static String dateChipLabel(DateTime date, DateTime today) =>
      _t.addDateChipLabel(spokenDay(date, today));

  /// The day as a screen reader says it: "today", "yesterday", "Monday
  /// 7 December".
  static String spokenDay(DateTime date, DateTime today) =>
      _sameDay(date, today)
      ? _t.addSpokenToday
      : _sameDay(date, DateTime(today.year, today.month, today.day - 1))
      ? _t.addSpokenYesterday
      : AppDates.spokenDay(date, now: today);

  /// "Amount ₹250", or "Amount, empty" before a digit is typed.
  static String amount(double value, String? currency, {required bool empty}) =>
      empty
      ? _t.addAmountEmpty
      : _t.addAmountSpoken(AppMoney.spoken(value, currency: currency));

  /// "Add ₹250"; "Add expense" until there is an amount in a known
  /// currency.
  static String save(double value, String? currency) =>
      value > 0 && currency != null
      ? _t.addSave(AppMoney.format(value, currency: currency))
      : _t.addExpense;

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
      ? _t.addWasOver(LineCopy.amount(before.overToday, before.currency))
      : _t.addWas(LineCopy.safeFull(before.remainingToday, before.currency));

  /// "About ₹883.33": tomorrow's amount with this expense counted; null on
  /// the period's last day.
  static String? tomorrowFigure(SafeToSpendEntity after) {
    final t = after.tomorrowIfNoMoreSpending;
    return t == null ? null : _t.addAbout(LineCopy.safeFull(t, after.currency));
  }

  /// "Outlined: this expense. Today’s amount stays ₹868.18 until
  /// midnight.", and once the draft takes today over ([after]), how the
  /// overspend is shared ([overShare]).
  static String note(SafeToSpendEntity before, {SafeToSpendEntity? after}) {
    final share = after == null ? null : overShare(after);
    final note = _t.addNote(
      LineCopy.safeFull(before.dailySafeToSpend, before.currency),
    );
    return share == null ? note : '$note $share';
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
    return days == 1 ? _t.lineAllOffTomorrow : _t.lineShareSentence(days);
  }

  /// Said once as the draft goes past today's amount: "Past today’s
  /// amount. The overspend is shared by the next 21 days."
  static String crossed(SafeToSpendEntity after) {
    final share = overShare(after);
    return share == null ? _t.addPastToday : '${_t.addPastToday} $share';
  }

  /// Said once as the draft comes back within today's amount.
  static String get backUnder => _t.addBackUnder;

  /// What the words line says to a screen reader: "₹318.18 left today, was
  /// ₹568.18."
  static String spokenWords(
    SafeToSpendEntity before,
    SafeToSpendEntity after, {
    required bool hasDraft,
  }) => CurrencyFormatter.forSpeech(
    hasDraft
        ? _t.addSpokenWordsWas(figure(after), words(after), was(before))
        : _t.addSpokenWords(figure(after), words(after)),
  );

  /// "Tomorrow, about ₹883.33"; null on the period's last day.
  static String? spokenTomorrow(SafeToSpendEntity after) {
    final next = after.tomorrowIfNoMoreSpending;
    if (next == null) return null;
    return CurrencyFormatter.forSpeech(
      _t.addSpokenTomorrow(LineCopy.safeFull(next, after.currency)),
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
    final money = AppMoney.format(amount, currency: currency);
    final lead = title.isEmpty
        ? _t.addAdded(money)
        : _t.addAddedTitled(title, money);
    if (after == null || after.overToday > 0) {
      return (lead: lead, figure: null, tail: null);
    }
    return (
      lead: '$lead${_t.addThenLeftToday}',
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
  }) => title.isEmpty
      ? _t.addDeleted(AppMoney.format(amount, currency: currency))
      : _t.addDeletedTitled(title, AppMoney.format(amount, currency: currency));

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
      return total == null
          ? _t.addDeletedTwo(items[0].title, items[1].title)
          : _t.addDeletedTwoTotal(items[0].title, items[1].title, total);
    }
    return total == null
        ? _t.addDeletedCount(items.length)
        : _t.addDeletedCountTotal(items.length, total);
  }

  /// What came back after Undo: "Lunch ₹120 is back", or "2 expenses are
  /// back".
  static String back(List<UndoneExpense> items) {
    if (items.length != 1) return _t.addBackCount(items.length);
    final only = items.single;
    final money = AppMoney.format(only.amount, currency: only.currency);
    return only.title.isEmpty
        ? _t.addBack(money)
        : _t.addBackTitled(only.title, money);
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
    final money = AppMoney.format(amount, currency: currency);
    final lead = title.isEmpty
        ? _t.addMoved(money, to)
        : _t.addMovedTitled(title, money, to);
    if (after == null || after.overToday > 0) {
      return (lead: lead, figure: null);
    }
    return (
      lead: '$lead${_t.addThenLeftToday}',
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
  ) => (
    lead: _t.addSavesToLead,
    tail: _t.addSavesToTail(dates),
    spoken: _t.addSavesToSpoken(budget, dates),
  );

  static String get changeBudget => _t.addChangeBudget;
  static String get budgetSheetTitle => _t.addBudgetSheetTitle;
  static String get budgetSheetSub => _t.addBudgetSheetSub;

  // A budget that has ended: the product's name for what comes next, and
  // a day in it (the date picker opens on its last day).
  static String endedOn(String budget, DateTime end) =>
      _t.addEndedOn(budget, AppDates.day(end));
  static String get startNewPeriod => _t.addStartNewPeriod;
  static String addToDayIn(String budget) => _t.addToDayIn(budget);

  // A budget that starts later: Home's two ways on, in the notice and in
  // the question Add asks.
  static String startsOn(String budget, DateTime start) =>
      _t.addStartsOn(budget, AppDates.day(start));
  static String startToday(String budget) => _t.addStartToday(budget);
  static String addInstead(String budget) => _t.addAddInstead(budget);
  static String get addElsewhere => _t.addAddElsewhere;
  static String whereShouldGo(double value, String? currency) =>
      _t.addWhereShouldGo(AppMoney.format(value, currency: currency));

  /// "About ₹837.83 a day, to 14 Jan": what starting today gives each day.
  static String aboutADay(String daily, DateTime end) =>
      _t.addAboutADay(daily, AppDates.day(end));
  static String get keepEditing => _t.commonKeepEditing;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// One expense an undo notice names: its note (or category's name), amount
/// and currency.
typedef UndoneExpense = ({String title, double amount, String? currency});
