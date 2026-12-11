import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/features/dashboard/domain/entities/repeat_purchase.dart';
import 'package:monivo/features/dashboard/presentation/line/record_again.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../../../expenses/presentation/expense_test_fakes.dart';
import '../widgets/home_spec_fixtures.dart';
import 'home_harness.dart';

const _chai = RepeatPurchase(
  title: 'Chai',
  amount: 20,
  categoryId: 'food',
  note: 'Chai',
);
const _lunch = RepeatPurchase(
  title: 'Lunch',
  amount: 120,
  categoryId: 'food',
  note: 'Lunch',
  tabId: 'ravi',
  tabName: "Ravi's canteen",
  today: 1,
);
const _auto = RepeatPurchase(
  title: 'Auto to office',
  amount: 120,
  categoryId: 'travel',
  note: 'Auto to office',
);

/// Home's "Record again" (the spec): up to three repeat purchases under
/// today's map, each one tap to record once more, with the add's Undo.
void main() {
  Finder button(String title) => find.byKey(Key('recordAgain_$title'));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('nothing to offer shows nothing', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    expect(find.byKey(const Key('recordAgain')), findsNothing);
  });

  testWidgets('three sit in one row on a phone, each a big target, said in '
      'full', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(
      tester,
      homeState(
        HomeScenario.home,
        repeatPurchases: const [_chai, _lunch, _auto],
      ),
    );
    expect(find.text('Record again'), findsOneWidget);
    final tops = {
      for (final t in ['Chai', 'Lunch', 'Auto to office'])
        tester.getTopLeft(button(t)).dy,
    };
    expect(tops, hasLength(1));
    for (final t in ['Chai', 'Lunch', 'Auto to office']) {
      expect(tester.getSize(button(t)).height, greaterThanOrEqualTo(56));
    }
    // On a tab and already recorded today: both said.
    expect(find.text('1 today'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          r"^Record Lunch, .*on the Ravi's canteen tab, now\. "
          r'Already recorded 1 today\.$',
        ),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('at 200% text they stack, one to a row', (tester) async {
    await pumpHome(
      tester,
      homeState(
        HomeScenario.home,
        repeatPurchases: const [_chai, _lunch, _auto],
      ),
      textScale: 2,
      size: const Size(360, 2600),
    );
    final chai = tester.getRect(button('Chai'));
    final lunch = tester.getRect(button('Lunch'));
    expect(lunch.top, greaterThan(chai.bottom));
    expect(chai.width, lunch.width);
  });

  group('a tap', () {
    late MemoryExpenseRepository expenses;
    // The save checks the date against the real clock (never the future),
    // so it records on the real today, in a budget around it.
    final real = DateTime.now();
    final today = DateTime(real.year, real.month, real.day);

    setUp(() {
      expenses = MemoryExpenseRepository();
      final budgets = StubBudgetRepository([
        testBudget(
          id: 'december',
          name: 'December',
          start: today.subtract(const Duration(days: 10)),
          end: today.add(const Duration(days: 10)),
        ),
      ]);
      ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
      RecordAgain.clock = () =>
          today.add(const Duration(hours: 13, minutes: 30));
    });
    tearDown(() {
      ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>();
      RecordAgain.clock = DateTime.now;
    });

    testWidgets('records it once more, now, and offers Undo', (tester) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home, repeatPurchases: const [_chai, _auto]),
      );
      // The save runs on a short-lived bloc.
      await tester.tap(button('Chai'));
      await settle(tester);

      final saved = expenses.store.values.single;
      expect(saved.budgetId, 'december');
      expect(saved.amount, 20);
      expect(saved.note, 'Chai');
      expect(saved.categoryId, 'food');
      expect(saved.date, today);
      expect(saved.time, today.add(const Duration(hours: 13, minutes: 30)));
      expect(find.byKey(const Key('undoAddSnackBar')), findsOneWidget);
      expect(find.textContaining('Chai'), findsWidgets);

      // Undo takes it off again.
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(expenses.store, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('a double tap records once, and the count shows on the tap', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home, repeatPurchases: const [_chai, _auto]),
      );
      await tester.tap(button('Chai'));
      await tester.pump();
      // Counted on the tap, before the save is back.
      expect(
        find.descendant(of: button('Chai'), matching: find.text('✓ 1 today')),
        findsOneWidget,
      );
      await tester.tap(button('Chai'), warnIfMissed: false);
      await settle(tester);
      expect(expenses.store, hasLength(1));

      // Once the lock is over, another tap records again.
      await tester.pump(RecordAgain.lockFor);
      await tester.tap(button('Chai'));
      await settle(tester);
      expect(expenses.store, hasLength(2));
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('a failed save says so, with nothing recorded', (tester) async {
      expenses.failWrites = 'Couldn’t save the expense.';
      await pumpHome(
        tester,
        homeState(HomeScenario.home, repeatPurchases: const [_chai, _auto]),
      );
      await tester.tap(button('Chai'));
      await settle(tester);
      expect(expenses.store, isEmpty);
      expect(find.byKey(const Key('undoAddSnackBar')), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Couldn’t record Chai. Try again.'), findsOneWidget);
      // The count it showed on the tap goes back.
      await tester.pump(RecordAgain.lockFor);
      expect(find.textContaining('1 today'), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });
}
