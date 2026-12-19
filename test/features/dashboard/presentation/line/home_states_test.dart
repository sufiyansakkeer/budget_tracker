import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/line/line_labels.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';
import 'home_harness.dart';

/// Each string in [expected] appears in [all], in that order.
void expectInOrder(List<String> all, List<String> expected) {
  final joined = all.join('\n');
  var from = 0;
  for (final e in expected) {
    final at = joined.indexOf(e, from);
    expect(at, isNot(-1), reason: '"$e" after position $from in:\n$joined');
    from = at + e.length;
  }
}

void main() {
  testWidgets('default_home_reads_in_order', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, homeState(HomeScenario.home));
    expectInOrder(semanticsInOrder(tester), [
      'December budget, one of 2 budgets. Switch budget',
      'Wed 9 Dec',
      '₹868.18 today',
      'On track',
      'Today’s Safe Spending in ₹, fixed until midnight. How it’s worked out',
      'Today’s ₹868.18 drawn to scale: spent ₹60, spent ₹120, spent ₹120',
      '₹568.18',
      'left today',
      // The map's key, in the hero.
      'Spent today',
      '₹300',
      'Lunch',
      'Auto to office',
      'Chai and samosa',
      'Coming up',
      '3 by 30 Dec',
      'Electricity, ₹2,200, Tue 15 Dec, in 6 days, set aside',
      "Ravi's canteen, Tue 15 Dec, in 6 days, settle up",
      'Netflix, ₹649, Mon 21 Dec, in 12 days, not set aside',
      'Tomorrow and every day after, about',
      'If nothing more today',
      '₹895.23',
      'With ₹100 more today',
      'About ₹3,425 free on 30 Dec',
      'How it’s worked out',
    ]);
    handle.dispose();
  });

  testWidgets('left_today_said_once', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    expect(find.textContaining('568.18'), findsOneWidget);
    expect(find.byKey(const ValueKey('hero_december')), findsOneWidget);
  });

  testWidgets('over_state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, homeState(HomeScenario.over));
    expect(find.text('On track'), findsNothing);
    expect(find.text("Over today's amount"), findsNothing);
    expect(find.textContaining('131.82'), findsOneWidget);
    // One sentence says how the overspend is shared; no ×10 strip.
    expect(find.textContaining('6.28'), findsNothing);
    expect(
      find.text(
        'The overspend is shared by the next 21 days, so tomorrow is about '
        '₹861.90.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tomorrow, if nothing more is spent today'), findsNothing);
    expect(find.byKey(const ValueKey('recent_dinner')), findsOneWidget);
    expect(find.byKey(const ValueKey('recent_lunch')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('todayEarlier')),
        matching: find.text('2 earlier today'),
      ),
      findsOneWidget,
    );
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(
      top(find.byKey(const ValueKey('recent_dinner'))),
      lessThan(top(find.byKey(const ValueKey('recent_lunch')))),
    );
    handle.dispose();
  });

  testWidgets('morning_state', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.morning));
    // The bracket names the figure, like every other state.
    expect(find.text('All of it left today'), findsNothing);
    expect(find.text('₹868.18 left today', findRichText: true), findsOneWidget);
    // The key's heading says it; no empty row under it.
    expect(find.text('Spent today'), findsOneWidget);
    expect(find.text('Nothing yet'), findsOneWidget);
    expect(find.text('Nothing spent yet today.'), findsNothing);
    expect(find.byKey(const Key('lineListbox')), findsNothing);
    expect(find.text('₹909.52'), findsOneWidget);
  });

  testWidgets('bills_unavailable_state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, homeState(HomeScenario.billsUnavailable));
    expect(find.text('₹968.18'), findsNothing); // drawn as figure parts
    expect(find.bySemanticsLabel('₹968.18 today'), findsOneWidget);
    expect(find.text('Spend carefully'), findsOneWidget);
    expect(find.text('Bills couldn’t load.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    // The notice sits right under the figure it changes, above the map.
    expect(
      tester.getTopLeft(find.text('Bills couldn’t load.')).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('lineListbox'))).dy),
    );
    expect(
      find.bySemanticsLabel(
        'Bills couldn’t be loaded, so they aren’t included. Today’s amount '
        'may be too high.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('comingUp_notLinked_netflix_2026-12-21')),
      findsNothing,
    );
    expect(find.byKey(const Key('comingUp_tab_ravi')), findsOneWidget);
    // Bills unread: nothing known to disclose, so no not-linked notice.
    expect(find.byKey(const Key('notLinkedNotice')), findsNothing);
    expect(find.text('₹1,000.00'), findsOneWidget);
    // Never "₹0" for bills.
    expect(find.text('₹0'), findsNothing);
    expect(find.textContaining('Bills ₹0'), findsNothing);
    handle.dispose();
  });

  testWidgets('busy_state', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.busy));
    expect(find.textContaining('108.18'), findsOneWidget);
    final earlier = find.byKey(const Key('todayEarlier'));
    expect(
      find.descendant(of: earlier, matching: find.text('10 earlier today')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: earlier, matching: find.text('₹660')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: earlier, matching: find.text('in all')),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('recent_'),
      ),
      findsNWidgets(2),
    );
    expect(find.text('Spend carefully'), findsOneWidget);
  });

  testWidgets('over_on_last_day_has_no_strip', (tester) async {
    final entity = safeToSpend(
      budgetId: 'december',
      name: 'December',
      amount: 30000,
      start: homeStart,
      end: homeEnd,
      today: homeEnd,
      periodSpent: 31000,
      todaySpent: 2000,
    );
    expect(entity.overToday, greaterThan(0));
    await pumpHome(
      tester,
      homeState(
        HomeScenario.over,
        entity: entity,
        stops: const [],
        todayExpenses: [
          TodayExpense(
            expense: homeExpense('dinner', 'Dinner out', 2000, 20, 30),
          ),
        ],
      ),
    );
    expect(find.byKey(const Key('shareSentence')), findsNothing);
    expect(
      find.text(
        'Today is the last day of the period, so no later day shares the '
        'overspend.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('text_200_names_stops_in_coming_up', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.home), textScale: 2);
    expect(find.byKey(const Key('lineStopList')), findsNothing);
    expect(find.byType(AboveLabel), findsNothing);
    for (final key in [
      'comingUp_bill_electricity_2026-12-15',
      'comingUp_tab_ravi',
      'comingUp_notLinked_netflix_2026-12-21',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    final figure = find.byKey(const Key('todayFigure'));
    // One line: shorter than two lines of the 76 dp cap.
    expect(tester.getSize(figure).height, lessThan(2 * 76 * 1.05));
  });

  testWidgets('settle_up_row_opens_its_sheet', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    final row = find.byKey(const Key('comingUp_tab_ravi'));
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text("Settle up Ravi's canteen"), findsOneWidget);
    expect(
      find.text(
        'Already counted: the purchases came out of your budget when you '
        'bought them',
      ),
      findsOneWidget,
    );
    expect(find.text('Open tab'), findsOneWidget);
    expect(
      focusInside(tester, find.byTooltip('Close')),
      isTrue,
      reason: 'Close takes focus when the sheet opens',
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(focusInside(tester, row), isTrue);
  });

  testWidgets('listbox_keyboard', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, homeState(HomeScenario.home));
    final box = find.byKey(const Key('lineListbox'));
    final node = tester
        .widget<FocusableActionDetector>(
          find.descendant(
            of: box,
            matching: find.byType(FocusableActionDetector),
          ),
        )
        .focusNode!;
    node.requestFocus();
    await tester.pump();
    expect(
      tester.getSemantics(box),
      containsSemantics(value: 'Chai and samosa ₹60'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(
      tester.getSemantics(box),
      containsSemantics(value: 'Auto to office ₹120'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(tester.getSemantics(box), containsSemantics(value: 'Lunch ₹120'));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    // The expense sheet, titled by the expense.
    expect(find.text('Lunch'), findsNWidgets(2));
    expect(find.text("Pay later, Ravi's canteen"), findsOneWidget);
    expect(find.text('Edit expense'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
    handle.dispose();
  });

  testWidgets('targets_48', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.over));
    final targets = [
      find.byKey(const Key('comingUp_bill_electricity_2026-12-15')),
      find.byKey(const Key('comingUp_tab_ravi')),
      find.byKey(const Key('comingUp_notLinked_netflix_2026-12-21')),
      find.byKey(const ValueKey('recent_dinner')),
      find.byKey(const ValueKey('recent_lunch')),
      find.byKey(const Key('todayEarlier')),
      find.byKey(const Key('whyTarget')),
      find.byKey(const Key('homeTitleBar')),
    ];
    expect(targets.length, greaterThanOrEqualTo(8));
    for (final t in targets) {
      final size = tester.getSize(t);
      expect(size.width, greaterThanOrEqualTo(48), reason: '$t');
      expect(size.height, greaterThanOrEqualTo(48), reason: '$t');
    }
    await pumpHome(tester, homeState(HomeScenario.billsUnavailable));
    final retry = tester.getSize(find.byKey(const Key('homeTryAgain')));
    expect(retry.height, greaterThanOrEqualTo(48));
    expect(retry.width, greaterThanOrEqualTo(48));
  });

  testWidgets('first_screen_640', (tester) async {
    for (final s in HomeScenario.values) {
      await pumpHome(tester, homeState(s), size: const Size(360, 640));
      bool inView(Finder f) =>
          tester.getRect(f).bottom <= 640 && tester.getRect(f).top >= 0;
      expect(
        inView(find.byKey(const Key('todayFigure'))),
        isTrue,
        reason: '$s',
      );
      expect(inView(find.byType(BracketWords)), isTrue, reason: '$s');
      // The first thing coming up is on the first screen.
      expect(inView(find.text('Coming up')), isTrue, reason: '$s');
      final first = find.byKey(
        s == HomeScenario.billsUnavailable
            ? const Key('comingUp_tab_ravi')
            : const Key('comingUp_bill_electricity_2026-12-15'),
      );
      expect(inView(first), isTrue, reason: '$s');
      if (s == HomeScenario.billsUnavailable) {
        expect(inView(find.text('Bills couldn’t load.')), isTrue);
      }
    }
  });

  // Fix round 1: every bill the engine counts as not set aside must be
  // said on Home (spec §7.1, "Netflix disclosed, never deducted").
  testWidgets('netflix_on_line_needs_no_notice', (tester) async {
    await pumpHome(tester, homeState(HomeScenario.home));
    expect(
      find.byKey(const Key('comingUp_notLinked_netflix_2026-12-21')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('notLinkedNotice')), findsNothing);
    expect(find.text('Bills not linked'), findsNothing);
  });

  testWidgets('not_linked_bill_due_today_is_disclosed', (tester) async {
    // Netflix due today: the engine counts it (from today on), but the
    // line starts tomorrow, so it is no stop.
    await pumpHome(
      tester,
      homeState(
        HomeScenario.home,
        stops: [
          for (final s in homeStops(HomeScenario.home))
            if (s.kind != LineStopKind.notLinked) s,
        ],
      ),
    );
    expect(find.byKey(const Key('notLinkedNotice')), findsOneWidget);
    expect(find.text('Bills not linked'), findsOneWidget);
    expect(
      find.text(
        "1 upcoming bill (₹649) isn't linked to a budget, so nothing is set "
        'aside for it.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('notLinkedLinkBills')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('notLinkedLinkBills'))).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('not_linked_disclosed_when_stops_fell_back', (tester) async {
    // The bloc keeps only the end stop when building the stops failed.
    await pumpHome(
      tester,
      homeState(
        HomeScenario.home,
        stops: [LineStop(day: homeEnd, kind: LineStopKind.end, title: '')],
      ),
    );
    expect(find.byKey(const Key('notLinkedNotice')), findsOneWidget);
    expect(
      find.byKey(const Key('comingUp_notLinked_netflix_2026-12-21')),
      findsNothing,
    );
  });

  testWidgets('line_keeps_shapes_only', (tester) async {
    for (final scale in [1.0, 2.0]) {
      for (final s in HomeScenario.values) {
        await pumpHome(
          tester,
          homeState(s),
          size: const Size(360, 1800),
          textScale: scale,
        );
        final why = '$s at $scale×';
        expect(
          find.byKey(const Key('lineStopList')),
          findsNothing,
          reason: why,
        );
        expect(find.byType(ThenBlock), findsNothing, reason: why);
        expect(find.byType(AboveLabel), findsNothing, reason: why);
        expect(find.byType(BelowGroup), findsNothing, reason: why);
        expect(lineStops(), findsNothing, reason: why);
      }
    }
  });
}
