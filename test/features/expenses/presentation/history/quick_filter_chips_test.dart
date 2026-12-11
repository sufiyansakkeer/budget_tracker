import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/quick_filter_chips.dart';

/// The chosen category is always in sight on Activity's chip row: one
/// outside the top five sits right after All, and the row scrolls the
/// chosen chip into view when built and whenever the choice changes.
void main() {
  final categories = [
    for (final (id, name) in [
      ('a', 'Food'),
      ('b', 'Rent'),
      ('c', 'Bus'),
      ('d', 'Toys'),
      ('e', 'Gifts'),
      ('f', 'Fuel'),
    ])
      ExpenseCategory(id: id, name: name, icon: 'tag', colorHex: '#000000'),
  ];
  const spent = {'a': 90.0, 'b': 80.0, 'c': 70.0, 'd': 60.0, 'e': 50.0};

  Widget chips(String? categoryId) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: const MediaQueryData(
        size: Size(360, 800),
        textScaler: TextScaler.linear(2),
      ),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 360,
            child: QuickFilterChips(
              current: ExpenseHistoryFilter(categoryId: categoryId),
              onSelected: (_) {},
              categories: categories,
              spentByCategory: spent,
            ),
          ),
        ),
      ),
    ),
  );

  void expectInView(WidgetTester tester, String name) {
    final rect = tester.getRect(find.byKey(Key('quickFilter_$name')));
    expect(rect.left, greaterThanOrEqualTo(0), reason: '$name left');
    expect(rect.right, lessThanOrEqualTo(360), reason: '$name right');
  }

  testWidgets('a category outside the top five sits right after All', (
    tester,
  ) async {
    await tester.pumpWidget(chips('f'));
    await tester.pump();
    final all = tester.getRect(find.byKey(const Key('kindFilter_All')));
    final fuel = tester.getRect(find.byKey(const Key('quickFilter_Fuel')));
    final food = tester.getRect(find.byKey(const Key('quickFilter_Food')));
    expect(all.right, lessThan(fuel.left));
    expect(fuel.right, lessThan(food.left));
    expectInView(tester, 'Fuel');
  });

  testWidgets('the chosen chip is scrolled into view when the row is built', (
    tester,
  ) async {
    await tester.pumpWidget(chips('e'));
    await tester.pump();
    expectInView(tester, 'Gifts');
  });

  testWidgets('and whenever the choice changes', (tester) async {
    await tester.pumpWidget(chips(null));
    await tester.pump();
    await tester.pumpWidget(chips('e'));
    await tester.pumpAndSettle();
    expectInView(tester, 'Gifts');

    // Back to one near the start: the row scrolls back to it.
    await tester.pumpWidget(chips('a'));
    await tester.pumpAndSettle();
    expectInView(tester, 'Food');
  });
}
