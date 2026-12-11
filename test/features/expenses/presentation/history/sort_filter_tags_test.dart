import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_sort.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/active_filter_chips.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/activity_chip.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/sort_filter_sheet.dart';

import 'activity_fixture.dart';

/// A tag saved before the app tidied tags ("#Work") and a new one ("work")
/// are one tag in Sort and filter and in the active filter chips.
void main() {
  testWidgets('Sort and filter shows one "#" and finds the chosen tag in '
      'any spelling', (tester) async {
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
                  filter: const ExpenseHistoryFilter(tags: ['#Work']),
                  sort: ExpenseSortOption.newestFirst,
                  categories: const [],
                  matching: (f) =>
                      const FilterExpensesUseCase()(expenses: all, filter: f),
                  first: DateTime(2026, 12, 1),
                  today: DateTime(2026, 12, 9),
                  tags: const ['#work', 'home'],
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

    final work = find.byKey(const Key('sheetTag_#work'));
    expect(
      find.descendant(of: work, matching: find.text('#work')),
      findsOneWidget,
    );
    expect(find.text('##work'), findsNothing);
    expect(tester.widget<ActivityChip>(work).selected, isTrue);

    await tester.ensureVisible(work);
    await tester.tap(work);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('applyFilters')));
    await tester.pumpAndSettle();
    expect(result!.filter.tags, isEmpty);
  });

  testWidgets('an active tag filter saved with its "#" shows one "#"', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ActiveFilterChips(
            filter: const ExpenseHistoryFilter(tags: ['#work']),
            categories: const [],
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('#work'), findsOneWidget);
    expect(find.text('##work'), findsNothing);
  });
}
