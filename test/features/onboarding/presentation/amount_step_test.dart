import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_copy.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/widgets/amount_step_widget.dart';

import '../../../goldens/golden_harness.dart' show loadAppFonts;
import 'onboarding_fakes.dart';

/// The Amount screen (the spec, `design-artifacts/onboarding/HANDOVER.md`
/// §2.2 and §6). "Today" is Sat 5 Dec 2026; the draft runs 5 Dec – 4 Jan
/// (31 days).
final DateTime _today = DateTime(2026, 12, 5, 9);

Future<OnboardingBloc> _pump(
  WidgetTester tester, {
  double textScale = 1,
  Size size = const Size(360, 724),
  String? currency,
  String? symbol,
  VoidCallback? onContinue,
  FocusNode? focusNode,
}) async {
  AmountStepWidget.clock = () => _today;
  addTearDown(() => AmountStepWidget.clock = DateTime.now);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final bloc = buildOnboardingBloc(clock: () => _today);
  if (currency != null) {
    bloc.add(OnboardingCurrencySelectedEvent(code: currency, symbol: symbol!));
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: BlocProvider.value(
              value: bloc,
              child: AmountStepWidget(
                onContinue: onContinue ?? () {},
                focusNode: focusNode,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return bloc;
}

Future<void> _type(WidgetTester tester, String keys) async {
  for (final ch in keys.split('')) {
    final key = switch (ch) {
      '.' => 'amountPad_decimal',
      '<' => 'amountPad_backspace',
      _ => 'amountPad_$ch',
    };
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }
}

Finder _rich(String text) => find.text(text, findRichText: true);

String _liveLabel(WidgetTester tester) {
  final node = tester.getSemantics(
    find.byWidgetPredicate(
      (w) => w is Semantics && (w.properties.liveRegion ?? false),
    ),
  );
  return node.label;
}

void main() {
  testWidgets('opens on "In total" with the empty bar and its hint', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('How much is your budget?'), findsOneWidget);
    expect(find.text(AmountCopy.hintTotal), findsOneWidget);
    expect(
      _rich('Today to 4\u00A0Jan\u00A02027. You choose the days next.'),
      findsOneWidget,
    );
    final handle = tester.ensureSemantics();
    await tester.pump();
    final total = tester.getSemantics(
      find.byKey(AmountStepWidget.modeTotalKey),
    );
    expect(total.hasFlag(SemanticsFlag.hasToggledState), isTrue);
    expect(total.hasFlag(SemanticsFlag.isToggled), isTrue);
    final day = tester.getSemantics(find.byKey(AmountStepWidget.modeDayKey));
    expect(day.hasFlag(SemanticsFlag.isToggled), isFalse);
    handle.dispose();
  });

  testWidgets('typing 30000 shows "₹967.74 left today"', (tester) async {
    final bloc = await _pump(tester);
    await _type(tester, '30000');
    await tester.pumpAndSettle();
    expect(bloc.state.monthlyBudgetInput, '30000');
    expect(_rich('₹967.74 left today'), findsOneWidget);
    expect(
      _rich(
        '₹30,000 for 31 days, today to 4\u00A0Jan\u00A02027. You choose the days next.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a 13th digit is refused with "12 digits at most", the limit '
      'every pad keeps', (tester) async {
    final said = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
      SystemChannels.accessibility,
      (message) async {
        final data = (message as Map)['data'] as Map;
        if (data['message'] case final String m) said.add(m);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        null,
      ),
    );
    final bloc = await _pump(tester);
    await _type(tester, '1234567891234');
    expect(bloc.state.monthlyBudgetInput, '123456789123');
    expect(_rich('12 digits at most'), findsOneWidget);
    expect(said, contains('12 digits at most'));
    // The note goes after 1.8 s.
    await tester.pump(const Duration(milliseconds: 1900));
    expect(_rich('12 digits at most'), findsNothing);
  });

  testWidgets('a third INR decimal is refused with "2 decimals at most"', (
    tester,
  ) async {
    final bloc = await _pump(tester);
    await _type(tester, '1.234');
    expect(bloc.state.monthlyBudgetInput, '1.23');
    expect(_rich('2 decimals at most'), findsOneWidget);
  });

  testWidgets('"." on an empty figure gives "0." and a second is refused', (
    tester,
  ) async {
    final bloc = await _pump(tester);
    await _type(tester, '.5.');
    expect(bloc.state.monthlyBudgetInput, '0.5');
    expect(_rich('One decimal point only'), findsOneWidget);
  });

  testWidgets('OMR accepts 3 decimals', (tester) async {
    final bloc = await _pump(tester, currency: 'OMR', symbol: '\u20C4');
    await _type(tester, '600.125');
    await tester.pumpAndSettle();
    expect(bloc.state.monthlyBudgetInput, '600.125');
    expect(bloc.state.isBudgetValid, isTrue);
    // 600.125 over 31 days, floored to the fils.
    expect(_rich('\u20C4\u00A019.358 left today'), findsOneWidget);
  });

  testWidgets('OMR 600.125 → INR shows the decimals error and blocks', (
    tester,
  ) async {
    var continued = 0;
    final bloc = await _pump(
      tester,
      currency: 'OMR',
      symbol: '\u20C4',
      onContinue: () => continued++,
    );
    await _type(tester, '600.125');
    await tester.tap(find.byKey(AmountStepWidget.currencyKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indian Rupee'));
    await tester.pumpAndSettle();
    expect(bloc.state.selectedCurrency.code, 'INR');
    // Shown at once, without a Continue tap.
    expect(find.text(ValidationCopy.tooManyDecimals(2)), findsOneWidget);
    expect(find.text(AmountCopy.hintFix), findsOneWidget);
    await tester.tap(find.byKey(AmountStepWidget.continueKey));
    await tester.pumpAndSettle();
    expect(continued, 0);
  });

  testWidgets('empty + Continue shows the empty-amount error', (tester) async {
    var continued = 0;
    await _pump(tester, onContinue: () => continued++);
    // Not before the tap.
    expect(find.text(ValidationCopy.amountEmpty), findsNothing);
    await tester.tap(find.byKey(AmountStepWidget.continueKey));
    await tester.pumpAndSettle();
    expect(continued, 0);
    expect(find.text(ValidationCopy.amountEmpty), findsOneWidget);
  });

  testWidgets('zero + Continue shows the zero error', (tester) async {
    await _pump(tester);
    await _type(tester, '0');
    await tester.tap(find.byKey(AmountStepWidget.continueKey));
    await tester.pumpAndSettle();
    expect(find.text(ValidationCopy.amountNotPositive), findsOneWidget);
  });

  testWidgets('at a 2.0 text scale the reason is on screen after a blocked '
      'tap', (tester) async {
    // The app's own fonts: the test font draws every glyph a full em wide.
    await loadAppFonts();
    await _pump(tester, textScale: 2, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(AmountStepWidget.continueKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final reason = tester.getRect(find.byKey(AmountStepWidget.reasonKey));
    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    final cta = tester.getRect(find.byKey(AmountStepWidget.continueKey));
    expect(find.text(ValidationCopy.amountEmpty), findsOneWidget);
    expect(reason.top, greaterThanOrEqualTo(viewport.top));
    expect(reason.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(reason.bottom, lessThan(cta.top));
  });

  testWidgets('at a 2.0 text scale a refused key brings its note into view', (
    tester,
  ) async {
    await loadAppFonts();
    final bloc = await _pump(tester, textScale: 2, size: const Size(360, 640));
    await _type(tester, '1234567891234');
    await tester.pumpAndSettle();
    expect(bloc.state.monthlyBudgetInput, '123456789123');
    final reason = tester.getRect(find.byKey(AmountStepWidget.reasonKey));
    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    expect(reason.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the live region speaks after 900 ms, not per key', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    for (final ch in '30000'.split('')) {
      await tester.tap(find.byKey(Key('amountPad_$ch')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_liveLabel(tester), isEmpty);
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(_liveLabel(tester), isEmpty);
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      _liveLabel(tester),
      startsWith('₹30,000 in total. ₹967.74 left today. ₹30,000 for 31 days'),
    );
    handle.dispose();
  });

  testWidgets('a mode switch keeps the digits and changes their meaning', (
    tester,
  ) async {
    final bloc = await _pump(tester);
    await _type(tester, '1000');
    await tester.tap(find.byKey(AmountStepWidget.modeDayKey));
    await tester.pumpAndSettle();
    expect(bloc.state.amountByDay, isTrue);
    expect(bloc.state.monthlyBudgetInput, '1000');
    expect(_rich('₹1,000 left today'), findsOneWidget);
    expect(
      _rich(
        '₹31,000 in total for 31 days, today to 4\u00A0Jan\u00A02027. You choose the '
        'days next.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a hardware keyboard types, deletes and continues', (
    tester,
  ) async {
    var continued = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final bloc = await _pump(
      tester,
      focusNode: focus,
      onContinue: () => continued++,
    );
    focus.requestFocus();
    await tester.pump();
    for (final key in [
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit0,
      LogicalKeyboardKey.digit0,
      LogicalKeyboardKey.backspace,
      LogicalKeyboardKey.comma,
      LogicalKeyboardKey.digit5,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    expect(bloc.state.monthlyBudgetInput, '50.5');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(continued, 1);
  });

  testWidgets('JPY has no decimal key', (tester) async {
    await _pump(tester, currency: 'JPY', symbol: '¥');
    expect(find.byKey(const Key('amountPad_decimal')), findsNothing);
    await _type(tester, '200000');
    await tester.pumpAndSettle();
    expect(_rich('¥6,451 left today'), findsOneWidget);
  });

  testWidgets('the figure, currency key and pad keys have names', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(
      tester.getSemantics(find.byKey(AmountStepWidget.figureKey)).label,
      'No amount yet',
    );
    await _type(tester, '30000');
    expect(
      tester.getSemantics(find.byKey(AmountStepWidget.figureKey)).label,
      '₹30,000 in total',
    );
    expect(
      tester.getSemantics(find.byKey(AmountStepWidget.currencyKey)).label,
      'Currency: Indian Rupee. Change',
    );
    expect(find.bySemanticsLabel('Decimal point'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete digit'), findsOneWidget);
    expect(tester.getSize(find.byKey(AmountStepWidget.currencyKey)).width, 48);
    expect(
      tester.getSize(find.byKey(const Key('amountPad_1'))).height,
      greaterThanOrEqualTo(52),
    );
    handle.dispose();
  });

  testWidgets('a long figure scales down to fit and never overflows', (
    tester,
  ) async {
    await _pump(tester);
    await _type(tester, '999999999');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final box = tester.getRect(find.byKey(AmountStepWidget.figureKey));
    final lastDigit = tester.getRect(find.text('9').last);
    expect(lastDigit.right, lessThanOrEqualTo(box.right + 0.5));
  });
}
