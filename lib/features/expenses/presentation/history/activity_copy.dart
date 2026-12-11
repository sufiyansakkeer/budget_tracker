import '../../../../core/dates/date_range_format.dart';
import '../../domain/entities/expense_history_filter.dart';
import '../../domain/entities/expense_history_sort.dart';
import '../../domain/entities/expense_tag.dart';
import '../../domain/entities/quick_date_preset.dart';

/// Every Activity string (docs/design/design-spec.md §3.3 and §6, verbatim
/// where the spec has them). Pure presentation: figures arrive formatted.
abstract final class ActivityCopy {
  // ── App bar and chips ────────────────────────────────────────────────────

  static const String title = 'Spending';
  static const String search = 'Search expenses';

  /// The empty search field: what it searches.
  static const String searchHint = 'Name, category, #tag or amount';
  static const String sortAndFilter = 'Sort and filter';
  static const String filterByCategory = 'Filter by category';
  static const String activeFilters = 'Active filters';
  static const String all = 'All';

  /// The "Sort and filter" menu's way into the filter sheet.
  static const String filter = 'Filter';

  /// The menu after "Sort and filter": the budget shown and the info sheet.
  static const String moreOptions = 'More options';

  /// "Remove filter: Fuel".
  static String removeFilter(String name) => 'Remove filter: $name';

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
    String n(int c) => '$c ${c == 1 ? 'expense' : 'expenses'}';
    final money = amount == null ? '' : ', $amount';
    if (shown == 0) return '0 of ${n(total)}';
    if (query.isNotEmpty && tags.isNotEmpty) {
      final named = tags.length == 1
          ? tags.single
          : '${tags.sublist(0, tags.length - 1).join(', ')} or ${tags.last}';
      return '${n(shown)} tagged $named$money';
    }
    if (query.isNotEmpty && amountOf != null) {
      final inAll = shown == 1 || amount == null ? '' : ' in all';
      return '${n(shown)} of $amountOf$money$inAll';
    }
    if (query.isNotEmpty) {
      return '${n(shown)} ${shown == 1 ? 'matches' : 'match'} “$query”$money';
    }
    if (!narrowed) {
      return total == 1 ? 'The only expense$money' : 'All ${n(total)}$money';
    }
    return '$shown of ${n(total)}$money';
  }

  /// The sort, said under the count: "Newest first", or for an amount sort
  /// "Highest amount, every day together".
  static String sortLine(ExpenseSortOption sort) => switch (sort) {
    ExpenseSortOption.highestAmount ||
    ExpenseSortOption.lowestAmount => '${sortName(sort)}, every day together',
    _ => sortName(sort),
  };

  /// The four sorts the sheet offers, by name.
  static String sortName(ExpenseSortOption sort) => switch (sort) {
    ExpenseSortOption.newestFirst => 'Newest first',
    ExpenseSortOption.oldestFirst => 'Oldest first',
    ExpenseSortOption.highestAmount => 'Highest amount',
    ExpenseSortOption.lowestAmount => 'Lowest amount',
    ExpenseSortOption.category => 'Category',
    ExpenseSortOption.alphabetical => 'A to Z',
  };

  /// What each sort does, under its name in the sheet.
  static String sortHint(ExpenseSortOption sort) => switch (sort) {
    ExpenseSortOption.newestFirst => 'Days newest first',
    ExpenseSortOption.oldestFirst => 'Days oldest first',
    ExpenseSortOption.highestAmount => 'One list, largest first',
    ExpenseSortOption.lowestAmount => 'One list, smallest first',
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
  static String showButton(int count) => count == 0
      ? 'No expenses match'
      : 'Show $count ${count == 1 ? 'expense' : 'expenses'}';

  /// A day's sub line with a filter or search on: "₹120 shown of ₹300
  /// spent", so the day's result stays true.
  static const String shownOf = ' shown of ';
  static const String spentWord = ' spent';

  /// A search that the filters hide: "Nothing matches “chai” with these
  /// filters".
  static String searchFiltersEmptyTitle(String query, int filters) =>
      'Nothing matches “$query” with '
      '${filters == 1 ? 'this filter' : 'these filters'}';

  /// What a search finds without the filters: "2 match without these
  /// filters.", or "Nothing in December matches “chai”."
  static String searchFiltersEmptyBody({
    required String query,
    required int withoutFilters,
    required int filters,
    String? budgetName,
  }) {
    if (withoutFilters == 0) {
      final where = budgetName == null ? '' : ' in $budgetName';
      return 'Nothing$where matches “$query”.';
    }
    final these = filters == 1 ? 'this filter' : 'these filters';
    return withoutFilters == 1
        ? '1 matches without $these.'
        : '$withoutFilters match without $these.';
  }

  // ── Lead ─────────────────────────────────────────────────────────────────

  /// "₹6,000" · " spent in 9 days", the sentence under (or beside) the
  /// budget's button: the amount is bold. Without a day count (the budget
  /// is not running) the sentence stops after "spent".
  static ({String amount, String after}) lead(String amount, int? days) => (
    amount: amount,
    after: days == null
        ? ' spent'
        : ' spent in $days ${days == 1 ? 'day' : 'days'}',
  );

  /// Under a budget's own Spent page when another budget is active.
  static String notActiveBudget(String active) =>
      'Not the active budget. Today follows $active.';

  // ── Day headers ──────────────────────────────────────────────────────────

  /// "Today, Wed 9 Dec" / "Tue 8 Dec" ("Tue 8 Dec 2025" in another year).
  static String dayTitle(DateTime day, {required bool today, DateTime? now}) {
    final date = AppDates.weekday(day, now: now);
    return today ? 'Today, $date' : date;
  }

  /// "₹300 of ₹868.18".
  static const String of = ' of ';

  static const String left = 'left';
  static const String under = 'under';
  static const String over = 'over';

  /// "Spent ₹350": a day with no target (a combined view).
  static String spent(String amount) => 'Spent $amount';

  /// What a screen reader says for a header: "Tue 1 Dec, ₹920 of ₹826.66,
  /// ₹93.34 over, 3 items".
  static String headerSemantics(String title, List<String> parts, int items) =>
      [title, ...parts, '$items ${items == 1 ? 'item' : 'items'}'].join(', ');

  // ── Empty (filters match nothing) ────────────────────────────────────────

  static const String clearFilters = 'Clear filters';
  static const String clearSearch = 'Clear search';

  /// "Nothing matches these filters" (spec); one filter or a search alone
  /// say so, and a search with filters names both.
  static String emptyTitle({required int filters, required bool search}) {
    if (filters == 0) return 'Nothing matches this search';
    if (search) {
      return 'Nothing matches the search and '
          '${filters == 1 ? 'filter' : 'filters'}';
    }
    return filters == 1
        ? 'Nothing matches this filter'
        : 'Nothing matches these filters';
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
  /// payments".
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
    final search = query.isNotEmpty;
    final subject = filters == 0
        ? 'This search hides'
        : search
        ? 'The search and ${filters == 1 ? 'filter' : 'filters'} hide'
        : filters == 1
        ? 'This filter hides'
        : 'These filters hide';
    final count = total == 1 ? 'the only expense' : 'all $total expenses';
    final where = budgetName != null
        ? ' in $budgetName'
        : combined
        ? ' in these budgets'
        : '';
    return '$what $subject $count$where.';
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
      return others
          ? 'Budget starts and ends show only when no other filter or search '
                'is on.'
          : 'No budget started or ended.';
    }
    final b = StringBuffer('No ');
    if (categoryName != null) b.write('$categoryName ');
    b.write(filter.kind == ExpenseKind.bills ? 'bill payment' : 'expense');
    if (minAmount != null && maxAmount != null) {
      b.write(' between $minAmount and $maxAmount');
    } else if (minAmount != null) {
      b.write(' of $minAmount or more');
    } else if (maxAmount != null) {
      b.write(' of $maxAmount or less');
    }
    if (query.isNotEmpty) b.write(' matching “$query”');
    if (filter.tags.isNotEmpty) {
      final tags = [for (final t in filter.tags) ExpenseTag.label(t)];
      b.write(' tagged ${_and(tags)}');
    }
    if (filter.receiptOnly) b.write(' with a receipt');
    if (filter.kind == ExpenseKind.payLater) b.write(' was paid later');
    final preset = QuickDatePreset.of(filter);
    final from = filter.dateFrom, to = filter.dateTo;
    if (preset != null) {
      b.write(' ${preset.label.toLowerCase()}');
    } else if (from != null && to != null) {
      // One day reads "on 5 Dec"; a stretch "in 12 – 15 Mar".
      b.write(
        _sameDay(from, to)
            ? ' on ${AppDates.day(from)}'
            : ' in ${AppDates.span(from, to)}',
      );
    } else if (from != null) {
      b.write(' since ${AppDates.day(from)}');
    } else if (to != null) {
      b.write(' up to ${AppDates.day(to)}');
    }
    // "Expenses" leaves bill payments out: say so, or "No expense" would
    // be untrue when a bill payment matches. At the end, so an amount is
    // never read as the bill payment's.
    if (filter.kind == ExpenseKind.expenses) {
      b.write(', not counting bill payments');
    }
    b.write('.');
    return b.toString();
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// "#a", "#a and #b", "#a, #b and #c": every tag must match.
  static String _and(List<String> items) => items.length == 1
      ? items.single
      : '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
}
