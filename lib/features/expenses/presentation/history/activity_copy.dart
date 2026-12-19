import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/expense_history_filter.dart';
import '../../domain/entities/expense_history_sort.dart';
import '../../domain/entities/expense_tag.dart';
import '../../domain/entities/quick_date_preset.dart';

/// Every Activity string (docs/design/design-spec.md §3.3 and §6, verbatim
/// where the spec has them). Pure presentation: figures arrive formatted.
abstract final class ActivityCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  // ── Sentences with a part drawn differently ──────────────────────────────

  /// Marks where value [i] goes in a sentence whose values are drawn
  /// differently (a bold amount); [pieces] splits the sentence back up, so
  /// each language keeps its own word order.
  static String slot(int i) => '\u{E000}$i\u{E001}';

  static final RegExp _slot = RegExp('\u{E000}(\\d+)\u{E001}');

  /// [sentence], built with [slot]s, as its runs of plain text (slot null)
  /// and its slots, in the language's order.
  static List<({String text, int? slot})> pieces(String sentence) {
    final out = <({String text, int? slot})>[];
    var at = 0;
    for (final m in _slot.allMatches(sentence)) {
      if (m.start > at) {
        out.add((text: sentence.substring(at, m.start), slot: null));
      }
      out.add((text: '', slot: int.parse(m.group(1)!)));
      at = m.end;
    }
    if (at < sentence.length) {
      out.add((text: sentence.substring(at), slot: null));
    }
    return out;
  }

  /// "a, b and c" / "a, b or c" in the app's language.
  static String _list(List<String> items, {bool or = false}) {
    if (items.length == 1) return items.single;
    final head = items
        .sublist(0, items.length - 1)
        .join(_t.commonListSeparator);
    return or
        ? _t.activityOrList(head, items.last)
        : _t.activityAndList(head, items.last);
  }

  /// "a, b and c" in the app's language.
  static String and(List<String> items) => _list(items);

  // ── App bar and chips ────────────────────────────────────────────────────

  static String get title => _t.commonSpending;
  static String get search => _t.activitySearch;

  /// The empty search field: what it searches.
  static String get searchHint => _t.activitySearchHint;
  static String get closeSearch => _t.activityCloseSearch;
  static String get sortAndFilter => _t.activitySortAndFilter;
  static String get filterByCategory => _t.activityFilterByCategory;
  static String get activeFilters => _t.activityActiveFilters;
  static String get all => _t.activityAll;

  /// The "Sort and filter" menu's way into the filter sheet.
  static String get filter => _t.activityFilter;

  /// The menu after "Sort and filter": the budget shown and the info sheet.
  static String get moreOptions => _t.activityMoreOptions;

  /// "Sort and filter, 2 on": the button with filters set.
  static String sortAndFilterOn(int on) => _t.activitySortAndFilterOn(on);

  /// "Remove filter: Fuel".
  static String removeFilter(String name) => _t.activityRemoveFilter(name);

  /// "Filters set in Sort and filter": the sheet's chips under the status.
  static String get filtersSet => _t.activityFiltersSet;

  /// A filter's chip: the kind of event shown.
  static String kindName(ExpenseKind kind) => switch (kind) {
    ExpenseKind.all => _t.activityAll,
    ExpenseKind.expenses => _t.activityKindExpenses,
    ExpenseKind.bills => _t.commonBills,
    ExpenseKind.payLater => _t.activityKindPayLater,
    ExpenseKind.budgets => _t.activityKindBudgets,
  };

  /// A named stretch of days: "Today", "This week".
  static String presetName(QuickDatePreset preset) => switch (preset) {
    QuickDatePreset.today => _t.commonToday,
    QuickDatePreset.yesterday => _t.commonYesterday,
    QuickDatePreset.thisWeek => _t.activityThisWeek,
    QuickDatePreset.lastWeek => _t.activityLastWeek,
    QuickDatePreset.thisMonth => _t.activityThisMonth,
    QuickDatePreset.lastMonth => _t.activityLastMonth,
    QuickDatePreset.thisYear => _t.activityThisYear,
  };

  /// A day group's name when it has no date.
  static String groupName(ExpenseGroupType type) => switch (type) {
    ExpenseGroupType.today => _t.commonToday,
    ExpenseGroupType.yesterday => _t.commonYesterday,
    ExpenseGroupType.earlier => _t.activityEarlier,
  };

  /// The chips of the filters a sheet set: "Since 3 Mar", "₹500 or more".
  static String since(String date) => _t.activitySince(date);
  static String upTo(String value) => _t.activityUpTo(value);
  static String orMore(String amount) => _t.activityOrMore(amount);
  static String from(String date) => _t.activityFromDate(date);
  static String to(String date) => _t.activityToDate(date);
  static String min(String amount) => _t.activityMin(amount);
  static String max(String amount) => _t.activityMax(amount);
  static String get withReceipt => _t.activityWithReceipt;
  static String get hasReceipt => _t.activityHasReceipt;

  /// A chip's words with how many expenses it would show: "Bills, 3
  /// expenses".
  static String chipCount(String label, int count) =>
      _t.activityChipCount(count, label);

  /// The status line under the chips (spec: the count is always said):
  /// "All 21 expenses, ₹6,000", "3 of 21 expenses, ₹670", "2 expenses match
  /// “chai”, ₹210", or "0 of 21 expenses". [amount] is left out when the
  /// shown expenses mix currencies.
  ///
  /// A "#" search names the [tags] it matched: "2 expenses tagged #work,
  /// ₹240". A number search whose every result matched by amount names
  /// it, [amountOf]: "2 expenses of ₹120, ₹240 in all".
  static String countLine({
    required int shown,
    required int total,
    required bool narrowed,
    String query = '',
    String? amount,
    List<String> tags = const [],
    String? amountOf,
  }) {
    if (shown == 0) return _t.activityCountShownOf(total, 0);
    if (query.isNotEmpty && tags.isNotEmpty) {
      final named = _list(tags, or: true);
      return amount == null
          ? _t.activityCountTagged(shown, named)
          : _t.activityCountTaggedAmount(shown, named, amount);
    }
    if (query.isNotEmpty && amountOf != null) {
      return amount == null
          ? _t.activityCountOf(shown, amountOf)
          : _t.activityCountOfAmount(shown, amountOf, amount);
    }
    if (query.isNotEmpty) {
      return amount == null
          ? _t.activityCountMatch(shown, query)
          : _t.activityCountMatchAmount(shown, query, amount);
    }
    if (!narrowed) {
      if (total == 1) {
        return amount == null
            ? _t.activityCountOnly
            : _t.activityCountOnlyAmount(amount);
      }
      return amount == null
          ? _t.activityCountAll(total)
          : _t.activityCountAllAmount(total, amount);
    }
    return amount == null
        ? _t.activityCountShownOf(total, shown)
        : _t.activityCountShownOfAmount(total, shown, amount);
  }

  /// The sort, said under the count: "Newest first", or for an amount sort
  /// "Highest amount, every day together".
  static String sortLine(ExpenseSortOption sort) => switch (sort) {
    ExpenseSortOption.highestAmount ||
    ExpenseSortOption.lowestAmount => _t.activitySortEveryDay(sortName(sort)),
    _ => sortName(sort),
  };

  /// The four sorts the sheet offers, by name.
  static String sortName(ExpenseSortOption sort) => switch (sort) {
    ExpenseSortOption.newestFirst => _t.activitySortNewest,
    ExpenseSortOption.oldestFirst => _t.activitySortOldest,
    ExpenseSortOption.highestAmount => _t.activitySortHighest,
    ExpenseSortOption.lowestAmount => _t.activitySortLowest,
    ExpenseSortOption.category => _t.commonCategory,
    ExpenseSortOption.alphabetical => _t.activitySortAToZ,
  };

  /// What each sort does, under its name in the sheet.
  static String sortHint(ExpenseSortOption sort) => switch (sort) {
    ExpenseSortOption.newestFirst => _t.activitySortNewestHint,
    ExpenseSortOption.oldestFirst => _t.activitySortOldestHint,
    ExpenseSortOption.highestAmount => _t.activitySortHighestHint,
    ExpenseSortOption.lowestAmount => _t.activitySortLowestHint,
    _ => '',
  };

  /// The sorts the sheet offers (spec: four; category and A to Z are gone).
  static const List<ExpenseSortOption> sorts = [
    ExpenseSortOption.newestFirst,
    ExpenseSortOption.oldestFirst,
    ExpenseSortOption.highestAmount,
    ExpenseSortOption.lowestAmount,
  ];

  /// "Show 3 expenses", or "No expenses match" when none would.
  static String showButton(int count) =>
      count == 0 ? _t.activityShowNone : _t.activityShowCount(count);

  /// A search that the filters hide: "Nothing matches “chai” with these
  /// filters".
  static String searchFiltersEmptyTitle(String query, int filters) =>
      _t.activitySearchFiltersEmptyTitle(filters, query);

  /// What a search finds without the filters: "2 match without these
  /// filters.", or "Nothing in December matches “chai”."
  static String searchFiltersEmptyBody({
    required String query,
    required int withoutFilters,
    required int filters,
    String? budgetName,
  }) {
    if (withoutFilters == 0) {
      return budgetName == null
          ? _t.activityNothingMatches(query)
          : _t.activityNothingMatchesIn(budgetName, query);
    }
    return filters == 1
        ? _t.activityMatchWithoutFilter(withoutFilters)
        : _t.activityMatchWithoutFilters(withoutFilters);
  }

  // ── Lead ─────────────────────────────────────────────────────────────────

  /// "₹6,000" · " spent in 9 days", the sentence under (or beside) the
  /// budget's button: the amount is bold, [before] and [after] are the
  /// words around it in the language's order. Without a day count (the
  /// budget is not running) the sentence stops after "spent".
  static ({String before, String amount, String after}) lead(
    String amount,
    int? days,
  ) {
    final sentence = days == null
        ? _t.activityLeadSpent(slot(0))
        : _t.activityLeadSpentIn(days, slot(0));
    final at = sentence.indexOf(slot(0));
    return (
      before: sentence.substring(0, at),
      amount: amount,
      after: sentence.substring(at + slot(0).length),
    );
  }

  /// Under a budget's own Spent page when another budget is active.
  static String notActiveBudget(String active) => _t.activityNotActive(active);

  /// Under the title while budgets are viewed together.
  static String get eachKeepsBudget => _t.activityEachKeepsBudget;

  /// "Budget shown: December. Change budget".
  static String budgetShown(String name) => _t.activityBudgetShown(name);

  /// The budget menu under the title while budgets are viewed together.
  static String menuBudgetShown(String name) =>
      _t.activityMenuBudgetShown(name);
  static String menuBudgetsShown(String names) =>
      _t.activityMenuBudgetsShown(names);
  static String get chooseBudgets => _t.activityChooseBudgets;
  static String get noActiveBudget => _t.activityNoActiveBudget;

  /// After picking a budget from the menu.
  static String nowActive(String name) => _t.activityNowActive(name);
  static String showingOnly(String name) => _t.activityShowingOnly(name);

  /// The summary over a combined list: "Across 2 budgets · 5 expenses".
  static String across(int budgets, int expenses) =>
      '${_t.activityAcross(budgets)} · ${expenseCount(expenses)}';

  /// "5 expenses".
  static String expenseCount(int count) => _t.activityExpenseCount(count);

  /// "5 expenses · ₹120 avg each" over a list's total.
  static String summaryCountAverage(int count, String average) =>
      _t.activitySummaryCountAverage(count, average);
  static String get summary => _t.activitySummary;

  // ── Day headers ──────────────────────────────────────────────────────────

  /// "Today, Wed 9 Dec" / "Tue 8 Dec" ("Tue 8 Dec 2025" in another year).
  static String dayTitle(DateTime day, {required bool today, DateTime? now}) {
    final date = AppDates.weekday(day, now: now);
    return today ? _t.activityDayTitleToday(date) : date;
  }

  /// "₹300 of ₹868.18": what a day spent of its amount.
  static String dayOf(String spent, String target) =>
      _t.activityDayOf(spent, target);

  /// "₹120 shown of ₹300 spent": a day with a filter or search on.
  static String dayShownOf(String shown, String spent) =>
      _t.activityDayShownOf(shown, spent);

  /// A day's result: "₹568.18 left" (today), "₹285.21 under", "₹93.34
  /// over".
  static String dayLeft(String amount) => _t.activityDayLeft(amount);
  static String dayUnder(String amount) => _t.activityDayUnder(amount);
  static String dayOver(String amount) => _t.activityDayOver(amount);

  /// "Spent ₹350": a day with no target (a combined view).
  static String spent(String amount) => _t.activitySpentAmount(amount);

  /// What a screen reader says for a header: "Tue 1 Dec, ₹920 of ₹826.66,
  /// ₹93.34 over, 3 items".
  static String headerSemantics(String title, List<String> parts, int items) =>
      [title, ...parts, _t.activityItems(items)].join(_t.commonListSeparator);

  // ── Rows ─────────────────────────────────────────────────────────────────

  static String get uncategorised => _t.activityUncategorised;
  static String get delete => _t.commonDelete;

  /// "Pay later, Ravi's canteen" (spec §3.3, the same words as Home).
  static String onTab(String tab) => _t.activityOnTab(tab);

  /// The mark on an expense added from the tile over the lock screen.
  static String get addedWhileLocked => _t.activityAddedWhileLocked;

  /// The row's screen-reader actions.
  static String get infoAction => _t.activityInfoAction;
  static String get moreActions => _t.activityMoreActions;

  /// "Food, 1:10 PM": the line under a row's note.
  static String categoryAndTime(String category, String time) =>
      _t.activityCategoryAndTime(category, time);

  /// What a screen reader says for a row: "Dinner, Food, ₹250, 1:10 PM,
  /// receipt attached". Each part after the amount is said only when the
  /// row has it.
  static String rowLabel({
    String? note,
    required String category,
    required String amount,
    String? time,
    String? tab,
    String? budget,
    String? tag,
    bool receipt = false,
    bool locked = false,
  }) => [
    ?note,
    category,
    amount,
    ?time,
    ?tab,
    if (budget != null) _t.activityRowBudget(budget),
    if (tag != null) _t.activityRowTag(tag),
    if (receipt) _t.activityRowReceipt,
    if (locked) _t.activityRowLocked,
  ].join(_t.commonListSeparator);

  /// A tab payment's row.
  static String paidTab(String tab) => _t.activityPaidTab(tab);
  static String get payLaterPayment => _t.activityPayLaterPayment;
  static String payLaterPaymentAt(String time) =>
      _t.activityPayLaterPaymentAt(time);
  static String get notSpending => _t.activityNotSpending;
  static String paidTabLabel(String tab, String amount) =>
      _t.activityPaidTabLabel(tab, amount);
  static String paidTabLabelAt(String tab, String amount, String time) =>
      _t.activityPaidTabLabelAt(tab, amount, time);

  /// A budget's start or end on the line: "December started", "₹6,000 · 31
  /// days".
  static String budgetStarted(String name) => _t.activityBudgetStarted(name);
  static String budgetEnded(String name) => _t.activityBudgetEnded(name);
  static String budgetMarkerDetail(String amount, int days) =>
      _t.activityBudgetMarkerDetail(days, amount);

  // ── Empty (filters match nothing) ────────────────────────────────────────

  static String get clearFilters => _t.activityClearFilters;
  static String get loadFailedTitle => _t.activityLoadFailedTitle;
  static String get clearSearch => _t.activityClearSearch;

  static String get noExpensesTitle => _t.activityNoExpensesTitle;
  static String get noExpensesMessage => _t.activityNoExpensesMessage;
  static String get addFirst => _t.activityAddFirst;
  static String get nothingToShow => _t.activityNothingToShow;
  static String get nothingToShowMessage => _t.activityNothingToShowMessage;

  /// "Nothing matches these filters" (spec); one filter or a search alone
  /// say so, and a search with filters names both.
  static String emptyTitle({required int filters, required bool search}) {
    if (filters == 0) return _t.activityEmptySearch;
    if (search) {
      return filters == 1
          ? _t.activityEmptySearchFilter
          : _t.activityEmptySearchFilters;
    }
    return filters == 1 ? _t.activityEmptyFilter : _t.activityEmptyFilters;
  }

  /// What is hidden, then what hides it: "No Fuel expense was paid later
  /// this week. These filters hide all 21 expenses in December." (spec).
  ///
  /// The first sentence is one noun phrase, in a fixed order so every
  /// combination reads as English: "No [category] expense | bill payment",
  /// then the amount ("of ₹500 or more", "between ₹100 and ₹500"), the
  /// search ("matching “tea”"), the tags ("tagged #work and #team") and
  /// "with a receipt"; then "was paid later" for Pay later, and the dates
  /// last ("this week", "on 5 Dec", "in 12 – 15 Mar", "since 3 Mar", "up
  /// to 3 Mar"). The "Expenses" kind ends with ", not counting bill
  /// payments". Each language's parts carry their own joining words
  /// (`activityWhat…` in lib/l10n), as 2⁸ whole sentences can't be listed.
  ///
  /// Budget starts and ends are listed only when no other filter or search
  /// is on, so with one the sentence says that instead of "No budget
  /// started … of ₹500 or more".
  ///
  /// [combined] is true when several budgets are shown together (no
  /// [budgetName]): "in these budgets".
  static String emptySentence({
    required ExpenseHistoryFilter filter,
    String? categoryName,
    String? minAmount,
    String? maxAmount,
    required String query,
    required int filters,
    required int total,
    String? budgetName,
    bool combined = false,
  }) {
    final what = _what(
      filter: filter,
      categoryName: categoryName,
      minAmount: minAmount,
      maxAmount: maxAmount,
      query: query,
    );
    final where = budgetName != null
        ? _t.activityInBudget(budgetName)
        : combined
        ? _t.activityInTheseBudgets
        : '';
    final search = query.isNotEmpty;
    final hides = filters == 0
        ? _t.activityHidesSearch(total, where)
        : search
        ? (filters == 1
              ? _t.activityHidesSearchFilter(total, where)
              : _t.activityHidesSearchFilters(total, where))
        : filters == 1
        ? _t.activityHidesFilter(total, where)
        : _t.activityHidesFilters(total, where);
    return '$what $hides';
  }

  /// The first sentence of [emptySentence]: "No Fuel expense was paid
  /// later this week."
  static String _what({
    required ExpenseHistoryFilter filter,
    String? categoryName,
    String? minAmount,
    String? maxAmount,
    required String query,
  }) {
    if (filter.kind == ExpenseKind.budgets) {
      final others =
          query.isNotEmpty || filter.copyWithKind(ExpenseKind.all).isActive;
      return others ? _t.activityBudgetsAlone : _t.activityNoBudgetMarkers;
    }
    final bills = filter.kind == ExpenseKind.bills;
    final b = StringBuffer(
      categoryName == null
          ? (bills ? _t.activityWhatNoBill : _t.activityWhatNoExpense)
          : (bills
                ? _t.activityWhatNoCategoryBill(categoryName)
                : _t.activityWhatNoCategoryExpense(categoryName)),
    );
    if (minAmount != null && maxAmount != null) {
      b.write(_t.activityWhatBetween(minAmount, maxAmount));
    } else if (minAmount != null) {
      b.write(_t.activityWhatAtLeast(minAmount));
    } else if (maxAmount != null) {
      b.write(_t.activityWhatAtMost(maxAmount));
    }
    if (query.isNotEmpty) b.write(_t.activityWhatMatching(query));
    if (filter.tags.isNotEmpty) {
      final tags = [for (final t in filter.tags) ExpenseTag.label(t)];
      b.write(_t.activityWhatTagged(and(tags)));
    }
    if (filter.receiptOnly) b.write(_t.activityWhatReceipt);
    if (filter.kind == ExpenseKind.payLater) b.write(_t.activityWhatPaidLater);
    final preset = QuickDatePreset.of(filter);
    final from = filter.dateFrom, to = filter.dateTo;
    if (preset != null) {
      b.write(_presetPhrase(preset));
    } else if (from != null && to != null) {
      // One day reads "on 5 Dec"; a stretch "in 12 – 15 Mar".
      b.write(
        _sameDay(from, to)
            ? _t.activityWhatOn(AppDates.day(from))
            : _t.activityWhatIn(AppDates.span(from, to)),
      );
    } else if (from != null) {
      b.write(_t.activityWhatSince(AppDates.day(from)));
    } else if (to != null) {
      b.write(_t.activityWhatUpTo(AppDates.day(to)));
    }
    // "Expenses" leaves bill payments out: say so, or "No expense" would
    // be untrue when a bill payment matches. At the end, so an amount is
    // never read as the bill payment's.
    if (filter.kind == ExpenseKind.expenses) {
      b.write(_t.activityWhatNotBills);
    }
    b.write(_t.activityWhatEnd);
    return b.toString();
  }

  /// A named stretch inside the empty sentence: " this week".
  static String _presetPhrase(QuickDatePreset preset) => switch (preset) {
    QuickDatePreset.today => _t.activityWhatToday,
    QuickDatePreset.yesterday => _t.activityWhatYesterday,
    QuickDatePreset.thisWeek => _t.activityWhatThisWeek,
    QuickDatePreset.lastWeek => _t.activityWhatLastWeek,
    QuickDatePreset.thisMonth => _t.activityWhatThisMonth,
    QuickDatePreset.lastMonth => _t.activityWhatLastMonth,
    QuickDatePreset.thisYear => _t.activityWhatThisYear,
  };

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
