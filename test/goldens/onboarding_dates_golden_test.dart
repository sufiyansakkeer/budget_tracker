@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/widgets/dates_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';

import '../features/onboarding/presentation/onboarding_fakes.dart';
import 'golden_harness.dart';

/// The onboarding Dates screen (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3 and §6 goldens), on
/// Saturday 5 December 2026 with ₹30,000.
void main() {
  final today = DateTime(2026, 12, 5, 9);

  setUp(() => DatesStepWidget.clock = () => today);
  tearDown(() => DatesStepWidget.clock = DateTime.now);

  Future<OnboardingBloc> draft(
    WidgetTester tester,
    List<OnboardingEvent> events,
  ) async {
    final bloc = buildOnboardingBloc(clock: () => today)
      ..add(const OnboardingBudgetInputChangedEvent('30000'));
    for (final e in events) {
      bloc.add(e);
    }
    // Closing inside a widget test hangs; let it close on its own.
    addTearDown(() => bloc.close());
    await tester.pump();
    return bloc;
  }

  Widget screen(OnboardingBloc bloc) => BlocProvider.value(
    value: bloc,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            OnboardingChrome(step: 2, onBack: () {}),
            Expanded(
              child: DatesStepWidget(onContinue: () {}, playEntrance: false),
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('onboarding dates', (tester) async {
    final bloc = await draft(tester, const []);
    await expectGoldenMatrix(tester, 'onboarding_dates', screen(bloc));
  }, skip: goldenSkip);

  testWidgets('onboarding dates, a start that has passed', (tester) async {
    final bloc = await draft(tester, [
      OnboardingStartDateChangedEvent(DateTime(2026, 11, 25)),
      const OnboardingPeriodLengthChangedEvent(23),
    ]);
    await expectGoldenMatrix(
      tester,
      'onboarding_dates_past_start',
      screen(bloc),
    );
  }, skip: goldenSkip);

  testWidgets('onboarding dates, a year', (tester) async {
    final bloc = await draft(tester, const [
      OnboardingPeriodLengthChangedEvent(366),
    ]);
    await expectGoldenMatrix(tester, 'onboarding_dates_year', screen(bloc));
  }, skip: goldenSkip);
}
