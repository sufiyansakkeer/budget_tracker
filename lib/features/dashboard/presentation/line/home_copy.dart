import 'dart:math' as math;

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../../l10n/l10n.dart';
import 'line_copy.dart';

/// Home's strings below the line (spec §3.1 and §4, verbatim): today's
/// rows, the notice, the sum and what follows it, and the sheets those open.
/// [LineCopy] holds the line's own words.
abstract final class HomeCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  // ── Today's rows ─────────────────────────────────────────────────────────

  static String get rowsLabel => _t.homeRowsLabel;
  static String get nothingYet => _t.homeNothingYet;
  static String get inAll => _t.homeInAll;

  /// "Lunch, 1:10 PM, ₹120. Open".
  static String rowSemantics(String title, String time, String amount) =>
      CurrencyFormatter.forSpeech(_t.homeRowSemantics(title, time, amount));

  /// "2 earlier today".
  static String earlierTitle(int n) => _t.homeEarlierTitle(n);

  /// "from 8:40 AM".
  static String earlierFrom(String time) => _t.homeEarlierFrom(time);

  /// "2 earlier expenses today, ₹180 in all. Open the list".
  static String earlierSemantics(int n, String sum) =>
      CurrencyFormatter.forSpeech(_t.homeEarlierSemantics(n, sum));

  /// "2 earlier today, ₹180 in all".
  static String earlierSheetTitle(int n, String sum) =>
      _t.homeEarlierSheetTitle(n, sum);

  // ── Notice (bills unavailable) ───────────────────────────────────────────

  static String get noticeText => _t.homeNoticeText;

  /// Under Coming up when bills couldn't load (the notice is under the
  /// figure).
  static String get billsMissingHere => _t.homeBillsMissingHere;
  static String get tryAgain => _t.commonTryAgain;
  static String get notLinkedTitle => _t.homeNotLinkedTitle;
  static String get noticeAlert => _t.homeNoticeAlert;

  // ── The sum and below ────────────────────────────────────────────────────

  static String get howWorkedOut => _t.homeHowWorkedOut;
  static String get unavailable => _t.homeUnavailable;

  /// "Up ₹12.97 from yesterday. Tue closed ₹285.21 under."
  static String change({
    required double delta,
    required double yesterdayResult,
    required DateTime yesterday,
    required String currency,
  }) {
    final step = _two(delta.abs(), currency);
    final move = delta == 0
        ? _t.homeSameAsYesterday
        : delta > 0
        ? _t.homeUpFromYesterday(step)
        : _t.homeDownFromYesterday(step);
    final day = AppDates.weekdayShort(yesterday);
    final result = LineCopy.amount(yesterdayResult.abs(), currency);
    final closed = yesterdayResult < 0
        ? _t.homeClosedOver(day, result)
        : _t.homeClosedUnder(day, result);
    return '$move $closed';
  }

  /// A difference of two shown targets, always with its decimals.
  static String _two(double v, String code) => CurrencyFormatter.format(
    v,
    code: code,
    decimalDigits: CurrencyFormatter.decimalDigitsFor(code),
  );

  // ── Coming up ────────────────────────────────────────────────────────────

  static String get comingUpTitle => _t.homeComingUpTitle;
  static String get todayTitle => _t.commonToday;

  static String get setAside => _t.homeSetAside;
  static String get settleUpWord => _t.homeSettleUpWord;

  /// A pay later tab that owes something and has no settle-up day.
  static String get owed => _t.homeOwed;
  static String get anyTime => _t.homeAnyTime;
  static String get tabOverdueSub => _t.homeTabOverdueSub;
  static String get notSetAside => _t.homeNotSetAside;
  static String get overdue => _t.homeOverdue;
  static String get dueToday => _t.homeDueToday;
  static String get openBill => _t.homeOpenBill;
  static String get openTab => _t.homeOpenTab;
  static String get overdueSub => _t.homeOverdueSub;
  static String get dueTodaySub => _t.homeDueTodaySub;

  /// "3 by 30 Dec".
  static String comingUpCount(int n, DateTime end) =>
      _t.homeComingUpCount(n, AppDates.dayMonth(end));

  /// "Nothing due by 30 Dec."
  static String nothingDue(DateTime end) =>
      _t.homeNothingDue(AppDates.dayMonth(end));

  /// "₹300 spent".
  static String spentToday(SafeToSpendEntity e) =>
      _t.homeSpentAmount(LineCopy.amount(e.todaySpent, e.currency));

  /// The map's key on Home: "Spent today", then the amount, or "Nothing
  /// yet" before anything is spent.
  static String get spentTodayTitle => _t.homeSpentTodayTitle;
  static String get nothingYetShort => _t.homeNothingYetShort;

  // ── Record again ─────────────────────────────────────────────────────────

  static String get recordAgainTitle => _t.homeRecordAgainTitle;

  /// A Record again save that failed: "Couldn’t record Chai and samosa.
  /// Try again."
  static String recordAgainFailedFor(String title) =>
      _t.homeRecordAgainFailed(title);

  /// Said on the tap that records: "Recorded. 2 today".
  static String recordedSpoken(int n) => _t.homeRecordedSpoken(n);

  /// "1 today".
  static String recordedToday(int n) => _t.homeRecordedToday(n);

  /// "Record Lunch, ₹120, on the Ravi's canteen tab, now. Already recorded
  /// 1 today."
  static String recordAgainSemantics({
    required String title,
    required String amount,
    String? tab,
    int today = 0,
  }) => CurrencyFormatter.forSpeech(
    '${tab == null ? _t.homeRecordAgainSemantics(title, amount) : _t.homeRecordAgainSemanticsTab(title, amount, tab)}'
    '${today == 0 ? '' : '. ${_t.homeAlreadyRecorded(today)}'}.',
  );

  // ── Ending (tomorrow) ────────────────────────────────────────────────────

  /// "Tomorrow and every day after, about": the label over Tomorrow's two
  /// figures. "every day after" carries the rule the old sentence taught:
  /// what is left after today is shared by all the days after it.
  static String get tomorrowAbout => _t.homeTomorrowAbout;

  /// The first figure's label, the condition: "If nothing more today".
  static String get tomorrowIfNothingMore => _t.homeTomorrowIfNothingMore;

  /// The second figure's label: "With ₹100 more today".
  static String tomorrowWithMore(double step, String currency) =>
      _t.homeTomorrowWithMore(LineCopy.amount(step, currency));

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

  /// Tomorrow's amount had [step] more been spent today: the engine's own
  /// sum, raw spendable less [step], shared by the days after today (the
  /// same single division as [SafeToSpendEntity.tomorrowIfNoMoreSpending]),
  /// in whole units of the currency so it never drifts by a fraction of a
  /// paisa. Never below 0. Null on the last day.
  static double? tomorrowWithMoreAmount(SafeToSpendEntity e, double step) {
    final later = e.remainingDays - 1;
    if (later < 1 || e.tomorrowIfNoMoreSpending == null) return null;
    final unit = math.pow(10, CurrencyFormatter.decimalDigitsFor(e.currency));
    final rawUnits = (e.rawSpendable * unit).round();
    final stepUnits = (step * unit).round();
    return math.max(0, (rawUnits - stepUnits) / later / unit).toDouble();
  }

  // ── Home's title bar ─────────────────────────────────────────────────────

  /// "2 budgets".
  static String budgetCount(int n) => _t.homeBudgetCount(n);

  /// "December budget, one of 2 budgets. Switch budget".
  static String titleBarSemantics(String name, int n) => n > 1
      ? _t.homeTitleBarSemanticsMany(name, n)
      : _t.homeTitleBarSemantics(name);

  // ── Coming up fold ───────────────────────────────────────────────────────

  /// "2 more by 30 Dec: Rent, Gym".
  static String moreBy(int n, DateTime end, List<String> names) =>
      _t.homeMoreBy(
        n,
        AppDates.dayMonth(end),
        names.join(_t.commonListSeparator),
      );

  // ── Sheets ───────────────────────────────────────────────────────────────

  static String get close => _t.commonClose;
  static String get editExpense => _t.homeEditExpense;
  static String get paidNow => _t.homePaidNow;
  static String get paidNowSub => _t.homePaidNowSub;
  static String get onTabSub => _t.homeOnTabSub;
  static String get billSub => _t.homeBillSub;
  static String get tabSub => _t.homeTabSub;
  static String get notLinkedSub => _t.homeNotLinkedSub;
  static String get linkBills => _t.homeLinkBills;

  /// One bill's own link: "Link Netflix to December".
  static String linkBill(String bill, String budget) =>
      _t.homeLinkBill(bill, budget);

  /// What linking one bill does, said before the tap: "Linking sets it
  /// aside. Today’s amount ₹868.18 → ₹838.68." ("stays ₹868.18" when it
  /// doesn't move).
  static String linkEffect(String before, String after) => before == after
      ? _t.homeLinkEffectStays(before)
      // The change reads as one piece: it never breaks around the arrow.
      : _t.homeLinkEffectMoves(before, after);

  /// [linkEffect] for a screen reader: "… from ₹868.18 to ₹838.68."
  static String linkEffectSpoken(String before, String after) =>
      CurrencyFormatter.forSpeech(
        before == after
            ? linkEffect(before, after)
            : _t.homeLinkEffectSpoken(before, after),
      );

  /// The notice after linking one bill: "Netflix ₹649 linked to December".
  static String billLinked(String bill, String amount, String budget) =>
      _t.homeBillLinked(bill, amount, budget);

  /// After Undo on [billLinked]: "Netflix unlinked".
  static String billUnlinked(String bill) => _t.homeBillUnlinked(bill);
  static String get linkFailed => _t.homeLinkFailed;

  /// "Today, 1:10 PM".
  static String expenseWhen(String time) => _t.homeExpenseWhen(time);

  /// "Pay later, Ravi's canteen".
  static String onTab(String tab) => _t.homeOnTab(tab);

  /// "Settle up Ravi's canteen".
  static String settleUp(String tab) => _t.homeSettleUp(tab);

  // ── Paying from Coming up's sheet (the spec) ─────────────────────────────

  /// The sheet's one filled action: "Mark paid ₹1,850".
  static String markPaid(String amount) => _t.homeMarkPaid(amount);

  /// The button once it has worked.
  static String get paid => _t.homePaid;
  static String get changeAmountOrDate => _t.homeChangeAmountOrDate;
  static String get changeAmount => _t.homeChangeAmount;

  /// An overdue bill not linked to a budget: why paying it touches today.
  static String get notLinkedOverdueSub => _t.homeNotLinkedOverdueSub;

  static String get paidOn => _t.homePaidOn;
  static String get paidOnToday => _t.commonToday;

  /// "Sat 5 Dec, its due day".
  static String paidOnDueDay(DateTime due) =>
      _t.homePaidOnDueDay(AppDates.weekdayMonth(due));

  /// "Paid today" / "Paid Sat 5 Dec".
  static String paidWhen(DateTime day, DateTime today) => day == today
      ? _t.homePaidToday
      : _t.homePaidOnDate(AppDates.weekdayMonth(day));

  /// A set-aside bill: "Paid today from December, where it’s set aside.
  /// Today’s amount stays ₹868.18." ([was] when it would change).
  static String setAsideEffect({
    required DateTime day,
    required DateTime today,
    required String budget,
    required String safe,
    String? was,
  }) =>
      '${_t.homeFromBudgetSetAside(paidWhen(day, today), budget)} '
      '${was == null ? _t.homeTodayStays(safe) : _t.homeTodayBecomesWas(safe, was)}';

  /// Under the preview, paid today: what the outline is.
  static String get draftToday => _t.homeDraftToday;

  /// Under the preview, paid on an earlier day: "Paid on Sat 5 Dec, it
  /// counts as that day’s spending, shared over the 22 days left: today’s
  /// amount becomes ₹850.04."
  static String datedEffect(DateTime day, int daysLeft, String safe) =>
      _t.homeDatedEffect(daysLeft, AppDates.weekdayMonth(day), safe);

  /// The sheet's row once paid: "Paid today, ₹1,850 from December".
  static String paidSub(String when, String amount, String budget) =>
      _t.homePaidSub(when, amount, budget);

  /// The notice: "Electricity paid, ₹1,850." / "Phone paid, ₹399, dated
  /// Sat 5 Dec." Today's figure follows only when nothing else on Home
  /// says it.
  static String billPaid(String title, String amount, {DateTime? dated}) =>
      dated == null
      ? _t.homeBillPaid(title, amount)
      : _t.homeBillPaidDated(title, amount, AppDates.weekdayMonth(dated));

  /// A tab's sheet: "Pays the whole ₹1,240 today. Today’s amount doesn’t
  /// change." (its row already says the purchases were counted).
  static String settleEffect(String amount) => _t.homeSettleEffect(amount);

  /// The tab's row once settled.
  static String get settledSub => _t.homeSettledSub;
  static String get settled => _t.homeSettled;

  /// Couldn't record it: said in the sheet, which stays open.
  static String get payFailed => _t.homePayFailed;

  /// "About ₹3,425 free on 30 Dec if you keep your average of ₹712.50 a
  /// day.": one hedge, "if you keep your average", with "about".; null without a reliable forecast.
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
    final by = LineCopy.amount(margin.abs(), e.currency);
    return margin < 0
        ? _t.homeForecastShort(by, end, avg)
        : _t.homeForecastFree(by, end, avg);
  }

  // ── The working (How it’s worked out) ────────────────────────────────────

  static String get workingNote => _t.homeWorkingNote;
  static String get spentSoFar => _t.homeSpentSoFar;
  static String get leftInBudget => _t.homeLeftInBudget;
  static String get bills => _t.homeBills;
  static String get keptAside => _t.homeKeptAside;
  static String get savingsGoal => _t.homeSavingsGoal;
  static String get freeToSpend => _t.homeFreeToSpend;
  static String get freeToSpendNoBills => _t.homeFreeToSpendNoBills;
  static String get spentTodayBack => _t.homeSpentTodayBack;
  static String get todaysSafe => _t.homeTodaysSafe;

  /// "December budget".
  static String budgetLine(SafeToSpendEntity e) =>
      _t.homeBudgetLine(e.budgetName);

  /// "Electricity, due 15 Dec".
  static String get lentAndBorrowed => _t.homeLentAndBorrowed;
  static String get toPayBack => _t.homeToPayBack;
  static String get openLoan => _t.homeOpenLoan;
  static String get loanSub => _t.homeLoanSub;

  /// "Pay Meera back, 20 Dec": borrowed money set aside.
  static String payBackLine(CommitmentOccurrence o) =>
      _t.homePayBackLine(o.title, AppDates.dayMonth(o.dueDate));

  /// What loans did to a budget, with its sign: "+₹3,000", "−₹10,000".
  static String signed(double effect, String currency) {
    final amount = LineCopy.amount(effect.abs(), currency);
    return effect < 0 ? '−$amount' : '+$amount';
  }

  static String billLine(CommitmentOccurrence o) =>
      _t.homeBillLine(o.title, AppDates.dayMonth(o.dueDate));

  /// "22 days left, today included" / "22 days".
  static String daysDivisor(SafeToSpendEntity e) =>
      _t.homeDaysDivisor(e.remainingDays);

  /// Before it starts: "30 days, from its first".
  static String daysInPeriod(SafeToSpendEntity e) =>
      _t.homeDaysInPeriod(e.remainingDays);
  static String get firstDaysSafe => _t.homeFirstDaysSafe;
  static String daysValue(SafeToSpendEntity e) =>
      _t.homeDaysValue(e.remainingDays);
}
