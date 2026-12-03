import '../../../../core/dates/date_range_format.dart';
import '../../domain/entities/expense_history_filter.dart';
import '../../domain/entities/quick_date_preset.dart';

/// Every C4 Activity string (docs/design/c4-spec.md §3.3 and §6, verbatim
/// where the spec has them). Pure presentation: figures arrive formatted.
abstract final class ActivityCopy {
  // ── App bar and chips ────────────────────────────────────────────────────

  static const String title = 'Activity';
  static const String search = 'Search expenses';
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

  // ── Lead ─────────────────────────────────────────────────────────────────

  /// "December, " · "₹6,000" · " spent in 9 days": the amount is bold.
  /// Without a day count (the budget is not running) the sentence stops
  /// after "spent".
  static ({String before, String amount, String after}) lead(
    String budgetName,
    String amount,
    int? days,
  ) => (
    before: '$budgetName, ',
    amount: amount,
    after: days == null
        ? ' spent'
        : ' spent in $days ${days == 1 ? 'day' : 'days'}',
  );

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
  /// say so.
  static String emptyTitle({required int filters, required bool search}) {
    if (filters == 0 && search) return 'Nothing matches this search';
    if (filters + (search ? 1 : 0) == 1) return 'Nothing matches this filter';
    return 'Nothing matches these filters';
  }

  /// "No Fuel expense was paid later this week. These filters hide all 21
  /// expenses in December."
  static String emptySentence({
    required ExpenseHistoryFilter filter,
    String? categoryName,
    String? minAmount,
    String? maxAmount,
    required String query,
    required int filters,
    required int total,
    String? budgetName,
  }) {
    final what = _what(
      filter: filter,
      categoryName: categoryName,
      minAmount: minAmount,
      maxAmount: maxAmount,
      query: query,
    );
    final many = filters + (query.isEmpty ? 0 : 1) > 1;
    final subject = many
        ? 'These filters hide'
        : filters == 0
        ? 'This search hides'
        : 'This filter hides';
    final count = total == 1 ? 'the only expense' : 'all $total expenses';
    final where = budgetName == null ? ' in these budgets' : ' in $budgetName';
    return '$what $subject $count$where.';
  }

  /// "No Fuel expense was paid later this week."
  static String _what({
    required ExpenseHistoryFilter filter,
    String? categoryName,
    String? minAmount,
    String? maxAmount,
    required String query,
  }) {
    final cat = categoryName == null ? '' : '$categoryName ';
    final b = StringBuffer(switch (filter.kind) {
      ExpenseKind.budgets => 'No budget started or ended',
      ExpenseKind.bills => 'No ${cat}bill payment',
      ExpenseKind.payLater => 'No ${cat}expense was paid later',
      _ => 'No ${cat}expense',
    });
    if (minAmount != null && maxAmount != null) {
      b.write(' between $minAmount and $maxAmount');
    } else if (minAmount != null) {
      b.write(' of $minAmount or more');
    } else if (maxAmount != null) {
      b.write(' of $maxAmount or less');
    }
    if (filter.receiptOnly) b.write(' with a receipt');
    if (filter.tags.isNotEmpty) {
      b.write(' tagged ${filter.tags.map((t) => '#$t').join(', ')}');
    }
    if (query.isNotEmpty) b.write(' matching “$query”');
    final preset = QuickDatePreset.of(filter);
    final from = filter.dateFrom, to = filter.dateTo;
    if (preset != null) {
      b.write(' ${preset.label.toLowerCase()}');
    } else if (from != null && to != null) {
      b.write(' in ${AppDates.span(from, to)}');
    } else if (from != null) {
      b.write(' since ${AppDates.day(from)}');
    } else if (to != null) {
      b.write(' up to ${AppDates.day(to)}');
    }
    b.write('.');
    return b.toString();
  }
}
