@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/widgets/amount_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';

import '../features/onboarding/presentation/onboarding_fakes.dart';
import 'golden_harness.dart';

/// The Amount screen (the spec, `design-artifacts/onboarding/HANDOVER.md`
/// §2.2 and §6), under the flow's chrome. "Today" is Sat 5 Dec 2026; the
/// draft runs 5 Dec – 4 Jan 2027 (31 days).
final DateTime _today = DateTime(2026, 12, 5, 9);

Future<Widget> _screen(
  WidgetTester tester,
  List<OnboardingEvent> events,
) async {
  AmountStepWidget.clock = () => _today;
  addTearDown(() => AmountStepWidget.clock = DateTime.now);
  final bloc = buildOnboardingBloc(clock: () => _today);
  events.forEach(bloc.add);
  await tester.pump();
  return BlocProvider.value(
    value: bloc,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: OnboardingChrome.height,
              child: OnboardingChrome(
                step: OnboardingStep.amount,
                onBack: () {},
              ),
            ),
            Expanded(child: AmountStepWidget(onContinue: () {})),
          ],
        ),
      ),
    ),
  );
}

const _omr = OnboardingCurrencySelectedEvent(code: 'OMR', symbol: '\u20C4');

void main() {
  testWidgets('onboarding amount, empty', (tester) async {
    await expectGoldenMatrix(
      tester,
      'onboarding_amount_empty',
      await _screen(tester, const []),
    );
  }, skip: goldenSkip);

  testWidgets('onboarding amount, typed', (tester) async {
    await expectGoldenMatrix(
      tester,
      'onboarding_amount_typed',
      await _screen(tester, const [OnboardingBudgetInputChangedEvent('30000')]),
    );
  }, skip: goldenSkip);

  testWidgets('onboarding amount, Omani rials', (tester) async {
    await expectGoldenMatrix(
      tester,
      'onboarding_amount_omr',
      await _screen(tester, const [
        _omr,
        OnboardingBudgetInputChangedEvent('600'),
      ]),
    );
  }, skip: goldenSkip);

  // OMR 600.125 changed to rupees: too many decimals, shown at once, and
  // Continue blocked.
  testWidgets('onboarding amount, blocked', (tester) async {
    await expectGoldenMatrix(
      tester,
      'onboarding_amount_blocked',
      await _screen(tester, const [
        _omr,
        OnboardingBudgetInputChangedEvent('600.125'),
        OnboardingCurrencySelectedEvent(code: 'INR', symbol: '\u20B9'),
      ]),
    );
  }, skip: goldenSkip);
}
