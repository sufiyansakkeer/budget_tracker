import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/expenses/domain/entities/activity_extra.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_for_budgets_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/page_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/search_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/sort_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/day_marker.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/quick_filter_chips.dart';

import '../expense_test_fakes.dart';
import 'activity_fixture.dart';

/// Activity (docs/design/design-spec.md §3.3, §8): the days on a vertical
/// `spent` line, each with its marker and its result.
void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;
  Map<DateTime, DayTarget> targets = const {};
  ActivityExtras extras = ActivityExtras.empty;

  setUp(() {
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([ActivityFixture.budget]);
  });

  Future<ExpenseHistoryBloc> pump(
    WidgetTester tester, {
    bool over = false,
    Size size = const Size(360, 3000),
    double textScale = 1,
    Future<void> Function(ExpenseHistoryBloc bloc)? prepare,
    String? pinnedBudgetId,
  }) async {
    for (final e in ActivityFixture.expenses(over: over)) {
      expenses.store[e.id] = e;
    }
    targets = ActivityFixture.dayTargets(over: over);
    extras = ActivityFixture.extras;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = ExpenseHistoryBloc(
      dayTargets: (_) async => targets,
      activityExtras: (_) async => extras,
      getExpensesUseCase: GetExpensesUseCase(repository: expenses),
      getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
        repository: expenses,
      ),
      getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
      searchExpensesUseCase: const SearchExpensesUseCase(),
      filterExpensesUseCase: const FilterExpensesUseCase(),
      sortExpensesUseCase: const SortExpensesUseCase(),
      calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
      pageExpensesUseCase: const PageExpensesUseCase(pageSize: 40),
      budgetRepository: budgets,
    );
    addTearDown(history.close);
    history.add(ExpenseHistoryLoad(budgetId: pinnedBudgetId));
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    if (prepare != null) await prepare(history);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: BlocProvider<ExpenseHistoryBloc>.value(
          value: history,
          child: ExpenseHistoryScreen(budgetId: pinnedBudgetId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return history;
  }

  testWidgets("another budget's spent page is titled by it, says what was "
      'spent, and that Today follows the active budget', (tester) async {
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 31)),
      ActivityFixture.budget,
    ]);
    await pump(tester, pinnedBudgetId: ActivityFixture.budget.id);

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text(ActivityFixture.budget.name),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('activityLead')), findsOneWidget);
    expect(
      find.text('Not the active budget. Today follows Personal.'),
      findsOneWidget,
    );
    // Its expenses, not the active budget's.
    expect(find.byType(ExpenseHistoryItem), findsWidgets);
  });

  testWidgets('lead_line', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    // "December ⌄" is a 48 dp button to the budget menu; the sentence is
    // its own, never starting with ", ".
    final button = find.byKey(const Key('activityBudgetLink'));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(
      find.descendant(
        of: button,
        matching: find.byIcon(Icons.expand_more_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.text('₹6,000 spent in 9 days', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().startsWith(','),
      ),
      findsNothing,
    );
    expect(
      tester.getSemantics(button),
      containsSemantics(
        label: 'Budget shown: December. Change budget',
        isButton: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('at 200 % text the budget button and its sentence each take '
      'a line', (tester) async {
    await pump(tester, textScale: 2, size: const Size(412, 3000));
    final button = find.byKey(const Key('activityBudgetLink'));
    final sentence = find.text('₹6,000 spent in 9 days', findRichText: true);
    expect(sentence, findsOneWidget);
    expect(
      tester.getTopLeft(sentence).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(button).dy - 1),
    );
  });

  testWidgets('app bar: Search expenses and Sort and filter (spec §3.3)', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byTooltip('Search expenses'), findsOneWidget);
    expect(find.byTooltip('Sort and filter'), findsOneWidget);
    expect(find.byTooltip('More options'), findsNothing);
  });

  testWidgets('the app bar holds Search and Sort and filter only; the '
      'budget name opens the budget menu', (tester) async {
    await pump(tester);
    final sortFilter = find.byKey(const Key('sortFilterButton'));
    expect(find.byKey(const Key('searchButton')), findsOneWidget);
    expect(find.byKey(const Key('activityMenu')), findsNothing);
    final size = tester.getSize(sortFilter);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(sortFilter);
    await tester.pumpAndSettle();
    expect(find.text('Sort and filter'), findsWidgets);
    expect(find.text('Newest first'), findsWidgets);
    expect(find.text('Active budget'), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('activityBudgetLink')));
    await tester.pumpAndSettle();
    expect(find.text('Active budget'), findsOneWidget);
    expect(find.text('Manage budgets'), findsOneWidget);
    expect(find.byTooltip('About budgets and this list'), findsOneWidget);
  });

  testWidgets('Spending has no category shortcuts: a category set from By '
      'category shows as a chip that clears it', (tester) async {
    final handle = tester.ensureSemantics();
    final history = await pump(
      tester,
      prepare: (bloc) async {
        bloc.add(
          ExpenseHistoryFilterChanged(
            const ExpenseHistoryFilter().copyWithCategory('fuel'),
          ),
        );
        await bloc.stream.firstWhere((s) => s.filter.categoryId == 'fuel');
      },
    );
    expect(find.bySemanticsLabel('Filter by category'), findsNothing);
    expect(find.byKey(const Key('quickFilter_Fuel')), findsNothing);
    final chip = find.bySemanticsLabel('Remove filter: Fuel');
    expect(chip, findsOneWidget);

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(history.state.filter.categoryId, isNull);
    handle.dispose();
  });

  testWidgets('day_headers', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    expect(find.text('Today, Wed 9 Dec'), findsOneWidget);
    expect(find.text('₹300 of ₹868.18'), findsOneWidget);
    expect(find.text('₹568.18 left'), findsOneWidget);

    expect(find.text('Tue 8 Dec'), findsOneWidget);
    expect(find.text('₹570 of ₹855.21'), findsOneWidget);
    expect(find.text('₹285.21 under'), findsOneWidget);

    // Over by the shown target: 920 − 826.66, not the unrounded 93.33.
    expect(find.text('Tue 1 Dec'), findsOneWidget);
    expect(find.text('₹920 of ₹826.66'), findsOneWidget);
    expect(find.text('₹93.34 over'), findsOneWidget);
    expect(find.text('₹346.43 over'), findsOneWidget);

    // Markers: today a disc in a brand ring, under a filled disc, over a
    // crossed ring, said with the word "over".
    List<DayMarkerKind> kinds() => [
      for (final m in tester.widgetList<DayMarker>(find.byType(DayMarker)))
        m.kind,
    ];
    expect(kinds(), [
      DayMarkerKind.today,
      DayMarkerKind.under,
      DayMarkerKind.under,
      DayMarkerKind.under,
      DayMarkerKind.under,
      DayMarkerKind.under,
      DayMarkerKind.over,
      DayMarkerKind.under,
      DayMarkerKind.over,
    ]);
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Tue 1 Dec, ₹920 of ₹826\.66, ₹93\.34 over, 3 items$'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Today, Wed 9 Dec, ₹300 of ₹868\.18, ₹568\.18 left'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the result sits at the right edge, 20 dp in', (tester) async {
    // Wide enough for the test font's em-square glyphs to keep the day and
    // its result on one line (at 360 dp the real font does; see goldens).
    await pump(tester, size: const Size(600, 3000));
    expect(tester.getRect(find.text('₹568.18 left')).right, closeTo(580, 1));
    expect(tester.getRect(find.text('₹285.21 under')).right, closeTo(580, 1));
  });

  testWidgets('over today: ₹1,000 of ₹868.18, ₹131.82 over', (tester) async {
    await pump(tester, over: true);
    expect(find.text('₹1,000 of ₹868.18'), findsOneWidget);
    expect(find.text('₹131.82 over'), findsOneWidget);
    expect(find.textContaining('left'), findsNothing);
    // Today keeps its own marker; the word carries the state.
    expect(
      tester.widget<DayMarker>(find.byType(DayMarker).first).kind,
      DayMarkerKind.today,
    );
  });

  testWidgets('rows_indented_60_and_60_tall', (tester) async {
    await pump(tester);

    final lunch = find.byKey(const Key('dismiss_lunch9'));
    final row = find.descendant(
      of: lunch,
      matching: find.byType(ExpenseHistoryItem),
    );
    final rect = tester.getRect(row);
    expect(rect.left, 60);
    expect(rect.height, greaterThanOrEqualTo(60));
    // "Food, 1:10 PM" and the tab it went on.
    expect(find.text('Food, 1:10 PM'), findsWidgets);
    expect(find.text('Pay later, Ravi’s canteen'), findsNWidgets(3));

    // The 4 dp line's centre and every marker's centre are at x 30
    // (the line's left edge at x 28).
    for (final marker in find.byType(DayMarker).evaluate()) {
      final box = marker.renderObject! as RenderBox;
      final centre = box.localToGlobal(box.size.center(Offset.zero));
      expect(centre.dx, 30);
    }
    final line = find.byKey(const Key('dayLine_2026-12-8'));
    expect(line, findsOneWidget);
    final lineRect = tester.getRect(line);
    expect(lineRect.left, 28);
    expect(lineRect.width, 4);

    // Fix round 1 (a): the newest day's line runs from its marker down,
    // with no gap above the first row.
    final todayMarker = tester.getRect(find.byType(DayMarker).first);
    final firstBar = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('dayLine_2026-12-9')),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(firstBar.width, 4);
    expect(firstBar.left, 28);
    expect(firstBar.top, closeTo(todayMarker.center.dy, 1));
    final headerBottom = tester
        .getRect(
          find
              .ancestor(
                of: find.byKey(const Key('dayLine_2026-12-9')),
                matching: find.byType(Stack),
              )
              .first,
        )
        .bottom;
    expect(firstBar.bottom, closeTo(headerBottom, 1));
  });

  testWidgets('empty_filters', (tester) async {
    final handle = tester.ensureSemantics();
    final history = await pump(
      tester,
      prepare: (bloc) async {
        final week = QuickDatePreset.thisWeek.range();
        bloc.add(
          ExpenseHistoryFilterChanged(
            const ExpenseHistoryFilter()
                .copyWithCategory('fuel')
                .copyWithKind(ExpenseKind.payLater)
                .copyWithDateRange(
                  from: week.$1,
                  to: week.$2,
                  preset: QuickDatePreset.thisWeek,
                ),
          ),
        );
        await bloc.stream.firstWhere((s) => s.filter.categoryId == 'fuel');
      },
    );

    expect(find.text('Nothing matches these filters'), findsOneWidget);
    expect(
      find.text(
        'No Fuel expense was paid later this week. These filters hide all '
        '21 expenses in December.',
      ),
      findsOneWidget,
    );
    expect(find.text('Clear filters'), findsOneWidget);
    // Every filter, the category too, is a removable chip under the
    // status line: Spending has no category shortcuts.
    expect(find.bySemanticsLabel('Filter by category'), findsNothing);
    expect(find.text('0 of 21 expenses'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove filter: Fuel'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove filter: Pay later'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove filter: This week'), findsOneWidget);
    expect(
      tester.widget<DayMarker>(find.byType(DayMarker)).kind,
      DayMarkerKind.none,
    );
    // The ring sits beside the title, not down in the free space.
    final ring = tester.getCenter(find.byType(DayMarker)).dy;
    final title = tester.getRect(find.text('Nothing matches these filters'));
    expect(ring, inInclusiveRange(title.top, title.top + 24));

    await tester.tap(find.bySemanticsLabel('Remove filter: Pay later'));
    await tester.pump();
    expect(history.state.filter.categoryId, 'fuel');
    expect(history.state.filter.kind, ExpenseKind.all);
    handle.dispose();
  });

  testWidgets('Clear filters clears every filter', (tester) async {
    final history = await pump(
      tester,
      prepare: (bloc) async {
        bloc.add(
          ExpenseHistoryFilterChanged(
            const ExpenseHistoryFilter()
                .copyWithCategory('fuel')
                .copyWithKind(ExpenseKind.payLater),
          ),
        );
        await bloc.stream.firstWhere((s) => s.filter.categoryId == 'fuel');
      },
    );
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(history.state.filter.isActive, isFalse);
  });

  testWidgets('a number search names the amount; the day keeps the truth', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Search expenses'));
    await tester.pumpAndSettle();
    expect(find.text('Name, category, #tag or amount'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('expenseSearchBar')), '₹120');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('2 expenses of ₹120, ₹240 in all'), findsOneWidget);
    expect(
      find.text('₹240 shown of ₹300 spent', findRichText: true),
      findsOneWidget,
    );
  });
}
