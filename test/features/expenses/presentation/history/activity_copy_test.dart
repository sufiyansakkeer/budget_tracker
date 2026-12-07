import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/domain/entities/quick_date_preset.dart';
import 'package:monivo/features/expenses/presentation/history/activity_copy.dart';

/// Activity's empty state: every combination of filters reads as one
/// English sentence, the spec's sentence stays verbatim, and what it says
/// is true of the list.
void main() {
  ExpenseHistoryFilter thisWeek({
    String? categoryId,
    ExpenseKind kind = ExpenseKind.all,
  }) {
    final (from, to) = QuickDatePreset.thisWeek.range();
    return ExpenseHistoryFilter(
      categoryId: categoryId,
      dateFrom: from,
      dateTo: to,
      kind: kind,
      datePreset: QuickDatePreset.thisWeek,
    );
  }

  String sentence(
    ExpenseHistoryFilter filter, {
    String? category,
    String? min,
    String? max,
    String query = '',
    required int filters,
    int total = 21,
    String? budget = 'December',
    bool combined = false,
  }) => ActivityCopy.emptySentence(
    filter: filter,
    categoryName: category,
    minAmount: min,
    maxAmount: max,
    query: query,
    filters: filters,
    total: total,
    budgetName: budget,
    combined: combined,
  );

  group('emptySentence', () {
    test('the spec sentence, verbatim', () {
      expect(
        sentence(
          thisWeek(categoryId: 'fuel', kind: ExpenseKind.payLater),
          category: 'Fuel',
          filters: 3,
        ),
        'No Fuel expense was paid later this week. These filters hide all '
        '21 expenses in December.',
      );
    });

    test('Pay later with tags: the tags describe the expense, before '
        '"was paid later"', () {
      expect(
        sentence(
          const ExpenseHistoryFilter(kind: ExpenseKind.payLater, tags: ['a']),
          filters: 2,
        ),
        'No expense tagged #a was paid later. These filters hide all 21 '
        'expenses in December.',
      );
    });

    test('amount, search, tags and receipt in one phrase, dates last', () {
      expect(
        sentence(
          ExpenseHistoryFilter(
            minAmount: 100,
            maxAmount: 500,
            tags: const ['work', 'team'],
            receiptOnly: true,
            dateFrom: DateTime(2020, 3, 12),
            dateTo: DateTime(2020, 3, 15),
          ),
          min: '₹100',
          max: '₹500',
          query: 'taxi',
          filters: 6,
        ),
        'No expense between ₹100 and ₹500 matching “taxi” tagged #work and '
        '#team with a receipt in 12 – 15 Mar 2020. The search and filters '
        'hide all 21 expenses in December.',
      );
    });

    test('bill payments: one amount bound, open-ended dates', () {
      expect(
        sentence(
          ExpenseHistoryFilter(
            kind: ExpenseKind.bills,
            categoryId: 'utilities',
            minAmount: 500,
            dateFrom: DateTime(2020, 3, 3),
          ),
          category: 'Utilities',
          min: '₹500',
          filters: 4,
        ),
        'No Utilities bill payment of ₹500 or more since 3 Mar 2020. These '
        'filters hide all 21 expenses in December.',
      );
      expect(
        sentence(
          ExpenseHistoryFilter(maxAmount: 50, dateTo: DateTime(2020, 3, 3)),
          max: '₹50',
          filters: 2,
        ),
        'No expense of ₹50 or less up to 3 Mar 2020. These filters hide all '
        '21 expenses in December.',
      );
    });

    test('budget starts and ends: alone, and with another filter (they '
        'are only listed without one)', () {
      expect(
        sentence(
          const ExpenseHistoryFilter(kind: ExpenseKind.budgets),
          filters: 1,
        ),
        'No budget started or ended. This filter hides all 21 expenses in '
        'December.',
      );
      expect(
        sentence(
          const ExpenseHistoryFilter(
            kind: ExpenseKind.budgets,
            minAmount: 100,
            maxAmount: 500,
          ),
          min: '₹100',
          max: '₹500',
          filters: 3,
        ),
        'Budget starts and ends show only when no other filter or search is '
        'on. These filters hide all 21 expenses in December.',
      );
      expect(
        sentence(
          const ExpenseHistoryFilter(kind: ExpenseKind.budgets),
          query: 'rent',
          filters: 1,
        ),
        startsWith('Budget starts and ends show only when no other filter'),
      );
    });

    test('a search alone; one expense; several budgets; no budget', () {
      expect(
        sentence(
          const ExpenseHistoryFilter(),
          query: 'tea',
          filters: 0,
          total: 1,
        ),
        'No expense matching “tea”. This search hides the only expense in '
        'December.',
      );
      expect(
        sentence(
          const ExpenseHistoryFilter(receiptOnly: true),
          filters: 1,
          budget: null,
          combined: true,
        ),
        'No expense with a receipt. This filter hides all 21 expenses in '
        'these budgets.',
      );
      expect(
        sentence(
          const ExpenseHistoryFilter(receiptOnly: true),
          query: 'tea',
          filters: 1,
          budget: null,
        ),
        'No expense matching “tea” with a receipt. The search and filter '
        'hide all 21 expenses.',
      );
    });

    test('a one-day custom range reads "on", not "in"', () {
      expect(
        sentence(
          ExpenseHistoryFilter(
            dateFrom: DateTime(2020, 12, 5),
            dateTo: DateTime(2020, 12, 5),
          ),
          filters: 1,
        ),
        'No expense on 5 Dec 2020. This filter hides all 21 expenses in '
        'December.',
      );
    });

    test('"Expenses" says bill payments are left out, in every '
        'combination', () {
      expect(
        sentence(
          const ExpenseHistoryFilter(kind: ExpenseKind.expenses),
          filters: 1,
        ),
        'No expense, not counting bill payments. This filter hides all 21 '
        'expenses in December.',
      );
      expect(
        sentence(
          ExpenseHistoryFilter(
            kind: ExpenseKind.expenses,
            categoryId: 'food',
            minAmount: 500,
            dateFrom: DateTime(2020, 3, 12),
            dateTo: DateTime(2020, 3, 15),
          ),
          category: 'Food',
          min: '₹500',
          filters: 4,
        ),
        'No Food expense of ₹500 or more in 12 – 15 Mar 2020, not counting '
        'bill payments. These filters hide all 21 expenses in December.',
      );
      expect(
        sentence(
          const ExpenseHistoryFilter(
            kind: ExpenseKind.expenses,
            receiptOnly: true,
          ),
          query: 'tea',
          filters: 2,
        ),
        'No expense matching “tea” with a receipt, not counting bill '
        'payments. The search and filters hide all 21 expenses in December.',
      );
    });

    test('three tags are listed with commas and "and"', () {
      expect(
        sentence(const ExpenseHistoryFilter(tags: ['a', 'b', 'c']), filters: 3),
        startsWith('No expense tagged #a, #b and #c. '),
      );
    });
  });

  group('emptyTitle', () {
    test('names what matched nothing', () {
      expect(
        ActivityCopy.emptyTitle(filters: 0, search: true),
        'Nothing matches this search',
      );
      expect(
        ActivityCopy.emptyTitle(filters: 1, search: false),
        'Nothing matches this filter',
      );
      expect(
        ActivityCopy.emptyTitle(filters: 3, search: false),
        'Nothing matches these filters',
      );
      expect(
        ActivityCopy.emptyTitle(filters: 1, search: true),
        'Nothing matches the search and filter',
      );
      expect(
        ActivityCopy.emptyTitle(filters: 2, search: true),
        'Nothing matches the search and filters',
      );
    });
  });
}
