import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_period_view.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';
import 'package:monivo/features/budget/presentation/widgets/days_left_section.dart';
import 'package:monivo/features/budget/presentation/widgets/money_map.dart';
import 'package:monivo/features/plan/presentation/plan_copy.dart';

import '../../../dashboard/presentation/widgets/home_spec_fixtures.dart';

/// Plan → Budget (spec §3.5): the whole budget in the platform grammar,
/// its bracket, its key and the days left.
void main() {
  BudgetEntity budgetOf(SafeToSpendEntity e) => BudgetEntity(
    id: e.budgetId,
    name: e.budgetName,
    monthlyAmount: e.budgetAmount,
    remainingAmount: e.availableBalance,
    currency: e.currency,
    startDate: e.startDate,
    endDate: e.endDate,
    createdAt: e.startDate,
    updatedAt: e.startDate,
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double width = 360,
  }) async {
    tester.view.physicalSize = Size(width, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget map(HomeScenario s) =>
      MoneyMap(safeToSpend: homeEntity(s), heading: false);

  testWidgets('budget_track_semantics_verbatim', (tester) async {
    await pump(tester, map(HomeScenario.home));

    expect(
      find.bySemanticsLabel(
        'Of ₹30,000: spent ₹6,000, bills due ₹2,200, kept aside ₹1,000, '
        'savings goal ₹2,000, free to spend ₹18,800',
      ),
      findsOneWidget,
    );
  });

  test('zero parts read as the key does, never ₹0', () {
    expect(
      PlanCopy.trackLabel(
        budget: 30000,
        spent: 6000,
        bills: 0,
        billsAvailable: true,
        kept: 0,
        savings: 0,
        free: 24000,
        shortfall: 0,
        currency: 'INR',
      ),
      'Of ₹30,000: spent ₹6,000, bills due none, kept aside not set, '
      'savings goal not set, free to spend ₹24,000',
    );
  });

  testWidgets('bracket_words', (tester) async {
    // Wide enough for the test font's square glyphs to fit after 20 %.
    await pump(tester, map(HomeScenario.home), width: 640);

    expect(
      find.text('₹24,000 left in this budget', findRichText: true),
      findsOneWidget,
    );
    // The words start under the end of the spent piece (20 % of the row).
    final track = tester.getRect(find.byType(BudgetTrack));
    final words = tester.getTopLeft(
      find.text('₹24,000 left in this budget', findRichText: true),
    );
    expect(words.dx - track.left, closeTo(track.width * 0.2, 2));
  });

  testWidgets('key_rows', (tester) async {
    await pump(tester, map(HomeScenario.home));

    for (final (label, value) in const [
      ('Spent', '₹6,000'),
      ('Bills due', '₹2,200'),
      ('Kept aside', '₹1,000'),
      ('Savings goal', '₹2,000'),
      ('Free to spend', '₹18,800'),
    ]) {
      final row = find.byKey(Key('budgetKey_$label'));
      expect(row, findsOneWidget, reason: label);
      expect(
        find.descendant(of: row, matching: find.text(label)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text(value)),
        findsOneWidget,
      );
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('bills_unavailable_reads_unavailable', (tester) async {
    await pump(tester, map(HomeScenario.billsUnavailable));

    expect(
      find.descendant(
        of: find.byKey(const Key('budgetKey_Bills due')),
        matching: find.text('Unavailable'),
      ),
      findsOneWidget,
    );
    // Free to spend says bills aren't in it, as the working does.
    expect(
      find.descendant(
        of: find.byKey(const Key('budgetKey_Free to spend')),
        matching: find.text('Free to spend, bills not included'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Of ₹30,000: spent ₹6,000, bills due unavailable, kept aside '
        '₹1,000, savings goal ₹2,000, free to spend, bills not included '
        '₹21,000',
      ),
      findsOneWidget,
    );
    expect(find.text('₹0'), findsNothing);
    expect(find.textContaining('₹0', findRichText: true), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('bills due unavailable')),
      findsOneWidget,
    );
    // The bills piece is absent from the track (gap G4).
    final e = homeEntity(HomeScenario.billsUnavailable);
    final pieces = BudgetTrack.layout(
      width: 320,
      budget: e.budgetAmount,
      spent: e.periodSpent,
      bills: e.upcomingCommitments,
      kept: e.reservedAmount ?? 0,
      savings: e.remainingSavingsTarget ?? 0,
      free: e.freeToSpend,
      billsAvailable: false,
    );
    expect(pieces.map((p) => p.kind), isNot(contains(BudgetPieceKind.bill)));
  });

  test('pieces are to scale with a minimum of 6 dp each', () {
    final pieces = BudgetTrack.layout(
      width: 320,
      budget: 30000,
      spent: 6000,
      bills: 2200,
      kept: 10,
      savings: 2000,
      free: 19790,
      billsAvailable: true,
    );
    expect(pieces.map((p) => p.kind), [
      BudgetPieceKind.spent,
      BudgetPieceKind.bill,
      BudgetPieceKind.kept,
      BudgetPieceKind.save,
      BudgetPieceKind.free,
    ]);
    final kept = pieces.firstWhere((p) => p.kind == BudgetPieceKind.kept);
    expect(kept.width, 6);
    final spent = pieces.first;
    final bills = pieces[1];
    expect(spent.width / bills.width, closeTo(6000 / 2200, 0.01));
    expect(spent.left, 0);
    for (var i = 1; i < pieces.length; i++) {
      expect(pieces[i].left, closeTo(pieces[i - 1].right, 0.001));
    }
    expect(pieces.last.right, closeTo(320 - BudgetTrack.stopInset, 0.001));
  });

  testWidgets('days_left_row', (tester) async {
    final e = homeEntity(HomeScenario.home);
    await pump(
      tester,
      BudgetPeriodView(
        budget: budgetOf(e),
        e: e,
        expenseCount: 21,
        others: [(budgetOf(homePersonal()), homePersonal())],
        onShowWorking: () {},
        onChangeTarget: () {},
        onOpenBills: () {},
        onOpenSpent: () {},
        onAllBudgets: () {},
        onOpenOther: (_) {},
        onEdit: () {},
        onStartNewPeriod: () {},
      ),
    );

    expect(find.text('22 days left'), findsOneWidget);
    expect(
      find.bySemanticsLabel('22 days left, ₹868.18 a day'),
      findsOneWidget,
    );
    // One block for each day, from today to the last.
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<DaysLeftPainter>()
        .single;
    expect(painter.frame().count, 22);
    expect(painter.frame().isPlain, isTrue);
    // The row is labelled where it is: today and its amount under the first
    // block, the last day at its end.
    expect(find.text('Today  ₹868.18', findRichText: true), findsOneWidget);
    expect(find.text('30 Dec'), findsWidgets);
    expect(find.textContaining('One mark for each day'), findsNothing);
    // The spec's order: total, track, key, days, working,
    // actions, other budgets.
    double y(Finder f) => tester.getTopLeft(f.first).dy;
    expect(
      y(find.text('₹30,000 budget', findRichText: true)),
      lessThan(y(find.byType(BudgetTrack))),
    );
    expect(
      y(find.byType(BudgetTrack)),
      lessThan(y(find.byKey(const Key('daysLeftRow')))),
    );
    expect(
      y(find.byKey(const Key('daysLeftRow'))),
      lessThan(y(find.text('How it’s worked out'))),
    );
    expect(
      y(find.text('How it’s worked out')),
      lessThan(y(find.text('Edit budget'))),
    );
    expect(
      y(find.text('Edit budget')),
      lessThan(y(find.text('Other budgets'))),
    );
    // 22 days left: starting early is in ⋯, said in one line.
    expect(find.byKey(const Key('budgetPaidEarly')), findsOneWidget);
    expect(find.byKey(const Key('budgetStartNewPeriod')), findsNothing);
    expect(find.text('Active budget, 1 Dec to 30 Dec'), findsOneWidget);
    expect(find.text('₹6,000, worked out on its own'), findsOneWidget);
    expect(find.text('₹183.87'), findsOneWidget);
  });
}
