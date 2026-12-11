import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/line/home_title_bar.dart';
import 'package:monivo/features/dashboard/presentation/line/line_list_row.dart';
import 'package:monivo/features/dashboard/presentation/line/period_line.dart';

import '../../../../goldens/golden_harness.dart';

/// Home's rows, period line and title at 200 % text on a 360 dp phone:
/// no word is split, and every part keeps its place.
void main() {
  Future<void> pumpAt200(
    WidgetTester tester,
    Widget child, {
    double scale = 2,
  }) async {
    await loadAppFonts();
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: app!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [child]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// How many lines [finder]'s text takes: boxes that overlap in height
  /// share a line (a bigger figure and smaller words beside it do).
  int lines(WidgetTester tester, Finder finder) {
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: paragraph.text.toPlainText().length,
      ),
    )..sort((a, b) => a.top.compareTo(b.top));
    var count = 0;
    double? bottom;
    for (final box in boxes) {
      if (bottom == null || box.top >= bottom - 1) {
        count++;
        bottom = box.bottom;
      } else if (box.bottom > bottom) {
        bottom = box.bottom;
      }
    }
    return count;
  }

  testWidgets('a Coming up row stacks: the title whole, then the amount and '
      'its state on one line, then the date kept whole', (tester) async {
    await pumpAt200(
      tester,
      LineListRow(
        semantics: 'Electricity',
        leading: const SizedBox.square(dimension: 12),
        title: 'Electricity',
        amount: '₹2,200',
        state: 'Set aside',
        sub: 'Tue 15 Dec, in 6 days',
        onTap: () {},
      ),
    );
    final title = find.text('Electricity');
    final money = find.text('₹2,200 · Set aside', findRichText: true);
    expect(lines(tester, title), 1);
    expect(money, findsOneWidget);
    expect(lines(tester, money), 1);
    expect(
      tester.getTopLeft(money).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
    );
    expect(tester.getTopLeft(money).dx, tester.getTopLeft(title).dx);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the period line puts its end date on its own line, at the '
      'end, when the two do not fit', (tester) async {
    await pumpAt200(
      tester,
      PeriodLine(
        today: DateTime(2026, 11, 28),
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
        stops: const [],
        semanticsLabel: 'December',
      ),
    );
    final end = find.text('31 Dec');
    final lead = find.textContaining('Today', findRichText: true);
    expect(end, findsOneWidget);
    expect(
      tester.getTopLeft(end).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(lead.first).dy),
    );
    // End-aligned, under the end of the line.
    expect(tester.getTopRight(end).dx, closeTo(340, 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 100 % the end date shares the line, at the end', (
    tester,
  ) async {
    await pumpAt200(
      tester,
      PeriodLine(
        today: DateTime(2026, 11, 28),
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
        stops: const [],
        semanticsLabel: 'December',
      ),
      scale: 1,
    );
    final end = find.text('31\u00A0Dec');
    final lead = find.textContaining('Today', findRichText: true).first;
    expect(tester.getTopLeft(end).dy, tester.getTopLeft(lead).dy);
    expect(tester.getTopRight(end).dx, closeTo(340, 0.5));
  });

  testWidgets('a long budget name takes two lines; the count joins the date', (
    tester,
  ) async {
    await pumpAt200(
      tester,
      HomeTitleBar(
        budgetName: 'Household groceries',
        budgetCount: 2,
        today: DateTime(2026, 10, 8),
        onOpen: () {},
      ),
    );
    final name = find.textContaining('Household groceries', findRichText: true);
    expect(name, findsOneWidget);
    expect(lines(tester, name), 2);
    expect(find.text('Thu 8 Oct · 2 budgets'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
