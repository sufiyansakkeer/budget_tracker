import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/line/line_geometry.dart';
import 'package:monivo/features/dashboard/presentation/line/line_motion.dart';
import 'package:monivo/features/dashboard/presentation/line/line_row.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/dashboard/presentation/line/platform_painter.dart';
import 'package:monivo/features/dashboard/presentation/line/today_block.dart';

import '../../../../goldens/golden_harness.dart';
import '../widgets/home_spec_fixtures.dart';
import '../widgets/safe_to_spend_fixtures.dart';

/// The December budget on [day] with [period] spent in the period and
/// [today] spent today (spec §8), from the real calculator.
SafeToSpendEntity _entity({
  double period = 6000,
  double today = 300,
  DateTime? day,
}) => safeToSpend(
  budgetId: 'december',
  name: 'December',
  amount: 30000,
  start: homeStart,
  end: homeEnd,
  today: day ?? homeToday,
  periodSpent: period,
  todaySpent: today,
  commitments: [
    bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
  ],
  unlinked: const UnlinkedCommitmentSummary(count: 1, total: 649),
  reserved: 1000,
  savings: 2000,
);

final _home = homeTodayExpenses(HomeScenario.home);
final _dinner = TodayExpense(
  expense: homeExpense('dinner', 'Dinner', 250, 19, 45),
);
final _tea = TodayExpense(expense: homeExpense('tea', 'Tea', 100, 19, 50));

LineGeometry _geo(
  List<(String, double)> spent, {
  DateTime? today,
  int days = 21,
}) => LineGeometry(
  rowWidth: 320,
  safe: 868.18,
  spentInOrder: spent,
  daysAfterToday: days,
  stops: homeStops(HomeScenario.home),
  today: today ?? homeToday,
);

const _homeSpent = [('chai', 60.0), ('auto', 120.0), ('lunch', 120.0)];

/// One theme for every pump, so MaterialApp's theme never animates between
/// them.
final _theme = AppTheme.lightTheme;

Future<void> _pumpBlock(
  WidgetTester tester, {
  required SafeToSpendEntity entity,
  required List<TodayExpense> expenses,
  bool reduced = false,
  bool first = true,
  bool closing = false,
  bool withSibling = false,
}) async {
  if (first) {
    await loadAppFonts();
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: _theme,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 320,
                  child: Column(
                    children: [
                      TodayBlock(
                        entity: entity,
                        expenses: expenses,
                        stops: homeStops(HomeScenario.home),
                        closing: closing,
                      ),
                      if (withSibling)
                        const CustomPaint(
                          size: Size(10, 10),
                          painter: _CountingPainter(),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

PlatformPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byKey(const Key('lineRow')),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as PlatformPainter;

/// Counts how often the section beside the row is painted.
class _CountingPainter extends CustomPainter {
  static int paints = 0;

  const _CountingPainter();

  @override
  void paint(Canvas canvas, Size size) => paints++;

  @override
  bool shouldRepaint(_CountingPainter old) => false;
}

FrameMark _piece(LineFrame f, String key) =>
    f.pieces.firstWhere((p) => p.key == key);

void main() {
  test(
    'diff_add_expense: one piece enters, the rest moves, the stop stays',
    () {
      final from = _geo(_homeSpent);
      final to = _geo([..._homeSpent, ('dinner', 250)]);
      final diff = LineMotion.diff(from, to);

      final enters = diff.where((t) => t.change == PieceChange.enters).toList();
      expect(enters, hasLength(1));
      expect(enters.single.key, 'dinner');
      expect(enters.single.toX, closeTo(52.52, 0.01));
      expect(enters.single.toW, closeTo(43.77, 0.01));

      final rest = diff.singleWhere((t) => t.key == LineMotion.restKey);
      expect(rest.change, PieceChange.moves);
      expect(rest.fromX, closeTo(52.52, 0.01));
      expect(rest.toX, closeTo(96.29, 0.01));
      expect(rest.toW, closeTo(152 - 96.29, 0.01));

      final ring = diff.singleWhere((t) => t.key == LineMotion.ringKey);
      expect(ring.change, PieceChange.moves);
      expect(ring.toX, closeTo(96.29, 0.01));

      // Keyed by expense id, then rest, ring, overrun: the buffer stop (the
      // end of today's amount) never moves, so it is not in the diff.
      expect(diff.map((t) => t.key).toSet(), {
        'chai',
        'auto',
        'lunch',
        'dinner',
        'rest',
        'ring',
      });
      for (final k in ['chai', 'auto', 'lunch']) {
        final t = diff.singleWhere((t) => t.key == k);
        expect(t.change, PieceChange.moves);
        expect(t.toX, t.fromX);
        expect(t.toW, t.fromW);
      }
    },
  );

  test('diff_midnight: pieces leave, the rest refills, days shift one day', () {
    final from = _geo(_homeSpent);
    final to = _geo(const [], today: DateTime(2026, 12, 10), days: 20);
    final diff = LineMotion.diff(from, to);

    for (final k in ['chai', 'auto', 'lunch']) {
      expect(diff.singleWhere((t) => t.key == k).change, PieceChange.leaves);
    }
    final rest = diff.singleWhere((t) => t.key == LineMotion.restKey);
    expect(rest.change, PieceChange.moves);
    expect(rest.fromX, closeTo(52.52, 0.01));
    expect(rest.toX, 0);
    expect(rest.toW, closeTo(152, 1e-9));

    final step = LineMotion.dayStep(from, to);
    expect(step, isNotNull);
    expect(step!.shift, -from.pxPerDay);
    expect(step.shift, closeTo(-6, 1e-9));
    // Mid-step nothing jumps: at the start every day of the new line sits
    // where the same calendar day was; at the end, where it now belongs.
    final fifteenNew = to.xOfDay(5);
    expect(
      fifteenNew + step.offset(fifteenNew, 0),
      closeTo(from.xOfDay(6), 1e-9),
    );
    expect(step.offset(fifteenNew, LineMotion.dayStepMs), closeTo(0, 1e-9));
    expect(step.offset(to.xOfDay(20), 0), closeTo(0, 1e-9));

    // Not a one-day step: no day motion.
    expect(LineMotion.dayStep(from, _geo([..._homeSpent, ('d', 1)])), isNull);
    expect(
      LineMotion.dayStep(
        from,
        _geo(const [], today: DateTime(2026, 12, 11), days: 19),
      ),
      isNull,
    );
  });

  test('update_timing: pieces 200 ms on lineOut, notches 160 ms', () {
    final from = _geo(_homeSpent);
    final to = _geo([..._homeSpent, ('dinner', 250)]);
    final t = LineTransition.between(LineMotion.marksOf(from), to);
    expect(t.length, LineMotion.move);
    expect(LineMotion.move, const Duration(milliseconds: 200));
    expect(LineMotion.words, const Duration(milliseconds: 160));

    final half = t.frameAt(100);
    expect(
      _piece(half, 'dinner').w,
      closeTo(43.77 * AppMotion.lineOut.transform(0.5), 0.01),
    );
    expect(_piece(half, 'dinner').x, closeTo(52.52, 0.01));
    expect(
      half.rest!.x,
      closeTo(52.52 + 43.77 * AppMotion.lineOut.transform(0.5), 0.01),
    );
    expect(
      _piece(t.frameAt(80), 'dinner').notchOpacity,
      closeTo(AppMotion.lineOut.transform(0.5), 1e-6),
    );
    final end = t.frameAt(200);
    expect(_piece(end, 'dinner').w, closeTo(43.77, 0.01));
    expect(end.rest!.x, closeTo(96.29, 0.01));
    expect(end, LineFrame.of(to));
  });

  testWidgets('update_timing: words cross-fade over 160 ms, pieces 200 ms', (
    tester,
  ) async {
    await _pumpBlock(tester, entity: _entity(), expenses: _home);
    await tester.pumpAndSettle();
    final before = _painter(tester).debugFrame;
    expect(before.rest!.x, closeTo(52.52, 0.01));

    await _pumpBlock(
      tester,
      entity: _entity(period: 6250, today: 550),
      expenses: [..._home, _dinner],
      first: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final mid = _painter(tester).debugFrame;
    expect(
      _piece(mid, 'dinner').w,
      closeTo(43.77 * AppMotion.lineOut.transform(0.5), 0.05),
    );
    // Both words are on screen mid cross-fade; only the new is spoken.
    expect(find.textContaining('₹568.18', findRichText: true), findsOneWidget);
    expect(find.textContaining('₹318.18', findRichText: true), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('^₹568.18 left today')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('^₹318.18 left today')),
      findsOneWidget,
    );
    handle.dispose();

    // At 160 ms the old copy has faded out; it leaves the tree on the
    // frame after.
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(find.textContaining('₹568.18', findRichText: true), findsNothing);
    await tester.pump(const Duration(milliseconds: 40));
    expect(
      _piece(_painter(tester).debugFrame, 'dinner').w,
      closeTo(43.77, 0.05),
    );
    expect(_painter(tester).playback!.running, isFalse);
  });

  testWidgets('reduced_motion_jumps: one pump reaches the end state', (
    tester,
  ) async {
    await _pumpBlock(tester, entity: _entity(), expenses: _home, reduced: true);
    await tester.pumpAndSettle();
    await _pumpBlock(
      tester,
      entity: _entity(period: 6250, today: 550),
      expenses: [..._home, _dinner],
      reduced: true,
      first: false,
    );
    await tester.pump();
    final f = _painter(tester).debugFrame;
    expect(_piece(f, 'dinner').w, closeTo(43.77, 0.01));
    expect(f.rest!.x, closeTo(96.29, 0.01));
    expect(f, LineFrame.of(_painter(tester).geometry));
    expect(find.textContaining('₹568.18', findRichText: true), findsNothing);
    expect(find.textContaining('₹318.18', findRichText: true), findsOneWidget);
    expect(_painter(tester).playback!.running, isFalse);
  });

  testWidgets('interruptible: a second save retargets without a jump', (
    tester,
  ) async {
    await _pumpBlock(tester, entity: _entity(), expenses: _home);
    await tester.pumpAndSettle();
    await _pumpBlock(
      tester,
      entity: _entity(period: 6250, today: 550),
      expenses: [..._home, _dinner],
      first: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final at50 = _painter(tester).debugFrame;

    await _pumpBlock(
      tester,
      entity: _entity(period: 6350, today: 650),
      expenses: [..._home, _dinner, _tea],
      first: false,
    );
    await tester.pump();
    final retargeted = _painter(tester).debugFrame;
    // The new transition starts where the old one was.
    expect(
      _piece(retargeted, 'dinner').w,
      closeTo(_piece(at50, 'dinner').w, 0.5),
    );
    expect(retargeted.rest!.x, closeTo(at50.rest!.x, 0.5));

    await tester.pumpAndSettle();
    final end = _painter(tester).debugFrame;
    final g = _painter(tester).geometry;
    expect(end, LineFrame.of(g));
    expect(end.pieces.map((p) => p.key), [
      'chai',
      'auto',
      'lunch',
      'dinner',
      'tea',
    ]);
    expect(end.pieces.every((p) => p.opacity == 1), isTrue);
  });

  testWidgets('a motion frame repaints the row alone, not what is beside it', (
    tester,
  ) async {
    await _pumpBlock(
      tester,
      entity: _entity(),
      expenses: _home,
      withSibling: true,
    );
    await tester.pumpAndSettle();
    await _pumpBlock(
      tester,
      entity: _entity(period: 6250, today: 550),
      expenses: [..._home, _dinner],
      first: false,
      withSibling: true,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    // Frames while the pieces move (20 → 140 ms, before the words'
    // old copy leaves the tree at 160 ms, a one-off structural change).
    _CountingPainter.paints = 0;
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(_painter(tester).playback!.running, isTrue);
    expect(_CountingPainter.paints, 0);
  });

  test('digit_roll: changed digits roll rightmost first, 20 ms apart', () {
    final plan = LineMotion.rollPlan('₹868.18', '₹895.23');
    expect(plan, isNotNull);
    // ₹868.18 → ₹895.23: 6→9, 8→5, 1→2, 8→3.
    expect([for (final r in plan!) r.index], [6, 5, 3, 2]);
    expect([for (final r in plan) r.delayMs], [0, 20, 40, 60]);
    expect(
      [for (final r in plan) (r.from, r.to)],
      [('8', '3'), ('1', '2'), ('8', '5'), ('6', '9')],
    );
    expect(LineMotion.rollDigit, const Duration(milliseconds: 220));
    expect(LineMotion.rollLength(plan), const Duration(milliseconds: 280));

    // Skipped when the digit count changes, or nothing changed.
    // Every digit changing still finishes within 300 ms.
    final all = LineMotion.rollPlan('₹1,868.18', '₹2,979.29')!;
    expect(all, hasLength(6));
    expect(LineMotion.rollLength(all), const Duration(milliseconds: 300));
    expect(LineMotion.rollPlan('₹999.99', '₹1,000.00'), isNull);
    expect(LineMotion.rollPlan('₹99.99', '₹100.00'), isNull);
    expect(LineMotion.rollPlan('₹868.18', '₹868.18'), isNull);
  });

  testWidgets('digit_roll: the figure rolls at midnight, said once', (
    tester,
  ) async {
    await _pumpBlock(tester, entity: _entity(), expenses: _home);
    await tester.pumpAndSettle();
    await _pumpBlock(
      tester,
      entity: _entity(period: 6000, today: 0, day: DateTime(2026, 12, 10)),
      expenses: const [],
      first: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-roll both digits of a column are drawn; the figure is spoken once.
    expect(find.byKey(const Key('figureRollDigit')), findsNWidgets(4));
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('₹895.23 today'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('868.18 today')), findsNothing);
    handle.dispose();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('figureRollDigit')), findsNothing);
    // The figure, and the bracket's "₹895.23 left today".
    expect(find.textContaining('895', findRichText: true), findsNWidgets(2));
  });

  testWidgets('midnight: the platform refills and the days step together', (
    tester,
  ) async {
    await _pumpBlock(tester, entity: _entity(), expenses: _home);
    await tester.pumpAndSettle();
    final old = _painter(tester).geometry;
    await _pumpBlock(
      tester,
      entity: _entity(period: 6000, today: 0, day: DateTime(2026, 12, 10)),
      expenses: const [],
      first: false,
    );
    await tester.pump();
    final p = _painter(tester);
    final step = p.playback!.step!;
    expect(step.shift, closeTo(-old.pxPerDay, 1e-9));
    expect(LineMotion.dayStepMs, 280);
    // The platform's marks step out and back: peak at 45 % of the
    // (eased) step.
    await tester.pump(const Duration(milliseconds: 140));
    expect(_painter(tester).debugFrame.platformShift, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 140));
    final end = _painter(tester).debugFrame;
    expect(end.platformShift, 0);
    expect(end.rest!.x, 0);
    expect(end.rest!.w, closeTo(152, 1e-9));
    expect(end.pieces, isEmpty);
  });

  testWidgets('a save during the midnight step keeps the step going', (
    tester,
  ) async {
    await _pumpBlock(tester, entity: _entity(), expenses: _home);
    await tester.pumpAndSettle();
    final day10 = DateTime(2026, 12, 10);
    await _pumpBlock(
      tester,
      entity: _entity(period: 6000, today: 0, day: day10),
      expenses: const [],
      first: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final g = _painter(tester).geometry;
    final x = g.xOfDay(5);
    final before = _painter(tester).playback!.dayOffset(x);
    expect(before, isNot(0));

    // Breakfast is saved 100 ms into the step.
    final breakfast = TodayExpense(
      expense: homeExpense('breakfast', 'Breakfast', 80, 0, 1),
    );
    await _pumpBlock(
      tester,
      entity: _entity(period: 6080, today: 80, day: day10),
      expenses: [breakfast],
      first: false,
    );
    await tester.pump();
    final p = _painter(tester).playback!;
    expect(p.step, isNotNull);
    expect(p.stepMs, closeTo(100, 1));
    expect(p.dayOffset(x), closeTo(before, 0.01));
    // It ends when the step would have: 280 ms after midnight's change.
    await tester.pump(const Duration(milliseconds: 180));
    expect(_painter(tester).playback!.dayOffset(x), closeTo(0, 1e-9));
    await tester.pump(const Duration(milliseconds: 30));
    expect(_painter(tester).playback!.running, isFalse);
  });

  test('the stops of the day that becomes today fade with its tick', () {
    final stops = [
      LineStop(
        day: DateTime(2026, 12, 10),
        kind: LineStopKind.bill,
        title: 'Rent',
        amount: 500,
        id: 'rent',
      ),
      ...homeStops(HomeScenario.home),
    ];
    LineGeometry at(DateTime today, int days) => LineGeometry(
      rowWidth: 320,
      safe: 868.18,
      spentInOrder: const [],
      daysAfterToday: days,
      stops: stops,
      today: today,
    );
    final step = LineMotion.dayStep(
      at(homeToday, 21),
      at(DateTime(2026, 12, 10), 20),
    )!;
    expect(step.slipping!.stops.single.id, 'rent');
    expect(DayStep.slippingTickOpacity(0), 1);
    expect(DayStep.slippingTickOpacity(80), 1);
    expect(DayStep.slippingTickOpacity(180), inExclusiveRange(0, 1));
    expect(DayStep.slippingTickOpacity(280), 0);
  });

  testWidgets('after the midnight step, stop targets are where they are '
      'drawn for screen readers too', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpBlock(tester, entity: _entity(), expenses: _home);
    await tester.pumpAndSettle();
    await _pumpBlock(
      tester,
      entity: _entity(period: 6000, today: 0, day: DateTime(2026, 12, 10)),
      expenses: const [],
      first: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
    final target = find.byKey(LineRow.stopKey(DateTime(2026, 12, 15)));
    // The node's rect in logical px: up through every parent's transform,
    // the root's device pixel ratio taken back out.
    final node = tester.getSemantics(target);
    var rect = node.rect;
    for (SemanticsNode? n = node; n != null; n = n.parent) {
      final t = n.transform;
      if (t != null) rect = MatrixUtils.transformRect(t, rect);
    }
    final dpr = tester.view.devicePixelRatio;
    rect = Rect.fromLTRB(
      rect.left / dpr,
      rect.top / dpr,
      rect.right / dpr,
      rect.bottom / dpr,
    );
    final drawn = tester.getRect(target);
    expect(rect.left, closeTo(drawn.left, 0.5));
    expect(rect.top, closeTo(drawn.top, 0.5));
    expect(rect.width, closeTo(drawn.width, 0.5));
    handle.dispose();
  });

  testWidgets('day close: the ring fills and the words say it closed', (
    tester,
  ) async {
    final e = _entity();
    await _pumpBlock(tester, entity: e, expenses: _home);
    await tester.pumpAndSettle();
    await _pumpBlock(
      tester,
      entity: e,
      expenses: _home,
      first: false,
      closing: true,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_painter(tester).playback!.closedFill, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(_painter(tester).playback!.closedFill, 1);
    expect(
      find.textContaining('Closed ₹568.18 under', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('left today', findRichText: true), findsNothing);
  });
}
