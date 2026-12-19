import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../dashboard/presentation/line/not_running_copy.dart';
import '../../../../l10n/l10n.dart';

/// The budget form's words (the spec, PRODUCT terms).
abstract final class BudgetFormCopy {
  static AppLocalizations get _t => L10n.current;

  static String get newTitle => _t.budgetFormNewTitle;
  static String get editTitle => _t.planEditBudget;
  static String get nextTitle => _t.budgetFormNextTitle;

  static String get name => _t.budgetFormName;
  static String get nameHint => _t.budgetFormNameHint;
  static String get total => _t.budgetFormTotal;
  static String get daily => _t.budgetFormDaily;
  static String get byDay => _t.budgetFormByDay;
  static String get byTotal => _t.budgetFormByTotal;
  static String get savedAsTotal => _t.budgetFormSavedAsTotal;

  static String get dates => _t.budgetFormDates;
  static String get starts => _t.budgetFormStarts;
  static String get ends => _t.budgetFormEnds;
  static String get to => _t.budgetFormTo;

  static String get keptAside => _t.planKeptAside;
  static String get savingsGoal => _t.planSavingsGoal;
  static String get notSet => _t.planNotSet;
  static String get setAsideHint => _t.budgetFormSetAsideHint;

  static String get look => _t.budgetFormLook;
  static String get lookHint => _t.budgetFormLookHint;
  static String get notes => _t.budgetFormNotes;
  static String get notesHint => _t.budgetFormNotesHint;

  static String get create => _t.budgetFormCreate;
  static String get save => _t.budgetFormSave;

  /// "10 days, the first and last included"; "30 days, like December".
  static String days(int n, {String? like}) => like != null
      ? _t.budgetFormDaysLike(NotRunningCopy.days(n), like)
      : _t.budgetFormDays(n);

  /// Under the dates of a next period whose own dates have passed: "From
  /// today, as long as Summer 2026: 92 days. Its next dates, 1 Sep – 1 Dec,
  /// have passed." A budget of about a month runs a month from today.
  static String restarted({
    required String name,
    required int days,
    required bool sameLength,
    required String passed,
  }) => sameLength
      ? _t.budgetFormRestartedSame(days, name, passed)
      : _t.budgetFormRestartedMonth(name, passed);

  /// "Copied from December: the amount, currency, set-asides and look. The
  /// dates carry on from its end."
  static String copiedFrom(String name, {bool fromToday = false}) => fromToday
      ? _t.budgetFormCopiedFromToday(name)
      : _t.budgetFormCopiedFrom(name);

  /// "Wallet icon".
  static String iconName(String label) => _t.budgetFormIconName(label);

  /// "Teal colour".
  static String colourName(String name) => _t.budgetFormColourName(name);

  /// What's folded under "Look and notes".
  static String lookSummary({
    required String? icon,
    required String? colour,
    required bool note,
    String? sameAs,
  }) {
    final parts = [?icon, ?colour, if (note) _t.budgetFormANote];
    final what = parts.isEmpty
        ? _t.budgetFormLookNothing
        : NotRunningCopy.andList(parts);
    final cap = '${what[0].toUpperCase()}${what.substring(1)}';
    return sameAs == null
        ? cap
        : _t.budgetFormSameAs(
            sameAs,
            '${cap[0].toLowerCase()}${cap.substring(1)}',
          );
  }

  // The preview card.
  static String get regionLabel => _t.budgetFormRegionLabel;
  static String get kickerToday => _t.budgetTodaysSafe;
  static String get kickerAfter => _t.budgetFormKickerAfter;
  static String get kickerFirstDay => _t.budgetFormKickerFirstDay;
  static String get today => _t.budgetFormTodayWord;
  static String get aDay => _t.planADay;

  /// "₹868.18 today", "₹868.18 a day": the figure as said.
  static String figureToday(String v) => _t.budgetFormFigureToday(v);
  static String figureADay(String v) => _t.planAmountADay(v);
  static String get leftToday => _t.budgetFormLeftToday;
  static String get tomorrow => _t.commonTomorrow;
  static String about(String v) => _t.budgetFormAbout(v);
  static String was(String v) => _t.budgetFormWas(v);
  static String get waitAmount => _t.budgetFormWaitAmount;
  static String get waitDates => _t.budgetFormWaitDates;
  static String get waitCurrency => _t.budgetFormWaitCurrency;
  static String get cantWorkOut => _t.budgetFormCantWorkOut;
  static String get billsUnavailable => _t.budgetFormBillsUnavailable;

  /// "₹13,000 free to spend over 10 days".
  static String Function(String amount) freeOver(int days) =>
      (amount) => _t.budgetFormFreeOver(amount, NotRunningCopy.days(days));

  /// "₹3,000 short".
  static String setAsidesTakeAll(String amount) => _t.planShort(amount);

  /// The draft track as said: "Of ₹30,000: …, over 10 days, one mark a
  /// day".
  static String draftTrack(String track, int days) =>
      _t.budgetFormDraftTrack(track, NotRunningCopy.days(days));

  /// An archived budget's preview: as its page, no engine figures.
  static String get archived => _t.budgetFormArchived;

  /// "Ended Mon 30 Nov. It has no Today’s Safe Spending."
  static String ended(DateTime end) =>
      _t.budgetFormEnded(AppDates.weekdayMonth(end));

  /// The bills in the dates no budget sets aside: disclosed, not deducted.
  static String notLinked(
    List<({String title, String due, DateTime first})> b,
  ) {
    if (b.length == 1) {
      final one = b.single;
      return _t.budgetFormNotLinkedOne(
        notLinkedLead(b),
        AppDates.weekdayMonth(one.first),
      );
    }
    return _t.budgetFormNotLinkedMany(notLinkedLead(b));
  }

  /// The bold part of [notLinked]: the bills and what falls due.
  static String notLinkedLead(
    List<({String title, String due, DateTime first})> b,
  ) => NotRunningCopy.andList([
    for (final x in b) _t.budgetBillOnDate(x.title, x.due),
  ]);

  // Whether a new budget will be the active one, said before saving.
  static String becomesActive({required bool startsToday}) => startsToday
      ? _t.budgetFormStartsTodayActive
      : _t.budgetFormRunsTodayActive;
  static String get becomesActiveNoneRuns => _t.budgetFormNoneRunsActive;

  /// "Starts Fri 18 Dec, so December stays your active budget. You can make
  /// Trip to Goa active then."
  static String staysActive({
    required DateTime start,
    required bool future,
    required String active,
    required String name,
    required bool next,
  }) {
    if (!future) return _t.budgetStaysActive(active);
    final day = AppDates.weekdayMonth(start);
    if (next) return _t.budgetFormStaysForNow(day, active);
    final who = name.trim();
    return who.isEmpty
        ? _t.budgetFormStaysThisBudget(day, active)
        : _t.budgetFormStaysMakeActive(day, active, who);
  }

  // Notices, each under the field it is about.
  static String get currencyLocked => _t.budgetFormCurrencyLocked;
  static String get relabelTitle => _t.budgetFormRelabelTitle;
  static String get billsLeftOut => _t.budgetFormBillsLeftOut;
  static String get notTodayTitle => _t.budgetFormNotTodayTitle;
  static String get notTodayBody => _t.budgetFormNotTodayBody;
  static String get excludedBody => _t.budgetFormExcludedBody;

  /// Spoken figures, with the currency said in words.
  static String spoken(String s) => CurrencyFormatter.forSpeech(s);
}
