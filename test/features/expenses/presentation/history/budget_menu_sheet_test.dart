import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/budget_menu_sheet.dart';

import '../expense_test_fakes.dart';

void main() {
  final today = DateTime(2026, 12, 11);

  final decJan = testBudget(
    id: 'dj',
    name: 'Dec–Jan',
    start: DateTime(2026, 12, 10),
    end: DateTime(2027, 1, 9),
  );
  final household = testBudget(
    id: 'hh',
    name: 'Household',
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 31),
  );
  final goa = testBudget(
    id: 'goa',
    name: 'Goa trip',
    start: DateTime(2026, 12, 18),
    end: DateTime(2026, 12, 24),
  );
  final novDec = testBudget(
    id: 'nd',
    name: 'Nov–Dec',
    start: DateTime(2026, 11, 10),
    end: DateTime(2026, 12, 9),
  );

  group('describe', () {
    test('says the day while it runs, the start before, the end after', () {
      expect(
        BudgetMenuSheet.describe(decJan, today),
        'Day 2 of 31, ends 9 Jan',
      );
      expect(
        BudgetMenuSheet.describe(goa, today),
        'Starts 18 Dec, runs 7 days',
      );
      expect(BudgetMenuSheet.describe(novDec, today), 'Ended 9 Dec');
    });

    test('names two or more budgets as a sentence', () {
      expect(BudgetMenuSheet.names(['A', 'B']), 'A and B');
      expect(BudgetMenuSheet.names(['A', 'B', 'C']), 'A, B and C');
    });
  });

  Future<void> pump(
    WidgetTester tester, {
    required List<String> ids,
    String? activeId,
    List<String>? combined,
  }) async {
    final all = {
      for (final b in [decJan, household, goa, novDec]) b.id: b,
    };
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BudgetMenuSheet(
              today: today,
              combined: combined,
              load: () async => (
                budgets: [for (final id in ids) all[id]!],
                activeId: activeId,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the rows are the budgets to switch to: running first, then '
      'coming up; ended periods are not rows', (tester) async {
    await pump(tester, ids: ['goa', 'nd', 'hh', 'dj'], activeId: 'dj');

    expect(find.byKey(const Key('budgetMenuRow_nd')), findsNothing);
    final y = [
      for (final id in ['hh', 'dj', 'goa'])
        tester.getTopLeft(find.byKey(Key('budgetMenuRow_$id'))).dy,
    ];
    expect(y, orderedEquals([...y]..sort()));
    expect(find.text('Starts 18 Dec, runs 7 days'), findsOneWidget);
    expect(find.text('View budgets together'), findsOneWidget);
    expect(find.text('Look back without changing Today'), findsOneWidget);
    // The mark sits on the active budget.
    expect(
      tester.getSemantics(find.byKey(const Key('budgetMenuRow_dj'))),
      matchesSemantics(
        label: 'Dec–Jan, Day 2 of 31, ends 9 Jan',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
  });

  testWidgets('an ended active budget is still shown, so the mark has a row', (
    tester,
  ) async {
    await pump(tester, ids: ['nd', 'hh'], activeId: 'nd');

    expect(find.byKey(const Key('budgetMenuRow_nd')), findsOneWidget);
    expect(find.text('Ended 9 Dec'), findsOneWidget);
  });

  testWidgets('with one budget there is nothing to view together', (
    tester,
  ) async {
    await pump(tester, ids: ['dj'], activeId: 'dj');

    expect(find.text('View budgets together'), findsNothing);
    expect(find.text('Manage budgets'), findsOneWidget);
  });

  testWidgets('shown together: the pair is the chosen row and the header '
      'says which budget Today follows', (tester) async {
    await pump(
      tester,
      ids: ['dj', 'hh'],
      activeId: 'dj',
      combined: ['dj', 'hh'],
    );

    expect(find.text('Shown on Spending'), findsOneWidget);
    expect(
      find.text('Spending shows both. Today follows Dec–Jan.'),
      findsOneWidget,
    );
    expect(
      tester
          .getSemantics(find.byKey(const Key('budgetMenuShownTogether')))
          .hasFlag(SemanticsFlag.isSelected),
      isTrue,
    );
    expect(
      tester
          .getSemantics(find.byKey(const Key('budgetMenuRow_dj')))
          .hasFlag(SemanticsFlag.isSelected),
      isFalse,
    );
    expect(find.text('Change budgets'), findsOneWidget);
  });

  testWidgets('View budgets together turns the rows into checkboxes, the '
      'active budget ticked', (tester) async {
    await pump(tester, ids: ['dj', 'hh', 'goa'], activeId: 'dj');

    await tester.tap(find.text('View budgets together'));
    await tester.pumpAndSettle();

    expect(find.text('View together'), findsOneWidget);
    expect(find.text('Tick one more budget'), findsOneWidget);
    await tester.tap(find.byKey(const Key('budgetMenuCheck_goa')));
    await tester.pumpAndSettle();
    expect(find.text('Show 2 budgets together'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Active budget'), findsOneWidget);
  });
}
