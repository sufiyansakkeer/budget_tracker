import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/filter_bottom_sheet.dart';

/// The filter sheet doesn't show the kind, so Apply keeps the kind already
/// chosen: it used to build the filter without it and silently drop Bills
/// or Pay later.
void main() {
  testWidgets('Apply keeps the kind chip', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    ExpenseHistoryFilter? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showFilterBottomSheet(
                  context,
                  current: const ExpenseHistoryFilter(
                    kind: ExpenseKind.payLater,
                    receiptOnly: true,
                  ),
                  categories: const [],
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
    await tester.ensureVisible(find.byKey(const Key('applyFilters')));
    await tester.tap(find.byKey(const Key('applyFilters')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.kind, ExpenseKind.payLater);
    expect(result!.receiptOnly, isTrue);
  });
}
