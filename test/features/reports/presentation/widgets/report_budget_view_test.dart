import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/core/widgets/app_track.dart';
import 'package:monivo/features/reports/presentation/bloc/reports_event.dart';
import 'package:monivo/features/reports/presentation/widgets/category_ranking.dart';
import 'package:monivo/features/reports/presentation/widgets/daily_columns_chart.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/reports/domain/entities/daily_spending_point.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_table.dart';
import 'package:monivo/features/reports/presentation/widgets/report_budget_view.dart';
import 'package:monivo/features/reports/presentation/widgets/report_cycle.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';

import '../../../../goldens/golden_harness.dart';
import '../reports_demo_fixture.dart';
import '../two_budgets_harness.dart';

const _ms = Duration(milliseconds: 1);

/// Choosing the other budget on a page that shows both: the lines trade
/// places, the figures move, and the page itself never fades.
void main() {
  // The real type: the test font's boxes don't fit at 200 % text.
  setUpAll(loadAppFonts);

  final november = find.byKey(const ValueKey('reportCycle_november'));
  final december = find.byKey(const ValueKey('reportCycle_december'));
  final sliding = find.byKey(ReportCycleChips.slidingKey);

  DayCompareView lines(WidgetTester tester) =>
      tester
              .widget<CustomPaint>(
                find.descendant(
                  of: find.byKey(DayCompareChart.linesKey),
                  matching: find.byType(CustomPaint),
                  matchRoot: true,
                ),
              )
              .painter!
          as DayCompareView;

  /// Taps [chip] and lets the report land; the move is at its first frame.
  Future<void> pick(WidgetTester tester, Finder chip) async {
    await tester.tap(chip);
    await tester.pump();
    await tester.pump();
  }

  void expectAtRest(
    WidgetTester tester, {
    required String front,
    required String behind,
  }) {
    final view = lines(tester);
    expect(view.frontOf(front), (1.0, 1.0));
    expect(view.greyOf(front), 0);
    expect(view.frontOf(behind).$2, 0);
    expect(view.greyOf(behind), 1);
    expect(find.byKey(DayCompareChart.nameKey(behind)), findsOneWidget);
    expect(find.byKey(DayCompareChart.nameKey(front)), findsNothing);
  }

  testWidgets('opens with the budget before in grey, its name beside it', (
    tester,
  ) async {
    await TwoBudgets().open(tester);
    expect(find.byType(ReportBudgetView), findsOneWidget);
    expectAtRest(tester, front: 'december', behind: 'november');
    expect(lines(tester).amounts, [
      for (final (_, _, target) in ReportsDemo.table) closeTo(target, 0.001),
    ]);
  });

  testWidgets('choosing the other: its line draws itself in front while the '
      'first steps back to grey, both on the chart throughout', (tester) async {
    await TwoBudgets().open(tester);
    final page = tester.state(find.byType(ReportBudgetView));
    await pick(tester, november);

    var reached = 0.0;
    for (var t = 0; t < 400; t += 20) {
      final view = lines(tester);
      final (reach, _) = view.frontOf('november');
      expect(reach, greaterThanOrEqualTo(reached));
      reached = reach;
      for (final id in ['november', 'december']) {
        expect(
          view.greyOf(id) + view.frontOf(id).$2,
          greaterThan(0.4),
          reason: '$id at $t ms',
        );
      }
      await tester.pump(_ms * 20);
    }
    await tester.pumpAndSettle();
    expectAtRest(tester, front: 'november', behind: 'december');
    expect(lines(tester).amounts.length, 30);
    expect(
      identical(tester.state(find.byType(ReportBudgetView)), page),
      isTrue,
      reason: 'the page stays in place',
    );
    expect(find.text('Spent ₹26,760'), findsOneWidget);
    expect(find.text('Spent ₹6,000'), findsNothing);
    expect(find.text('See all 30 days'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing takes longer than the chart: at rest in 400 ms', (
    tester,
  ) async {
    await TwoBudgets().open(tester);
    await pick(tester, november);
    await tester.pump(_ms * 400);
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('going back mid-way turns the lines round from where they are', (
    tester,
  ) async {
    await TwoBudgets().open(tester);
    await pick(tester, november);
    await tester.pump(_ms * 100);
    final (before, _) = lines(tester).frontOf('november');
    expect(before, inExclusiveRange(0, 1));

    await pick(tester, december);
    final (after, _) = lines(tester).frontOf('november');
    expect(after, closeTo(before, 0.2));
    await tester.pumpAndSettle();
    expectAtRest(tester, front: 'december', behind: 'november');
    expect(find.text('Spent ₹6,000'), findsOneWidget);
    expect(find.text('Spent ₹26,760'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving mid-way disposes cleanly', (tester) async {
    await TwoBudgets().open(tester);
    await pick(tester, november);
    await tester.pump(_ms * 90);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(_ms * 500);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion: the other budget is there at once', (
    tester,
  ) async {
    await TwoBudgets().open(tester, reduced: true);
    await pick(tester, november);
    expect(sliding, findsNothing);
    expectAtRest(tester, front: 'november', behind: 'december');
    expect(find.text('Spent ₹26,760'), findsOneWidget);
    expect(find.text('Spent ₹6,000'), findsNothing);
  });

  testWidgets('without a budget to set it beside the page is as before', (
    tester,
  ) async {
    final page = TwoBudgets()..unreadable.add('november');
    await page.open(tester);
    expect(find.byType(ReportBudgetView), findsNothing);
    expect(find.byType(DayCompareChart), findsNothing);
    expect(find.byType(DayByDay), findsOneWidget);
    expect(find.byType(ReportRunningSummary), findsOneWidget);
  });

  testWidgets('without readable days the page keeps its layout through a '
      'refresh', (tester) async {
    final page = TwoBudgets()..unreadable.add('november');
    final reports = await page.open(tester);
    final chart = tester.element(find.byType(DayByDay));
    for (var i = 0; i < 2; i++) {
      final held = page.holdDays['november'] = Completer<void>();
      reports.add(const ReportsRefresh());
      for (var f = 0; f < 5; f++) {
        await tester.pump();
        expect(find.byType(ReportBudgetView), findsNothing);
      }
      held.complete();
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(DayByDay)), same(chart));
    }
  });

  testWidgets('category bars move from the old share to the new', (
    tester,
  ) async {
    await TwoBudgets().open(tester);
    double share() => tester
        .widget<AppTrack>(
          find.descendant(
            of: find.byKey(const ValueKey('rank_food')),
            matching: find.byType(AppTrack),
          ),
        )
        .value;
    final row = tester.element(find.byKey(const ValueKey('rank_food')));
    expect(share(), closeTo(1220 / 1930, 1e-9));
    await pick(tester, november);
    await tester.pumpAndSettle();
    expect(share(), closeTo(5870 / 7420, 1e-9));
    // The same row all along, so its bar had an old value to move from.
    expect(tester.element(find.byKey(const ValueKey('rank_food'))), same(row));
  });

  testWidgets('in every palette the grey line is the quiet track tone, 3:1 '
      'on the card and quieter than the chosen line; its name reads as text', (
    tester,
  ) async {
    DayLine line(String id, List<DayTarget> days) => DayLine(
      id: id,
      name: id,
      days: DayByDay.figuresOf(days, today: null, currency: 'INR'),
    );
    for (final palette in ColorPalette.values) {
      for (final brightness in Brightness.values) {
        final theme = brightness == Brightness.light
            ? AppTheme.buildLightTheme(palette)
            : AppTheme.buildDarkTheme(palette);
        final where = '${palette.name}/${brightness.name}';
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(where),
            theme: theme,
            home: Scaffold(
              body: DayCompareChart(
                shown: line('december', ReportsDemo.days()),
                behind: line('november', ReportsDemo.novemberTargets()),
                dayCount: 30,
                currency: 'INR',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final card = theme.cardTheme.color!;
        final (grey, chosen) = lines(tester).lineColors;
        expect(grey, theme.extension<LineTokens>()!.track, reason: where);
        final contrast = Contrast.ratio(grey, card);
        expect(contrast, greaterThanOrEqualTo(Contrast.large), reason: where);
        expect(
          Contrast.ratio(chosen, card),
          greaterThan(contrast * 1.5),
          reason: where,
        );
        final name = tester.widget<Text>(
          find.descendant(
            of: find.byKey(DayCompareChart.nameKey('november')),
            matching: find.byType(Text),
          ),
        );
        expect(
          Contrast.ratio(name.style!.color!, card),
          greaterThanOrEqualTo(Contrast.text),
          reason: where,
        );
      }
    }
  });

  testWidgets('what changed is said for the same days of November', (
    tester,
  ) async {
    await TwoBudgets().open(tester);
    // ₹6,000 against ₹6,780 in 1 – 9 Nov, not November's ₹26,760.
    expect(find.textContaining('₹780 less than 1'), findsOneWidget);
  });

  group('the selector', () {
    testWidgets('the fill slides to the one tapped; it is checked at once', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final page = TwoBudgets();
      await page.open(tester);
      expect(sliding, findsNothing);
      await tester.tap(november);
      await tester.pump();
      expect(sliding, findsOneWidget);
      expect(
        tester.getSemantics(november),
        containsSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );
      expect(
        tester.getSemantics(december),
        containsSemantics(isChecked: false),
      );

      Rect fill() {
        final clip = tester.widget<ClipRRect>(
          find.descendant(of: sliding, matching: find.byType(ClipRRect)),
        );
        return clip.clipper!.getClip(tester.getSize(sliding)).outerRect;
      }

      final start = fill().left;
      await tester.pump(_ms * 60);
      final middle = fill().left;
      expect(middle, lessThan(start));
      expect(middle, greaterThan(0));
      await tester.pumpAndSettle();
      expect(sliding, findsNothing);
      semantics.dispose();
    });

    testWidgets('stacked at large text, and right to left', (tester) async {
      await TwoBudgets().open(
        tester,
        size: const Size(360, 5200),
        textScale: 2,
        locale: const Locale('ar'),
      );
      await tester.tap(november);
      await tester.pump(_ms * 60);
      await tester.pump(_ms * 60);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(lines(tester).frontOf('november'), (1.0, 1.0));
      expect(lines(tester).greyOf('december'), 1);
      // Too large for the plot: the grey line is named in the key.
      expect(find.byKey(DayCompareChart.nameKey('december')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('screen readers hear the new report once, and which line is '
      'the grey one', (tester) async {
    final semantics = tester.ensureSemantics();
    await TwoBudgets().open(tester);
    expect(
      find.bySemanticsLabel(RegExp('November is the grey line behind it')),
      findsOneWidget,
    );
    await pick(tester, november);
    await tester.pump(_ms * 30);
    // Mid-move: only the new copy is said.
    expect(
      find.bySemanticsLabel(
        RegExp('December so far is the grey line behind it'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('November is the grey line')),
      findsNothing,
    );
    expect(find.bySemanticsLabel(RegExp('spent of.*so far')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('November closed')), findsOneWidget);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  group('lists', () {
    testWidgets('"Show all days" folds away as the other days unfold', (
      tester,
    ) async {
      await TwoBudgets().open(tester);
      final first = find.byKey(const ValueKey('dayRow_2026-12-01'));
      final table = find.byType(DayByDayTable);
      expect(first, findsNothing);
      final closed = tester.getSize(table).height;
      await tester.tap(find.byKey(DayByDayTable.showAllKey));
      await tester.pump();
      await tester.pump(_ms * 60);
      final part = tester.getSize(table).height;
      await tester.pumpAndSettle();
      final open = tester.getSize(table).height;
      expect(part, inExclusiveRange(closed, open));
      expect(first, findsOneWidget);
      expect(find.byKey(DayByDayTable.showAllKey), findsNothing);
    });

    testWidgets('"Show all categories" unfolds and folds, and turns round '
        'mid-way', (tester) async {
      await TwoBudgets().open(tester);
      final list = find.byType(CategoryRanking);
      final last = find.byKey(const ValueKey('rank_health'));
      final all = find.text('Show all 7 categories');
      final closed = tester.getSize(list).height;
      expect(last, findsNothing);
      await tester.tap(all);
      await tester.pumpAndSettle();
      final open = tester.getSize(list).height;
      expect(last, findsOneWidget);
      expect(open, greaterThan(closed));

      await tester.tap(find.text('Show the top 5'));
      await tester.pump();
      await tester.pump(_ms * 60);
      final part = tester.getSize(list).height;
      expect(part, inExclusiveRange(closed, open));
      await tester.tap(all);
      await tester.pump();
      expect(tester.getSize(list).height, closeTo(part, 1));
      await tester.pumpAndSettle();
      expect(tester.getSize(list).height, open);
      await tester.tap(find.text('Show the top 5'));
      await tester.pumpAndSettle();
      expect(tester.getSize(list).height, closed);
      expect(last, findsNothing);
    });

    testWidgets('with reduced motion both change at once', (tester) async {
      await TwoBudgets().open(tester, reduced: true);
      await tester.tap(find.byKey(DayByDayTable.showAllKey));
      await tester.pump();
      expect(find.byKey(DayByDayTable.showAllKey), findsNothing);
      final list = find.byType(CategoryRanking);
      await tester.tap(find.text('Show all 7 categories'));
      await tester.pump();
      final open = tester.getSize(list).height;
      await tester.pump(_ms * 300);
      expect(tester.getSize(list).height, open);
    });
  });

  testWidgets('daily columns rise under a clip; the labels under and beside '
      'them never stretch', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DailyColumnsChart(
            points: [
              for (var i = 1; i <= 7; i++)
                DailySpendingPoint(
                  date: DateTime(2026, 11, i),
                  amount: 100.0 * i,
                ),
            ],
            average: 400,
            currency: 'INR',
          ),
        ),
      ),
    );
    await tester.pump(_ms * 60);
    final clip = find.descendant(
      of: find.byType(DailyColumnsChart),
      matching: find.byType(ClipPath),
    );
    final size = tester.getSize(clip);
    Path path() => tester.widget<ClipPath>(clip).clipper!.getClip(size);
    final top = Offset(size.width / 2, 4);
    final dayLabel = Offset(size.width / 2, size.height - 8);
    const amountLabel = Offset(10, 20);
    expect(path().contains(top), isFalse);
    expect(path().contains(dayLabel), isTrue);
    expect(path().contains(amountLabel), isTrue);
    // No scale anywhere above a label.
    final label = tester.renderObject<RenderBox>(
      find.descendant(of: clip, matching: find.byType(Text)).first,
    );
    expect(label.getTransformTo(null).getMaxScaleOnAxis(), 1);
    await tester.pumpAndSettle();
    expect(path().contains(top), isTrue);
  });
}
