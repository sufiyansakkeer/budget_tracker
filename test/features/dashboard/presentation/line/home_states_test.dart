import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/line/line_labels.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/dashboard/presentation/line/share_strip.dart';

import '../widgets/c4_spec_fixtures.dart';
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
    await pumpHome(tester, c4State(C4Scenario.home));
    expectInOrder(semanticsInOrder(tester), [
      'Budgets',
      '₹868.18',
      'today',
      'On track',
      'Today’s Safe Spending in ₹, fixed until midnight',
      'Today’s ₹868.18 drawn to scale as the platform at the start of the '
          'line: spent ₹60, spent ₹120, spent ₹120, ₹568.18 left. Then 21 days '
          'to 30 December, one mark per day',
      '₹568.18',
      'left today',
      'Lunch',
      'Auto to office',
      'Chai and samosa',
      'From Left in this budget to Free to spend',
      'How it’s worked out',
      '22 days left, today included',
      'About ₹895.23',
      'Up ₹12.97 from yesterday. Tue closed ₹285.21 under.',
    ]);
    handle.dispose();
  });

  testWidgets('left_today_said_once', (tester) async {
    await pumpHome(tester, c4State(C4Scenario.home));
    expect(find.textContaining('568.18'), findsOneWidget);
    expect(find.byKey(const ValueKey('hero_december')), findsOneWidget);
  });

  testWidgets('over_state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, c4State(C4Scenario.over));
    expect(find.text('On track'), findsNothing);
    expect(find.text("Over today's amount"), findsNothing);
    expect(find.textContaining('131.82'), findsOneWidget);
    expect(find.textContaining('6.28'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '₹131.82 over today cut into 21 pieces of about ₹6.28, one for each '
        'day after today, drawn at 10 times the platform’s scale',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Shared by the next 21 days: about ₹6.28 less each, tomorrow about '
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
    await pumpHome(tester, c4State(C4Scenario.morning));
    expect(find.text('All of it left today'), findsOneWidget);
    expect(find.text('Nothing spent yet today.'), findsOneWidget);
    expect(find.byKey(const Key('lineListbox')), findsNothing);
    expect(find.text('About ₹909.52'), findsOneWidget);
  });

  testWidgets('bills_unavailable_state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, c4State(C4Scenario.billsUnavailable));
    expect(find.text('₹968.18'), findsNothing); // drawn as figure parts
    expect(find.bySemanticsLabel('₹968.18'), findsOneWidget);
    expect(find.text('Spend carefully'), findsOneWidget);
    expect(find.text('Bills unavailable'), findsOneWidget);
    expect(find.text('Amount may be high'), findsOneWidget);
    expect(find.text('Bills couldn’t load.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('Bills due, not in this sum'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Bills couldn’t be loaded, so they aren’t included. Today’s amount '
        'may be too high.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('lineStop_2026-12-21')), findsNothing);
    // Bills unread: nothing known to disclose, so no not-linked notice.
    expect(find.byKey(const Key('notLinkedNotice')), findsNothing);
    expect(find.text('= ₹21,000'), findsOneWidget);
    expect(find.text('− ₹3,000'), findsOneWidget);
    expect(find.text('About ₹1,000.00'), findsOneWidget);
    expect(
      find.text('Up ₹17.32 from yesterday. Tue closed ₹380.86 under.'),
      findsOneWidget,
    );
    // Never "₹0" for bills.
    expect(find.text('₹0'), findsNothing);
    expect(find.textContaining('Bills ₹0'), findsNothing);
    handle.dispose();
  });

  testWidgets('busy_state', (tester) async {
    await pumpHome(tester, c4State(C4Scenario.busy));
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
      start: c4Start,
      end: c4End,
      today: c4End,
      periodSpent: 31000,
      todaySpent: 2000,
    );
    expect(entity.overToday, greaterThan(0));
    await pumpHome(
      tester,
      c4State(
        C4Scenario.over,
        entity: entity,
        stops: const [],
        todayExpenses: [
          TodayExpense(
            expense: c4Expense('dinner', 'Dinner out', 2000, 20, 30),
          ),
        ],
      ),
    );
    expect(find.byKey(const Key('shareStrip')), findsNothing);
    expect(find.byType(ShareStrip), findsNothing);
    expect(
      find.text(
        'Today is the last day of the period, so no later day shares the '
        'overspend.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('text_200_uses_stop_list', (tester) async {
    await pumpHome(tester, c4State(C4Scenario.home), textScale: 2);
    final list = find.byKey(const Key('lineStopList'));
    expect(list, findsOneWidget);
    for (final line in [
      '15 Dec Electricity ₹2,200, set aside',
      '15 Dec Ravi’s settle-up, already counted',
      '21 Dec Netflix ₹649, not set aside',
      '30 Dec end of the period',
    ]) {
      expect(
        find.descendant(
          of: list,
          matching: find.text(line, findRichText: true),
        ),
        findsOneWidget,
        reason: line,
      );
    }
    expect(find.text('Netflix ₹649'), findsNothing);
    expect(find.byType(AboveLabel), findsNothing);
    final figure = find.byKey(const Key('todayFigure'));
    final style = tester.widget<RichText>(
      find.descendant(of: figure, matching: find.byType(RichText)).first,
    );
    expect(style, isNotNull);
    // One line: shorter than two lines of the 76 dp cap.
    expect(tester.getSize(figure).height, lessThan(2 * 76 * 1.05));
  });

  testWidgets('stop_tap_opens_sheet_and_returns_focus', (tester) async {
    await pumpHome(tester, c4State(C4Scenario.home));
    final stop = find.byKey(const Key('lineStop_2026-12-15'));
    await tester.tap(stop);
    await tester.pumpAndSettle();
    expect(find.text('Tue 15 Dec, in 6 days'), findsOneWidget);
    expect(find.text('Electricity'), findsWidgets);
    expect(
      find.text(
        'Upcoming bill. Set aside, so today’s amount already allows for it',
      ),
      findsOneWidget,
    );
    expect(find.text("Settle up Ravi's canteen"), findsOneWidget);
    // Focus moved to Close.
    expect(
      focusInside(tester, find.byTooltip('Close')),
      isTrue,
      reason: 'Close takes focus when the sheet opens',
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Tue 15 Dec, in 6 days'), findsNothing);
    expect(focusInside(tester, stop), isTrue);
  });

  testWidgets('listbox_keyboard', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester, c4State(C4Scenario.home));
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
    await pumpHome(tester, c4State(C4Scenario.over));
    final targets = [
      ...lineStops().evaluate().map((e) => find.byWidget(e.widget)),
      find.byKey(const ValueKey('recent_dinner')),
      find.byKey(const ValueKey('recent_lunch')),
      find.byKey(const Key('todayEarlier')),
      find.byKey(const Key('whyTarget')),
      find.byKey(const Key('budget_chip_december')),
    ];
    expect(targets.length, greaterThanOrEqualTo(8));
    for (final t in targets) {
      final size = tester.getSize(t);
      expect(size.width, greaterThanOrEqualTo(48), reason: '$t');
      expect(size.height, greaterThanOrEqualTo(48), reason: '$t');
    }
    await pumpHome(tester, c4State(C4Scenario.billsUnavailable));
    final retry = tester.getSize(find.byKey(const Key('homeTryAgain')));
    expect(retry.height, greaterThanOrEqualTo(48));
    expect(retry.width, greaterThanOrEqualTo(48));
  });

  testWidgets('first_screen_640', (tester) async {
    for (final s in C4Scenario.values) {
      await pumpHome(tester, c4State(s), size: const Size(360, 640));
      bool inView(Finder f) =>
          tester.getRect(f).bottom <= 640 && tester.getRect(f).top >= 0;
      expect(
        inView(find.byKey(const Key('todayFigure'))),
        isTrue,
        reason: '$s',
      );
      expect(inView(find.byType(BracketWords)), isTrue, reason: '$s');
      expect(lineStops(), findsWidgets);
      for (final e in lineStops().evaluate()) {
        expect(
          inView(find.byWidget(e.widget)),
          isTrue,
          reason: '$s ${e.widget.key}',
        );
      }
      for (final label in find.byType(AboveLabel).evaluate()) {
        expect(inView(find.byWidget(label.widget)), isTrue, reason: '$s');
      }
      for (final group in find.byType(BelowGroup).evaluate()) {
        expect(inView(find.byWidget(group.widget)), isTrue, reason: '$s');
      }
      if (s == C4Scenario.billsUnavailable) {
        expect(inView(find.text('Bills couldn’t load.')), isTrue);
      }
    }
  });

  // Fix round 1: every bill the engine counts as not set aside must be
  // said on Home (spec §7.1, "Netflix disclosed, never deducted").
  testWidgets('netflix_on_line_needs_no_notice', (tester) async {
    await pumpHome(tester, c4State(C4Scenario.home));
    expect(find.byKey(const Key('lineStop_2026-12-21')), findsOneWidget);
    expect(find.byKey(const Key('notLinkedNotice')), findsNothing);
    expect(find.text('Bills not linked'), findsNothing);
  });

  testWidgets('not_linked_bill_due_today_is_disclosed', (tester) async {
    // Netflix due today: the engine counts it (from today on), but the
    // line starts tomorrow, so it is no stop.
    await pumpHome(
      tester,
      c4State(
        C4Scenario.home,
        stops: [
          for (final s in c4Stops(C4Scenario.home))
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
      c4State(
        C4Scenario.home,
        stops: [LineStop(day: c4End, kind: LineStopKind.end, title: '')],
      ),
    );
    expect(find.byKey(const Key('notLinkedNotice')), findsOneWidget);
    expect(find.byKey(const Key('lineStop_2026-12-21')), findsNothing);
  });

  testWidgets('labels_stay_on_row_at_1x', (tester) async {
    for (final s in C4Scenario.values) {
      await pumpHome(tester, c4State(s), size: const Size(360, 900));
      expect(find.byKey(const Key('lineStopList')), findsNothing, reason: '$s');
      expect(find.byType(AboveLabel), findsWidgets, reason: '$s');
      expect(find.byType(BelowGroup), findsOneWidget, reason: '$s');
    }
  });
}
