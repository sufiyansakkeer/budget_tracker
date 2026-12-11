@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/features/budget/presentation/pages/budget_form_screen.dart';
import 'package:monivo/features/settings/presentation/widgets/currency_selector.dart';

import '../features/budget/presentation/budget_form_fixture.dart';
import 'golden_harness.dart';

/// The budget form as the spec draws it, today Wed 9 Dec 2026 (the
/// fixture's world: December ₹30,000 at ₹868.18 today).
void main() {
  tearDown(() async {
    BudgetFormScreen.clock = DateTime.now;
    await getIt.reset();
  });

  /// [expectGoldenMatrix], with [fill] run on each pumped form before it
  /// is compared.
  Future<void> matrix(
    WidgetTester tester,
    String name,
    Widget child, {
    Size size = const Size(360, 1400),
    Future<void> Function(WidgetTester tester)? fill,
  }) async {
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = size * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          goldenFrame(child: child, brightness: brightness, textScale: scale),
        );
        await tester.pumpAndSettle();
        await fill?.call(tester);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final top = find.byType(Scrollable).first;
        await tester.drag(top, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/$name.${brightness.name}.${scale.toStringAsFixed(0)}x.png',
          ),
        );
      }
    }
  }

  Finder field(String label) =>
      find.widgetWithText(TextFormField, label, skipOffstage: false);

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.pumpAndSettle();
    await tester.enterText(field(label), text);
    await tester.pumpAndSettle();
  }

  Future<void> pickDate(WidgetTester tester, Key key, DateTime date) async {
    final target = find.byKey(key);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.day.toString().padLeft(2, '0')}/${date.year}',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  // New: Trip to Goa, ₹15,000 from Fri 18 to Sun 27 Dec, ₹2,000 kept
  // aside. Its first day, (15,000 − 2,000) ÷ 10 = ₹1,300, muted, not for
  // today; the draft track with a mark a day; Netflix (18 Dec) not set
  // aside; the footer says December stays active.
  testWidgets('budget form new', (tester) async {
    await getIt.reset();
    registerSpecBudgetForm();
    await matrix(
      tester,
      'budget_form_new',
      const BudgetFormScreen(),
      fill: (tester) async {
        await type(tester, 'Name', 'Trip to Goa');
        await type(tester, 'Total amount', '15000');
        await type(tester, 'Kept aside', '2000');
        await pickDate(
          tester,
          const Key('budgetStartField'),
          DateTime(2026, 12, 18),
        );
        await pickDate(
          tester,
          const Key('budgetEndField'),
          DateTime(2026, 12, 27),
        );
      },
    );
  }, skip: goldenSkip);

  // Edit: December from ₹30,000 to ₹32,000. Today's Safe Spending
  // (32,000 − 6,000 − 2,200 − 1,000 − 2,000 + 300) ÷ 22 = ₹959.09, was
  // ₹868.18; left today ₹659.09; tomorrow 20,800 ÷ 21 = about ₹990.47;
  // ₹26,000 left in this budget.
  testWidgets('budget form edit', (tester) async {
    await getIt.reset();
    registerSpecBudgetForm();
    await matrix(
      tester,
      'budget_form_edit',
      const BudgetFormScreen(budgetId: 'december'),
      fill: (tester) => type(tester, 'Total amount', '32000'),
    );
  }, skip: goldenSkip);

  // Notices, each under its field: December's currency changed to USD
  // while 3 purchases sit on INR Pay later tabs (critical, saving refused)
  // and its INR bills left out; the start moved to Thu 10 Dec (21
  // expenses outside, it won't run today). The preview waits for a
  // currency that can be saved.
  testWidgets('budget form notices', (tester) async {
    await getIt.reset();
    registerSpecBudgetForm(tabPurchases: 3);
    await matrix(
      tester,
      'budget_form_notices',
      const BudgetFormScreen(budgetId: 'december'),
      fill: (tester) async {
        await tester.tap(find.byType(CurrencyPickerField));
        await tester.pumpAndSettle();
        final usd = find.widgetWithText(CurrencyListTile, 'USD');
        await tester.ensureVisible(usd);
        await tester.pumpAndSettle();
        await tester.tap(usd);
        await tester.pumpAndSettle();
        // Start moved to Thu 10 Dec: the 21 expenses of 1–8 Dec fall
        // outside, and December, the active budget, stops running today.
        await pickDate(
          tester,
          const Key('budgetStartField'),
          DateTime(2026, 12, 10),
        );
        await pickDate(
          tester,
          const Key('budgetEndField'),
          DateTime(2026, 12, 30),
        );
      },
    );
  }, skip: goldenSkip);
}
