import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/widgets/amount_step_widget.dart';

import 'onboarding_fakes.dart';

/// The Amount screen's Continue against the number pad (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §6): usable after typing on
/// `amountPad_*`, after clear cycles and after hold-to-clear.
final DateTime _today = DateTime(2026, 12, 5, 9);

Future<(OnboardingBloc, List<int>)> _pump(WidgetTester tester) async {
  AmountStepWidget.clock = () => _today;
  addTearDown(() => AmountStepWidget.clock = DateTime.now);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 724);
  addTearDown(tester.view.reset);
  final bloc = buildOnboardingBloc(clock: () => _today);
  final continued = <int>[0];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: BlocProvider.value(
          value: bloc,
          child: AmountStepWidget(onContinue: () => continued[0]++),
        ),
      ),
    ),
  );
  await tester.pump();
  return (bloc, continued);
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key('amountPad_$key')));
  await tester.pump();
}

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.byKey(AmountStepWidget.continueKey));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Continue is usable after typing on the pad', (tester) async {
    final (bloc, continued) = await _pump(tester);
    await _continue(tester);
    expect(continued.single, 0);

    await _tap(tester, '5');
    await _tap(tester, '0');
    await _tap(tester, '0');
    expect(bloc.state.monthlyBudgetInput, '500');
    expect(bloc.state.isBudgetValid, isTrue);
    await _continue(tester);
    expect(continued.single, 1);
  });

  testWidgets('Continue is usable again after clear cycles', (tester) async {
    final (bloc, continued) = await _pump(tester);
    for (var cycle = 0; cycle < 3; cycle++) {
      await _tap(tester, '4');
      await _tap(tester, '2');
      await _tap(tester, 'backspace');
      await _tap(tester, 'backspace');
      expect(bloc.state.monthlyBudgetInput, isEmpty);
      await _continue(tester);
      expect(continued.single, 0);
    }
    await _tap(tester, '7');
    await _continue(tester);
    expect(continued.single, 1);
  });

  testWidgets('Continue is usable again after hold-to-clear', (tester) async {
    final (bloc, continued) = await _pump(tester);
    await _tap(tester, '1');
    await _tap(tester, '2');
    await _tap(tester, '3');
    // Held past 550 ms: the whole amount goes, and the release deletes
    // nothing more.
    await tester.longPress(find.byKey(const Key('amountPad_backspace')));
    await tester.pumpAndSettle();
    expect(bloc.state.monthlyBudgetInput, isEmpty);
    await _continue(tester);
    expect(continued.single, 0);

    await _tap(tester, '9');
    expect(bloc.state.monthlyBudgetInput, '9');
    await _continue(tester);
    expect(continued.single, 1);
  });

  testWidgets('a short hold deletes one digit, not the amount', (tester) async {
    final (bloc, _) = await _pump(tester);
    await _tap(tester, '1');
    await _tap(tester, '2');
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('amountPad_backspace'))),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.up();
    await tester.pump();
    expect(bloc.state.monthlyBudgetInput, '1');
  });
}
