import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_tab_title.dart';

import '../../../dashboard/presentation/widgets/home_spec_fixtures.dart';

/// Plan → Budget's title row (spec §3.5 item 2; fix round 1): the name
/// keeps the row's room and never breaks inside a word for the status chip
/// or the menu; at large text the row never overflows.
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required HomeScenario scenario,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 640),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: BudgetTabTitle(
                name: 'December',
                figures: homeEntity(scenario),
                onSwitch: () {},
                actions: [
                  IconButton(
                    tooltip: 'More actions',
                    onPressed: () {},
                    icon: const Icon(Icons.more_vert_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The name's paragraph is one line: as tall as one line of it, and as
  /// wide as the whole word.
  void expectOneLine(WidgetTester tester) {
    final name = tester.renderObject<RenderParagraph>(find.text('December'));
    final oneLine = name.getMinIntrinsicHeight(double.infinity);
    expect(name.size.height, closeTo(oneLine, 0.5), reason: 'one line');
    expect(
      name.size.width,
      greaterThanOrEqualTo(name.getMaxIntrinsicWidth(double.infinity) - 0.5),
      reason: 'the whole word, not broken',
    );
  }

  testWidgets('at 360 dp the name stays on one line beside "Over today’s '
      'amount", which moves under it', (tester) async {
    await pump(tester, scenario: HomeScenario.over);

    expect(find.text('Over today’s amount'), findsOneWidget);
    expectOneLine(tester);
    // The chip doesn't fit beside the name and the menu: it sits below.
    expect(
      tester.getTopLeft(find.text('Over today’s amount')).dy,
      greaterThan(tester.getBottomLeft(find.text('December')).dy - 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('with "On track" the name stays on one line too', (tester) async {
    await pump(tester, scenario: HomeScenario.home);

    expect(find.text('On track'), findsOneWidget);
    expectOneLine(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 2× text the row never overflows', (tester) async {
    for (final s in [HomeScenario.home, HomeScenario.over]) {
      await pump(tester, scenario: s, textScale: 2);
      expect(tester.takeException(), isNull, reason: s.name);
      final row = tester.getRect(find.byType(BudgetTabTitle));
      final chip = tester.getRect(find.byKey(const Key('budgetTabStatus')));
      expect(chip.right, lessThanOrEqualTo(row.right + 0.5), reason: s.name);
      expect(
        tester.getRect(find.byTooltip('More actions')).right,
        lessThanOrEqualTo(row.right + 0.5),
      );
    }
  });
}
