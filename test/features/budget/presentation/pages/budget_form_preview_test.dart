import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/presentation/budget_form/budget_form_copy.dart';
import 'package:monivo/features/budget/presentation/pages/budget_form_screen.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';
import 'package:monivo/features/dashboard/presentation/line/home_figure.dart';
import 'package:monivo/features/settings/presentation/widgets/currency_selector.dart';

import '../budget_form_fixture.dart';

/// The budget form's live line (the spec): what the budget gives, worked
/// out by the engine on the draft, in the spec's world (today Wed 9 Dec
/// 2026, December ₹30,000 at ₹868.18 today).
void main() {
  setUp(() async => getIt.reset());
  tearDown(() async {
    BudgetFormScreen.clock = DateTime.now;
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester, {
    String? budgetId,
    bool reduced = false,
  }) async {
    tester.view.physicalSize = const Size(400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
        home: BudgetFormScreen(budgetId: budgetId),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) =>
      find.widgetWithText(TextFormField, label, skipOffstage: false);

  String figure(WidgetTester tester) => tester
      .widget<HomeFigure>(find.byKey(const Key('budgetPreviewFigure')))
      .figure;

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.pumpAndSettle();
    await tester.enterText(field(label), text);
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

  testWidgets('an edit shows Today’s Safe Spending after saving, what it '
      'was, Left today and Tomorrow, once typing pauses', (tester) async {
    registerSpecBudgetForm();
    await pump(tester, budgetId: 'december');

    // (30,000 − 6,000 − 2,200 − 1,000 − 2,000 + 300) ÷ 22.
    expect(figure(tester), '₹868.18');
    expect(find.byKey(const Key('budgetPreviewWas')), findsNothing);

    await type(tester, 'Total amount', '32000');
    await tester.pump(const Duration(milliseconds: 100));
    expect(figure(tester), '₹868.18', reason: 'the line waits for a pause');

    await tester.pump(const Duration(milliseconds: 60));
    // (20,800 + 300) ÷ 22 = 959.09; left today 959.09 − 300.
    expect(figure(tester), '₹959.09');
    expect(find.text('was ₹868.18'), findsOneWidget);
    expect(find.text('₹659.09'), findsOneWidget);
    // 20,800 ÷ 21, floored.
    expect(find.text('About ₹990.47'), findsOneWidget);
    // Said at once, while its figure still rolls.
    expect(
      find.bySemanticsLabel(RegExp('₹26,000 left in this budget')),
      findsOneWidget,
    );

    // The track moves from where it was drawn.
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<BudgetTrackPainter>()
        .single;
    expect(painter.fromPieces, isNotNull);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('₹26,000 left in this budget', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a budget for later shows its first day in muted ink, not for '
      'today, the bills no budget sets aside, and which stays active', (
    tester,
  ) async {
    registerSpecBudgetForm();
    await pump(tester);

    await type(tester, 'Name', 'Trip to Goa');
    await type(tester, 'Total amount', '15000');
    await type(tester, 'Kept aside', '2000');
    await pickDate(
      tester,
      const Key('budgetStartField'),
      DateTime(2026, 12, 18),
    );
    await pickDate(tester, const Key('budgetEndField'), DateTime(2026, 12, 27));

    // (15,000 − 2,000) ÷ 10 days.
    final first = tester.widget<HomeFigure>(
      find.byKey(const Key('budgetPreviewFigure')),
    );
    expect(first.figure, '₹1,300.00');
    expect(first.later, isTrue);
    expect(find.text('Its first day’s Safe Spending'), findsOneWidget);
    expect(
      find.text('From Fri 18 Dec, if nothing changes. Not for today.'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '₹13,000 free to spend over 10 days',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Netflix ₹649, due Fri 18 Dec, isn’t set aside by any budget',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Starts Fri 18 Dec, so December stays your active budget. You can '
        'make Trip to Goa active then.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the active-budget note follows the name typed last', (
    tester,
  ) async {
    registerSpecBudgetForm();
    await pump(tester);

    await type(tester, 'Total amount', '15000');
    await pickDate(
      tester,
      const Key('budgetStartField'),
      DateTime(2026, 12, 18),
    );
    await pickDate(tester, const Key('budgetEndField'), DateTime(2026, 12, 27));
    await type(tester, 'Name', 'G');
    await tester.pump();
    await type(tester, 'Name', 'Goa');
    await tester.pump();

    expect(
      find.text(
        'Starts Fri 18 Dec, so December stays your active budget. You can '
        'make Goa active then.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an archived budget being edited shows no engine figures, as '
      'its page shows none', (tester) async {
    registerSpecBudgetForm(
      budgets: [specDecember.copyWith(isArchived: true), specPersonal],
    );
    await pump(tester, budgetId: 'december');

    expect(find.byKey(const Key('budgetPreviewFigure')), findsNothing);
    expect(find.byKey(const Key('budgetPreviewWas')), findsNothing);
    expect(find.text('Left today'), findsNothing);
    expect(find.text('Tomorrow'), findsNothing);
    expect(find.text(BudgetFormCopy.archived), findsOneWidget);

    await type(tester, 'Total amount', '32000');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('budgetPreviewFigure')), findsNothing);
    expect(find.text(BudgetFormCopy.archived), findsOneWidget);
  });

  testWidgets('a new budget running today says it becomes active', (
    tester,
  ) async {
    registerSpecBudgetForm();
    await pump(tester);
    expect(
      find.text('Add the amount to see what this budget gives a day.'),
      findsOneWidget,
    );

    await type(tester, 'Total amount', '3100');
    await tester.pumpAndSettle();
    // 9 Dec to 8 Jan: 31 days, nothing set aside, no bill linked to it.
    expect(figure(tester), '₹100.00');
    expect(
      find.text('Starts today, so it becomes your active budget.'),
      findsOneWidget,
    );
  });

  testWidgets('a currency that can’t be saved holds the preview and says '
      'why under the amount', (tester) async {
    registerSpecBudgetForm(tabPurchases: 3);
    await pump(tester, budgetId: 'december');

    await tester.tap(find.byType(CurrencyPickerField));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CurrencyListTile, 'USD'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('budgetCurrencyTabsBlock')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('budgetCurrencyBillsWarning')), findsOne);
    expect(find.text('Shown once the currency can be saved.'), findsOneWidget);
    expect(find.byKey(const Key('budgetPreviewFigure')), findsNothing);
  });

  testWidgets('with reduced motion the new figures fade in over 120 ms, and '
      'the track jumps', (tester) async {
    registerSpecBudgetForm();
    await pump(tester, budgetId: 'december', reduced: true);

    double opacity() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byKey(const Key('budgetPreviewFigures')),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    expect(opacity(), 1);
    await type(tester, 'Total amount', '32000');
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pump(const Duration(milliseconds: 60));
    expect(figure(tester), '₹959.09');
    expect(opacity(), lessThan(1));
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<BudgetTrackPainter>()
        .single;
    expect(painter.fromPieces, isNull);
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(), 1);
  });
}
