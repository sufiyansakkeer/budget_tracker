import '../../core/currency/currency_formatter.dart';
import '../../core/dates/date_range_format.dart';
import '../../core/widgets/app_money.dart';
import '../../l10n/l10n.dart';
import '../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../dashboard/presentation/line/home_copy.dart';
import '../dashboard/presentation/line/line_copy.dart';
import '../expenses/presentation/quick_add/add_copy.dart';

/// Every word the surfaces outside the app show (widget, notification,
/// shortcuts, tile), and the only place they get words from. It composes
/// the app's own copy ([HomeCopy], [AddCopy], [LineCopy],
/// [CurrencyFormatter]) and never forks it, so the widget's "Lunch ₹120
/// added" is the same sentence as the app's.
///
/// Native code never formats money or builds sentences: it places these
/// strings from the `monivo_outside` payload. Text the operating system
/// draws itself (notifications, shortcuts, the tile) goes through
/// [system] ([CurrencyFormatter.forSystemText]); screen-reader text through
/// [CurrencyFormatter.forSpeech].
///
/// Every word is in the app's language (`L10n.current`); where no screen
/// sets it (a background engine), `OutsideStrings.prepare` does first.
abstract final class OutsideCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  // ── Record again ─────────────────────────────────────────────────────────

  /// "Record again".
  // l10n: getters, as the app's copy follows its language.
  static String get recordAgainTitle => HomeCopy.recordAgainTitle;
  static String get undo => AddCopy.undo;

  /// Nothing to offer yet (a new person).
  static String get widgetEmpty => _t.outsideWidgetEmpty;

  /// A save that failed, where the item's name isn't shown: "Couldn’t
  /// record it. Try again."
  static String get failed => HomeCopy.payFailed;

  /// "Couldn’t record Lunch. Try again."
  static String failedFor(String title) => HomeCopy.recordAgainFailedFor(title);

  /// "1 today".
  static String recordedToday(int n) => HomeCopy.recordedToday(n);

  /// An exact amount: "₹120", "₹131.82".
  static String amount(double value, String currency) =>
      LineCopy.amount(value, currency);

  /// An item while App lock is on: its category, never its name ("₹120
  /// Travel"), so two items of the same amount stay apart.
  static String lockedItem(double value, String currency, String category) =>
      _t.outsideLockedItem(amount(value, currency), category);

  /// A Record again button for a screen reader: "Record again, Lunch, ₹120,
  /// on the Ravi’s canteen tab. Already recorded 1 today". Locked: "Record
  /// again, ₹120 Travel".
  static String recordAgainSpoken({
    required String title,
    required double value,
    required String currency,
    String? tab,
    int today = 0,
    bool locked = false,
    String? category,
  }) {
    if (locked) {
      return CurrencyFormatter.forSpeech(
        _t.outsideRecordAgainSpokenLocked(
          lockedItem(value, currency, category ?? title),
        ),
      );
    }
    final money = amount(value, currency);
    final String spoken;
    if (tab == null) {
      spoken = today == 0
          ? _t.outsideRecordAgainSpoken(title, money)
          : _t.outsideRecordAgainSpokenToday(title, money, today);
    } else {
      spoken = today == 0
          ? _t.outsideRecordAgainSpokenTab(title, money, curly(tab))
          : _t.outsideRecordAgainSpokenTabToday(
              title,
              money,
              curly(tab),
              today,
            );
    }
    return CurrencyFormatter.forSpeech(spoken);
  }

  // ── Results ──────────────────────────────────────────────────────────────

  /// The one wording for a recorded purchase on every surface: "Lunch ₹120
  /// added, on Ravi’s canteen tab"; without a tab "Lunch ₹120 added, in
  /// Food". [category] is left out when null. Locked: [lockedAdded].
  static String added({
    required String title,
    required double value,
    required String currency,
    String? tab,
    String? category,
    bool locked = false,
  }) {
    if (locked) return lockedAdded(value, currency);
    final item = _addedItem(title, value, currency);
    if (tab != null) return _t.outsideAddedOnTab(item, curly(tab));
    if (category != null) return _t.outsideAddedIn(item, category);
    return _t.outsideAdded(item);
  }

  /// What was added, as the app's "added" notice names it: "Lunch ₹120",
  /// or the amount alone.
  static String _addedItem(String title, double value, String currency) {
    final money = AppMoney.format(value, currency: currency);
    return title.isEmpty ? money : '$title $money';
  }

  /// A result while App lock is on: no description, no category ("₹120
  /// added.").
  static String lockedAdded(double value, String currency) =>
      _t.outsideLockedAdded(amount(value, currency));

  /// The second tap on the same item: "Lunch ₹120 added again (2 today)".
  static String addedAgain({
    required String title,
    required double value,
    required String currency,
    required int today,
  }) => _t.outsideAddedAgain(title, amount(value, currency), today);

  /// The tapped row once it has recorded: "Lunch again".
  static String again(String title) => _t.outsideAgain(title);

  // outside: P1
  /// The widget's Undo for a screen reader: "Undo Lunch ₹120"; locked
  /// "Undo ₹120 Travel".
  static String undoSpoken({
    required String title,
    required double value,
    required String currency,
    bool locked = false,
    String? category,
  }) => CurrencyFormatter.forSpeech(
    locked
        ? _t.outsideUndoSpokenLocked(
            lockedItem(value, currency, category ?? title),
          )
        : _t.outsideUndoSpoken(title, amount(value, currency)),
  );

  /// Beside "Record again" on the widget while App lock is on.
  static String get namesHidden => _t.outsideNamesHidden;
  // end outside: P1

  /// After Undo: "Lunch ₹120 removed".
  static String removed({
    required String title,
    required double value,
    required String currency,
  }) => title.isEmpty
      ? _t.outsideRemovedAmount(amount(value, currency))
      : _t.outsideRemoved(title, amount(value, currency));

  /// [text] as a sentence: "Lunch ₹120 removed." ("।" in Hindi).
  static String sentence(String text) => _t.outsideSentenceEnd(text);

  /// Where a save went when more than one budget runs: "To December".
  static String toBudget(String name) => _t.outsideToBudget(name);

  /// "₹448.18 left today".
  static String leftToday(SafeToSpendEntity e) =>
      _t.outsideLeftToday(LineCopy.safeFull(e.remainingToday, e.currency));

  /// "₹51.82 over today".
  static String overToday(SafeToSpendEntity e) =>
      _t.outsideOverToday(amount(e.overToday, e.currency));

  /// [leftToday] or [overToday], whichever [e] is.
  static String rest(SafeToSpendEntity e) =>
      e.overToday > 0 ? overToday(e) : leftToday(e);

  /// "₹448.18 left today, was ₹568.18" (the shortcut card).
  static String leftWas(SafeToSpendEntity after, SafeToSpendEntity before) =>
      _t.outsideLeftWas(
        leftToday(after),
        LineCopy.safeFull(before.remainingToday, before.currency),
      );

  /// Over today's amount, said once above the figure.
  static String get overTitle => _t.outsideOverTitle;

  /// Going over never changes today's amount: "Today’s amount stays
  /// ₹868.18".
  static String staysToday(SafeToSpendEntity e) =>
      _t.outsideStaysToday(LineCopy.safeFull(e.dailySafeToSpend, e.currency));

  // ── Tile (Android Quick Settings) and Control (iOS 18) ───────────────────

  /// "₹568.18 left" / "₹131.82 over".
  static String tileLeft(SafeToSpendEntity e) => e.overToday > 0
      ? _t.tileOver(amount(e.overToday, e.currency))
      : _t.tileLeft(LineCopy.safeFull(e.remainingToday, e.currency));

  /// Large text keeps the money whole: the figure alone as the label…
  static String tileFigure(SafeToSpendEntity e) => e.overToday > 0
      ? amount(e.overToday, e.currency)
      : LineCopy.safeFull(e.remainingToday, e.currency);

  /// …and "left today" / "over today" under it (also the iOS control's
  /// line under its figure).
  static String tileRestWords(SafeToSpendEntity e) =>
      e.overToday > 0 ? AddCopy.overToday : AddCopy.leftToday;

  static String get tileTapToAdd => _t.tileTapToAdd;

  /// "Monivo: ₹568.18 left today. Add an expense".
  static String tileSpoken(SafeToSpendEntity e) =>
      CurrencyFormatter.forSpeech(_t.tileSpoken(rest(e)));

  /// The phone is locked: no figure, only the way in.
  static String get tileLockedTitle => _t.outsideAddExpense;
  static String get tileLockedShort => _t.commonAdd;
  static String get tileUnlockToAdd => _t.tileUnlockToAdd;
  static String get tileLockedShortSub => _t.outsideLocked;
  static String get tileLockedSpoken => _t.tileLockedSpoken;

  /// After midnight, before the app or a save has refreshed it.
  static String get tileStale => _t.tileStale;

  /// The figures couldn't be read.
  static String get tileError => _t.tileError;
  static String get tileErrorSub => _t.tileTapToOpen;

  /// "Monivo: Couldn’t load. Opens Monivo".
  static String get tileErrorSpoken => _t.tileErrorSpoken;

  static String get tileNoBudget => _t.tileNoBudget;
  static String get tileNoBudgetSub => _t.tileTapToSetUp;
  static String get tileNoBudgetShortSub => _t.tileTapToOpen;
  static String get tileNoBudgetSpoken => _t.tileNoBudgetSpoken;

  /// "Starts 1 Jan"; large text: "Starts" over "1 Jan".
  static String tileStarts(DateTime start) =>
      _t.tileStarts(AppDates.dayMonth(start));
  static String get tileStartsShort => _t.tileStartsShort;

  /// "Monivo: January starts 1 Jan. Opens Monivo".
  static String tileStartsSpoken(String name, DateTime start) =>
      _t.tileStartsSpoken(name, AppDates.dayMonth(start));

  static String get tileEnded => _t.tileEnded;
  static String get tileEndedShort => _t.tileEndedShort;
  static String get tileEndedSub => _t.tileTapToStart;

  /// "Monivo: November ended. Opens Monivo".
  static String tileEndedSpoken(String name) => _t.tileEndedSpoken(name);

  // outside: P5
  /// The phone is locked and "Add from the lock screen" is on: a tap adds
  /// over the lock screen, still with no figure.
  static String get tileLockedOpenSpoken => _t.tileLockedOpenSpoken;

  /// After midnight, before a refresh: yesterday's figure is never shown;
  /// a tap still adds ("Add expense" / "Tap to add").
  static String get tileStaleSpoken => _t.tileStaleSpoken;

  /// The Settings row (Android): Quick add from the tile over the lock
  /// screen.
  static String get lockScreenAddTitle => _t.outsideLockScreenAddTitle;
  static String get lockScreenAddOn => _t.outsideLockScreenAddOn;
  static String get lockScreenAddOff => _t.outsideLockScreenAddOff;
  static String get lockScreenAddBlocked => _t.outsideLockScreenAddBlocked;

  // ── Shortcuts (Android app shortcuts, iOS quick actions) ─────────────────

  /// Android's guidance for a shortcut's long label.
  static const int shortcutLongMost = 25;

  /// Android's guidance for a shortcut's short label (a pinned icon).
  static const int shortcutShortMost = 10;

  /// "Add Lunch ₹120 · 1 today"; the count goes first when it would pass
  /// [shortcutLongMost] characters.
  static String shortcutLong({
    required String title,
    required double value,
    required String currency,
    int today = 0,
  }) {
    final base = _t.shortcutAdd(title, amount(value, currency));
    if (today == 0) return base;
    final counted = '$base · ${recordedToday(today)}';
    return _length(counted) <= shortcutLongMost ? counted : base;
  }

  /// "Lunch ₹120", at most [shortcutShortMost] characters: the name and
  /// amount, else the first word and amount ("Chai ₹60"), else the amount,
  /// cut with "…" only when even that doesn't fit.
  static String shortcutShort({
    required String title,
    required double value,
    required String currency,
  }) {
    final money = amount(value, currency);
    final first = title.trim().split(RegExp(r'\s+')).first;
    for (final candidate in ['$title $money', '$first $money', money]) {
      if (_length(candidate) <= shortcutShortMost) return candidate;
    }
    final runes = money.runes.take(shortcutShortMost - 1);
    return '${String.fromCharCodes(runes)}…';
  }

  /// iOS's subtitle: at most two parts, today's count and the tab ("1
  /// today · Ravi’s canteen"); null when there is neither.
  static String? shortcutSubtitle({int today = 0, String? tab}) {
    final parts = [
      if (today > 0) recordedToday(today),
      if (tab != null) curly(tab),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String get newExpense => _t.shortcutNewExpense;

  /// A pinned usual whose purchases are all gone.
  static String get pinnedGone => _t.shortcutPinnedGone;

  /// A pinned usual while App lock is on.
  static String get lockedPin => _t.outsideLocked;
  static String get lockedPinMessage => _t.shortcutLockedPinMessage;

  // outside: P6
  // ── Notification (morning post, re-posts, typed New) ─────────────────────

  /// The typed reply's hint.
  static String get typedHint => _t.notifyTypedHint;
  static String get newAction => _t.notifyNew;
  static String get addExpense => _t.outsideAddExpense;
  static String get retry => _t.commonRetry;
  static String get convert => _t.notifyConvert;
  static String get check => _t.notifyCheck;
  static String get other => _t.notifyOther;

  /// iOS's text input button.
  static String get add => _t.commonAdd;

  /// iOS hides the actions until a long press.
  static String get pressToUndo => _t.notifyPressToUndo;

  /// Android's plain-template Record again action: the amount first, so it
  /// stays whole when Android cuts the label ("₹120 Auto to office").
  static String amountFirst(String title, double value, String currency) =>
      '${amount(value, currency)} $title';

  /// An iOS menu item ("Lunch ₹120"); the one just recorded reads "Lunch
  /// again ₹120".
  static String menuItem(
    String title,
    double value,
    String currency, {
    bool again = false,
  }) =>
      '${again ? OutsideCopy.again(title) : title} ${amount(value, currency)}';

  /// "December · ₹180 spent of ₹868.18." / "December · nothing spent
  /// yet."
  static String todayStatus(SafeToSpendEntity e) {
    if (e.todayDiscretionary <= 0) {
      return _t.notifyStatusNothing(e.budgetName);
    }
    return _t.notifyStatusSpent(
      e.budgetName,
      amount(e.todayDiscretionary, e.currency),
      LineCopy.safeFull(e.dailySafeToSpend, e.currency),
    );
  }

  /// The post's title: "₹568.18 left today"; with more than one budget
  /// running, the active one named ("December: ₹568.18 left today").
  static String todayTitle(SafeToSpendEntity e, {bool several = false}) =>
      several ? _t.notifyTitleSeveral(e.budgetName, rest(e)) : rest(e);

  /// A recorded purchase, one clause: "Lunch ₹120 added, on Ravi’s
  /// canteen tab.", "Lunch ₹120 added to December, in Food.", "Lunch ₹120
  /// added again (2 today)."; locked "₹120 added.".
  static String notificationAdded({
    required String title,
    required double value,
    required String currency,
    String? tab,
    String? category,
    String? toBudget,
    int today = 1,
    bool locked = false,
  }) {
    if (locked) return lockedAdded(value, currency);
    if (today > 1) {
      return sentence(
        addedAgain(
          title: title,
          value: value,
          currency: currency,
          today: today,
        ),
      );
    }
    final item = _addedItem(title, value, currency);
    if (toBudget == null) {
      if (tab != null) return _t.notifyAddedOnTab(item, curly(tab));
      if (category != null) return _t.notifyAddedIn(item, category);
      return _t.notifyAdded(item);
    }
    if (tab != null) return _t.notifyAddedToOnTab(item, toBudget, curly(tab));
    if (category != null) return _t.notifyAddedToIn(item, toBudget, category);
    return _t.notifyAddedTo(item, toBudget);
  }

  /// "Tomorrow about ₹861.90." (after going over); null on the last day.
  static String? tomorrowAbout(SafeToSpendEntity e) {
    final t = e.tomorrowIfNoMoreSpending;
    if (t == null) return null;
    return _t.notifyTomorrowAbout(LineCopy.safeFull(t, e.currency));
  }

  /// A new word's question: "Parking ₹60 isn’t saved yet: which category?".
  static String askCategory(String title, double value, String currency) =>
      _t.notifyAskCategory(
        title.isEmpty
            ? amount(value, currency)
            : '$title ${amount(value, currency)}',
      );

  /// No number: "Nothing added: “lunch” has no amount. Reply like “120
  /// lunch”."
  static String noAmount(String typed) => _t.notifyNoAmount(typed);

  /// Another currency: "Nothing added: December is in rupees and “$5” is
  /// dollars. Reply in ₹, or convert it in Monivo."
  static String otherCurrency({
    required String budget,
    required String currency,
    required String typed,
    required String typedCode,
  }) => _t.notifyOtherCurrency(
    budget,
    currencyName(currency),
    typed,
    currencyName(typedCode),
    CurrencyFormatter.symbolFor(currency),
  );

  /// Two numbers: "Nothing added: “2 chai 40” has two numbers. Check it in
  /// Quick add."
  static String twoNumbers(String typed) => _t.notifyTwoNumbers(typed);

  /// More decimals than the currency has: "Nothing added: amounts in
  /// rupees have at most 2 decimals."; yen "… have no decimals."
  static String tooPrecise(String currency, int decimals) => decimals == 0
      ? _t.notifyNoDecimals(currencyName(currency))
      : _t.notifyTooPrecise(currencyName(currency), decimals);

  /// What a currency is called in a sentence ("rupees"); its code when it
  /// has no everyday name here.
  static String currencyName(String code) => switch (code.toUpperCase()) {
    'INR' => _t.notifyCurrencyInr,
    'USD' => _t.notifyCurrencyUsd,
    'EUR' => _t.notifyCurrencyEur,
    'GBP' => _t.notifyCurrencyGbp,
    'JPY' => _t.notifyCurrencyJpy,
    'AED' => _t.notifyCurrencyAed,
    'OMR' => _t.notifyCurrencyOmr,
    'AUD' => _t.notifyCurrencyAud,
    'CAD' => _t.notifyCurrencyCad,
    'SGD' => _t.notifyCurrencySgd,
    final other => other,
  };

  /// No budget runs today (the morning's own words).
  static String get noBudgetTitle => _t.notifyTodayTitle;
  static String get noBudgetBody => _t.notifyNoBudgetBody;

  /// "No budget is running today. Goa trip starts on Mon 14 Dec; a tap
  /// shows it."
  static String notStartedBody(String name, DateTime start) =>
      _t.notifyNotStarted(name, AppDates.weekdayMonth(start));

  /// "November ended".
  static String endedTitle(String name) => _t.notifyEndedTitle(name);

  /// "December is ready to start. Tap to open Today and start it."
  static String endedBody(String next) => _t.notifyEndedBody(next);

  /// The figures couldn't be read.
  static String get unavailableBody => _t.notifyUnavailableBody;
  // end outside: P6

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// [text] for a surface the operating system draws with its own fonts.
  static String system(String text) => CurrencyFormatter.forSystemText(text);

  /// Straight apostrophes made curly ("Ravi's" → "Ravi’s").
  static String curly(String text) => text.replaceAll("'", '’');

  /// Characters as a person counts them (code points, not UTF-16 units).
  static int _length(String text) => text.runes.length;
}
