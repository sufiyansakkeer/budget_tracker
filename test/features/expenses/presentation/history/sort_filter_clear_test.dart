import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_sort.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/sort_filter_sheet.dart';

import 'activity_fixture.dart';

/// The sheet's "Clear filters" does what the empty state's button does:
/// it clears the filters and keeps the sort, and it shows only while a
/// filter is on.
void main() {
  Future<SortFilterChoice? Function()> open(
    WidgetTester tester, {
    required ExpenseHistoryFilter filter,
    required ExpenseSortOption sort,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final all = ActivityFixture.expenses();
    SortFilterChoice? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await SortFilterSheet.show(
                  context,
                  filter: filter,
                  sort: sort,
                  categories: const [],
                  matching: (f) =>
                      const FilterExpensesUseCase()(expenses: all, filter: f),
                  first: DateTime(2026, 12, 1),
                  today: DateTime(2026, 12, 9),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  testWidgets('Clear filters clears the filters and keeps the sort, then '
      'goes away', (tester) async {
    final result = await open(
      tester,
      filter: const ExpenseHistoryFilter(categoryId: 'food', receiptOnly: true),
      sort: ExpenseSortOption.highestAmount,
    );
    final clear = find.byKey(const Key('sheetClearFilters'));
    expect(clear, findsOneWidget);

    await tester.tap(clear);
    await tester.pumpAndSettle();

    expect(clear, findsNothing);
    expect(find.text('Show 21 expenses'), findsOneWidget);

    await tester.tap(find.byKey(const Key('applyFilters')));
    await tester.pumpAndSettle();
    expect(result()!.filter.isActive, isFalse);
    expect(result()!.sort, ExpenseSortOption.highestAmount);
  });

  testWidgets('a changed sort alone shows no Clear filters', (tester) async {
    await open(
      tester,
      filter: const ExpenseHistoryFilter(),
      sort: ExpenseSortOption.newestFirst,
    );
    expect(find.byKey(const Key('sheetClearFilters')), findsNothing);

    await tester.tap(find.byKey(const Key('sheetSort_highestAmount')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sheetClearFilters')), findsNothing);
  });
}
