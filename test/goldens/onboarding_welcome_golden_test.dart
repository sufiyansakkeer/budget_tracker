@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/widgets/welcome_step_widget.dart';

import '../features/onboarding/presentation/onboarding_fakes.dart';
import 'golden_harness.dart';

/// Welcome at rest, the end of its arrival (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.1): the wheel with today's
/// share in the bar, the sum, Play again, the private line and the foot.
/// The harness removes animations, so it settles at rest.
void main() {
  testWidgets('onboarding welcome', (tester) async {
    await expectGoldenMatrix(
      tester,
      'onboarding_welcome',
      BlocProvider<OnboardingBloc>(
        create: (_) => buildOnboardingBloc(clock: () => DateTime(2026, 12, 6)),
        child: Scaffold(
          body: SafeArea(
            child: WelcomeStepWidget(onContinue: () {}, onRestore: () {}),
          ),
        ),
      ),
    );
  }, skip: goldenSkip);
}
