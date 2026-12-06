import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/dashboard/presentation/line/today_block.dart';

import '../features/dashboard/presentation/line/home_harness.dart';
import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/dashboard/presentation/widgets/safe_to_spend_fixtures.dart';
import '../goldens/golden_harness.dart' show goldenSkip;

/// `textContrastGuideline` reads colours off the rendered pixels: it takes
/// the most common dark and the most common light pixel in each text's box.
/// [pumpHome] loads the app's real fonts, and glyph antialiasing differs by
/// platform. On Linux CI the most common "dark" pixel is an antialiased
/// blend (e.g. the link underline's edge over the ground), a colour the code
/// never paints, so the check fails there and passes on macOS. It runs where
/// the goldens run; the span-level check below reads the real style colours
/// and runs everywhere.
Future<void> expectPixelContrast(WidgetTester tester) async {
  if (goldenSkip) return;
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Home in every spec state, light and dark: tap targets (48 dp), every
/// tap target labelled, and text contrast (spec §6).
void main() {
  for (final brightness in Brightness.values) {
    for (final scenario in HomeScenario.values) {
      testWidgets('Home ${scenario.name} (${brightness.name}) meets the '
          'tap target, label and contrast guidelines', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHome(
          tester,
          homeState(scenario),
          size: const Size(360, 1200),
          brightness: brightness,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectPixelContrast(tester);
        handle.dispose();
      });
    }
  }

  group('today, per status', () {
    // The figure is one spoken label ("₹868.18") over its parts, so its
    // text never equals a semantics label and `textContrastGuideline`
    // (which matches labels to Text widgets) skips it, the paise in muted
    // included. Check every visible span's own colour against the ground.
    void expectReadableText(WidgetTester tester, Finder root) {
      final ground = Theme.of(tester.element(root)).scaffoldBackgroundColor;
      final paragraphs = find.descendant(
        of: root,
        matching: find.byType(RichText),
      );
      expect(paragraphs, findsWidgets);
      var checked = 0;
      for (final element in paragraphs.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        void visit(InlineSpan span, TextStyle? inherited) {
          final style = inherited == null
              ? span.style
              : inherited.merge(span.style);
          if (span is! TextSpan) return;
          final text = span.text ?? '';
          // Icons are graphics (3:1), not text.
          if (text.trim().isNotEmpty && style?.fontFamily != 'MaterialIcons') {
            final color = style!.color!;
            final ratio = Contrast.ratio(
              Color.alphaBlend(color, ground),
              ground,
            );
            expect(
              ratio,
              greaterThanOrEqualTo(Contrast.text),
              reason: '"$text" is ${ratio.toStringAsFixed(2)}:1',
            );
            checked++;
          }
          for (final child in span.children ?? const <InlineSpan>[]) {
            visit(child, style);
          }
        }

        visit(paragraph.text, null);
      }
      expect(checked, greaterThan(0));
    }

    /// Spent today as one expense, so the platform matches the engine.
    List<TodayExpense> spentOf(SafeToSpendEntity e) => [
      if (e.todayDiscretionary > 0)
        TodayExpense(
          expense: homeExpense(
            'today',
            'Groceries',
            e.todayDiscretionary,
            12,
            0,
          ),
        ),
    ];

    final cases = <String, SafeToSpendEntity Function()>{
      ...runningStatusFixtures,
      // Free money left, but under one paisa a day: today's amount is ₹0.00
      // and a line under it says why.
      'todayAmountIsZero': () => safeToSpend(amount: 0.1),
    };

    for (final brightness in Brightness.values) {
      for (final MapEntry(key: name, value: entity) in cases.entries) {
        testWidgets('today ($name) meets contrast and tap target guidelines '
            '(${brightness.name})', (tester) async {
          final handle = tester.ensureSemantics();
          final e = entity();
          await pumpHome(
            tester,
            homeState(
              HomeScenario.home,
              entity: e,
              todayExpenses: spentOf(e),
              stops: [
                LineStop(day: e.endDate, kind: LineStopKind.end, title: ''),
              ],
              withPersonal: false,
            ),
            size: const Size(360, 1200),
            brightness: brightness,
          );
          if (name == 'todayAmountIsZero') {
            expect(
              find.text('Less than ₹0.01 a day is left in this budget.'),
              findsOneWidget,
            );
          }
          expectReadableText(tester, find.byType(TodayBlock));
          await expectPixelContrast(tester);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }
    }
  });

  group('UX-046 · spoken money keeps the currency (Home)', () {
    // The sign is drawn from the app's bundled fonts, but speech engines
    // don't know it yet and skip it: every label says the code instead.
    for (final (code, sign) in [('OMR', '⃄'), ('AED', '⃃')]) {
      for (final scenario in [HomeScenario.home, HomeScenario.over]) {
        testWidgets('the figure and the bracket name $code '
            '(${scenario.name})', (tester) async {
          final handle = tester.ensureSemantics();
          await pumpHome(
            tester,
            homeState(
              scenario,
              entity: homeEntity(scenario, currency: code),
              withPersonal: false,
            ),
            size: const Size(360, 1200),
          );

          final spoken = semanticsInOrder(tester);
          expect(
            spoken.where((s) => s.contains(sign)),
            isEmpty,
            reason: 'no label or value may hold the sign',
          );
          expect(
            tester.getSemantics(find.byKey(const Key('todayFigure'))).label,
            matches(RegExp('^$code \\d[\\d,]*\\.\\d+ today\$')),
          );
          final words = scenario == HomeScenario.over
              ? 'over today'
              : 'left today';
          expect(
            find.bySemanticsLabel(RegExp('^$code [\\d,.]+ $words\$')),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel(RegExp('^Today’s $code [\\d,.]+ drawn ')),
            findsOneWidget,
            reason: 'the row says the platform in words',
          );
          handle.dispose();
        });
      }
    }
  });
}
