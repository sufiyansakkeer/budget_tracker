import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/pages/onboarding_screen.dart';
import 'package:monivo/features/onboarding/presentation/widgets/amount_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/dates_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';

import 'onboarding_fakes.dart';

/// Creating the budget waits until the test lets it fail.
class _SlowOnboardingRepository extends FakeOnboardingRepository {
  final gate = Completer<void>();

  @override
  Future<void> createInitialBudget(BudgetEntity budget) => gate.future;
}

/// The four-step flow through the real screen: the page move, Back, the
/// chrome, focus once a move settles, and returning to Ready after an
/// edit (UX-094, UX-104, UX-111 kept from the seven-step flow).
void main() {
  late _SlowOnboardingRepository onboardingRepository;
  late OnboardingBloc bloc;

  // Made inside each test, so the bloc's async work runs in the test's
  // fake-async zone and under pump.
  void makeBloc({DateTime Function()? clock}) {
    onboardingRepository = _SlowOnboardingRepository();
    bloc = buildOnboardingBloc(
      onboardingRepository: onboardingRepository,
      clock: clock ?? () => DateTime(2026, 12, 5, 10),
    );
    if (getIt.isRegistered<OnboardingBloc>()) {
      getIt.unregister<OnboardingBloc>();
    }
    getIt.registerFactory<OnboardingBloc>(() => bloc);
  }

  tearDown(() async {
    await getIt.reset();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    bool reducedMotion = false,
    DateTime Function()? clock,
  }) async {
    makeBloc(clock: clock);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: const OnboardingScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    // Ready's rows scroll under its pinned button on the 800×600 surface.
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder.hitTestable());
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tapVisible(tester, find.byKey(Key(key)));

  /// Welcome → Amount (with an amount) → Dates → Ready.
  Future<void> goToReady(WidgetTester tester) async {
    await tapKey(tester, 'welcomeSetUpButton');
    bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'amountContinueButton');
    await tapKey(tester, 'datesContinueButton');
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);
  }

  String? focusedLabel() => FocusManager.instance.primaryFocus?.debugLabel;

  testWidgets('UX-104: steps change under reduced motion without asserting', (
    tester,
  ) async {
    await pumpScreen(tester, reducedMotion: true);

    await tester.tap(find.byKey(const Key('welcomeSetUpButton')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(bloc.state.currentPageIndex, OnboardingStep.amount);
    // No move: Amount is alone on screen at once, under the chrome.
    expect(find.text('See what you can spend today.'), findsNothing);
    expect(find.text('How much is your budget?'), findsOneWidget);
    expect(find.byKey(OnboardingChrome.backKey).hitTestable(), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(bloc.state.currentPageIndex, OnboardingStep.welcome);
  });

  testWidgets('the page move: both screens mid-move, the leaving one inert', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('welcomeSetUpButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('See what you can spend today.'), findsOneWidget);
    expect(find.text('How much is your budget?'), findsOneWidget);
    // The leaving Welcome takes no taps.
    expect(
      find.byKey(const Key('welcomeSetUpButton')).hitTestable(),
      findsNothing,
    );

    await tester.pumpAndSettle();
    expect(find.text('See what you can spend today.'), findsNothing);
    expect(find.text('How much is your budget?'), findsOneWidget);
  });

  testWidgets('Welcome has no chrome; the other steps do, with one progress '
      'element', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScreen(tester);
    expect(find.byKey(OnboardingChrome.backKey).hitTestable(), findsNothing);
    expect(find.bySemanticsLabel('Setting up your budget'), findsNothing);

    await tapKey(tester, 'welcomeSetUpButton');
    expect(find.byKey(OnboardingChrome.backKey).hitTestable(), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(OnboardingChrome.progressKey)),
      matchesSemantics(label: 'Setting up your budget', value: 'Step 1 of 3'),
    );

    // The chrome's Back goes back a step.
    await tapVisible(tester, find.byKey(OnboardingChrome.backKey));
    expect(bloc.state.currentPageIndex, OnboardingStep.welcome);
    expect(find.text('See what you can spend today.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Continue is blocked on Amount until there is an amount', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tapKey(tester, 'welcomeSetUpButton');

    await tapKey(tester, 'amountContinueButton');
    expect(bloc.state.currentPageIndex, OnboardingStep.amount);

    bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'amountContinueButton');
    expect(bloc.state.currentPageIndex, OnboardingStep.dates);
    expect(
      tester.getSemantics(find.byKey(OnboardingChrome.progressKey)),
      matchesSemantics(label: 'Setting up your budget', value: 'Step 2 of 3'),
    );
  });

  testWidgets('UX-111: the new screen takes focus once the move settles', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('welcomeSetUpButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-move: Amount is built but not focused.
    expect(focusedLabel(), isNot('onboarding step 1'));

    await tester.pumpAndSettle();
    // Amount itself, so a hardware keyboard types at once.
    expect(focusedLabel(), 'onboarding step 1');

    bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('amountContinueButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(focusedLabel(), isNot('onboarding step 2'));
    await tester.pumpAndSettle();
    // Dates: its heading.
    expect(focusedLabel(), 'onboarding step 2');
  });

  testWidgets('UX-111: under reduced motion the screen focuses at once', (
    tester,
  ) async {
    await pumpScreen(tester, reducedMotion: true);
    await tester.tap(find.byKey(const Key('welcomeSetUpButton')));
    await tester.pump();
    await tester.pump();
    expect(focusedLabel(), 'onboarding step 1');
  });

  testWidgets('a Ready row goes back to its screen, and Continue comes '
      'straight back to Ready', (tester) async {
    await pumpScreen(tester);
    await goToReady(tester);

    await tapKey(tester, 'readyRowDays');
    expect(bloc.state.currentPageIndex, OnboardingStep.dates);
    await tapKey(tester, 'datesContinueButton');
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);

    // Amount (and Currency) skip Dates on the way back.
    await tapKey(tester, 'readyRowAmount');
    expect(bloc.state.currentPageIndex, OnboardingStep.amount);
    await tapKey(tester, 'amountContinueButton');
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);

    await tapKey(tester, 'readyRowCurrency');
    expect(bloc.state.currentPageIndex, OnboardingStep.amount);
    await tapKey(tester, 'amountContinueButton');
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back from a step opened on Ready returns to Ready, keeping '
      'what was typed; the step says Done', (tester) async {
    await pumpScreen(tester);
    await goToReady(tester);

    await tapKey(tester, 'readyRowAmount');
    expect(bloc.state.currentPageIndex, OnboardingStep.amount);
    expect(find.text(AmountCopy.done), findsOneWidget);
    expect(find.textContaining(AmountCopy.chooseNext), findsNothing);
    bloc.add(const OnboardingBudgetInputChangedEvent('32000'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(OnboardingChrome.backKey));
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);
    expect(bloc.state.parsedBudget, 32000);

    // The system gesture does the same, from Days.
    await tapKey(tester, 'readyRowDays');
    expect(bloc.state.currentPageIndex, OnboardingStep.dates);
    expect(find.text(AmountCopy.done), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);

    // Once back on Ready, Back walks the flow as before.
    await tapVisible(tester, find.byKey(OnboardingChrome.backKey));
    expect(bloc.state.currentPageIndex, OnboardingStep.dates);
    expect(find.text('Continue'), findsOneWidget);
  });

  group('the row a detour came from is tinted on Ready', () {
    double tint(WidgetTester tester, String term) => tester
        .widget<FadeTransition>(find.byKey(ValueKey('$term tint')))
        .opacity
        .value;

    testWidgets('it fades once Ready is back', (tester) async {
      await pumpScreen(tester);
      await goToReady(tester);
      expect(tint(tester, 'Currency'), 0);

      await tapKey(tester, 'readyRowCurrency');
      await tester.tap(find.byKey(OnboardingChrome.backKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tint(tester, 'Currency'), 1);
      expect(tint(tester, 'Amount'), 0);
      await tester.pumpAndSettle();
      expect(tint(tester, 'Currency'), 0);
    });

    testWidgets('with reduced motion it stays, without fading', (tester) async {
      await pumpScreen(tester, reducedMotion: true);
      await goToReady(tester);
      await tapKey(tester, 'readyRowDays');
      await tapVisible(tester, find.byKey(OnboardingChrome.backKey));
      expect(bloc.state.currentPageIndex, OnboardingStep.ready);
      expect(tint(tester, 'Days'), 1);
    });
  });

  group('the currency from the phone, under a real MaterialApp', () {
    Future<void> onPhoneIn(WidgetTester tester, String country) async {
      tester.platformDispatcher.localeTestValue = Locale('en', country);
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpScreen(tester);
    }

    testWidgets('a phone set to India starts in rupees', (tester) async {
      await onPhoneIn(tester, 'IN');
      expect(bloc.state.selectedCurrency.code, 'INR');
      expect(find.textContaining('₹30,000'), findsWidgets);
      await tapKey(tester, 'welcomeSetUpButton');
      expect(
        find.textContaining(AmountCopy.fallbackCurrency('₹')),
        findsNothing,
      );
    });

    testWidgets('a phone in the eurozone starts in euros', (tester) async {
      await onPhoneIn(tester, 'DE');
      expect(bloc.state.selectedCurrency.code, 'EUR');
    });

    testWidgets('a region with none of the currencies shows rupees and '
        'says so on Amount', (tester) async {
      await onPhoneIn(tester, 'BR');
      expect(bloc.state.selectedCurrency.code, 'INR');
      await tapKey(tester, 'welcomeSetUpButton');
      expect(find.text(AmountCopy.fallbackCurrency('₹')), findsOneWidget);
    });
  });

  testWidgets('Dates left open past midnight says the new day and what moved', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 5, 23, 50);
    DatesStepWidget.clock = () => now;
    addTearDown(() => DatesStepWidget.clock = DateTime.now);
    await pumpScreen(tester, clock: () => now);
    await tapKey(tester, 'welcomeSetUpButton');
    bloc.add(const OnboardingBudgetInputChangedEvent('31000'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'amountContinueButton');
    expect(find.text(DatesStepWidget.movedBoth), findsNothing);

    now = DateTime(2026, 12, 6, 0, 20);
    RefreshBuses.day.notifyChanged();
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 6));
    expect(find.text(DatesStepWidget.movedBoth), findsOneWidget);
    expect(find.textContaining('Starts today,'), findsOneWidget);
    expect(find.textContaining('Sun'), findsWidgets);
  });

  testWidgets('UX-094: Back is locked while the budget is created', (
    tester,
  ) async {
    await pumpScreen(tester);
    await goToReady(tester);

    await tester.tap(find.byKey(const Key('createBudgetButton')));
    await tester.pump();
    expect(bloc.state.status, OnboardingStatus.loading);

    // The chrome's Back rests at .38 and takes no taps.
    final back = tester.widget<IconButton>(
      find.byKey(OnboardingChrome.backKey),
    );
    expect(back.onPressed, isNull);
    final dim = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(OnboardingChrome.backKey),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(dim.opacity, 0.38);

    // System Back does nothing either.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(bloc.state.currentPageIndex, OnboardingStep.ready);

    // Once creating fails, the snack says so and Back works again.
    onboardingRepository.gate.completeError('disk full');
    await tester.pumpAndSettle();
    expect(bloc.state.status, OnboardingStatus.failure);
    expect(
      find.text("Couldn't create your budget. Try again."),
      findsOneWidget,
    );
    expect(
      tester.widget<IconButton>(find.byKey(OnboardingChrome.backKey)).onPressed,
      isNotNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(bloc.state.currentPageIndex, OnboardingStep.dates);
  });

  testWidgets('the chrome leaves when Create starts and comes back on a '
      'failure', (tester) async {
    await pumpScreen(tester);
    await goToReady(tester);

    double chromeOpacity() => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byType(OnboardingChrome),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    expect(chromeOpacity(), 1);

    await tester.tap(find.byKey(const Key('createBudgetButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(chromeOpacity(), 0);

    onboardingRepository.gate.completeError('disk full');
    await tester.pumpAndSettle();
    expect(chromeOpacity(), 1);
  });
}
