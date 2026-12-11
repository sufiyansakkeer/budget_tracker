import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/presentation/pages/evening_review_screen.dart';

import '../widgets/safe_to_spend_fixtures.dart';

void main() {
  RecentExpenseEntity dinner(double amount) => RecentExpenseEntity(
    id: 'dinner',
    amount: amount,
    categoryId: 'food',
    categoryName: 'Food',
    categoryIcon: 'restaurant',
    categoryColorHex: '#FF7043',
    note: 'Dinner',
    date: fixtureToday,
    createdAt: DateTime(2026, 8, 10, 19, 50),
  );

  late int quickAdds;

  Future<void> pump(WidgetTester tester, EveningReview? review) async {
    quickAdds = 0;
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: EveningReviewScreen(
          load: () async => review,
          onAddForgotten: (_) async => quickAdds++,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Fixture: 1,000 a day, 22 days left.
  testWidgets('today\'s bar, tomorrow\'s and how much it moved', (
    tester,
  ) async {
    await pump(tester, (
      safeToSpend(periodSpent: 570, todaySpent: 570),
      [dinner(570)],
    ));

    expect(find.text('Today, reviewed'), findsOneWidget);
    expect(find.text('₹430 left', findRichText: true), findsOneWidget);
    expect(
      find.text('Tomorrow, if nothing more is spent today'),
      findsOneWidget,
    );
    // 21,430 ÷ 21 = 1,020.47…: up ₹20.47 from today's 1,000.
    expect(find.text('About ₹1,020.47'), findsOneWidget);
    expect(find.text('+₹20.47'), findsOneWidget);
    expect(find.text('the outlined end'), findsOneWidget);
    expect(find.textContaining('shared by the next 21 days'), findsOneWidget);
  });

  testWidgets('a day over: the ring says how far, tomorrow moves down', (
    tester,
  ) async {
    await pump(tester, (
      safeToSpend(periodSpent: 1400, todaySpent: 1400),
      [dinner(1400)],
    ));
    expect(find.text('₹400 over', findRichText: true), findsOneWidget);
    // 20,600 ÷ 21 = 980.95…: down ₹19.05.
    expect(find.text('−₹19.05'), findsOneWidget);
    expect(find.text('the outlined end'), findsNothing);
  });

  testWidgets('"Anything you forgot?" comes before the list and adds one', (
    tester,
  ) async {
    await pump(tester, (
      safeToSpend(periodSpent: 570, todaySpent: 570),
      [dinner(570)],
    ));
    expect(
      tester.getTopLeft(find.text('Anything you forgot?')).dy,
      lessThan(tester.getTopLeft(find.text('Dinner')).dy),
    );
    await tester.tap(find.text('Add an expense from today'));
    await tester.pumpAndSettle();
    expect(quickAdds, 1);
    // One ending, and it says what happens to the day.
    expect(find.byKey(const Key('reviewDone')), findsOneWidget);
    expect(find.text('Not now'), findsNothing);
    expect(
      find.text(
        'Today closes itself at midnight. Your first look tomorrow shows '
        'how it ended.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('no running budget: says so', (tester) async {
    await pump(tester, null);
    expect(find.text('No budget is running today'), findsOneWidget);
    expect(find.byKey(const Key('reviewDone')), findsNothing);
  });

  testWidgets('a read that fails says so, with Try again, not that no '
      'budget is running', (tester) async {
    var calls = 0;
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: EveningReviewScreen(
          load: () async {
            calls++;
            if (calls == 1) throw StateError('disk');
            return (
              safeToSpend(periodSpent: 570, todaySpent: 570),
              [dinner(570)],
            );
          },
          onAddForgotten: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load today'), findsOneWidget);
    expect(find.text('No budget is running today'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Today, reviewed'), findsOneWidget);
  });

  testWidgets('an expense added elsewhere updates the review in place, '
      'with no loading screen', (tester) async {
    var spent = 570.0;
    var calls = 0;
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: EveningReviewScreen(
          load: () async {
            calls++;
            return (
              safeToSpend(periodSpent: spent, todaySpent: spent),
              [dinner(spent)],
            );
          },
          onAddForgotten: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('₹430 left', findRichText: true), findsOneWidget);

    spent = 1400;
    RefreshBuses.expenses.notifyChanged();
    await tester.pump();
    // The old figures stay on screen while it reads again.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Today, reviewed'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('₹400 over', findRichText: true), findsOneWidget);
    expect(find.text('−₹19.05'), findsOneWidget);
  });

  testWidgets('each bar is one image with its words', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, (
      safeToSpend(periodSpent: 570, todaySpent: 570),
      [dinner(570)],
    ));
    expect(
      find.bySemanticsLabel(RegExp(r'^Today: ₹570 spent, ₹430 left of ₹1,000')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Tomorrow about ₹1,020.47')),
      findsOneWidget,
    );
    handle.dispose();
  });

  for (final over in [false, true]) {
    testWidgets('fits at 320dp with 200% text${over ? ', over' : ''}', (
      tester,
    ) async {
      final spent = over ? 1400.0 : 570.0;
      tester.view.physicalSize = const Size(320, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 2400),
              textScaler: TextScaler.linear(2),
            ),
            child: EveningReviewScreen(
              load: () async => (
                safeToSpend(periodSpent: spent, todaySpent: spent),
                [dinner(spent)],
              ),
              onAddForgotten: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
