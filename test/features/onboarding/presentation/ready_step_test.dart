import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/handoff/ready_hand_off.dart';
import 'package:monivo/features/onboarding/presentation/pages/onboarding_screen.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:monivo/features/onboarding/presentation/widgets/ready_step_widget.dart';

import 'onboarding_fakes.dart';
import 'ready_harness.dart';

/// Creating the budget waits until the test lets it finish.
class _SlowOnboardingRepository extends FakeOnboardingRepository {
  final gate = Completer<void>();

  @override
  Future<void> createInitialBudget(BudgetEntity budget) => gate.future;
}

/// Ready (the spec, `design-artifacts/onboarding/HANDOVER.md` §2.4 and §6):
/// its words, the name, the rows, the blocked CTA, and through the real
/// onboarding screen the return from a row, the Back lock and a failed
/// write.
void main() {
  Finder key(String k) => find.byKey(Key(k));
  String nameText(WidgetTester tester) =>
      tester.widget<TextField>(key('readyNameField')).controller!.text;

  group('on its own', () {
    testWidgets('says the draft in the spec’s words', (tester) async {
      final semantics = tester.ensureSemantics();
      final bloc = readyBloc();
      await pumpReadyApp(tester, bloc);

      expect(find.text(ReadyStepWidget.heading), findsOneWidget);
      expect(
        find.bySemanticsLabel('Today’s Safe Spending: ₹967.74 today'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Amount: ₹30,000 in total. Change'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Days: 31 days, Sat 5 Dec to '
          'Mon 4 Jan 2027. Change',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Currency: Indian Rupee (INR). Change'),
        findsOneWidget,
      );
      // The name is the suggestion until changed; no reason, CTA usable.
      expect(nameText(tester), 'December');
      expect(key('readyReason'), findsNothing);
      semantics.dispose();
    });

    testWidgets('a day’s amount says both figures', (tester) async {
      final bloc = readyBloc(amount: '1000', byDay: true);
      await pumpReadyApp(tester, bloc);
      expect(find.text('₹1,000 a day, ₹31,000 in total'), findsOneWidget);
    });

    testWidgets('an empty name shows the hint and saves the suggestion', (
      tester,
    ) async {
      final repository = FakeOnboardingRepository();
      final bloc = readyBloc(
        name: 'Holidays',
        onboardingRepository: repository,
      );
      await pumpReadyApp(tester, bloc);
      expect(nameText(tester), 'Holidays');
      expect(key('readyNameHint'), findsNothing);

      await tester.tap(key('readyNameField'));
      await tester.pump();
      await tester.enterText(key('readyNameField'), '');
      await tester.pump();
      expect(
        find.text('If you leave it empty, it’s called “December”.'),
        findsOneWidget,
      );
      expect(bloc.state.budgetNameInput, '');

      // Done commits: the suggestion shows again, and is what is saved.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(key('readyNameHint'), findsNothing);
      expect(nameText(tester), 'December');

      await tester.tap(key('createBudgetButton'));
      await pumpFor(tester, 1200);
      await tester.pumpAndSettle();
      expect(repository.createdBudget?.name, 'December');
    });

    testWidgets('the name is capped at 40 characters', (tester) async {
      final bloc = readyBloc();
      await pumpReadyApp(tester, bloc);
      await tester.tap(key('readyNameField'));
      await tester.enterText(key('readyNameField'), 'a' * 50);
      await tester.pump();
      expect(bloc.state.budgetNameInput.length, OnboardingState.nameMaxLength);
    });

    testWidgets('no amount: a dash, the reason as an alert, the CTA '
        'blocked but tappable', (tester) async {
      final semantics = tester.ensureSemantics();
      final bloc = readyBloc(amount: '');
      await pumpReadyApp(tester, bloc);

      expect(find.bySemanticsLabel('No amount yet'), findsOneWidget);
      expect(find.text(ReadyFacts.noAmountLine), findsOneWidget);
      expect(find.text(ReadyFacts.amountReason), findsOneWidget);
      expect(
        tester
            .getSemantics(key('readyReason'))
            .hasFlag(SemanticsFlag.isLiveRegion),
        isTrue,
      );

      // A blocked tap explains instead of creating.
      final button = tester.widget<FilledButton>(key('createBudgetButton'));
      expect(button.onPressed, isNotNull);
      await tester.tap(key('createBudgetButton'));
      await tester.pumpAndSettle();
      expect(bloc.state.status, OnboardingStatus.initial);
      expect(find.byKey(ReadyHandOff.layerKey), findsNothing);
      semantics.dispose();
    });

    testWidgets('a row tap asks to edit its step', (tester) async {
      final edits = <int>[];
      final bloc = readyBloc();
      await pumpReadyApp(tester, bloc, edits: edits);
      await tester.tap(key('readyRowAmount'));
      await tester.tap(key('readyRowDays'));
      await tester.tap(key('readyRowCurrency'));
      expect(edits, [
        OnboardingStep.amount,
        OnboardingStep.dates,
        OnboardingStep.amount,
      ]);
      // Rows are at least 64 dp tall.
      expect(tester.getSize(key('readyRowDays')).height, greaterThan(63.9));
    });

    testWidgets('the Days row never splits a date at 2.0 text', (tester) async {
      // 5 Dec 2026 to 5 Mar 2027: 91 days.
      final bloc = readyBloc(days: 91);
      await pumpReadyApp(tester, bloc, textScale: 2);
      expect(tester.takeException(), isNull);

      final text = find.descendant(
        of: key('readyRowDays'),
        matching: find.textContaining('91 days'),
      );
      expect(text, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(text);
      final value = paragraph.text.toPlainText();
      expect(value, '91 days, Sat 5 Dec to Fri 5 Mar 2027');
      for (final date in ['Sat 5 Dec', 'Fri 5 Mar 2027']) {
        final at = value.indexOf(date);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: at, extentOffset: at + date.length),
        );
        final tops = boxes.map((b) => b.top.round()).toSet();
        expect(tops, hasLength(1), reason: '"$date" splits across lines');
      }
      // And the row did wrap at this size (the test means something).
      expect(paragraph.size.height, greaterThan(40));
    });

    testWidgets('a start still to come says "a day from"', (tester) async {
      final semantics = tester.ensureSemantics();
      final bloc = readyBloc(start: DateTime(2026, 12, 7));
      await pumpReadyApp(tester, bloc);
      expect(
        find.bySemanticsLabel('₹967.74 a day from Monday 7 December'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('in the onboarding screen', () {
    late OnboardingBloc bloc;

    tearDown(() async {
      ReadyStepWidget.clock = DateTime.now;
      await getIt.reset();
    });

    Future<void> pumpScreen(
      WidgetTester tester, {
      FakeOnboardingRepository? onboardingRepository,
      FakeBudgetRepository? budgetRepository,
    }) async {
      ReadyStepWidget.clock = () => readyToday;
      bloc = buildOnboardingBloc(
        onboardingRepository: onboardingRepository,
        budgetRepository: budgetRepository,
        clock: () => readyToday,
      );
      if (getIt.isRegistered<OnboardingBloc>()) {
        getIt.unregister<OnboardingBloc>();
      }
      getIt.registerFactory<OnboardingBloc>(() => bloc);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const OnboardingScreen()),
      );
      await tester.pumpAndSettle();
      await tester.tap(key('welcomeSetUpButton').hitTestable());
      await tester.pumpAndSettle();
      bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
      await tester.pumpAndSettle();
      await tester.tap(key('amountContinueButton').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(key('datesContinueButton').hitTestable());
      await tester.pumpAndSettle();
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);
    }

    Future<void> tapKey(WidgetTester tester, String k) async {
      await tester.tap(key(k).hitTestable());
      await tester.pumpAndSettle();
    }

    testWidgets('each row goes back to its screen and Continue returns to '
        'Ready', (tester) async {
      await pumpScreen(tester);

      await tapKey(tester, 'readyRowAmount');
      expect(bloc.state.currentPageIndex, OnboardingStep.amount);
      await tapKey(tester, 'amountContinueButton');
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);

      await tapKey(tester, 'readyRowDays');
      expect(bloc.state.currentPageIndex, OnboardingStep.dates);
      await tapKey(tester, 'datesContinueButton');
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);

      await tapKey(tester, 'readyRowCurrency');
      expect(bloc.state.currentPageIndex, OnboardingStep.amount);
      await tapKey(tester, 'amountContinueButton');
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);
    });

    testWidgets('Create locks Back and makes the rows inert', (tester) async {
      final repository = _SlowOnboardingRepository();
      await pumpScreen(tester, onboardingRepository: repository);

      await tester.tap(key('createBudgetButton'));
      await tester.pump();
      expect(bloc.state.status, OnboardingStatus.loading);
      expect(
        tester
            .widget<IconButton>(find.byKey(OnboardingChrome.backKey))
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);

      // The rows take no taps while the budget is created.
      await tester.tap(key('readyRowDays'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);

      repository.gate.completeError('disk full');
      await tester.pumpAndSettle();
    });

    testWidgets('a failed write restores Ready with the snack', (tester) async {
      final budgets = FakeBudgetRepository()..failActivations = 1;
      await pumpScreen(tester, budgetRepository: budgets);

      await tester.tap(key('createBudgetButton'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pumpAndSettle();

      expect(bloc.state.status, OnboardingStatus.failure);
      expect(
        find.text("Couldn't create your budget. Try again."),
        findsOneWidget,
      );
      // The layer has faded out; Ready is whole and usable again.
      expect(find.byKey(ReadyHandOff.layerKey), findsNothing);
      for (final k in ['readyHero', 'createBudgetButton', 'readyRowDays']) {
        final opacities = tester
            .widgetList<Opacity>(
              find.ancestor(of: key(k), matching: find.byType(Opacity)),
            )
            .map((o) => o.opacity);
        expect(opacities.every((o) => o == 1), isTrue, reason: k);
      }
      expect(
        tester.widget<FilledButton>(key('createBudgetButton')).onPressed,
        isNotNull,
      );
      await tapKey(tester, 'readyRowDays');
      expect(bloc.state.currentPageIndex, OnboardingStep.dates);
    });
  });
}
