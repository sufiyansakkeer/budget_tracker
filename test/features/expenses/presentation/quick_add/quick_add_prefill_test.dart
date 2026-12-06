import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_bottom_sheet.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/quick_add/quick_add_sheet.dart';

import '../expense_test_fakes.dart';

/// "Add as an expense" on the Tools tab opens New expense with the
/// converted amount and its note already filled in.
void main() {
  setUp(() => QuickAddSheet.clock = () => DateTime(2026, 10, 8, 14, 30));
  tearDown(() => QuickAddSheet.clock = DateTime.now);

  testWidgets('opens with the amount and note it was given', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = memoryExpenseBloc(
      MemoryExpenseRepository(),
      StubBudgetRepository([
        testBudget(start: DateTime(2026, 10, 1), end: DateTime(2026, 10, 31)),
      ]),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => AppBottomSheet.show<String>(
                context: context,
                showDragHandle: false,
                builder: (_) => BlocProvider<ExpenseBloc>.value(
                  value: bloc,
                  child: const QuickAddSheet(
                    initialAmount: 265.29,
                    initialNote: r'$3 at ₹88.427',
                    currency: 'INR',
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text(r'$3 at ₹88.427'), findsOneWidget);
    expect(find.textContaining('265.29'), findsWidgets);
  });
}
