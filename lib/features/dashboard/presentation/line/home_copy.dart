import 'dart:math' as math;

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'line_copy.dart';

/// Home's strings below the line (spec §3.1 and §4, verbatim): today's
/// rows, the notice, the sum and what follows it, and the sheets those open.
/// [LineCopy] holds the line's own words.
abstract final class HomeCopy {
  // ── Today's rows ─────────────────────────────────────────────────────────

  static const String rowsLabel = 'Today’s expenses, in the platform’s order';
  static const String nothingYet = 'Nothing spent yet today.';
  static const String inAll = 'in all';

  /// "Lunch, 1:10 PM, ₹120. Open".
  static String rowSemantics(String title, String time, String amount) =>
      CurrencyFormatter.forSpeech('$title, $time, $amount. Open');

  /// "2 earlier today".
  static String earlierTitle(int n) => '$n earlier today';

  /// "from 8:40 AM".
  static String earlierFrom(String time) => 'from $time';

  /// "2 earlier expenses today, ₹180 in all. Open the list".
  static String earlierSemantics(int n, String sum) =>
      CurrencyFormatter.forSpeech(
        '$n earlier ${n == 1 ? 'expense' : 'expenses'} today, $sum in all. '
        'Open the list',
      );

  /// "2 earlier today, ₹180 in all".
  static String earlierSheetTitle(int n, String sum) =>
      '$n earlier today, $sum in all';

  // ── Notice (bills unavailable) ───────────────────────────────────────────

  static const String noticeText = 'Bills couldn’t load.';

  /// Under Coming up when bills couldn't load (the notice is under the
  /// figure).
  static const String billsMissingHere =
      'Bills couldn’t load, so only pay later tabs are listed.';
  static const String tryAgain = 'Try again';
  static const String notLinkedTitle = 'Bills not linked';
  static const String noticeAlert =
      'Bills couldn’t be loaded, so they aren’t included. Today’s amount may '
      'be too high.';

  // ── The sum and below ────────────────────────────────────────────────────

  static const String howWorkedOut = 'How it’s worked out';
  static const String unavailable = 'Unavailable';

  /// "Up ₹12.97 from yesterday. Tue closed ₹285.21 under."
  static String change({
    required double delta,
    required double yesterdayResult,
    required DateTime yesterday,
    required String currency,
  }) {
    final move = delta == 0
        ? 'Same as yesterday.'
        : '${delta > 0 ? 'Up' : 'Down'} '
              '${_two(delta.abs(), currency)} from yesterday.';
    final closed =
        '${AppDates.weekdayShort(yesterday)} closed '
        '${LineCopy.amount(yesterdayResult.abs(), currency)} '
        '${yesterdayResult < 0 ? 'over' : 'under'}.';
    return '$move $closed';
  }

  /// A difference of two shown targets, always with its decimals.
  static String _two(double v, String code) => CurrencyFormatter.format(
    v,
    code: code,
    decimalDigits: CurrencyFormatter.decimalDigitsFor(code),
  );

  // ── Coming up ────────────────────────────────────────────────────────────

  static const String comingUpTitle = 'Coming up';
  static const String todayTitle = 'Today';

  static const String setAside = 'Set aside';
  static const String settleUpWord = 'Settle up';

  /// A pay later tab that owes something and has no settle-up day.
  static const String owed = 'Owed';
  static const String anyTime = 'Pay later, any time';
  static const String tabOverdueSub =
      'A settle-up day has passed. Already counted: the purchases came out '
      'of your budget when you bought them';
  static const String notSetAside = 'Not set aside';
  static const String overdue = 'Overdue';
  static const String dueToday = 'Due today';
  static const String openBill = 'Open bill';
  static const String openTab = 'Open tab';
  static const String overdueSub =
      'Overdue. Still set aside, so today’s amount already allows for it';
  static const String dueTodaySub =
      'Due today. Set aside, so today’s amount already allows for it';

  /// "3 by 30 Dec".
  static String comingUpCount(int n, DateTime end) =>
      '$n by ${AppDates.dayMonth(end)}';

  /// "Nothing due by 30 Dec."
  static String nothingDue(DateTime end) =>
      'Nothing due by ${AppDates.dayMonth(end)}.';

  /// "₹300 spent".
  static String spentToday(SafeToSpendEntity e) =>
      '${LineCopy.amount(e.todaySpent, e.currency)} spent';

  /// The map's key on Home: "Spent today", then the amount, or "Nothing
  /// yet" before anything is spent.
  static const String spentTodayTitle = 'Spent today';
  static const String nothingYetShort = 'Nothing yet';

  // ── Record again ─────────────────────────────────────────────────────────

  static const String recordAgainTitle = 'Record again';
  static const String recordAgainAside = 'One tap, with Undo';

  /// A Record again save that failed: "Couldn’t record Chai and samosa.
  /// Try again."
  static String recordAgainFailedFor(String title) =>
      'Couldn’t record $title. Try again.';

  /// Said on the tap that records: "Recorded. 2 today".
  static String recordedSpoken(int n) => 'Recorded. $n today';

  /// "1 today".
  static String recordedToday(int n) => '$n today';

  /// "Record Lunch, ₹120, on the Ravi's canteen tab, now. Already recorded
  /// 1 today."
  static String recordAgainSemantics({
    required String title,
    required String amount,
    String? tab,
    int today = 0,
  }) => CurrencyFormatter.forSpeech(
    'Record $title, $amount${tab == null ? '' : ', on the $tab tab'}, now'
    '${today == 0 ? '' : '. Already recorded $today today'}.',
  );

  // ── Ending (tomorrow) ────────────────────────────────────────────────────

  /// "Tomorrow about".
  static const String tomorrowAbout = 'Tomorrow about';

  /// A round amount to price "more today" in ([step], the largest power of
  /// ten up to half of today's amount: ₹100 of ₹868.18, 1 rial of 6.756)
  /// and what it takes off each later day ([per], rounded up to the
  /// currency's smallest unit, so it never understates). Null on the last
  /// day or with nothing to spend today.
  static ({double step, double per})? perMore(SafeToSpendEntity e) {
    final later = e.remainingDays - 1;
    final safe = e.dailySafeToSpend;
    if (later < 1 || safe <= 0 || e.tomorrowIfNoMoreSpending == null) {
      return null;
    }
    final digits = CurrencyFormatter.decimalDigitsFor(e.currency);
    final smallest = math.pow(10, -digits).toDouble();
    var step = 1.0;
    while (step * 10 <= safe / 2) {
      step *= 10;
    }
    while (step > safe / 2 && step / 10 >= smallest) {
      step /= 10;
    }
    final unit = math.pow(10, digits);
    final per = (step / later * unit - 1e-9).ceil() / unit;
    return (step: step, per: per);
  }

  /// "If nothing more is spent today. Each ₹100 more today takes about
  /// ₹4.77 off every day after." [per] is what [step] more today takes off
  /// each later day; null on the last day.
  static String tomorrowWhy({
    required double step,
    required double per,
    required String currency,
  }) =>
      'If nothing more is spent today. Each '
      '${LineCopy.amount(step, currency)} more today takes about '
      '${LineCopy.amount(per, currency)} off every day after.';

  // ── Home's title bar ─────────────────────────────────────────────────────

  /// "2 budgets".
  static String budgetCount(int n) => '$n budgets';

  /// "December budget, one of 2 budgets. Switch budget".
  static String titleBarSemantics(String name, int n) =>
      '$name budget${n > 1 ? ', one of $n budgets' : ''}. Switch budget';

  // ── Coming up fold ───────────────────────────────────────────────────────

  /// "2 more by 30 Dec: Rent, Gym".
  static String moreBy(int n, DateTime end, List<String> names) =>
      '$n more by ${AppDates.dayMonth(end)}: ${names.join(', ')}';

  // ── Sheets ───────────────────────────────────────────────────────────────

  static const String close = 'Close';
  static const String editExpense = 'Edit expense';
  static const String paidNow = 'Paid now';
  static const String paidNowSub = 'Part of today’s spending';
  static const String onTabSub =
      'Already counted: it came out of today when you bought it';
  static const String billSub =
      'Upcoming bill. Set aside, so today’s amount already allows for it';
  static const String tabSub =
      'Already counted: the purchases came out of your budget when you '
      'bought them';
  static const String notLinkedSub =
      'Not linked to a budget, so it is not set aside. Paying it will come '
      'out of what you spend that day';
  static const String linkBills = 'Link bills';

  /// One bill's own link: "Link Netflix to December".
  static String linkBill(String bill, String budget) => 'Link $bill to $budget';

  /// What linking one bill does, said before the tap: "Linking sets it
  /// aside. Today’s amount ₹868.18 → ₹838.68." ("stays ₹868.18" when it
  /// doesn't move).
  static String linkEffect(String before, String after) => before == after
      ? 'Linking sets it aside. Today’s amount stays $before.'
      // The change reads as one piece: it never breaks around the arrow.
      : 'Linking sets it aside. Today’s amount $before\u00A0→\u00A0$after.';

  /// [linkEffect] for a screen reader: "… from ₹868.18 to ₹838.68."
  static String linkEffectSpoken(String before, String after) =>
      CurrencyFormatter.forSpeech(
        before == after
            ? linkEffect(before, after)
            : 'Linking sets it aside. Today’s amount goes from $before to '
                  '$after.',
      );

  /// The notice after linking one bill: "Netflix ₹649 linked to December".
  static String billLinked(String bill, String amount, String budget) =>
      '$bill $amount linked to $budget';

  /// After Undo on [billLinked]: "Netflix unlinked".
  static String billUnlinked(String bill) => '$bill unlinked';
  static const String linkFailed = 'Couldn’t link the bill. Try again.';

  /// "Today, 1:10 PM".
  static String expenseWhen(String time) => 'Today, $time';

  /// "Pay later, Ravi's canteen".
  static String onTab(String tab) => 'Pay later, $tab';

  /// "Settle up Ravi's canteen".
  static String settleUp(String tab) => 'Settle up $tab';

  // ── Paying from Coming up's sheet (the spec) ─────────────────────────────

  /// The sheet's one filled action: "Mark paid ₹1,850".
  static String markPaid(String amount) => 'Mark paid $amount';

  /// The button once it has worked.
  static const String paid = 'Paid';
  static const String changeAmountOrDate = 'Change amount or date';
  static const String changeAmount = 'Change amount';

  /// An overdue bill not linked to a budget: why paying it touches today.
  static const String notLinkedOverdueSub =
      'Overdue. Not linked to a budget, so it is not set aside. Paying it '
      'comes out of what you spend that day';

  static const String paidOn = 'Paid on';
  static const String paidOnToday = 'Today';

  /// "Sat 5 Dec, its due day".
  static String paidOnDueDay(DateTime due) =>
      '${AppDates.weekdayMonth(due)}, its due day';

  /// "Paid today" / "Paid Sat 5 Dec".
  static String paidWhen(DateTime day, DateTime today) =>
      day == today ? 'Paid today' : 'Paid ${AppDates.weekdayMonth(day)}';

  /// A set-aside bill: "Paid today from December, where it’s set aside.
  /// Today’s amount stays ₹868.18." ([was] when it would change).
  static String setAsideEffect({
    required DateTime day,
    required DateTime today,
    required String budget,
    required String safe,
    String? was,
  }) =>
      '${paidWhen(day, today)} from $budget, where it’s set aside. '
      '${was == null ? 'Today’s amount stays $safe.' : 'Today’s amount becomes $safe, was $was.'}';

  /// Under the preview, paid today: what the outline is.
  static const String draftToday =
      'Outlined: this payment. Paid today, it comes out of today.';

  /// Under the preview, paid on an earlier day: "Paid on Sat 5 Dec, it
  /// counts as that day’s spending, shared over the 22 days left: today’s
  /// amount becomes ₹850.04."
  static String datedEffect(DateTime day, int daysLeft, String safe) =>
      'Paid on ${AppDates.weekdayMonth(day)}, it counts as that day’s '
      'spending, shared over the $daysLeft days left: today’s amount '
      'becomes $safe.';

  /// The sheet's row once paid: "Paid today, ₹1,850 from December".
  static String paidSub(String when, String amount, String budget) =>
      '$when, $amount from $budget';

  /// The notice: "Electricity paid, ₹1,850." / "Phone paid, ₹399, dated
  /// Sat 5 Dec." Today's figure follows only when nothing else on Home
  /// says it.
  static String billPaid(String title, String amount, {DateTime? dated}) =>
      dated == null
      ? '$title paid, $amount.'
      : '$title paid, $amount, dated ${AppDates.weekdayMonth(dated)}.';

  /// A tab's sheet: "Pays the whole ₹1,240 today. Today’s amount doesn’t
  /// change." (its row already says the purchases were counted).
  static String settleEffect(String amount) =>
      'Pays the whole $amount today. Today’s amount doesn’t change.';

  /// The tab's row once settled.
  static const String settledSub = 'Settled today, nothing owed';
  static const String settled = 'Settled';

  /// Couldn't record it: said in the sheet, which stays open.
  static const String payFailed = 'Couldn’t record it. Try again.';

  /// "Forecast, a guide only: about ₹3,425 free on 30 Dec if you keep your
  /// average of ₹712.50 a day."; null without a reliable forecast.
  static String? endForecast(SafeToSpendEntity e) {
    final f = e.forecast;
    final margin = f?.projectedMargin;
    final average = f?.averageDaily;
    if (f == null || !f.isReliable || margin == null || average == null) {
      return null;
    }
    final avg = CurrencyFormatter.format(
      average,
      code: e.currency,
      decimalDigits: CurrencyFormatter.decimalDigitsFor(e.currency),
    );
    final end = AppDates.dayMonth(e.endDate);
    return 'Forecast, a guide only: about '
        '${LineCopy.amount(margin.abs(), e.currency)} '
        '${margin < 0 ? 'short' : 'free'} on $end if you keep your average '
        'of $avg a day.';
  }

  // ── The working (How it’s worked out) ────────────────────────────────────

  static const String workingNote =
      'Today’s amount is fixed until midnight. Spending today moves Left '
      'today and tomorrow’s amount.';
  static const String spentSoFar = 'Spent so far';
  static const String leftInBudget = 'Left in this budget';
  static const String bills = 'Bills';
  static const String keptAside = 'Kept aside';
  static const String savingsGoal = 'Savings goal';
  static const String freeToSpend = 'Free to spend';
  static const String freeToSpendNoBills = 'Free to spend, bills not included';
  static const String spentTodayBack =
      'Spent today (added back, so today’s amount stays fixed)';
  static const String todaysSafe = 'Today’s Safe Spending';

  /// "December budget".
  static String budgetLine(SafeToSpendEntity e) => '${e.budgetName} budget';

  /// "Electricity, due 15 Dec".
  static String billLine(CommitmentOccurrence o) =>
      '${o.title}, due ${AppDates.dayMonth(o.dueDate)}';

  /// "22 days left, today included" / "22 days".
  static String daysDivisor(SafeToSpendEntity e) =>
      '${e.remainingDays} ${e.remainingDays == 1 ? 'day' : 'days'} left, '
      'today included';

  /// Before it starts: "30 days, from its first".
  static String daysInPeriod(SafeToSpendEntity e) =>
      '${e.remainingDays} ${e.remainingDays == 1 ? 'day' : 'days'}, from '
      'its first';
  static const String firstDaysSafe = 'First day’s Safe Spending';
  static String daysValue(SafeToSpendEntity e) =>
      '${e.remainingDays} ${e.remainingDays == 1 ? 'day' : 'days'}';
}
