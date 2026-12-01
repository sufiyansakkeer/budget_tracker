import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_colors_extension.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/app_track.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import 'package:monivo/features/dashboard/domain/entities/budget_daily_limit_entity.dart';
import 'package:monivo/features/dashboard/presentation/widgets/dashboard_info.dart';
import 'package:monivo/features/dashboard/presentation/widgets/safe_spending_hero.dart';
import 'package:monivo/features/dashboard/presentation/widgets/safe_to_spend_copy.dart';
import 'package:monivo/features/dashboard/presentation/widgets/spending_track.dart';

import 'safe_to_spend_fixtures.dart';

void main() {
  Widget harness(BudgetDailyLimitEntity value) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: SingleChildScrollView(child: SafeSpendingHero(limit: value)),
    ),
  );

  group('with safe-to-spend', () {
    for (final entry in runningStatusFixtures.entries) {
      testWidgets('shows the ${entry.key} status chip', (tester) async {
        final entity = entry.value();
        expect(entity.status.name, entry.key);
        await tester.pumpWidget(harness(limitFor(entity)));
        await tester.pumpAndSettle();

        expect(
          find.text(SafeToSpendCopy.statusLabel(entity.status)),
          findsOneWidget,
        );
        // The legacy status labels never appear.
        expect(find.text('Near limit'), findsNothing);
        expect(find.text('Over limit'), findsNothing);
      });
    }

    test('labels every status distinctly', () {
      final labels = SafeToSpendStatus.values
          .map(SafeToSpendCopy.statusLabel)
          .toSet();
      expect(labels, hasLength(SafeToSpendStatus.values.length));
      expect(labels, contains('Spend carefully'));
      expect(labels, contains("Over today's amount"));
    });

    testWidgets('the ledger: left today first, then the sum behind it', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(limitFor(safeToSpend(periodSpent: 250, todaySpent: 250))),
      );
      await tester.pumpAndSettle();

      // The figure, then the sum: today's amount − spent today = left today.
      expect(find.text("Today's Safe Spending"), findsOneWidget);
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.text('Left today'), findsNWidgets(2)); // label + result
      expect(find.text('₹750'), findsNWidgets(2)); // figure + result
      expect(find.text('₹1,000'), findsOneWidget);
      expect(find.text('₹250'), findsOneWidget);
      final track = tester.widget<SpendingTrack>(find.byType(SpendingTrack));
      expect((track.spent, track.target), (250.0, 1000.0));
      // The large figure comes first and starts on the page's edge, as the
      // label above it does: nothing is centred.
      final figure = find.text('₹750').first;
      expect(
        tester.getTopLeft(figure).dy,
        lessThan(tester.getTopLeft(find.text("Today's Safe Spending")).dy),
      );
      expect(
        tester.getTopLeft(figure).dx,
        tester.getTopLeft(find.text('Left today').first).dx,
      );
      // The budget as a whole moved to the Budget tab (blueprint).
      expect(find.text('₹21,750 left of ₹22,000'), findsNothing);
      expect(find.text('This week'), findsNothing);
    });

    testWidgets('over today: the middle says so in caution, never red', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(limitFor(safeToSpend(periodSpent: 1400, todaySpent: 1400))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Over today'), findsNWidgets(2)); // label + result
      expect(find.text('Left today'), findsNothing);
      expect(find.text('₹400'), findsNWidgets(2));
      // Going over today's amount is recoverable, so it is caution (amber);
      // red is reserved for money already gone.
      final label = tester.widget<Text>(find.text('Over today').first);
      final tokens = AppTheme.lightTheme.extension<AppColorTokens>()!;
      expect(label.style?.color, tokens.warning);
      expect(label.style?.color, isNot(AppTheme.lightTheme.colorScheme.error));
    });

    testWidgets('an overspend says how much less each later day gets', (
      tester,
    ) async {
      // 1,400 spent of 1,000 today, 22 days left: 400 over, spread over 21.
      await tester.pumpWidget(
        harness(limitFor(safeToSpend(periodSpent: 1400, todaySpent: 1400))),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("That's about ₹19.05 less on each of the next 21 days."),
        findsOneWidget,
      );
      // The spread replaces the generic over-today explanation, so the hero
      // does not say the same thing twice.
      expect(
        find.textContaining("more than today's safe amount"),
        findsNothing,
      );
    });

    testWidgets('offers the working only when it can be opened', (
      tester,
    ) async {
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SafeSpendingHero(
                limit: limitFor(safeToSpend()),
                onShowWorking: () => opened++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("How it's worked out"));
      expect(opened, 1);

      // Without a way to open it, the link isn't offered.
      await tester.pumpWidget(harness(limitFor(safeToSpend())));
      await tester.pumpAndSettle();
      expect(find.text("How it's worked out"), findsNothing);
    });

    testWidgets('OMR 7.600 renders with its fils, never rounded up to 8', (
      tester,
    ) async {
      // 167.200 over 22 days = 7.600 a day.
      final entity = safeToSpend(currency: 'OMR', amount: 167.2);
      expect(entity.dailySafeToSpend, closeTo(7.6, 1e-9));
      await tester.pumpWidget(harness(limitFor(entity)));
      await tester.pumpAndSettle();

      // The figure keeps its fils (with a left-to-right mark after the
      // Arabic-script symbol, so the digits stay after it).
      final expected = AppMoney.format(7.6, currency: 'OMR', floored: true);
      expect(expected, endsWith('7.600'));
      expect(find.text(expected), findsWidgets);
      expect(
        find.text(AppMoney.format(8, currency: 'OMR', floored: true)),
        findsNothing,
      );
    });

    testWidgets('a fractional safe amount is floored, never rounded up', (
      tester,
    ) async {
      // 1,000 / 3 days on 29 Aug = 333.333… → ₹333.33 (not ₹333.34/₹333).
      final entity = safeToSpend(amount: 1000, today: DateTime(2026, 8, 29));
      await tester.pumpWidget(harness(limitFor(entity)));
      await tester.pumpAndSettle();

      // Left today (figure and result) and today's amount, all floored.
      expect(find.text('₹333.33'), findsNWidgets(3));
      expect(find.text('₹333.34'), findsNothing);
    });

    testWidgets('bill payments today get a caption and are not spent today', (
      tester,
    ) async {
      final entity = safeToSpend(
        amount: 37000,
        periodSpent: 15000,
        todaySpent: 15000,
        committedInPeriod: 15000,
        committedToday: 15000,
      );
      expect(entity.dailySafeToSpend, closeTo(1000, 1e-9));
      await tester.pumpWidget(harness(limitFor(entity)));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Bill payments today (₹15,000) are already counted in your bills "
          "and don't use today's amount.",
        ),
        findsOneWidget,
      );
      // Nothing of today's amount is used: the whole of it is left.
      // Today's amount, and all of it left (figure and result).
      expect(find.text('₹1,000'), findsNWidgets(3));
      expect(find.text('₹0'), findsOneWidget); // spent today
      expect(tester.widget<SpendingTrack>(find.byType(SpendingTrack)).spent, 0);
    });

    testWidgets('shows one explanation line for the top reason', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          limitFor(
            safeToSpend(
              commitments: [bill('rent', 25000, DateTime(2026, 8, 25))],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Bills and money set aside are ₹3,000 more than what's left in "
          'this budget.',
        ),
        findsOneWidget,
      );
      // Lower-priority reasons are not shown as a second line.
      expect(find.textContaining('lower because of bills'), findsNothing);
    });

    testWidgets('at risk: one short sentence under the chip (blueprint)', (
      tester,
    ) async {
      final entity = runningStatusFixtures['budgetAtRisk']!();
      await tester.pumpWidget(harness(limitFor(entity)));
      await tester.pumpAndSettle();

      final line = find.textContaining('At this pace the budget ends about ');
      expect(line, findsOneWidget);
      expect(tester.widget<Text>(line).data, endsWith(' short.'));
      // Whole rupees: a forecast, not a record.
      expect(tester.widget<Text>(line).data, isNot(contains('.0')));
      expect(find.textContaining('At your average so far'), findsNothing);
    });

    testWidgets('reads the figures as one merged label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(limitFor(safeToSpend(periodSpent: 250, todaySpent: 250))),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(
          RegExp(
            r"^Today's Safe Spending, ₹1,000\. On track\. Groceries, until "
            r'31 August\. Spent today ₹250, left today ₹750\.',
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
  group('narrow screens with large text (review: title row overflowed)', () {
    for (final width in [320.0, 360.0]) {
      for (final entry in runningStatusFixtures.entries) {
        testWidgets('${entry.key} at ${width.toInt()}dp and 200% text', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 800),
                  textScaler: const TextScaler.linear(2),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    // The dashboard's 16dp page gutter.
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SafeSpendingHero(limit: limitFor(entry.value())),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          // The status label is shown whole.
          final label = SafeToSpendCopy.statusLabel(entry.value().status);
          expect(find.text(label), findsOneWidget);
        });
      }
    }
  });

  group('the bar says what it measures (UX-071)', () {
    testWidgets('with no amount today the bar is all track', (tester) async {
      final entity = runningStatusFixtures['overcommitted']!();
      expect(entity.dailySafeToSpend, 0);
      await tester.pumpWidget(harness(limitFor(entity)));
      await tester.pumpAndSettle();

      final track = tester.widget<SpendingTrack>(find.byType(SpendingTrack));
      expect((track.spent, track.target), (0.0, 0.0));
      expect(find.byType(AppTrack), findsNothing);
    });

    test('the info sheet explains the bar', () {
      final notes = DashboardInfo.safeSpending('INR').additionalNotes!;
      expect(notes, contains("The bar is today's amount"));
      expect(notes, contains('the extra in amber'));
    });
  });
}
