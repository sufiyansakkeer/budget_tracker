import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/money_shape.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/day_figures.dart';
import 'package:monivo/features/reports/presentation/widgets/mini_platform.dart';

import '../reports_demo_fixture.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    List<DayTarget>? days,
    DateTime? today,
    double width = 360,
    double textScale = 1,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = Size(width, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 2400),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: DayByDay(
                days: days ?? ReportsDemo.days(),
                today: today ?? ReportsDemo.today,
                currency: 'INR',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('chart_semantics_verbatim (spec §3.4)', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(
      find.bySemanticsLabel(
        "Spent each day against that day's Safe Spending. Over on 1 and 3 "
        'December, under on the other finished days; today in progress. The '
        'table below lists every value.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        "Day by day: spent, that day's amount and the result",
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the key names Under and Over; labels in the plot name the '
      'line and today', (tester) async {
    await pump(tester);
    expect(find.text('Under'), findsOneWidget);
    expect(find.text('Over'), findsOneWidget);
    // The line and today are labelled where they are drawn, not in the key.
    expect(find.text('That day’s Safe Spending'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('dayByDayTargetLabel')),
        matching: find.text('That day’s amount'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('dayByDayTodayLabel')),
        matching: find.text('Today, so far'),
      ),
      findsOneWidget,
    );
    // Under and over are drawn as the money shapes.
    final kinds = tester
        .widgetList<MoneyShape>(find.byType(MoneyShape))
        .map((s) => s.kind);
    expect(kinds, containsAll([MoneyShapeKind.spent, MoneyShapeKind.over]));
  });

  testWidgets('at 200% text the full key comes back and the plot labels go', (
    tester,
  ) async {
    await pump(tester, textScale: 2);
    expect(find.text('That day’s Safe Spending'), findsOneWidget);
    expect(find.text('Today, so far'), findsOneWidget);
    expect(find.byKey(const Key('dayByDayTargetLabel')), findsNothing);
    expect(find.byKey(const Key('dayByDayTodayLabel')), findsNothing);
  });

  testWidgets('the table has its own key: that day’s amount, then past it', (
    tester,
  ) async {
    await pump(tester);
    final key = find.byKey(const Key('dayByDayTableKey'));
    expect(key, findsOneWidget);
    expect(
      find.descendant(of: key, matching: find.text('That day’s amount')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: key, matching: find.text('Past it: over')),
      findsOneWidget,
    );
    // Above the table's header.
    expect(
      tester.getTopLeft(key).dy,
      lessThan(tester.getTopLeft(find.text('Day')).dy),
    );
  });

  testWidgets('the line draws once, then its labels fade in', (tester) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: DayByDay(
              days: ReportsDemo.days(),
              today: ReportsDemo.today,
              currency: 'INR',
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    double labels() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byKey(const Key('dayByDayTargetLabel')),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    // Mid-draw the labels wait; once drawn they fade in.
    expect(labels(), 0);
    await tester.pumpAndSettle();
    expect(labels(), 1);
  });

  testWidgets('table_rows_newest_first', (tester) async {
    await pump(tester);
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Spent of that day’s amount'), findsOneWidget);
    expect(find.text('Result'), findsOneWidget);

    expect(find.text('Wed 9'), findsOneWidget);
    expect(find.text('₹300 of ₹868.18'), findsOneWidget);
    expect(find.text('₹568.18 left'), findsOneWidget);
    expect(find.text('Tue 8'), findsOneWidget);
    expect(find.text('₹570 of ₹855.21'), findsOneWidget);
    expect(find.text('₹285.21 under'), findsOneWidget);
    expect(find.text('₹1,180 of ₹833.57'), findsOneWidget);
    expect(find.text('₹346.43 over'), findsOneWidget);

    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('Wed 9'), lessThan(y('Tue 8')));
    expect(y('Tue 8'), lessThan(y('Mon 7')));

    // R-08: the latest 7 days, then "Show all" opens the rest.
    expect(find.text('Thu 3'), findsOneWidget);
    expect(find.text('Wed 2'), findsNothing);
    expect(find.text('₹93.34 over'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('dayByDayShowAll')));
    await tester.tap(find.byKey(const ValueKey('dayByDayShowAll')));
    await tester.pumpAndSettle();
    expect(find.text('₹93.34 over'), findsOneWidget);
    expect(y('Wed 2'), lessThan(y('Tue 1')));
  });

  testWidgets('today over: its row says how much over (spec §4 over)', (
    tester,
  ) async {
    final days = ReportsDemo.days();
    days[8] = DayTarget(
      date: DateTime(2026, 12, 9),
      target: 868.18,
      spent: 1000,
      result: 868.18 - 1000,
    );
    await pump(tester, days: days);
    expect(find.text('₹1,000 of ₹868.18'), findsOneWidget);
    expect(find.text('₹131.82 over'), findsOneWidget);
  });

  test('mini_platform_over_clamps_at_28', () {
    // Under: spent to scale of that day's 64 dp, the rest tangerine.
    final under = MiniPlatformGeometry.of(spent: 300, target: 868.18);
    expect(under.spent, closeTo(300 * 64 / 868.18, 1e-9));
    expect(under.rest, closeTo(64 - 300 * 64 / 868.18, 1e-9));
    expect(under.over, 0);

    // Over: the whole 64 dp spent; the overrun at the same scale.
    final over = MiniPlatformGeometry.of(spent: 920, target: 826.66);
    expect(over.spent, 64);
    expect(over.rest, 0);
    expect(over.over, closeTo((920 - 826.66) * 64 / 826.66, 1e-9));

    // A big overrun stops at 28 dp.
    final big = MiniPlatformGeometry.of(spent: 1180, target: 833.57);
    expect(big.over, closeTo((1180 - 833.57) * 64 / 833.57, 1e-9));
    expect(big.over, lessThan(28));
    final huge = MiniPlatformGeometry.of(spent: 5000, target: 800);
    expect(huge.over, 28);

    // A day with no amount: anything spent is all overrun.
    final none = MiniPlatformGeometry.of(spent: 50, target: 0);
    expect(none.spent, 0);
    expect(none.over, 28);
    expect(MiniPlatformGeometry.overStart, 68);
    expect(MiniPlatformGeometry.width, 80);
    expect(MiniPlatformGeometry.height, 14);
  });

  testWidgets("today's stop is its own element, so it can move alone", (
    tester,
  ) async {
    await pump(tester);
    expect(find.byKey(DayByDay.todayKey), findsOneWidget);

    // A period that has ended has no today.
    await pump(tester, today: DateTime(2026, 12, 20));
    expect(find.byKey(DayByDay.todayKey), findsNothing);
    expect(find.text('Today, so far'), findsNothing);
  });

  testWidgets('the chart keeps the 320 × 188 shape, scaled to its width', (
    tester,
  ) async {
    await pump(tester);
    final size = tester.getSize(find.byKey(DayByDay.plotKey));
    expect(size.height / size.width, closeTo(188 / 320, 0.01));
  });

  test('the scale tops out at a round figure above the largest value', () {
    expect(DayByDayScale.niceMax(1180), 1200);
    expect(DayByDayScale.niceMax(868.18), 1000);
    expect(DayByDayScale.niceMax(20000), 20000);
    expect(DayByDayScale.niceMax(0), greaterThan(0));
    // y = 146 − v × 132 ÷ max at the reference size.
    expect(DayByDayScale.y(0, 1200), 146);
    expect(DayByDayScale.y(1200, 1200), 14);
    expect(DayByDayScale.y(600, 1200), 80);
  });

  // Fix round 1 (b): long budgets.
  List<DayTarget> month(int count, {double spent = 600, double top = 0}) => [
    for (var d = 1; d <= count; d++)
      DayTarget(
        date: DateTime(2026, 12, d),
        target: 800,
        spent: d == 2 ? top : (d.isEven ? spent + 400 : spent),
        result: 800 - spent,
      ),
  ];

  test('stops never overlap on a 30-day budget, and rings stay readable', () {
    // The chart's width inside its card on 320 and 360 dp phones.
    for (final width in [264.0, 304.0]) {
      final scale = width / DayByDayScale.width;
      final sizes = DayByDayScale.stops(count: 30, scale: scale);
      final spacing = DayByDayScale.gap(30) * scale;
      expect(sizes.reach * 2, lessThanOrEqualTo(spacing), reason: '$width');
      expect(sizes.overRing, greaterThanOrEqualTo(2));
      expect(sizes.todayRing, greaterThanOrEqualTo(2));
      expect(sizes.cross, greaterThan(0));
    }
  });

  test('up to 16 apart the stops keep the spec sizes', () {
    final nine = DayByDayScale.stops(count: 9, scale: 1);
    expect(nine.under, 6);
    expect(nine.underRing, 2);
    expect(nine.over, 7.5);
    expect(nine.overRing, 3);
    expect(nine.cross, 3);
    expect(nine.today, 6.5);
    expect(nine.todayRing, 2.5);
  });

  testWidgets('a 30-day budget draws at 320 dp', (tester) async {
    await pump(
      tester,
      days: month(30),
      today: DateTime(2026, 12, 30),
      width: 320,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Wed 30'), findsOneWidget);
  });

  // Fix round 1 (c): five-digit tops.
  test('a wide money label moves the days right, clear of the gridlines', () {
    final style = DayByDayScale.labelStyle(Colors.black);
    final widest = DayByDayScale.labelWidth('₹12,000', style);
    const scale = 264 / DayByDayScale.width;
    final start = DayByDayScale.plotStart(widestLabel: widest, scale: scale);
    // The gridlines begin 10 before the first day.
    expect(
      (start - 10) * scale,
      greaterThanOrEqualTo(widest + DayByDayScale.labelGap - 1e-9),
    );
    expect(start, greaterThan(DayByDayScale.x0));
    // A short label keeps the spec's x 62.
    expect(DayByDayScale.plotStart(widestLabel: 30, scale: 1), 62);
  });

  testWidgets('a ₹12,000 top at 320 dp keeps the chart\'s shape', (
    tester,
  ) async {
    await pump(
      tester,
      days: month(9, top: 11500),
      today: DateTime(2026, 12, 9),
      width: 320,
    );
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byKey(DayByDay.plotKey));
    expect(size.height / size.width, closeTo(188 / 320, 0.01));
  });

  // Fix round 1 (d): today's layer repaints alone.
  test('day figures compare by value', () {
    final a = DayFigures.of(
      ReportsDemo.days().first,
      currency: 'INR',
      isToday: false,
    );
    final b = DayFigures.of(
      ReportsDemo.days().first,
      currency: 'INR',
      isToday: false,
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a ==
          DayFigures.of(ReportsDemo.days()[1], currency: 'INR', isToday: false),
      isFalse,
    );
  });

  testWidgets("spending today repaints today's layer alone", (tester) async {
    (CustomPainter, CustomPainter) painters() {
      final paints = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byKey(DayByDay.plotKey),
              matching: find.byType(CustomPaint),
            ),
          )
          .toList();
      final today = paints.firstWhere((p) => p.key == DayByDay.todayKey);
      final base = paints.firstWhere((p) => p.key != DayByDay.todayKey);
      return (base.painter!, today.painter!);
    }

    await pump(tester);
    final (base0, today0) = painters();

    // The same figures, rebuilt: nothing repaints.
    await pump(tester);
    final (base1, today1) = painters();
    expect(identical(base1, base0), isFalse);
    expect(base1.shouldRepaint(base0), isFalse);
    expect(today1.shouldRepaint(today0), isFalse);

    // ₹200 more today (still under the ₹1,200 top): only today's layer.
    final days = ReportsDemo.days();
    days[8] = DayTarget(
      date: DateTime(2026, 12, 9),
      target: 868.18,
      spent: 500,
      result: 368.18,
    );
    await pump(tester, days: days);
    final (base2, today2) = painters();
    expect(base2.shouldRepaint(base1), isFalse);
    expect(today2.shouldRepaint(today1), isTrue);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()} dp with 200% text', (tester) async {
      await pump(tester, width: width, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('₹568.18 left'), findsOneWidget);
    });
  }

  testWidgets('dark theme draws without errors', (tester) async {
    await pump(tester, theme: AppTheme.darkTheme);
    expect(tester.takeException(), isNull);
  });
}
