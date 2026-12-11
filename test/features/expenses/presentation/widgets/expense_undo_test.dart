import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_snack.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../expense_test_fakes.dart';

void main() {
  final day = DateTime(2026, 12, 11);
  ExpenseEntity expense(String id, String note, double amount) => ExpenseEntity(
    id: id,
    budgetId: 'personal',
    amount: amount,
    categoryId: 'food',
    note: note,
    date: day,
    time: day.add(const Duration(hours: 13)),
    createdAt: day,
    updatedAt: day,
  );
  final lunch = expense('lunch', 'Lunch', 120);
  final auto = expense('auto', 'Auto to office', 120);
  final chai = expense('chai', 'Chai', 60);

  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  setUp(() {
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 31)),
    ]);
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
  });
  tearDown(() => ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>());

  Future<ScaffoldMessengerState> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        scaffoldMessengerKey: messengerKey,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    return messengerKey.currentState!;
  }

  void offer(
    ScaffoldMessengerState messenger,
    ExpenseEntity e, {
    VoidCallback? onUndo,
  }) => ExpenseUndo.offer(
    messenger,
    e,
    title: e.note!,
    currency: 'INR',
    onUndo: onUndo,
  );

  // Less than the 4 s countdown: never settle past it.
  Future<void> step(WidgetTester tester, [int ms = 500]) =>
      tester.pump(Duration(milliseconds: ms));

  group('deletes in a row join one notice', () {
    testWidgets('a second delete names both; one Undo puts both back', (
      tester,
    ) async {
      final messenger = await pump(tester);
      final undone = <String>[];
      offer(messenger, lunch, onUndo: () => undone.add('lunch'));
      await step(tester);
      expect(find.text('Lunch ₹120 deleted'), findsOneWidget);

      await step(tester, 2500);
      offer(messenger, auto, onUndo: () => undone.add('auto'));
      await step(tester);
      expect(
        find.text('Lunch and Auto to office ₹240 deleted'),
        findsOneWidget,
      );

      // The countdown started again: 3 s after the second delete it is
      // still up, 5.5 s after the first.
      await step(tester, 2500);
      expect(find.byKey(const Key('undoDeleteAction')), findsOneWidget);

      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await step(tester);
      expect(undone, ['lunch', 'auto']);
    });

    testWidgets('from three on it counts them', (tester) async {
      final messenger = await pump(tester);
      offer(messenger, lunch, onUndo: () {});
      offer(messenger, auto, onUndo: () {});
      offer(messenger, chai, onUndo: () {});
      await step(tester);
      expect(find.text('3 expenses deleted, ₹300'), findsOneWidget);
    });

    testWidgets('in place, the list is the answer: no second notice, and '
        'TalkBack hears what came back', (tester) async {
      final messenger = await pump(tester);
      final said = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final data = (message as Map)['data'] as Map;
          if (data['message'] case final String m) said.add(m);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      offer(messenger, lunch, onUndo: () {});
      offer(messenger, auto, onUndo: () {});
      await step(tester);
      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
      expect(said, ['2 expenses are back']);
    });

    testWidgets('out of sight, one notice names what came back', (
      tester,
    ) async {
      final messenger = await pump(tester);
      offer(messenger, lunch);
      await step(tester);
      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await tester.pumpAndSettle();
      expect(expenses.store['lunch'], lunch);
      expect(find.text('Lunch ₹120 is back'), findsOneWidget);
    });

    testWidgets('out of sight, a batch comes back as "2 expenses are back"', (
      tester,
    ) async {
      final messenger = await pump(tester);
      offer(messenger, lunch);
      offer(messenger, auto);
      await step(tester);
      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await tester.pumpAndSettle();
      expect(expenses.store.keys, containsAll(['lunch', 'auto']));
      expect(find.text('2 expenses are back'), findsOneWidget);
    });

    testWidgets('an error shows at once and keeps Undo for the deletes '
        'still waiting', (tester) async {
      final messenger = await pump(tester);
      var undone = 0;
      offer(messenger, lunch, onUndo: () => undone++);
      await step(tester);
      expect(
        ExpenseUndo.showInLiveBatch(
          messenger,
          "Couldn't delete the expense. Try again.",
        ),
        isTrue,
      );
      await step(tester);
      expect(
        find.text("Couldn't delete the expense. Try again."),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('undoDeleteAction')));
      await step(tester);
      expect(undone, 1);
    });
  });

  testWidgets('a plain notice waits for a live Undo instead of ending it', (
    tester,
  ) async {
    final messenger = await pump(tester);
    offer(messenger, lunch, onUndo: () {});
    await step(tester);
    AppSnack.showOn(messenger, 'Exported');
    await step(tester);
    expect(find.text('Lunch ₹120 deleted'), findsOneWidget);
    expect(find.text('Exported'), findsNothing);

    await step(tester, 4000);
    await tester.pumpAndSettle();
    expect(find.text('Lunch ₹120 deleted'), findsNothing);
    expect(find.text('Exported'), findsOneWidget);
  });

  group('a move', () {
    testWidgets('says what moved, with the 4 s countdown and Undo', (
      tester,
    ) async {
      expenses.store['lunch'] = lunch.copyWith(budgetId: 'home');
      final messenger = await pump(tester);
      ExpenseUndo.offerMoved(
        messenger,
        lunch,
        title: 'Lunch',
        currency: 'INR',
        to: 'Home',
      );
      await step(tester);
      expect(find.text('Lunch ₹120 moved to Home'), findsOneWidget);
      expect(find.byKey(const Key('undoCountdown')), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(expenses.store['lunch']!.budgetId, 'personal');
    });

    testWidgets('a bill payment keeps no Undo but takes the same shape', (
      tester,
    ) async {
      final messenger = await pump(tester);
      ExpenseUndo.offerMoved(
        messenger,
        lunch.copyWith(note: 'Gas cylinder', amount: 950, billId: 'gas'),
        title: 'Gas cylinder',
        currency: 'INR',
        to: 'Personal',
      );
      await step(tester);
      expect(find.text('Gas cylinder ₹950 moved to Personal'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
    });
  });
}
