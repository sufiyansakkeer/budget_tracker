import 'package:intl/intl.dart';

import '../../../core/dates/calendar_dates.dart';
import '../../../core/dates/date_range_format.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../dashboard/presentation/line/line_copy.dart';
import '../../dashboard/presentation/widgets/safe_to_spend_copy.dart';
import '../../pay_later/domain/entities/pay_later_tab.dart';
import '../../pay_later/domain/entities/settle_rhythm.dart';

/// Every string on Plan's Budget and Pay later tabs (spec §3.5, §3.6),
/// verbatim, curly quotes and minus signs included.
abstract final class PlanCopy {
  // ── Budget ───────────────────────────────────────────────────────────────

  /// The status chip: the engine's status word ("On track", "Over today’s
  /// amount").
  static String status(SafeToSpendStatus status) =>
      SafeToSpendCopy.statusLabel(status).replaceAll("'", '’');

  /// "Active budget, 1 Dec to 30 Dec".
  static String activeRange(SafeToSpendEntity e) =>
      'Active budget, ${AppDates.dayMonth(e.startDate)} to '
      '${AppDates.dayMonth(e.endDate)}';

  /// "₹30,000" + " budget".
  static const String budgetWord = ' budget';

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
    final what = title.trim().isEmpty
        ? LineCopy.amount(amount, c)
        : '${title.trim()} ${LineCopy.amount(amount, c)}';
    final free = e.shortfall > 0
        ? 'Free to spend is ${LineCopy.amount(e.shortfall, c)} short'
        : 'Free to spend ${LineCopy.safeShort(e.freeToSpend, c)}';
    return '$what recorded. Spent is now ${LineCopy.amount(e.periodSpent, c)} '
        'and $free. Today’s amount stays '
        '${LineCopy.safeFull(e.dailySafeToSpend, c)}.';
  }

  /// "₹24,000" + " left in this budget".
  static const String leftInBudget = ' left in this budget';

  /// "₹1,200" + " over this budget", when spending has passed the budget.
  static const String overBudget = ' over this budget';

  static const String spent = 'Spent';
  static const String billsDue = 'Bills due';
  static const String keptAside = 'Kept aside';
  static const String savingsGoal = 'Savings goal';
  static const String freeToSpend = 'Free to spend';

  /// Free to spend while bills couldn't be read (the working's wording).
  static const String freeToSpendNoBills = 'Free to spend, bills not included';

  /// Bills that could not be read (never "₹0", gap G4).
  static const String unavailable = 'Unavailable';

  /// Bills read, none due before the end.
  static const String none = 'None';

  /// A set-aside the budget doesn't have.
  static const String notSet = 'Not set';

  /// "₹3,000 short": bills and set-asides beyond what is left.
  static String short(double shortfall, String code) =>
      '${LineCopy.amount(shortfall, code)} short';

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
    required double free,
    required double shortfall,
    required String currency,
  }) {
    String amt(double v) => LineCopy.amount(v, currency);
    final freeText = shortfall > 0
        ? short(shortfall, currency)
        : LineCopy.safeShort(free, currency);
    final billsText = !billsAvailable
        ? 'unavailable'
        : bills > 0
        ? amt(bills)
        : none.toLowerCase();
    String target(double v) => v > 0 ? amt(v) : notSet.toLowerCase();
    return 'Of ${amt(budget)}: spent ${amt(spent)}, bills due $billsText, '
        'kept aside ${target(kept)}, savings goal ${target(savings)}, '
        '${billsAvailable ? 'free to spend' : 'free to spend, bills not included'}'
        ' $freeText';
  }

  static const String howWorkedOut = 'How it’s worked out';

  /// A budget that isn't the active one: its own daily amount.
  static const String freeToSpendADay = 'Free to spend a day';

  static const String notActiveTitle = 'Not your active budget';

  /// "Today, Activity and Reports follow December. Make Personal active to
  /// follow it there and add expenses to it."
  static String notActive({required String name, String? activeName}) =>
      activeName == null
      ? 'Today, Activity and Reports follow the active budget. Make $name '
            'active to follow it there and add expenses to it.'
      : 'Today, Activity and Reports follow $activeName. Make $name active '
            'to follow it there and add expenses to it.';

  /// "22 days left, today included".
  static String daysLeft(SafeToSpendEntity e) =>
      '${e.remainingDays} ${e.remainingDays == 1 ? 'day' : 'days'} left, '
      'today included';

  /// "Day 9 of 30".
  static String dayOf(int day, int total) => 'Day $day of $total';

  static const String daysCaption =
      'One mark for each day of the period. Today is outlined.';

  static const String editBudget = 'Edit budget';
  static const String startNewPeriod = 'Start new budget period';

  /// Under a running budget's track before its last 7 days, when "Start
  /// new budget period" is only in the More actions menu: where to find it,
  /// in words, the menu named as its button is.
  static const String paidEarly =
      'Paid early? Start new budget period is under More actions, at the '
      'top.';
  static const String otherBudgets = 'Other budgets';
  static const String allBudgets = 'All budgets';
  static const String noOtherBudgets =
      'No other budget is running or coming up.';

  /// "₹6,000, worked out on its own".
  static String otherAmount(double amount, String code) =>
      '${LineCopy.amount(amount, code)}, worked out on its own';

  static const String aDay = 'a day';

  // ── Pay later ────────────────────────────────────────────────────────────

  static final DateFormat _monthName = DateFormat('MMMM');

  /// "December".
  static String month(DateTime today) => _monthName.format(today);

  /// "₹2,600" + " owed on 3 tabs".
  static String owedOn(int tabs) =>
      ' owed on $tabs ${tabs == 1 ? 'tab' : 'tabs'}';

  /// "In December you added ₹1,050 and paid ₹600. Nothing is overdue."
  static String monthMeta({
    required DateTime today,
    required String added,
    required String paid,
    required String? overdue,
  }) =>
      'In ${month(today)} you added $added and paid $paid. '
      '${overdue == null ? 'Nothing is overdue.' : '$overdue is overdue.'}';

  static const String alreadyCounted = 'Already counted.';
  static const String alreadyCountedBody =
      ' Tab purchases came out of your budget when you bought them. Paying '
      'a tab later doesn’t change today’s amount.';

  static const String tabsLabel = 'Tabs';

  /// "Food and dining, settles every 15 days".
  static String tabKind(PayLaterTab tab) =>
      '${categoryLabel(tab.category)}, settles ${rhythm(tab.rhythm)}';

  /// The name a tab's category goes by.
  static String categoryLabel(PayLaterTabCategory c) => switch (c) {
    PayLaterTabCategory.foodDining => 'Food and dining',
    PayLaterTabCategory.groceries => 'Groceries',
    PayLaterTabCategory.shopping => 'Shopping',
    PayLaterTabCategory.personal => 'Personal',
    PayLaterTabCategory.other => 'Other',
  };

  /// "every 15 days", "monthly", "when asked", "on a day you pick".
  static String rhythm(SettleRhythm r) => switch (r) {
    OnDemand() => 'when asked',
    EveryDays(:final days) => days == 1 ? 'every day' : 'every $days days',
    MonthlyDay() => 'monthly',
    ManualDate() => 'on a day you pick',
  };

  /// "Ravi’s canteen: what is owed, in date order, ending at its settle-up".
  static String branchLabel(String name) =>
      '$name: what is owed, in date order, ending at its settle-up';

  /// "From before December".
  static String fromBefore(DateTime today) => 'From before ${month(today)}';
  static const String owedAtStart = 'Owed when the period began';

  static const String paid = 'Paid';

  /// "Tue 1 Dec".
  static String day(DateTime d, DateTime today) =>
      AppDates.weekday(d, now: today);

  /// "Wed 2 Dec, Food" (just the day when the category isn't known).
  static String purchaseSub(DateTime d, DateTime today, String? category) =>
      category == null || category.trim().isEmpty
      ? day(d, today)
      : '${day(d, today)}, ${category.trim()}';

  /// "No purchases in December".
  static String noPurchases(DateTime today) =>
      'No purchases in ${month(today)}';
  static const String nothingAdded = 'Nothing added this period';

  static const String settleUp = 'Settle up';

  /// The Settle up button as a screen reader says it: "Settle up, Ravi’s
  /// canteen", so each tab's button is told apart.
  static String settleUpFor(String tab) =>
      'Settle up, ${tab.replaceAll("'", '’')}';

  /// The branch's button, which settles the whole amount in one tap: it
  /// says the amount, "Settle up ₹1,240".
  static String settleUpAmount(String amount) => '$settleUp $amount';

  /// "Settle up, Ravi’s canteen, ₹1,240".
  static String settleUpForAmount(String tab, String amount) =>
      '${settleUpFor(tab)}, $amount';

  /// The notice after settling: "Ravi’s canteen settled, ₹1,240."
  static String settledNotice(String tab, String amount) =>
      '${tab.replaceAll("'", '’')} settled, $amount.';

  /// What a ticked purchase mark says: the money has paid it off.
  static const String paidOff = 'Paid off';

  /// "Tue 15 Dec, in 6 days"; "…, today"; "…, tomorrow".
  static String settleWhen(DateTime settle, DateTime today) {
    final n = calendarDaysBetween(today, settle);
    final when = switch (n) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'in $n days',
    };
    return '${day(settle, today)}, $when';
  }

  /// "₹200 is overdue." after the settle-up day.
  static String overdue(String amount) => '$amount is overdue.';

  static const String noDay = 'Owed, no settle-up day';
  static const String payWhenAsked = 'Pay when asked';
  static const String setDate = 'Set your next settle-up date';

  static const String inCredit = 'In credit';
  static const String paidAhead = 'Paid ahead';
  static const String settled = 'Settled';
  static const String nothingOwed = 'Nothing owed';

  static const String newTab = 'New tab';
}
