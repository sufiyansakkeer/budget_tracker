import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/dashboard/presentation/line/home_copy.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';
import 'package:monivo/features/dashboard/presentation/line/line_geometry.dart';

import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';

LineGeometry _geometry(HomeScenario s, SafeToSpendEntity e) => LineGeometry(
  rowWidth: 320,
  safe: e.dailySafeToSpend,
  spentInOrder: [
    for (final t in homeTodayExpenses(s)) (t.expense.id, t.expense.amount),
  ],
  daysAfterToday: e.remainingDays - 1,
  stops: homeStops(s),
  today: e.today,
  shareOverspend: e.overTodayPerRemainingDay != null,
);

LineCopy _copy(HomeScenario s) {
  final e = homeEntity(s);
  return LineCopy.of(
    e,
    _geometry(s, e),
    currencyCode: 'INR',
    expenses: [
      for (final t in homeTodayExpenses(s))
        (id: t.expense.id, title: t.expense.note!, amount: t.expense.amount),
    ],
  );
}

void main() {
  group('the spec fixtures hold the spec §8 figures', () {
    test('default', () {
      final e = homeEntity(HomeScenario.home);
      expect(e.availableBalance, 24000);
      expect(e.totalDeductions, 5200);
      expect(e.freeToSpend, 18800);
      expect(e.dailySafeToSpend, closeTo(868.1818, 1e-4));
      expect(e.remainingToday, closeTo(568.1818, 1e-4));
      expect(e.tomorrowIfNoMoreSpending, closeTo(895.238, 1e-3));
      expect(e.remainingDays, 22);
    });

    test('over, morning, error, busy', () {
      final over = homeEntity(HomeScenario.over);
      expect(over.overToday, closeTo(131.818, 1e-3));
      expect(over.overTodayPerRemainingDay, closeTo(6.277, 1e-3));
      expect(over.tomorrowIfNoMoreSpending, closeTo(861.904, 1e-3));
      expect(over.freeToSpend, 18100);
      expect(homeEntity(HomeScenario.morning).freeToSpend, 19100);
      final error = homeEntity(HomeScenario.billsUnavailable);
      expect(error.dailySafeToSpend, closeTo(968.18, 1e-2));
      expect(error.freeToSpend, 21000);
      expect(error.totalDeductions, 3000);
      final busy = homeEntity(HomeScenario.busy);
      expect(busy.remainingToday, closeTo(108.18, 1e-2));
      expect(busy.freeToSpend, 18340);
    });
  });

  group('LineCopy, verbatim (spec §2–§4)', () {
    test('default: figure, bracket, group label, stops', () {
      final c = _copy(HomeScenario.home);
      expect(c.figure, '₹868.18');
      expect(c.today, 'today');
      expect(c.status, 'On track');
      expect(c.fixedLine, 'Today’s Safe Spending in ₹, fixed until midnight');
      expect(c.bracketFigure, '₹568.18');
      expect(c.bracketWords, 'left today');
      expect(c.thenTitle, 'Then 21 days');
      expect(c.thenSub, '1 mark = 1 day');
      expect(
        c.groupLabel,
        'Today’s ₹868.18 drawn to scale as the platform at the start of the '
        'line: spent ₹60, spent ₹120, spent ₹120, ₹568.18 left. Then 21 days '
        'to 30 December, one mark per day',
      );
      // Home's row leaves what's left to the bracket words after it.
      expect(
        c.rowLabel,
        'Today’s ₹868.18 drawn to scale as the platform at the start of the '
        'line: spent ₹60, spent ₹120, spent ₹120. Then 21 days to 30 '
        'December, one mark per day',
      );
      expect(c.listboxLabel, 'Today’s expenses on the platform');
      expect(c.listboxLabel, isNot(contains('Arrow')));
      expect(c.optionLabel('chai'), 'Chai and samosa ₹60');
      expect(c.optionLabel('auto'), 'Auto to office ₹120');
      expect(c.stripLabel, isNull);
      expect(c.stripSentence, isNull);
    });

    test('default stops: labels, sentences, sheet titles, list lines', () {
      final c = _copy(HomeScenario.home);
      final marks = {for (final m in c.stops) m.dayIndex: m};
      expect(marks.keys, [6, 12, 21]);

      final s15 = marks[6]!;
      expect(s15.placement, StopPlacement.below);
      expect(s15.date, '15 Dec');
      expect(s15.rows.map((r) => r.label), ['Electricity', 'Ravi’s tab']);
      expect(
        s15.semantics,
        '15 December: Electricity ₹2,200, set aside, and Ravi’s canteen '
        'settle-up, already counted. Open details',
      );
      expect(s15.sheetTitle, 'Tue 15 Dec, in 6 days');
      expect(s15.listLines.map((l) => '${l.date} ${l.text}'), [
        '15 Dec Electricity ₹2,200, set aside',
        '15 Dec Ravi’s settle-up, already counted',
      ]);

      final s21 = marks[12]!;
      expect(s21.placement, StopPlacement.above);
      expect(s21.aboveTitle, 'Netflix ₹649');
      expect(s21.aboveSub, '21 Dec, not set aside');
      expect(
        s21.semantics,
        '21 December: Netflix ₹649, not set aside. Open details',
      );
      expect(s21.sheetTitle, 'Mon 21 Dec, in 12 days');
      expect(s21.listLines.single.text, 'Netflix ₹649, not set aside');

      final s30 = marks[21]!;
      expect(s30.placement, StopPlacement.above);
      expect(s30.aboveTitle, '30 Dec');
      expect(s30.aboveSub, 'end');
      expect(s30.semantics, '30 December, end of the period. Open details');
      expect(s30.sheetTitle, 'Wed 30 Dec, end of period');
      expect(s30.listLines.single.text, 'end of the period');
    });

    test('over: bracket, strip, group label; no status', () {
      final c = _copy(HomeScenario.over);
      expect(c.status, isNull);
      expect(c.bracketFigure, '₹131.82');
      expect(c.bracketWords, 'over today');
      expect(
        c.groupLabel,
        'Today’s ₹868.18 drawn to scale as the platform at the start of the '
        'line: spent ₹60, spent ₹120, spent ₹120, spent ₹700, then ₹131.82 '
        'over, past the end of today’s amount. Then 21 days to 30 December, '
        'one mark per day; the overspend is shared by all 21 of them',
      );
      expect(
        c.stripLabel,
        '₹131.82 over today cut into 21 pieces of about ₹6.28, one for each '
        'day after today, drawn at 10 times the platform’s scale',
      );
      expect(c.stripMagnify, '×10');
      expect(
        c.rowLabel,
        startsWith(
          'Today’s ₹868.18 drawn to scale as the platform at the start of the '
          'line: spent ₹60, spent ₹120, spent ₹120, spent ₹700, past the end '
          'of today’s amount. Then 21 days',
        ),
      );
      expect(c.rowLabel, isNot(contains('131.82')));
      expect(
        c.stripSentence,
        'Shared by the next 21 days: about ₹6.28 less each, tomorrow about '
        '₹861.90.',
      );
    });

    test('over with one day left after today: tomorrow takes all of it, '
        'and the bracket figure is not repeated', () {
      final e = safeToSpend(
        budgetId: 'december',
        name: 'December',
        amount: 30000,
        start: homeStart,
        end: homeEnd,
        today: DateTime(2026, 12, 29),
        periodSpent: 29500,
        todaySpent: 1200,
      );
      expect(e.remainingDays, 2);
      expect(e.overToday, greaterThan(0));
      final g = LineGeometry(
        rowWidth: 320,
        safe: e.dailySafeToSpend,
        spentInOrder: const [('dinner', 1200)],
        daysAfterToday: e.remainingDays - 1,
        stops: const [],
        today: e.today,
        shareOverspend: e.overTodayPerRemainingDay != null,
      );
      expect(g.strip?.pieces, 1);
      final c = LineCopy.of(
        e,
        g,
        currencyCode: 'INR',
        expenses: const [(id: 'dinner', title: 'Dinner', amount: 1200)],
      );
      expect(
        c.stripSentence,
        'All of it comes off tomorrow’s amount, leaving about '
        '${LineCopy.safeFull(e.tomorrowIfNoMoreSpending!, 'INR')}.',
      );
      expect(c.stripSentence, isNot(contains(c.bracketFigure!)));
      expect(
        c.groupLabel,
        endsWith(
          'Then 1 day to 30 December, one mark per day; tomorrow takes all '
          'of the overspend',
        ),
      );
      expect(c.groupLabel, isNot(contains('shared by all 1')));
    });

    test('morning: the whole amount left, said with its figure', () {
      final c = _copy(HomeScenario.morning);
      expect(c.bracketFigure, '₹868.18');
      expect(c.bracketWords, 'left today');
      expect(
        c.rowLabel,
        startsWith(
          'Today’s ₹868.18 drawn to scale as the platform at the start of the '
          'line, nothing spent yet. Then 21 days',
        ),
      );
      expect(
        c.groupLabel,
        startsWith(
          'Today’s ₹868.18 drawn to scale as the '
          'platform at the start of the line: ₹868.18 left. Then 21 days',
        ),
      );
    });

    test('bills unavailable: 15 Dec is the tab only, the label says so', () {
      final c = _copy(HomeScenario.billsUnavailable);
      expect(c.figure, '₹968.18');
      expect(c.status, 'Spend carefully');
      expect(c.bracketFigure, '₹668.18');
      expect(c.billsUnavailableTitle, 'Bills unavailable');
      expect(c.billsUnavailableSub, 'Amount may be high');
      final s15 = c.stops.first;
      expect(s15.rows.map((r) => r.label), ['Ravi’s tab']);
      expect(
        s15.semantics,
        '15 December: Ravi’s canteen settle-up, already counted. Open details',
      );
      expect(c.stops.map((m) => m.dayIndex), [6, 21]);
    });

    test('busy: ₹108.18 left today', () {
      final c = _copy(HomeScenario.busy);
      expect(c.bracketFigure, '₹108.18');
      expect(c.status, 'Spend carefully');
    });
  });

  group('HomeCopy, verbatim (spec §3.1)', () {
    test('rows and the earlier row', () {
      expect(
        HomeCopy.rowSemantics('Lunch', '1:10 PM', '₹120'),
        'Lunch, 1:10 PM, ₹120. Open',
      );
      expect(HomeCopy.earlierTitle(2), '2 earlier today');
      expect(HomeCopy.earlierFrom('8:40 AM'), 'from 8:40 AM');
      expect(
        HomeCopy.earlierSemantics(2, '₹180'),
        '2 earlier expenses today, ₹180 in all. Open the list',
      );
      expect(
        HomeCopy.earlierSemantics(1, '₹30'),
        '1 earlier expense today, ₹30 in all. Open the list',
      );
      expect(
        HomeCopy.earlierSheetTitle(10, '₹660'),
        '10 earlier today, ₹660 in all',
      );
    });

    test('the sum, what more today costs, and the change line', () {
      final e = homeEntity(HomeScenario.home);
      // ₹100 is the largest power of ten up to half of ₹868.18; spread
      // over the 21 days after today it is ₹4.7619…, rounded up.
      final per = HomeCopy.perMore(e)!;
      expect(per.step, 100);
      expect(per.per, 4.77);
      expect(HomeCopy.tomorrowIfNothingMore, 'If nothing more today');
      expect(
        HomeCopy.tomorrowWithMore(per.step, 'INR'),
        'With ₹100 more today',
      );
      // ₹100 more today, spread over the 21 days after it.
      final withMore = HomeCopy.tomorrowWithMoreAmount(e, per.step)!;
      expect(withMore, closeTo(e.tomorrowIfNoMoreSpending! - 100 / 21, 0.01));
      expect(
        HomeCopy.change(
          delta: 12.97,
          yesterdayResult: 285.21,
          yesterday: DateTime(2026, 12, 8),
          currency: 'INR',
        ),
        'Up ₹12.97 from yesterday. Tue closed ₹285.21 under.',
      );
      expect(
        HomeCopy.change(
          delta: -3.5,
          yesterdayResult: -40,
          yesterday: DateTime(2026, 12, 8),
          currency: 'INR',
        ),
        'Down ₹3.50 from yesterday. Tue closed ₹40 over.',
      );
    });

    test('the forecast under tomorrow', () {
      final e = homeEntity(HomeScenario.home);
      expect(
        HomeCopy.endForecast(e),
        'About ₹3,425 free on 30 Dec if you keep your average of ₹712.50 a '
        'day.',
      );
    });
  });

  group('Home\'s map', () {
    LineCopy mapCopy(HomeScenario sc) {
      final e = homeEntity(sc);
      final g = LineGeometry.map(
        rowWidth: 320,
        safe: e.dailySafeToSpend,
        spentInOrder: [
          for (final t in homeTodayExpenses(sc))
            (t.expense.id, t.expense.amount),
        ],
        daysAfterToday: e.remainingDays - 1,
        today: e.today,
      );
      return LineCopy.of(
        e,
        g,
        currencyCode: 'INR',
        expenses: [
          for (final t in homeTodayExpenses(sc))
            (
              id: t.expense.id,
              title: t.expense.note!,
              amount: t.expense.amount,
            ),
        ],
      );
    }

    test('the bar names what was spent, and no days', () {
      final c = mapCopy(HomeScenario.home);
      expect(
        c.rowLabel,
        'Today’s ₹868.18 drawn to scale: spent ₹60, spent ₹120, spent ₹120',
      );
      expect(c.shareSentence, isNull);
    });

    test('over: one sentence says how the overspend is shared', () {
      final c = mapCopy(HomeScenario.over);
      expect(
        c.shareSentence,
        'The overspend is shared by the next 21 days, so tomorrow is about '
        '₹861.90.',
      );
      expect(c.stripSentence, isNull);
      expect(c.overNote, isNull);
      expect(c.bracketWords, 'over today');
    });
  });
}
