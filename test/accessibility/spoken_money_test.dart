import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_snack.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/presentation/widgets/money_map.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_group.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_group_header.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';
import 'package:monivo/features/expenses/presentation/widgets/today_impact.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/presentation/widgets/tab_branch_line.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_table.dart';
import 'package:monivo/features/reports/presentation/widgets/day_figures.dart';

import '../features/dashboard/presentation/line/home_harness.dart';
import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/dashboard/presentation/widgets/safe_to_spend_fixtures.dart';
import '../helpers/pay_later_fixtures.dart';

/// UX-046 on the spec's surfaces: the Omani rial sign (U+20C4) is drawn from
/// the app's bundled fonts, but speech engines don't know it and skip it,
/// so "⃄ 868.180" would be read as a bare number. Every label, value and
/// announcement built from money says "OMR" instead
/// ([CurrencyFormatter.forSpeech]); the text on screen keeps the sign.
void main() {
  const sign = CurrencyFormatter.omaniRialSign;

  /// No semantics label or value on screen holds the sign.
  void expectNoSign(WidgetTester tester) {
    final held = semanticsInOrder(tester).where((s) => s.contains(sign));
    expect(held, isEmpty, reason: 'a screen reader would skip the sign');
  }

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double height = 1600,
  }) async {
    tester.view.physicalSize = Size(360, height);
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

  group('CurrencyFormatter.speechLabel', () {
    test('is the spoken text when it holds a new sign', () {
      expect(
        CurrencyFormatter.speechLabel('$sign 868.180 left today'),
        'OMR 868.180 left today',
      );
      expect(CurrencyFormatter.speechLabel('Add ⃃ 7.50'), 'Add AED 7.50');
    });

    test('is null otherwise, so the text keeps its own semantics', () {
      expect(CurrencyFormatter.speechLabel('₹568.18 left today'), isNull);
      expect(CurrencyFormatter.speechLabel('Nothing spent yet today.'), isNull);
    });
  });

  testWidgets('the Add preview says the platform with the currency', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final before = safeToSpend(currency: 'OMR', amount: 220);
    final after = safeToSpend(
      currency: 'OMR',
      amount: 220,
      periodSpent: 2.5,
      todaySpent: 2.5,
    );
    await pump(tester, TodayImpact(before: before, after: after));

    expectNoSign(tester);
    expect(
      tester.getSemantics(find.byKey(const Key('linePreview'))).label,
      startsWith('Today’s OMR 10.000 drawn to scale'),
    );
    handle.dispose();
  });

  testWidgets('the "added" snackbar reads its figures with the currency', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        scaffoldMessengerKey: key,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    final day = DateTime(2026, 8, 10);
    ExpenseUndo.offerAdded(
      key.currentState!,
      ExpenseEntity(
        id: 'dinner',
        budgetId: 'b1',
        amount: 2.5,
        categoryId: 'food',
        date: day,
        time: day,
        createdAt: day,
        updatedAt: day,
      ),
      title: 'Dinner',
      currency: 'OMR',
      after: safeToSpend(
        currency: 'OMR',
        amount: 220,
        periodSpent: 2.5,
        todaySpent: 2.5,
      ),
    );
    // Built, then risen into view (its entrance starts a frame later).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(AppSnack.undoEnter);

    expectNoSign(tester);
    expect(
      find.bySemanticsLabel('Dinner OMR 2.500 added. Left today OMR 7.500'),
      findsOneWidget,
    );

    // A plain message too.
    AppSnack.showOn(key.currentState!, 'Paid $sign 12.000');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Paid OMR 12.000'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('an Activity day header names the currency', (tester) async {
    final handle = tester.ensureSemantics();
    final day = DateTime(2026, 10, 7);
    await pump(
      tester,
      ExpenseGroupHeader(
        group: ExpenseGroup(
          type: ExpenseGroupType.earlier,
          date: day,
          expenses: [
            ExpenseEntity(
              id: 'gift',
              budgetId: 'b',
              amount: 12.5,
              categoryId: 'shopping',
              date: day,
              time: day,
              createdAt: day,
              updatedAt: day,
            ),
          ],
        ),
        currency: 'OMR',
        dayTarget: DayTarget(date: day, target: 10, spent: 12.5, result: -2.5),
      ),
    );

    expectNoSign(tester);
    expect(
      find.bySemanticsLabel(RegExp('OMR 12.500 of OMR 10, OMR 2.500 over')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('Plan: the budget track and its heading name the currency', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      MoneyMap(safeToSpend: homeEntity(HomeScenario.home, currency: 'OMR')),
    );

    expectNoSign(tester);
    expect(find.bySemanticsLabel('Where the OMR 30,000 is'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('^Of OMR 30,000: spent OMR 6,000, bills due OMR 2,200'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('Pay later: a settle row says what is overdue with the '
      'currency', (tester) async {
    final handle = tester.ensureSemantics();
    final today = DateTime(2026, 12, 9);
    await pump(
      tester,
      TabBranchLine(
        tabs: [
          TabLedger(
            tab: payLaterTab(
              'cafe',
              rhythm: EveryDays(days: 15, anchor: DateTime(2026, 11, 30)),
            ),
            purchases: const [],
            payments: const [],
            periods: const [],
            owed: 4.5,
            credit: 0,
            overdue: 1.5,
            nextSettleUp: DateTime(2026, 12, 15),
            totalAdded: 4.5,
            totalPaid: 0,
            asOf: today,
          ),
        ],
        today: today,
        onOpenTab: (_) {},
        onSettleUp: (_) {},
        onNewTab: () {},
      ),
    );

    expectNoSign(tester);
    expect(
      find.bySemanticsLabel(RegExp(r'OMR 1\.500 is overdue\.\s+OMR 4\.500$')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('Reports: a day-by-day row reads its figures with the '
      'currency', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      DayByDayTable(
        currency: 'OMR',
        days: [
          DayFigures(
            date: DateTime(2026, 12, 8),
            spent: 0.57,
            shownTarget: 0.855,
            difference: 0.285,
            isToday: false,
          ),
          DayFigures(
            date: DateTime(2026, 12, 9),
            spent: 1,
            shownTarget: 0.868,
            difference: -0.132,
            isToday: true,
          ),
        ],
      ),
    );

    expectNoSign(tester);
    expect(find.bySemanticsLabel('OMR 0.570 of OMR 0.855'), findsOneWidget);
    expect(find.bySemanticsLabel('OMR 0.285 under'), findsOneWidget);
    expect(find.bySemanticsLabel('OMR 0.132 over'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Home: a Coming up row, its sheet and the working read the '
      'currency', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(
      tester,
      homeState(
        HomeScenario.home,
        entity: homeEntity(HomeScenario.home, currency: 'OMR'),
        withPersonal: false,
      ),
      size: const Size(360, 1400),
    );
    expectNoSign(tester);

    // The key is on the row's glide; the row itself carries the words.
    final netflix = find.byKey(
      const Key('comingUp_notLinked_netflix_2026-12-21'),
    );
    final row = find.descendant(
      of: netflix,
      matching: find.byType(ComingUpRow),
    );
    expect(tester.getSemantics(row).label, contains('OMR 649'));
    await tester.tap(netflix);
    await tester.pumpAndSettle();
    expectNoSign(tester);
    expect(find.bySemanticsLabel(RegExp('OMR 649')), findsWidgets);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('whyTarget')));
    await tester.pumpAndSettle();
    expectNoSign(tester);
    handle.dispose();
  });
}
