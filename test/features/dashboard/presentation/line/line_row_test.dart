import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';
import 'package:monivo/features/dashboard/presentation/line/line_geometry.dart';
import 'package:monivo/features/dashboard/presentation/line/line_labels.dart';
import 'package:monivo/features/dashboard/presentation/line/line_row.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/dashboard/presentation/line/platform_painter.dart';
import 'package:monivo/features/dashboard/presentation/line/share_strip.dart';

import '../../../../goldens/golden_harness.dart';
import '../widgets/home_spec_fixtures.dart';
import 'home_harness.dart';

/// Three bills on adjacent days: their groups cannot sit side by side.
final _adjacent = [
  for (final d in [14, 15, 16])
    LineStop(
      day: DateTime(2026, 12, d),
      kind: LineStopKind.bill,
      title: 'Bill $d',
      amount: 500,
      id: 'b$d',
    ),
  LineStop(day: homeEnd, kind: LineStopKind.end, title: ''),
];

Future<List<StopMark>> _pumpRow(
  WidgetTester tester,
  HomeScenario scenario, {
  List<LineStop>? stops,
  double textScale = 1,
}) async {
  await loadAppFonts();
  final SafeToSpendEntity e = homeEntity(scenario);
  final expenses = homeTodayExpenses(scenario);
  final g = LineGeometry(
    rowWidth: 320,
    safe: e.dailySafeToSpend,
    spentInOrder: [for (final t in expenses) (t.expense.id, t.expense.amount)],
    daysAfterToday: e.remainingDays - 1,
    stops: stops ?? homeStops(scenario),
    today: e.today,
    shareOverspend: e.overTodayPerRemainingDay != null,
  );
  final copy = LineCopy.of(
    e,
    g,
    currencyCode: 'INR',
    expenses: [
      for (final t in expenses)
        (id: t.expense.id, title: t.expense.note!, amount: t.expense.amount),
    ],
  );
  final opened = <StopMark>[];
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: LineRow(geometry: g, copy: copy, onStops: opened.add),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

void _expectDisjoint(WidgetTester tester) {
  final rects = [
    for (final e in lineStops().evaluate())
      tester.getRect(find.byWidget(e.widget)),
  ];
  expect(rects, isNotEmpty);
  for (var i = 0; i < rects.length; i++) {
    for (var j = i + 1; j < rects.length; j++) {
      expect(
        rects[i].overlaps(rects[j]),
        isFalse,
        reason: 'stop targets $i ${rects[i]} and $j ${rects[j]} overlap',
      );
    }
  }
}

void main() {
  testWidgets('labels sit on the row at normal text (spec §2.4)', (
    tester,
  ) async {
    await _pumpRow(tester, HomeScenario.home);
    expect(find.byKey(const Key('lineStopList')), findsNothing);
    expect(find.text('Netflix ₹649'), findsOneWidget);
    expect(find.text('21 Dec, not set aside'), findsOneWidget);
    expect(find.text('30 Dec'), findsOneWidget);
    expect(find.text('15 Dec'), findsOneWidget);
    expect(find.text('Electricity'), findsOneWidget);
    expect(find.text('Ravi’s tab'), findsOneWidget);
    expect(find.text('Then 21 days'), findsOneWidget);
    expect(lineStops(), findsNWidgets(3));
  });

  testWidgets('each stop button reads its sentence (spec §2.5)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpRow(tester, HomeScenario.home);
    expect(
      tester.getSemantics(find.byKey(const Key('lineStop_2026-12-21'))),
      containsSemantics(
        label: '21 December: Netflix ₹649, not set aside. Open details',
        isButton: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('lineStop_2026-12-30'))),
      containsSemantics(label: '30 December, end of the period. Open details'),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('lineRow'))),
      containsSemantics(
        label:
            'Today’s ₹868.18 drawn to scale as the platform at the start of '
            'the line: spent ₹60, spent ₹120, spent ₹120. Then '
            '21 days to 30 December, one mark per day',
      ),
    );
    handle.dispose();
  });

  testWidgets('a stop button opens its mark', (tester) async {
    final opened = await _pumpRow(tester, HomeScenario.home);
    await tester.tap(find.byKey(const Key('lineStop_2026-12-21')));
    expect(opened.single.dayIndex, 12);
  });

  testWidgets('stop_targets_do_not_overlap', (tester) async {
    await _pumpRow(tester, HomeScenario.home);
    _expectDisjoint(tester);
    await _pumpRow(tester, HomeScenario.billsUnavailable);
    _expectDisjoint(tester);
    expect(lineStops(), findsNWidgets(2));
    await _pumpRow(tester, HomeScenario.home, stops: _adjacent);
    _expectDisjoint(tester);
  });

  testWidgets('every stop button is at least 48 × 48', (tester) async {
    for (final stops in [null, _adjacent]) {
      await _pumpRow(tester, HomeScenario.home, stops: stops);
      for (final e in lineStops().evaluate()) {
        final size = tester.getSize(find.byWidget(e.widget));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    }
  });

  testWidgets('labels_fall_back_to_stop_list_when_they_collide', (
    tester,
  ) async {
    final opened = await _pumpRow(tester, HomeScenario.home, stops: _adjacent);
    final list = find.byKey(const Key('lineStopList'));
    expect(list, findsOneWidget);
    expect(find.byType(AboveLabel), findsNothing);
    for (final d in [14, 15, 16]) {
      expect(
        find.descendant(
          of: list,
          matching: find.byKey(Key('lineStop_2026-12-$d')),
        ),
        findsOneWidget,
      );
    }
    await tester.tap(find.byKey(const Key('lineStop_2026-12-15')));
    expect(opened.single.dayIndex, 6);
  });

  testWidgets('at 200 % text the row lists its stops (spec §2.10)', (
    tester,
  ) async {
    await _pumpRow(tester, HomeScenario.billsUnavailable, textScale: 2);
    final list = find.byKey(const Key('lineStopList'));
    expect(list, findsOneWidget);
    expect(
      find.descendant(
        of: list,
        matching: find.text(
          'Bills unavailable Amount may be high',
          findRichText: true,
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Bills unavailable'), findsNothing);
    // Only "Then 21 days" above, and "15 Dec" at its stop.
    expect(find.text('Then 21 days'), findsOneWidget);
    expect(find.text('15 Dec'), findsOneWidget);
  });

  test('tiny overruns and strip pieces are drawn at least 2 dp wide', () {
    expect(SharePiecesPainter.drawn(0.004), PlatformPainter.minVisible);
    expect(SharePiecesPainter.drawn(10.99), 10.99);
  });

  // Fix round 1: "Bills unavailable" ends at x 267 (spec §2.4), and words
  // on the row keep a real gap.
  testWidgets('bills unavailable label sits at the spec position, clear of '
      'Then', (tester) async {
    await _pumpRow(tester, HomeScenario.billsUnavailable);
    final row = tester.getTopLeft(find.byType(LineRow)).dx;
    final label = tester.getRect(find.byType(BillsUnavailableLabel));
    expect(label.right - row, closeTo(267, 1));
    final then = tester.getRect(find.byType(ThenBlock));
    expect(label.left - then.right, greaterThanOrEqualTo(8));
  });
}
