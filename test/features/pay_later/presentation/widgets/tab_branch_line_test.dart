import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/money_shape.dart';
import 'package:monivo/features/pay_later/presentation/pages/pay_later_overview_screen.dart';
import 'package:monivo/features/pay_later/presentation/widgets/tab_branch_line.dart';

import '../pay_later_fixture.dart';

/// Plan → Pay later (spec §3.6): the totals, then one vertical line
/// with each tab branching off to its settle-up.
void main() {
  Future<void> pump(WidgetTester tester, {bool dark = false}) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = fixturePayLaterBloc();
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: BlocProvider.value(
          value: bloc,
          child: const PayLaterOverviewScreen(embedded: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder rich(String text) => find.text(text, findRichText: true);

  Finder inBranch(String tab, Finder finder) => find.descendant(
    of: find.byKey(Key('payLaterBranch_$tab')),
    matching: finder,
  );

  testWidgets('pay_later_totals', (tester) async {
    await pump(tester);

    expect(rich('₹2,600 owed on 3 tabs'), findsOneWidget);
    expect(
      find.text(
        'In December you added ₹1,050 and paid ₹600. Nothing is overdue.',
      ),
      findsOneWidget,
    );
    // One filled action per screen: the embedded tab has no button of its
    // own floating over it.
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('already counted: a label under the amount owed', (tester) async {
    await pump(tester);

    final line = find.byType(TabBranchLine);
    expect(line, findsOneWidget);
    final label = find.byKey(const Key('payLaterAlreadyCounted'));
    expect(
      find.descendant(
        of: label,
        matching: find.text('Already counted when bought'),
      ),
      findsOneWidget,
    );
    // With the spent dot, so the shape says it too.
    expect(
      tester
          .widget<MoneyShape>(
            find.descendant(of: label, matching: find.byType(MoneyShape)),
          )
          .kind,
      MoneyShapeKind.spent,
    );
    // Under "₹2,600 owed on 3 tabs" and above the month's line; the
    // paragraph is gone.
    double y(Finder f) => tester.getTopLeft(f).dy;
    expect(y(label), greaterThan(y(rich('₹2,600 owed on 3 tabs'))));
    expect(y(label), lessThan(y(find.textContaining('In December you'))));
    expect(find.textContaining('Tab purchases came out'), findsNothing);
    expect(
      find.bySemanticsLabel('Tabs'),
      findsOneWidget,
      reason: 'the line is one labelled group',
    );
  });

  testWidgets('ravi_settle_up', (tester) async {
    await pump(tester);

    expect(inBranch('ravi', find.text('From before December')), findsOne);
    expect(inBranch('ravi', find.text('Owed when the period began')), findsOne);
    expect(inBranch('ravi', find.text('₹1,170')), findsOneWidget);
    expect(inBranch('ravi', find.text('Paid')), findsOneWidget);
    expect(inBranch('ravi', find.text('Tue 1 Dec')), findsOneWidget);
    expect(inBranch('ravi', find.text('−₹600')), findsOneWidget);
    expect(inBranch('ravi', find.text('Lunch with the team')), findsOne);
    expect(inBranch('ravi', find.text('Settle up')), findsOneWidget);
    expect(inBranch('ravi', find.text('Tue 15 Dec, in 6 days')), findsOne);
    expect(inBranch('ravi', find.text('₹1,240')), findsOneWidget);
    // The branch is in date order, ending at its settle-up.
    double y(String text) =>
        tester.getTopLeft(inBranch('ravi', find.text(text)).first).dy;
    expect(y('From before December'), lessThan(y('Paid')));
    expect(y('Paid'), lessThan(y('Lunch with the team')));
    expect(y('Lunch with the team'), lessThan(y('Settle up')));
    expect(
      find.bySemanticsLabel(
        "Ravi's canteen: what is owed, in date order, ending at its settle-up",
      ),
      findsOneWidget,
    );
    // Its settle-up is an outline button, 48 dp tall.
    final button = find.byKey(const Key('payLaterSettleUp_ravi'));
    expect(button, findsOneWidget);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(find.text('₹860'), findsOneWidget);
    expect(find.text('Thu 31 Dec, in 22 days'), findsOneWidget);
  });

  testWidgets('each Settle up button names its tab for screen readers', (
    tester,
  ) async {
    await pump(tester);
    final handle = tester.ensureSemantics();

    for (final (name, amount) in [
      ('Ravi’s canteen', 1240.0),
      ('Sharma General Store', 860.0),
      ('Anil', 500.0),
    ]) {
      final label = CurrencyFormatter.forSpeech(
        'Settle up, $name, ${AppMoney.format(amount, currency: 'INR')}',
      );
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(find.bySemanticsLabel('Settle up'), findsNothing);
    handle.dispose();
  });

  // The spec: every tab's button says what one tap settles.
  testWidgets('each Settle up button says its amount', (tester) async {
    await pump(tester);
    for (final (id, text) in [
      ('ravi', 'Settle up ₹1,240'),
      ('sharma', 'Settle up ₹860'),
      ('anil', 'Settle up ₹500'),
    ]) {
      expect(
        find.descendant(
          of: find.byKey(Key('payLaterSettleUp_$id')),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }
  });

  testWidgets('no charts under the line: this month\'s figures are said '
      'once, in the headline', (tester) async {
    await pump(tester);

    expect(find.text('Added and paid'), findsNothing);
    expect(find.text('Owed at month end'), findsNothing);
    expect(find.textContaining('₹1,050'), findsOneWidget);
  });

  testWidgets('anil_no_day', (tester) async {
    await pump(tester);

    expect(inBranch('anil', find.text('Owed, no settle-up day')), findsOne);
    expect(inBranch('anil', find.text('Pay when asked')), findsOneWidget);
    expect(inBranch('anil', find.text('₹500')), findsNWidgets(2));
    expect(inBranch('anil', find.text('No purchases in December')), findsOne);
    expect(inBranch('anil', find.text('Nothing added this period')), findsOne);
  });

  testWidgets('the line ends with New tab, an outline button', (tester) async {
    await pump(tester);

    final newTab = find.byKey(const Key('payLaterNewTabButton'));
    expect(newTab, findsOneWidget);
    expect(
      find.descendant(of: newTab, matching: find.text('New tab')),
      findsOne,
    );
    expect(
      tester.getTopLeft(newTab).dy,
      greaterThan(tester.getTopLeft(find.text('Anil')).dy),
    );
  });

  testWidgets('every row and button is at least 48 dp, in dark too', (
    tester,
  ) async {
    await pump(tester, dark: true);
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
