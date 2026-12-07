import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/active_filter_chips.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/activity_chip.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/quick_filter_chips.dart';

void main() {
  ExpenseCategory category(String id, String name) =>
      ExpenseCategory(id: id, name: name, icon: 'tag', colorHex: '#000000');

  testWidgets('All leads, then the top five categories by spend; a chip '
      'changes only the category (spec)', (tester) async {
    final picked = <ExpenseHistoryFilter>[];
    final current = const ExpenseHistoryFilter().copyWithKind(
      ExpenseKind.bills,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: QuickFilterChips(
            current: current,
            onSelected: picked.add,
            categories: [
              for (final (id, name) in [
                ('a', 'Food'),
                ('b', 'Fuel'),
                ('c', 'Rent'),
                ('d', 'Gifts'),
                ('e', 'Books'),
                ('f', 'Toys'),
              ])
                category(id, name),
            ],
            spentByCategory: const {'f': 90, 'a': 50, 'c': 40, 'b': 1},
          ),
        ),
      ),
    );

    final all = tester.widget<ActivityChip>(
      find.byKey(const Key('kindFilter_All')),
    );
    expect(all.selected, isTrue);
    // No kind or date chips: those live in Sort and filter.
    expect(find.byKey(const Key('kindFilter_Bills')), findsNothing);
    expect(find.byKey(const Key('quickFilter_Today')), findsNothing);
    // Toys spent most and leads; Books is sixth and left out.
    expect(
      tester.getTopLeft(find.byKey(const Key('kindFilter_All'))).dx,
      lessThan(tester.getTopLeft(find.byKey(const Key('quickFilter_Toys'))).dx),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('quickFilter_Toys'))).dx,
      lessThan(tester.getTopLeft(find.byKey(const Key('quickFilter_Food'))).dx),
    );
    expect(find.byKey(const Key('quickFilter_Books')), findsNothing);

    await tester.tap(find.byKey(const Key('quickFilter_Toys')));
    expect(picked.single.categoryId, 'f');
    expect(picked.single.kind, ExpenseKind.bills);
  });

  testWidgets('an active kind is listed with the other filters, removable', (
    tester,
  ) async {
    final changed = <ExpenseHistoryFilter>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ActiveFilterChips(
            filter: const ExpenseHistoryFilter().copyWithKind(
              ExpenseKind.bills,
            ),
            categories: const [],
            onChanged: changed.add,
          ),
        ),
      ),
    );
    // Spec §3.3: the kind's own name, "Pay later ×", read as
    // "Remove filter: …".
    final handle = tester.ensureSemantics();
    expect(find.text('Bills'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Remove filter: Bills'));
    handle.dispose();
    expect(changed.single.kind, ExpenseKind.all);
  });

  testWidgets('a Bills category and the Bills kind get different keys '
      '(fix round 1)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ActiveFilterChips(
            filter: const ExpenseHistoryFilter(
              categoryId: 'bills',
            ).copyWithKind(ExpenseKind.bills),
            categories: const [
              ExpenseCategory(
                id: 'bills',
                name: 'Bills',
                icon: 'receipt',
                colorHex: '#000000',
              ),
            ],
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('activeFilter_Bills')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('activeFilter_kind_Bills')),
      findsOneWidget,
    );
  });
}
