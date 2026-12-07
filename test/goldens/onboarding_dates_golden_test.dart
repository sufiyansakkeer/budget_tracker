@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/widgets/dates_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:monivo/features/onboarding/presentation/widgets/payday_sheet.dart';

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

  testWidgets('onboarding dates, a payday set', (tester) async {
    final bloc = await draft(tester, const [
      OnboardingPaydaySetEvent(OnboardingPayday.on(28)),
    ]);
    await expectGoldenMatrix(
      tester,
      'onboarding_dates_payday',
      screen(bloc),
    );
  }, skip: goldenSkip);

  testWidgets('onboarding payday sheet, payday too soon', (tester) async {
    final bloc = await draft(tester, const []);
    ({String figure, String word})? figure(DateTime end) {
      final preview = bloc.state
          .copyWith(endDate: end, clearDateValidationError: true)
          .safeToSpendPreview(today);
      if (preview == null) return null;
      return (
        figure: AppMoney.format(
          preview.dailySafeToSpend,
          currency: 'INR',
          floored: true,
        ),
        word: 'a day',
      );
    }

    await expectGoldenMatrix(
      tester,
      'onboarding_payday_sheet',
      Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            backgroundColor: theme.bottomSheetTheme.modalBarrierColor,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Material(
                color:
                    theme.bottomSheetTheme.backgroundColor ??
                    theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 700),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: PaydaySheet(
                      start: today,
                      today: today,
                      minDays: 2,
                      // Sun 6 Dec is tomorrow: too soon.
                      initial: const OnboardingPayday.on(6),
                      figureFor: figure,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }, skip: goldenSkip);
}
