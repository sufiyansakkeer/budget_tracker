import '../../../core/dates/calendar_dates.dart';
import '../../../core/dates/date_range_format.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../dashboard/presentation/line/line_copy.dart';
import '../../dashboard/presentation/widgets/safe_to_spend_copy.dart';
import '../../pay_later/domain/entities/pay_later_tab.dart';
import '../../pay_later/domain/entities/settle_rhythm.dart';
import '../../../l10n/l10n.dart';

/// Every string on Plan's Budget and Pay later tabs (spec §3.5, §3.6),
/// verbatim, curly quotes and minus signs included.
abstract final class PlanCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  /// [message] built around a marker and cut where the marker sat: the
  /// words before and after a part drawn on its own ("₹30,000" in
  /// "₹30,000 budget"), in the language's order.
  static ({String before, String after}) around(
    String Function(String part) message,
  ) {
    const mark = '\u0000';
    final text = message(mark);
    final i = text.indexOf(mark);
    if (i < 0) return (before: '', after: text);
    return (before: text.substring(0, i), after: text.substring(i + 1));
  }

  // ── Budget ───────────────────────────────────────────────────────────────

  /// The status chip: the engine's status word ("On track", "Over today’s
  /// amount").
  static String status(SafeToSpendStatus status) =>
      SafeToSpendCopy.statusLabel(status).replaceAll("'", '’');

  /// "Active budget, 1 Dec to 30 Dec".
  static String activeRange(SafeToSpendEntity e) => _t.planActiveRange(
    AppDates.dayMonth(e.startDate),
    AppDates.dayMonth(e.endDate),
  );

  /// "₹30,000 budget".
  static String budgetAmount(String amount) => _t.planBudgetAmount(amount);

  /// The note under the track once an added expense lands (spec §5 demo 4,
  /// verbatim): "Dinner ₹250 recorded. Spent is now ₹6,250 and Free to
  /// spend ₹18,550. Today’s amount stays ₹868.18." Without a title it
  /// starts "₹250 recorded."; when set-asides overrun what is left, "Free
  /// to spend is ₹X short" (both invented).
  static String recordedNote({
    required String title,
    required double amount,
    required SafeToSpendEntity e,
  }) {
    final c = e.currency;
    final what = LineCopy.amount(amount, c);
    final name = title.trim();
    final spent = LineCopy.amount(e.periodSpent, c);
    final daily = LineCopy.safeFull(e.dailySafeToSpend, c);
    if (e.shortfall > 0) {
      final short = LineCopy.amount(e.shortfall, c);
      return name.isEmpty
          ? _t.planRecordedShortNoTitle(what, spent, short, daily)
          : _t.planRecordedShort(name, what, spent, short, daily);
    }
    final free = LineCopy.safeShort(e.freeToSpend, c);
    return name.isEmpty
        ? _t.planRecordedNoTitle(what, spent, free, daily)
        : _t.planRecorded(name, what, spent, free, daily);
  }

  /// "₹24,000 left in this budget".
  static String leftInBudget(String amount) => _t.planLeftInBudget(amount);

  /// "₹1,200 over this budget", when spending has passed the budget.
  static String overBudget(String amount) => _t.planOverBudget(amount);

  static String get spent => _t.planSpent;
  static String get billsDue => _t.planBillsDue;
  static String get keptAside => _t.planKeptAside;
  static String get savingsGoal => _t.planSavingsGoal;
  static String get freeToSpend => _t.planFreeToSpend;

  /// Free to spend while bills couldn't be read (the working's wording).
  static String get freeToSpendNoBills => _t.planFreeToSpendNoBills;

  /// Bills that could not be read (never "₹0", gap G4).
  static String get unavailable => _t.planUnavailable;

  /// Bills read, none due before the end.
  static String get none => _t.planNone;

  /// A set-aside the budget doesn't have.
  static String get notSet => _t.planNotSet;

  /// "₹3,000 short": bills and set-asides beyond what is left.
  static String short(double shortfall, String code) =>
      _t.planShort(LineCopy.amount(shortfall, code));

  /// The track's label: "Of ₹30,000: spent ₹6,000, bills due ₹2,200, kept
  /// aside ₹1,000, savings goal ₹2,000, free to spend ₹18,800". A part
  /// that is zero says what the key below it says ("bills due none", "kept
  /// aside not set"), never "₹0".
  static String trackLabel({
    required double budget,
    required double spent,
    required double bills,
    required bool billsAvailable,
    required double kept,
    required double savings,
    double lent = 0,
    double payBack = 0,
    required double free,
    required double shortfall,
    required String currency,
  }) {
    String amt(double v) => LineCopy.amount(v, currency);
    final freeText = shortfall > 0
        ? short(shortfall, currency)
        : LineCopy.safeShort(free, currency);
    final billsText = !billsAvailable
        ? _t.planUnavailableLower
        : bills > 0
        ? amt(bills)
        : _t.planNoneLower;
    String target(double v) => v > 0 ? amt(v) : _t.planNotSetLower;
    final label = billsAvailable
        ? _t.planTrackLabel(
            amt(budget),
            amt(spent),
            billsText,
            target(kept),
            target(savings),
            freeText,
          )
        : _t.planTrackLabelNoBills(
            amt(budget),
            amt(spent),
            billsText,
            target(kept),
            target(savings),
            freeText,
          );
    final withLent = lent > 0 ? _t.planTrackLent(label, amt(lent)) : label;
    return payBack > 0 ? _t.planTrackPayBack(withLent, amt(payBack)) : withLent;
  }

  /// "₹5,000 short": money lent or paid back took more than was left.
  static String shortOf(String amount) => _t.planShort(amount);

  static String get howWorkedOut => _t.planHowWorkedOut;

  /// A budget that isn't the active one: its own daily amount.
  static String get freeToSpendADay => _t.planFreeToSpendADay;

  static String get notActiveTitle => _t.planNotActiveTitle;

  /// "Today and Spending follow December. Make Personal active to
  /// follow it there and add expenses to it."
  static String notActive({required String name, String? activeName}) =>
      activeName == null
      ? _t.planNotActiveNoActive(name)
      : _t.planNotActive(activeName, name);

  /// "22 days left, today included".
  static String daysLeft(SafeToSpendEntity e) =>
      _t.planDaysLeft(e.remainingDays);

  /// "Day 9 of 30".
  static String dayOf(int day, int total) => _t.planDayOf('$day', '$total');

  static String get editBudget => _t.planEditBudget;
  static String get startNewPeriod => _t.planStartNewPeriod;

  /// The link under the track, worded as the sheet it opens: "Paid
  /// early? Start new budget period".
  static String get paidEarly => _t.planPaidEarly;

  /// Above today's mark on the strip of days: "Today, day 9".
  static String stripToday(int day) => _t.planStripToday(day);

  static String get otherBudgets => _t.planOtherBudgets;
  static String get allBudgets => _t.planAllBudgets;
  static String get noOtherBudgets => _t.planNoOtherBudgets;

  /// "₹6,000, worked out on its own".
  static String otherAmount(double amount, String code) =>
      _t.planOtherAmount(LineCopy.amount(amount, code));

  static String get aDay => _t.planADay;

  /// "₹868.18 a day".
  static String amountADay(String amount) => _t.planAmountADay(amount);

  // ── Pay later ────────────────────────────────────────────────────────────

  /// "December", in the app's language.
  static String month(DateTime today) => AppDates.monthName(today);

  /// "₹2,600" + " owed on 3 tabs".
  static String owedOn(int tabs) => _t.planOwedOnTabs(tabs);

  /// "In December you added ₹1,050 and paid ₹600. Nothing is overdue."
  static String monthMeta({
    required DateTime today,
    required String added,
    required String paid,
    required String? overdue,
  }) => overdue == null
      ? _t.planMonthMeta(month(today), added, paid)
      : _t.planMonthMetaOverdue(month(today), added, paid, overdue);

  /// "Already counted when bought": the label under what tabs owe, with
  /// the spent dot (the spec).
  static String get alreadyCountedWhenBought => _t.planAlreadyCountedWhenBought;

  static String get tabsLabel => _t.planTabsLabel;

  /// "Food and dining, settles every 15 days".
  static String tabKind(PayLaterTab tab) =>
      _t.planTabKind(categoryLabel(tab.category), rhythm(tab.rhythm));

  /// The name a tab's category goes by.
  static String categoryLabel(PayLaterTabCategory c) => switch (c) {
    PayLaterTabCategory.foodDining => _t.planTabFoodDining,
    PayLaterTabCategory.groceries => _t.planTabGroceries,
    PayLaterTabCategory.shopping => _t.planTabShopping,
    PayLaterTabCategory.personal => _t.planTabPersonal,
    PayLaterTabCategory.other => _t.planTabOther,
  };

  /// "every 15 days", "monthly", "when asked", "on a day you pick".
  static String rhythm(SettleRhythm r) => switch (r) {
    OnDemand() => _t.planRhythmWhenAsked,
    EveryDays(:final days) =>
      days == 1 ? _t.planRhythmEveryDay : _t.planRhythmEveryDays(days),
    MonthlyDay() => _t.planRhythmMonthly,
    ManualDate() => _t.planRhythmManual,
  };

  /// "Ravi’s canteen: what is owed, in date order, ending at its settle-up".
  static String branchLabel(String name) => _t.planBranchLabel(name);

  /// "From before December".
  static String fromBefore(DateTime today) => _t.planFromBefore(month(today));
  static String get owedAtStart => _t.planOwedAtStart;

  static String get paid => _t.commonPaid;

  /// "Tue 1 Dec".
  static String day(DateTime d, DateTime today) =>
      AppDates.weekday(d, now: today);

  /// "Wed 2 Dec, Food" (just the day when the category isn't known).
  static String purchaseSub(DateTime d, DateTime today, String? category) =>
      category == null || category.trim().isEmpty
      ? day(d, today)
      : _t.planPurchaseSub(day(d, today), category.trim());

  /// "No purchases in December".
  static String noPurchases(DateTime today) => _t.planNoPurchases(month(today));
  static String get nothingAdded => _t.planNothingAdded;

  static String get settleUp => _t.planSettleUp;

  /// The Settle up button as a screen reader says it: "Settle up, Ravi’s
  /// canteen", so each tab's button is told apart.
  static String settleUpFor(String tab) =>
      _t.planSettleUpFor(tab.replaceAll("'", '’'));

  /// The branch's button, which settles the whole amount in one tap: it
  /// says the amount, "Settle up ₹1,240".
  static String settleUpAmount(String amount) => _t.planSettleUpAmount(amount);

  /// "Settle up, Ravi’s canteen, ₹1,240".
  static String settleUpForAmount(String tab, String amount) =>
      _t.planSettleUpForAmount(tab.replaceAll("'", '’'), amount);

  /// The notice after settling: "Ravi’s canteen settled, ₹1,240."
  static String settledNotice(String tab, String amount) =>
      _t.planSettledNotice(tab.replaceAll("'", '’'), amount);

  /// What a ticked purchase mark says: the money has paid it off.
  static String get paidOff => _t.planPaidOff;

  /// "Tue 15 Dec, in 6 days"; "…, today"; "…, tomorrow".
  static String settleWhen(DateTime settle, DateTime today) {
    final n = calendarDaysBetween(today, settle);
    final d = day(settle, today);
    return switch (n) {
      0 => _t.planSettleToday(d),
      1 => _t.planSettleTomorrow(d),
      _ => _t.planSettleInDays(n, d),
    };
  }

  /// "₹200 is overdue." after the settle-up day.
  static String overdue(String amount) => _t.planOverdue(amount);

  static String get noDay => _t.planNoDay;
  static String get payWhenAsked => _t.planPayWhenAsked;
  static String get setDate => _t.planSetDate;

  static String get inCredit => _t.planInCredit;
  static String get paidAhead => _t.planPaidAhead;
  static String get settled => _t.planSettled;
  static String get nothingOwed => _t.planNothingOwed;

  static String get newTab => _t.planNewTab;
}
