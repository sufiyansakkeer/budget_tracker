@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/loans/presentation/loan_routes.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../features/loans/loans_ui_harness.dart';
import 'golden_harness.dart';

/// Lending and borrowing on Mon 10 Aug 2026: the Loans tab, one loan, a
/// new loan filled in, and a repayment being entered.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> look(
    WidgetTester tester,
    String name,
    String location, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    String locale = 'en',
    Size size = const Size(360, 900),
    Future<void> Function()? then,
  }) async {
    await loadAppFonts();
    await LoansUi.open(
      tester,
      seed: LoansUi.everything,
      location: location,
      size: size,
      textScale: textScale,
      brightness: brightness,
      locale: Locale(locale),
    );
    await then?.call();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  Future<void> tap(WidgetTester tester, String k) async {
    await tester.tap(key(k));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    final tone = brightness.name;
    testWidgets('the Loans tab, $tone', (tester) async {
      await look(
        tester,
        'loans_tab.$tone',
        PlanTab.loans.location,
        brightness: brightness,
      );
    }, skip: goldenSkip);

    testWidgets('one loan, $tone', (tester) async {
      await look(
        tester,
        'loan.$tone',
        '${LoanRoutes.path}/dad',
        brightness: brightness,
      );
    }, skip: goldenSkip);

    testWidgets('a new loan, $tone', (tester) async {
      await look(
        tester,
        'loan_new.$tone',
        '${LoanRoutes.path}/new?side=lent',
        brightness: brightness,
        then: () async {
          await tester.enterText(key('loanAmount'), '20000');
          await tester.enterText(key('loanName'), 'Meera Nair');
          await tap(tester, 'loanDue_end');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
        },
      );
    }, skip: goldenSkip);

    testWidgets('a repayment, $tone', (tester) async {
      await look(
        tester,
        'loan_repayment.$tone',
        '${LoanRoutes.path}/rahul',
        brightness: brightness,
        then: () => tap(tester, 'loanRecordRepayment'),
      );
    }, skip: goldenSkip);
  }

  for (final (name, location) in [
    ('loans_tab', PlanTab.loans.location),
    ('loan', '${LoanRoutes.path}/rahul'),
  ]) {
    testWidgets('$name in Arabic', (tester) async {
      await look(tester, '${name}_ar', location, locale: 'ar');
    }, skip: goldenSkip);

    testWidgets('$name at 2×', (tester) async {
      await look(
        tester,
        '$name.2x',
        location,
        textScale: 2,
        size: const Size(360, 1500),
      );
    }, skip: goldenSkip);
  }
}
