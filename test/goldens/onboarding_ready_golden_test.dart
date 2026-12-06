@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/widgets/ready_step_widget.dart';

import '../features/onboarding/presentation/ready_harness.dart';
import 'golden_harness.dart';

/// Ready (the spec, `design-artifacts/onboarding/HANDOVER.md` §2.4), under
/// the chrome as the onboarding screen shows it, on Sat 5 Dec 2026: the
/// default draft, a start still to come, a long name and no amount.
void main() {
  setUp(() => ReadyStepWidget.clock = () => readyToday);
  tearDown(() => ReadyStepWidget.clock = DateTime.now);

  Future<void> golden(
    WidgetTester tester,
    String name,
    OnboardingBloc Function() make,
  ) async {
    final bloc = make();
    // Settle the draft's events.
    await tester.pump();
    await expectGoldenMatrix(tester, name, ReadyHost(bloc: bloc));
  }

  testWidgets('onboarding ready', (tester) async {
    await golden(tester, 'onboarding_ready', readyBloc);
  }, skip: goldenSkip);

  testWidgets('onboarding ready, not started', (tester) async {
    await golden(
      tester,
      'onboarding_ready_not_started',
      () => readyBloc(start: DateTime(2026, 12, 7)),
    );
  }, skip: goldenSkip);

  testWidgets('onboarding ready, long name', (tester) async {
    await golden(
      tester,
      'onboarding_ready_long_name',
      () => readyBloc(name: 'Family holiday in the hills with grandma'),
    );
  }, skip: goldenSkip);

  testWidgets('onboarding ready, no amount', (tester) async {
    await golden(
      tester,
      'onboarding_ready_no_amount',
      () => readyBloc(amount: ''),
    );
  }, skip: goldenSkip);
}
