import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/active_filter_chips.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/activity_chip.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/quick_filter_chips.dart';

void main() {
  testWidgets('All leads; the kinds come before the date shortcuts (C4)', (
    tester,
  ) async {
    final picked = <ExpenseHistoryFilter>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: QuickFilterChips(
            current: const ExpenseHistoryFilter(),
            onSelected: picked.add,
          ),
        ),
      ),
    );

    for (final label in ['All', 'Expenses', 'Bills']) {
      expect(find.byKey(Key('kindFilter_$label')), findsOneWidget);
    }
    final all = tester.widget<ActivityChip>(
      find.byKey(const Key('kindFilter_All')),
    );
    expect(all.selected, isTrue);
    expect(
      tester.getTopLeft(find.byKey(const Key('kindFilter_Bills'))).dx,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('quickFilter_Today'))).dx,
      ),
    );

    await tester.tap(find.byKey(const Key('kindFilter_Bills')));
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
    // C4 (spec §3.3): the kind's own name, "Pay later ×", read as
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
