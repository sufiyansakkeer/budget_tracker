import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/features/dashboard/domain/entities/repeat_purchase.dart';
import 'package:monivo/features/dashboard/presentation/line/home_details_pane.dart';
import 'package:monivo/features/dashboard/presentation/line/platform_listbox.dart';
import 'package:monivo/features/dashboard/presentation/line/record_again.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../../../expenses/presentation/expense_test_fakes.dart';
import '../widgets/home_spec_fixtures.dart';
import 'home_harness.dart';

/// Landscape tablet: Home's page beside the 80 dp rail of a 1280 dp window.
const _landscape = Size(1200, 800);

/// Home on a tablet (the spec's tablet Home): from 840 dp, under 1.5×
/// text, the list and a details pane beside it; the phone is unchanged.
void main() {
  Finder inPane(Finder f) =>
      find.descendant(of: find.byType(HomeDetailsPane), matching: f);

  group('the layout', () {
    testWidgets('a phone keeps one column, its sheets and its links', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home));
      expect(find.byType(HomeSplit), findsNothing);
      expect(find.byKey(const Key('homeWorkingBand')), findsNothing);
      expect(find.byKey(const Key('whyTarget')), findsOneWidget);
      expect(find.byKey(const Key('tomorrowWhy')), findsOneWidget);
    });

    testWidgets('839 dp is one column; 840 dp is the list and the pane', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home),
        size: const Size(839, 900),
      );
      expect(find.byType(HomeSplit), findsNothing);
      // Medium: Tomorrow and the working close the page side by side.
      expect(find.byKey(const Key('homeWorkingBand')), findsOneWidget);

      await pumpHome(
        tester,
        homeState(HomeScenario.home),
        size: const Size(840, 900),
      );
      expect(find.byType(HomeSplit), findsOneWidget);
      expect(find.byKey(const Key('homeWorkingBand')), findsNothing);
      // The list is 400 dp; the pane holds Tomorrow, with its condition,
      // and the working, with no "How it's worked out" link or ₹100 line.
      expect(
        tester.getSize(find.byKey(const Key('comingUp'))).width,
        lessThanOrEqualTo(400),
      );
      expect(inPane(find.byKey(const Key('tomorrowLine'))), findsOneWidget);
      expect(
        inPane(find.text('if nothing more is spent today')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tomorrowWhy')), findsNothing);
      expect(find.byKey(const Key('whyTarget')), findsNothing);
      expect(inPane(find.byKey(const Key('workingTodaysSafe'))), findsOne);
    });

    testWidgets('1.5× text on a wide window: one column, as on a phone', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home),
        size: _landscape,
        textScale: 1.5,
      );
      expect(find.byType(HomeSplit), findsNothing);
      expect(find.byKey(const Key('homeWorkingBand')), findsNothing);
      expect(find.byKey(const Key('whyTarget')), findsOneWidget);
    });

    testWidgets('right to left, the pane sits at the start side (left)', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home),
        size: _landscape,
        textDirection: TextDirection.rtl,
      );
      final pane = tester.getRect(find.byType(HomeDetailsPane));
      final list = tester.getRect(find.byKey(const Key('comingUp')));
      expect(pane.right, lessThanOrEqualTo(list.left));
    });

    testWidgets('over today, the pane opens on its heading', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.over), size: _landscape);
      final heading = tester.getTopLeft(
        find.byKey(const Key('paneWorkingHeading')),
      );
      expect(find.byKey(const Key('tomorrowLine')), findsNothing);
      // The forecast follows the list.
      final list = tester.getTopLeft(
        find.byKey(const Key('workingTodaysSafe')),
      );
      expect(heading.dy, lessThan(list.dy));
    });
  });

  group('a row', () {
    testWidgets('opens its details in the pane, beside the working', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      await tester.tap(find.text('Electricity').first);
      await tester.pumpAndSettle();

      // No sheet: the details are in the pane, and the working stays.
      expect(find.byType(BottomSheet), findsNothing);
      expect(inPane(find.byKey(const Key('homePaneDetail'))), findsOneWidget);
      expect(inPane(find.text('Open bill')), findsOneWidget);
      expect(find.byKey(const Key('homeWorkingColumn')), findsOneWidget);
      final detail = tester.getRect(find.byKey(const Key('homePaneDetail')));
      final working = tester.getRect(
        find.byKey(const Key('homeWorkingColumn')),
      );
      expect(detail.right, lessThan(working.left), reason: 'beside it');
      // The heading took focus.
      expect(
        focusInside(tester, inPane(find.byKey(const Key('homePaneDetail')))),
        isTrue,
      );

      // Close brings the working back.
      await tester.tap(find.byKey(const Key('homePaneClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('homePaneDetail')), findsNothing);
      expect(find.byKey(const Key('homeWorkingColumn')), findsOneWidget);
    });

    testWidgets('Escape closes it and focus goes back to the row', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      final row = find.ancestor(
        of: find.text('Auto to office').first,
        matching: find.byType(InkWell),
      );
      await tester.tap(find.text('Auto to office').first);
      await tester.pumpAndSettle();
      expect(inPane(find.text('Edit expense')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('homePaneDetail')), findsNothing);
      expect(focusInside(tester, row.first), isTrue);
    });

    testWidgets('a second pick mid-swap starts from where the first is', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      await tester.tap(find.text('Electricity').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Lunch').first);
      await tester.pump();
      // The Electricity details are leaving from part-way in, not from 1.
      final leaving = tester
          .widgetList<Opacity>(
            find.ancestor(
              of: find.text('Open bill'),
              matching: find.byType(Opacity),
            ),
          )
          .first;
      expect(leaving.opacity, greaterThan(0));
      expect(leaving.opacity, lessThan(1));
      await tester.pumpAndSettle();
      expect(find.text('Open bill'), findsNothing);
      expect(inPane(find.text('Edit expense')), findsOneWidget);
    });
  });

  group('the budget’s map', () {
    testWidgets('its toggle sits on the heading row, 48 dp tall', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      final toggle = find.byKey(const Key('paneMapToggle'));
      expect(find.byKey(const Key('paneMoneyMap')), findsNothing);
      expect(find.text('Show the budget’s map'), findsOneWidget);
      expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
      final heading = tester.getRect(
        find.byKey(const Key('paneWorkingHeading')),
      );
      expect(tester.getRect(toggle).center.dy, closeTo(heading.center.dy, 16));

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paneMoneyMap')), findsOneWidget);
      expect(find.text('Hide the budget’s map'), findsOneWidget);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paneMoneyMap')), findsNothing);
    });

    testWidgets('the figure header opens it, with the heading focused', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      await tester.tap(find.byKey(const Key('todayHeader')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(const Key('paneMoneyMap')), findsOneWidget);
      expect(
        focusInside(tester, find.byKey(const Key('paneWorkingHeading'))),
        isTrue,
      );
      // Escape closes the map again.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('paneMoneyMap')), findsNothing);
    });
  });

  group('today’s map as a listbox', () {
    testWidgets('arrows, Home and End move; Enter opens in the pane', (
      tester,
    ) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      final listbox = find.byType(PlatformListbox);
      // Tab onto it: the first piece (Chai and samosa) is active.
      tester
          .widget<FocusableActionDetector>(
            find.descendant(
              of: listbox,
              matching: find.byType(FocusableActionDetector),
            ),
          )
          .focusNode!
          .requestFocus();
      await tester.pump();

      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }

      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(inPane(find.text('Auto to office')), findsOneWidget);

      // Back on the map (Escape returns focus there), End then Space.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(focusInside(tester, listbox), isTrue);
      await press(LogicalKeyboardKey.end);
      await press(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(inPane(find.text('Lunch')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await press(LogicalKeyboardKey.home);
      await press(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(inPane(find.text('Chai and samosa')), findsOneWidget);
    });

    testWidgets('a tap on a piece opens it in the pane', (tester) async {
      await pumpHome(tester, homeState(HomeScenario.home), size: _landscape);
      final box = tester.getRect(find.byType(PlatformListbox));
      // The first piece starts at the platform's start.
      await tester.tapAt(Offset(box.left + 3, box.center.dy));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(inPane(find.text('Chai and samosa')), findsOneWidget);
    });
  });

  group('Record again', () {
    late MemoryExpenseRepository expenses;
    final real = DateTime.now();
    final today = DateTime(real.year, real.month, real.day);
    const chai = RepeatPurchase(
      title: 'Chai',
      amount: 20,
      categoryId: 'food',
      note: 'Chai',
    );
    const auto = RepeatPurchase(
      title: 'Auto to office',
      amount: 120,
      categoryId: 'travel',
      note: 'Auto to office',
    );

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
    });
    tearDown(() {
      ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>();
    });

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    for (final size in [const Size(360, 1400), _landscape]) {
      testWidgets('Undo puts focus back on the button (${size.width} dp)', (
        tester,
      ) async {
        await pumpHome(
          tester,
          homeState(HomeScenario.home, repeatPurchases: const [chai, auto]),
          size: size,
        );
        final button = find.byKey(const Key('recordAgain_Chai'));
        await tester.tap(button);
        await settle(tester);
        expect(expenses.store, hasLength(1));

        await tester.tap(find.text('Undo'));
        await settle(tester);
        expect(expenses.store, isEmpty);
        expect(focusInside(tester, button), isTrue);
        await tester.pump(RecordAgain.lockFor);
        await tester.pumpAndSettle(const Duration(seconds: 1));
      });
    }

    testWidgets('at 200 % text each button has a row of its own', (
      tester,
    ) async {
      await pumpHome(
        tester,
        homeState(HomeScenario.home, repeatPurchases: const [chai, auto]),
        size: _landscape,
        textScale: 2,
      );
      final a = tester.getRect(find.byKey(const Key('recordAgain_Chai')));
      final b = tester.getRect(
        find.byKey(const Key('recordAgain_Auto to office')),
      );
      expect(b.top, greaterThanOrEqualTo(a.bottom));
    });
  });
}
