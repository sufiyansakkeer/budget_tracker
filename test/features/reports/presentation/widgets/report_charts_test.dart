import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/reports/domain/entities/daily_spending_point.dart';
import 'package:monivo/features/reports/presentation/widgets/daily_columns_chart.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String usd(double v) => AppMoney.format(v, currency: 'USD');

  // Monday 5 Oct 2026 onwards.
  List<DailySpendingPoint> week(List<double> amounts) => [
    for (var i = 0; i < amounts.length; i++)
      DailySpendingPoint(date: DateTime(2026, 10, 5 + i), amount: amounts[i]),
  ];

  group('UX-049: the daily chart', () {
    testWidgets('a short column is tappable over the full chart height', (
      tester,
    ) async {
      await pump(
        tester,
        DailyColumnsChart(
          points: week([100, 0, 1, 0, 0, 0, 0]),
          average: 0,
          currency: 'USD',
        ),
      );
      // Wednesday's 1 is a sliver; tap high above it, in its column.
      final x = tester.getCenter(find.text('Wed')).dx;
      final top = tester.getTopLeft(find.byType(BarChart)).dy;
      await tester.tapAt(Offset(x, top + 12));
      await tester.pumpAndSettle();
      expect(find.text('Wed 7 Oct · ${usd(1)}'), findsOneWidget);
    });

    testWidgets('a screen reader can step through the days', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        DailyColumnsChart(
          points: week([100, 20, 0]),
          average: 40,
          currency: 'USD',
        ),
      );
      final chart = find.semantics.byLabel(RegExp('^Daily spending over 3'));
      tester.semantics.increase(chart);
      await tester.pumpAndSettle();
      expect(find.text('Mon 5 Oct · ${usd(100)}'), findsOneWidget);
      tester.semantics.increase(chart);
      await tester.pumpAndSettle();
      expect(find.text('Tue 6 Oct · ${usd(20)}'), findsOneWidget);
      tester.semantics.decrease(chart);
      await tester.pumpAndSettle();
      expect(find.text('Mon 5 Oct · ${usd(100)}'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('UX-091: another period starts with no day chosen', (
      tester,
    ) async {
      Widget chart(List<DailySpendingPoint> points) =>
          DailyColumnsChart(points: points, average: 0, currency: 'USD');
      await pump(tester, chart(week([100, 0, 1, 0, 0, 0, 0])));
      final x = tester.getCenter(find.text('Mon')).dx;
      final top = tester.getTopLeft(find.byType(BarChart)).dy;
      await tester.tapAt(Offset(x, top + 12));
      await tester.pumpAndSettle();
      expect(find.text('Mon 5 Oct · ${usd(100)}'), findsOneWidget);

      // The same days refreshed: the choice stays.
      await pump(tester, chart(week([120, 0, 1, 0, 0, 0, 0])));
      expect(find.text('Mon 5 Oct · ${usd(120)}'), findsOneWidget);

      // The week before, same length: nothing is chosen.
      await pump(
        tester,
        chart([
          for (var i = 0; i < 7; i++)
            DailySpendingPoint(
              date: DateTime(2026, 9, 28 + i),
              amount: i == 1 ? 50 : 10,
            ),
        ]),
      );
      expect(find.text('Mon 28 Sep · ${usd(10)}'), findsNothing);
      expect(find.textContaining('Highest Tue 29 Sep'), findsOneWidget);
    });

    testWidgets('day labels name the month where it changes (UX-052)', (
      tester,
    ) async {
      await pump(
        tester,
        DailyColumnsChart(
          points: [
            for (var i = 0; i < 16; i++)
              DailySpendingPoint(
                date: DateTime(2026, 9, 25 + i),
                amount: i + 1.0,
              ),
          ],
          average: 0,
          currency: 'USD',
        ),
      );
      expect(find.text('25 Sep'), findsOneWidget);
      expect(find.text('1 Oct'), findsOneWidget);
    });
  });

  group('R-05: the daily columns', () {
    for (final (name, theme) in [
      ('light', AppTheme.lightTheme),
      ('dark', AppTheme.darkTheme),
    ]) {
      testWidgets('spent is drawn in the line colour, at 3:1 ($name)', (
        tester,
      ) async {
        await pump(
          tester,
          DailyColumnsChart(
            points: week([10, 20, 30]),
            average: 0,
            currency: 'USD',
          ),
          theme: theme,
        );
        final spent = theme.extension<LineTokens>()!.spent;
        final bg = theme.scaffoldBackgroundColor;
        final chart = tester.widget<BarChart>(find.byType(BarChart));
        for (final g in chart.data.barGroups) {
          final c = g.barRods.single.color!;
          expect(c, spent);
          expect(
            Contrast.ratio(Color.alphaBlend(c, bg), bg),
            greaterThanOrEqualTo(3),
          );
        }
      });
    }

    testWidgets('columns grow with scaleY, not a height tween', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DailyColumnsChart(
              points: week([10, 20, 30]),
              average: 0,
              currency: 'USD',
            ),
          ),
        ),
      );
      final chart = tester.widget<BarChart>(find.byType(BarChart));
      // The rods sit at their full value from the first frame.
      expect(chart.duration, Duration.zero);
      expect(
        chart.data.barGroups.map((g) => g.barRods.single.toY),
        [10, 20, 30],
      );
      await tester.pumpAndSettle();
    });
  });
}
