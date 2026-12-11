import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/widgets/ready_step_widget.dart';

import '../../../integration/app_harness.dart';
import 'ready_harness.dart';

/// The draft's "Today's Safe Spending" preview comes from the dashboard's
/// engine (review: the widget divided by its own day count, one
/// day short when the start carried a time of day, and rounded up), on the
/// day the dashboard will first show it: today, or the start if that is
/// later (UX-030: it used the start even when that had passed).
void main() {
  /// ₹2,400 from 8 Oct (stored as the moment onboarding ran, as older
  /// builds did) to 31 Oct: 24 calendar days, ₹100 a day.
  final draft = OnboardingState(
    budgetNameInput: 'Personal',
    monthlyBudgetInput: '2400',
    parsedBudget: 2400,
    startDate: DateTime(2026, 10, 8, 11, 20),
    endDate: DateTime(2026, 10, 31),
  );

  /// Onboarding runs on the start day, before the start and after it.
  final onStartDay = DateTime(2026, 10, 8, 9);
  final beforeStart = DateTime(2026, 10, 1, 9);
  final afterStart = DateTime(2026, 10, 10, 9);

  group('safeToSpendPreview', () {
    test('counts calendar days, not 24-hour spans', () {
      final firstDay = draft.safeToSpendPreview(onStartDay)!;
      // The old preview: (31 Oct 00:00 − 8 Oct 11:20).inDays + 1 = 23.
      expect(firstDay.totalDays, 24);
      expect(firstDay.remainingDays, 24);
      expect(firstDay.dailySafeToSpend, closeTo(100, 1e-9));
    });

    test('is the dashboard engine\'s figure for the same budget on its '
        'first day', () async {
      final app = await AppHarness.create();
      addTearDown(app.dispose);
      await app.addBudget(
        id: 'b',
        amount: draft.parsedBudget!,
        startDate: draft.startDate,
        endDate: draft.endDate,
      );

      final dashboard =
          (await app.getSafeToSpend(
                    budgetId: 'b',
                    referenceDate: DateTime(2026, 10, 8, 9),
                  )
                  as BudgetSuccess<SafeToSpendEntity>)
              .data;

      final preview = draft.safeToSpendPreview(onStartDay)!;
      expect(preview.totalDays, dashboard.totalDays);
      expect(preview.dailySafeToSpend, dashboard.dailySafeToSpend);
    });

    test('an uneven split keeps the exact quotient (display floors it)', () {
      final firstDay = draft
          .copyWith(parsedBudget: 1000)
          .safeToSpendPreview(onStartDay)!;
      expect(firstDay.dailySafeToSpend, closeTo(1000 / 24, 1e-9));
    });

    test('a start that has passed spreads the budget over the days left', () {
      final preview = draft.safeToSpendPreview(afterStart)!;
      expect(preview.totalDays, 24);
      expect(preview.remainingDays, 22);
      expect(preview.dailySafeToSpend, closeTo(2400 / 22, 1e-9));
    });

    test('a start still to come is previewed on its first day', () {
      final preview = draft.safeToSpendPreview(beforeStart)!;
      expect(preview.remainingDays, 24);
      expect(preview.dailySafeToSpend, closeTo(100, 1e-9));
    });

    test('is null while the dates are invalid', () {
      final invalid = draft.copyWith(
        endDate: DateTime(2026, 10, 1),
        dateValidationError: 'End date must be after start date',
      );
      expect(invalid.safeToSpendPreview(onStartDay), isNull);
    });
  });

  group('ReadyStepWidget', () {
    setUp(() => ReadyStepWidget.clock = () => onStartDay);
    tearDown(() => ReadyStepWidget.clock = DateTime.now);

    Future<void> pump(
      WidgetTester tester,
      OnboardingState state, {
      ThemeData? theme,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Scaffold(
          body: BlocProvider<OnboardingBloc>.value(
            value: StaticOnboardingBloc(state),
            child: ReadyStepWidget(onEdit: (_, _) {}, onCreate: () {}),
          ),
        ),
      ),
    );

    /// The Days row's value as drawn (dates keep non-breaking spaces).
    String days(WidgetTester tester) => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('readyRowDays')),
            matching: find.byType(Text),
          ),
        )
        .last
        .data!
        .replaceAll('\u00A0', ' ');

    testWidgets('shows the engine\'s day count and daily amount', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, draft);

      expect(days(tester), '24 days, Thu 8 Oct to Sat 31 Oct');
      expect(
        find.bySemanticsLabel('Today’s Safe Spending: ₹100.00 today'),
        findsOneWidget,
      );
      expect(find.textContaining('23 days'), findsNothing);
      semantics.dispose();
    });

    testWidgets('a start that has passed shows the days left (UX-030)', (
      tester,
    ) async {
      // The spec's case: ₹30,000 from Tue 1 Dec to Thu 31 Dec, seen on
      // Sat 5 Dec: ₹30,000 ÷ 27 = ₹1,111.11.
      ReadyStepWidget.clock = () => DateTime(2026, 12, 5, 9);
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        draft.copyWith(
          monthlyBudgetInput: '30000',
          parsedBudget: 30000,
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 31),
        ),
      );

      expect(days(tester), '27 of 31 days left, Tue 1 Dec to Thu 31 Dec');
      expect(
        find.bySemanticsLabel('Today’s Safe Spending: ₹1,111.11 today'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a start still to come says "a day from" (UX-030)', (
      tester,
    ) async {
      ReadyStepWidget.clock = () => beforeStart;
      final semantics = tester.ensureSemantics();
      await pump(tester, draft);

      expect(
        find.bySemanticsLabel('₹100.00 a day from Thursday 8 October'),
        findsOneWidget,
      );
      expect(
        find.text('From Thu\u00A08\u00A0Oct, fixed each day until midnight'),
        findsOneWidget,
      );
      expect(days(tester), '24 days, Thu 8 Oct to Sat 31 Oct');
      semantics.dispose();
    });

    testWidgets('never rounds the daily amount up', (tester) async {
      // ₹1,000 ÷ 24 = ₹41.666…: shown as ₹41.66, never ₹42 or ₹41.67.
      final semantics = tester.ensureSemantics();
      await pump(tester, draft.copyWith(parsedBudget: 1000));

      expect(
        find.bySemanticsLabel('Today’s Safe Spending: ₹41.66 today'),
        findsOneWidget,
      );
      expect(find.textContaining('41.67'), findsNothing);
      expect(find.textContaining('₹42'), findsNothing);
      semantics.dispose();
    });

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      testWidgets('meets tap target, label and contrast guidelines '
          '(${theme.brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, draft, theme: theme);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
