import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/presentation/widgets/change_target_sheet.dart';

// The blueprint's story: ₹60,000 for 1–31 Oct, seen on 8 Oct; ₹1,850 of
// bills and a ₹3,000 savings goal set aside; tomorrow's target ₹880.56.
final _input = SafeToSpendInput(
  budgetId: 'household',
  budgetName: 'October Household',
  currency: 'INR',
  startDate: DateTime(2026, 10, 1),
  endDate: DateTime(2026, 10, 31),
  today: DateTime(2026, 10, 8),
  budgetAmount: 60000,
  periodSpent: 34897,
  todaySpent: 570,
  commitments: [
    CommitmentOccurrence(
      billId: 'rent',
      title: 'Electricity',
      amount: 1850,
      dueDate: DateTime(2026, 10, 12),
      isOverdue: false,
    ),
  ],
  savingsTarget: 3000,
);

void main() {
  late List<TargetChange> applied;

  /// What the next Apply answers.
  late bool saves;

  Future<void> pump(WidgetTester tester) async {
    applied = [];
    saves = true;
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ChangeTargetSheet(
            input: _input,
            onApply: (change) async {
              applied.add(change);
              return saves;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  FilledButton apply(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const Key('targetApply')));

  testWidgets('starts from what is set, with nothing changed', (tester) async {
    await pump(tester);

    expect(find.text("Change Today's Safe Spending"), findsOneWidget);
    // Every lever shows its effect where it sits, so the opening line goes.
    expect(find.textContaining('Each change shows its effect'), findsNothing);
    expect(find.text('No change'), findsNWidgets(2));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('From tomorrow'), findsOneWidget);
    expect(find.text('₹880.56'), findsOneWidget);
  });

  testWidgets('a smaller savings goal raises the target, and says by how '
      'much, spoken with its day', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    await tester.enterText(field('Savings goal'), '2000');
    await tester.pump();

    // ₹1,000 more over the 23 days after today.
    expect(find.text('+₹43.48 a day'), findsOneWidget);
    expect(find.text('₹880.56 → ₹924.04'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'43\.48 more a day from tomorrow')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('From tomorrow: from .*880.56 to .*924.04')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('a savings goal above the budget says why under the field, '
      'leaves the preview, and Apply waits', (tester) async {
    await pump(tester);
    await tester.enterText(field('Savings goal'), '70000');
    await tester.pump();

    expect(
      find.text("Can't be more than the budget amount, ₹60,000."),
      findsOneWidget,
    );
    // The impossible value is not previewed.
    expect(find.text('₹880.56'), findsOneWidget);
    expect(apply(tester).onPressed, isNull);

    await tester.enterText(field('Savings goal'), '2000');
    await tester.pump();
    expect(find.textContaining("Can't be more"), findsNothing);
    expect(apply(tester).onPressed, isNotNull);
  });

  testWidgets('Apply saves every lever; nothing before', (tester) async {
    await pump(tester);
    await tester.enterText(field('Savings goal'), '2000');
    await tester.enterText(field('Kept aside'), '500');
    await tester.pump();
    expect(applied, isEmpty);

    await tester.tap(find.byKey(const Key('targetApply')));
    await tester.pump();
    final change = applied.single;
    expect(change.savings, 2000);
    expect(change.reserved, 500);
    expect(change.amount, 60000);
    expect(change.endDate, DateTime(2026, 10, 31));
  });

  testWidgets('a failed save keeps the sheet and the numbers, and says so '
      'above Apply', (tester) async {
    await pump(tester);
    saves = false;
    await tester.enterText(field('Savings goal'), '2000');
    await tester.pump();
    await tester.tap(find.byKey(const Key('targetApply')));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't save the change"), findsOneWidget);
    expect(
      find.text('Your numbers are still here. Try again.'),
      findsOneWidget,
    );
    expect(find.text('2000'), findsOneWidget);
    // The notice sits above Apply.
    expect(
      tester.getTopLeft(find.byKey(const Key('targetSaveFailed'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('targetApply'))).dy),
    );
    expect(apply(tester).onPressed, isNotNull);
  });

  testWidgets('Budget amount opens in place and keeps what was typed above '
      'it; Apply saves both', (tester) async {
    await pump(tester);
    await tester.enterText(field('Savings goal'), '2000');
    await tester.pump();

    await tester.tap(find.byKey(const Key('targetAmountRow')));
    await tester.pumpAndSettle();
    expect(find.text('Was ₹60,000'), findsOneWidget);
    // Nothing left the sheet: the savings goal is still as typed.
    expect(find.text('2000'), findsOneWidget);

    await tester.enterText(field('Budget amount'), '62000');
    await tester.pump();
    // ₹2,000 more over the 23 days after today.
    expect(find.text('+₹86.96 a day'), findsOneWidget);

    await tester.tap(find.byKey(const Key('targetApply')));
    await tester.pump();
    expect(applied.single.amount, 62000);
    expect(applied.single.savings, 2000);
  });

  testWidgets('End date opens the date picker over the sheet and comes back '
      'with its effect', (tester) async {
    await pump(tester);
    expect(find.textContaining('Sat 31 Oct'), findsOneWidget);

    await tester.tap(find.byKey(const Key('targetEndDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '11/10/2026');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Tue 10 Nov, was Sat 31 Oct'), findsOneWidget);
    expect(find.byKey(const Key('targetEndEffect')), findsOneWidget);
    expect(find.textContaining('a day').evaluate().length, greaterThan(0));

    await tester.tap(find.byKey(const Key('targetApply')));
    await tester.pump();
    expect(applied.single.endDate, DateTime(2026, 11, 10));
  });

  testWidgets('the sheet stays within 70% of the screen with Apply in view', (
    tester,
  ) async {
    await pump(tester);
    final sheet = tester.getSize(find.byType(ChangeTargetSheet));
    expect(sheet.height, lessThanOrEqualTo(1400 * 0.7 + 0.5));
    expect(
      tester.getBottomLeft(find.byKey(const Key('targetApply'))).dy,
      lessThanOrEqualTo(1400),
    );
  });
}
