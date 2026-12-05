import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/line/today_rows.dart';

import '../widgets/home_spec_fixtures.dart';

Future<(List<TodayExpense>, List<List<TodayExpense>>)> _pump(
  WidgetTester tester,
  List<TodayExpense> expenses,
) async {
  final opened = <TodayExpense>[];
  final earlier = <List<TodayExpense>>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: TodayRows(
            expenses: expenses,
            currency: 'INR',
            onExpense: opened.add,
            onEarlier: earlier.add,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (opened, earlier);
}

void main() {
  testWidgets('three or fewer: every row, newest first, each a 48 dp button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final (opened, _) = await _pump(
      tester,
      homeTodayExpenses(HomeScenario.home),
    );
    final ids = ['lunch', 'auto', 'chai'];
    double top(String id) =>
        tester.getTopLeft(find.byKey(ValueKey('recent_$id'))).dy;
    expect(top('lunch'), lessThan(top('auto')));
    expect(top('auto'), lessThan(top('chai')));
    for (final id in ids) {
      final size = tester.getSize(find.byKey(ValueKey('recent_$id')));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    expect(find.byKey(const Key('todayEarlier')), findsNothing);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('recent_lunch'))),
      containsSemantics(label: 'Lunch, 1:10 PM, ₹120. Open', isButton: true),
    );
    // The remaining amount is not repeated in the rows.
    expect(find.textContaining('left'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('recent_auto')));
    expect(opened.single.expense.id, 'auto');
    handle.dispose();
  });

  testWidgets('more than three: the newest two and "N earlier today"', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final (_, earlier) = await _pump(
      tester,
      homeTodayExpenses(HomeScenario.over),
    );
    expect(find.byKey(const ValueKey('recent_dinner')), findsOneWidget);
    expect(find.byKey(const ValueKey('recent_lunch')), findsOneWidget);
    expect(find.byKey(const ValueKey('recent_auto')), findsNothing);
    final row = find.byKey(const Key('todayEarlier'));
    expect(
      find.descendant(of: row, matching: find.text('2 earlier today')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('from 8:40 AM')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('₹180')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(row),
      containsSemantics(
        label: '2 earlier expenses today, ₹180 in all. Open the list',
      ),
    );
    await tester.tap(row);
    expect(earlier.single.map((t) => t.expense.id), ['auto', 'chai']);
    handle.dispose();
  });

  testWidgets('nothing yet says so', (tester) async {
    await _pump(tester, const []);
    expect(find.text('Nothing spent yet today.'), findsOneWidget);
  });

  testWidgets('long names stop at two lines', (tester) async {
    await _pump(tester, [
      TodayExpense(
        expense: homeExpense(
          'long',
          'A very long expense name that keeps going and going and going on '
              'and on past any sensible length for a row',
          90,
          9,
          0,
        ),
      ),
    ]);
    final text = tester.widget<Text>(find.textContaining('A very long'));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('the earlier total is summed in units, never drifting', (
    tester,
  ) async {
    // The three earliest: 0.1 + 0.2 + 0.4 as doubles is 0.7000000000000001.
    final xs = [
      for (final (id, amount, hour) in [
        ('a', 0.1, 7),
        ('b', 0.2, 8),
        ('c', 0.4, 9),
        ('n1', 5.0, 19),
        ('n2', 5.0, 20),
      ])
        TodayExpense(expense: homeExpense(id, id, amount, hour, 0)),
    ];
    await _pump(tester, xs);
    final row = find.byKey(const Key('todayEarlier'));
    expect(
      find.descendant(of: row, matching: find.text('₹0.70')),
      findsOneWidget,
    );
  });
}
