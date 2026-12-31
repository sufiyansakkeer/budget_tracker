import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OpacityLayer;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/currency_converter/data/repository/currency_converter_repository_impl.dart';
import 'package:monivo/features/currency_converter/domain/entities/converter_preferences.dart';
import 'package:monivo/features/currency_converter/domain/entities/exchange_rate_failure.dart';
import 'package:monivo/features/currency_converter/domain/usecases/converter_preferences_usecases.dart';
import 'package:monivo/features/currency_converter/domain/usecases/get_exchange_rate_usecase.dart';
import 'package:monivo/features/currency_converter/domain/usecases/get_supported_currencies_usecase.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/convert_sheet.dart';

import '../../../../goldens/golden_harness.dart' show loadAppFonts;
import '../../../settings/helpers/tools_fakes.dart';
import '../../helpers/converter_fakes.dart';

/// Swap in "Convert a price": the pills trade lines, the digits and the
/// number pad stay where they are, and the answer turns once.
void main() {
  late FakeCurrencyRemoteDataSource remote;
  late FakeCurrencyLocalDataSource local;

  CurrencyConverterBloc converter({
    String source = 'USD',
    String target = 'INR',
    String amount = '500',
    Map<String, String>? rates,
  }) {
    local = FakeCurrencyLocalDataSource()
      ..preferences = ConverterPreferences(
        sourceCode: source,
        targetCode: target,
        amountText: amount,
      );
    remote = FakeCurrencyRemoteDataSource(
      rates: rates ?? {'USD_INR': '88.42', 'INR_USD': '0.01131'},
      clock: () => toolsNoon,
    );
    final repository = CurrencyConverterRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
      clock: () => toolsNoon,
    );
    return CurrencyConverterBloc(
      getSupportedCurrencies: GetSupportedCurrenciesUseCase(
        repository: repository,
      ),
      getExchangeRate: GetExchangeRateUseCase(repository: repository),
      loadPreferences: LoadConverterPreferencesUseCase(repository: repository),
      savePreferences: SaveConverterPreferencesUseCase(repository: repository),
    )..add(const CurrencyConverterStarted());
  }

  Future<void> pump(
    WidgetTester tester,
    CurrencyConverterBloc bloc, {
    String? budget = 'INR',
    bool reduced = false,
    double scale = 1,
    TextDirection direction = TextDirection.ltr,
    double height = 900,
  }) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduced,
            textScaler: TextScaler.linear(scale),
          ),
          child: Directionality(textDirection: direction, child: child!),
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: BlocProvider.value(
              value: bloc,
              child: ConvertSheet(
                readBudgetCurrency: () async => budget,
                clock: () => toolsNoon,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final swap = find.byKey(const Key('convertSwap'));
  final from = find.byKey(const Key('convertFrom'));
  final to = find.byKey(const Key('convertTo'));
  Finder inside(Finder of, String text) =>
      find.descendant(of: of, matching: find.text(text));
  Rect key(WidgetTester tester, String name) =>
      tester.getRect(find.byKey(Key('amountPad_$name')));
  Offset digits(WidgetTester tester) =>
      tester.getTopLeft(inside(find.byKey(const Key('convertAmount')), '500'));

  testWidgets('the two currencies pass each other and trade lines; the '
      'digits never move', (tester) async {
    await pump(tester, converter());
    final top = tester.getCenter(from);
    final bottom = tester.getCenter(to);
    final typed = digits(tester);
    // Each at the end of its own line.
    expect(tester.getRect(from).right, 340);
    expect(tester.getRect(to).right, 340);

    await tester.tap(swap);
    await tester.pump();
    // The new pair, still drawn where it was.
    expect(inside(from, 'INR'), findsOneWidget);
    expect(inside(to, 'USD'), findsOneWidget);
    expect(tester.getCenter(from).dy, closeTo(bottom.dy, 0.5));
    expect(tester.getCenter(to).dy, closeTo(top.dy, 0.5));

    await tester.pump(const Duration(milliseconds: 100));
    // Side by side as they pass: the one going up swings in, the other out.
    final middle = (top.dy + bottom.dy) / 2;
    expect(tester.getCenter(from).dy, closeTo(middle, 1));
    expect(tester.getCenter(to).dy, closeTo(middle, 1));
    expect(tester.getCenter(from).dx, lessThan(tester.getCenter(to).dx - 12));
    expect(digits(tester), typed);

    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(from).dy, closeTo(top.dy, 0.01));
    expect(tester.getCenter(to).dy, closeTo(bottom.dy, 0.01));
    await tester.pumpAndSettle();
    expect(tester.getRect(from).right, 340);
    expect(find.text(r'$5.65'), findsOneWidget);
    expect(digits(tester), typed);
  });

  testWidgets('the number pad is in the same place before, during and after '
      'a swap, a second one, and with no answer', (tester) async {
    await pump(tester, converter());
    final before = [for (final k in '1590'.split('')) key(tester, k)];
    void still() =>
        expect([for (final k in '1590'.split('')) key(tester, k)], before);

    for (var i = 0; i < 2; i++) {
      await tester.tap(swap);
      for (var ms = 0; ms < 400; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        still();
      }
      await tester.pumpAndSettle();
      still();
    }
    await tester.longPress(find.bySemanticsLabel('Delete digit'));
    await tester.pumpAndSettle();
    expect(find.text('Type an amount'), findsOneWidget);
    still();
  });

  testWidgets('the pad stays at 200 % text too, right to left', (tester) async {
    await pump(tester, converter(), scale: 2, direction: TextDirection.rtl);
    final five = key(tester, '5');
    expect(tester.getRect(from).left, 20);
    await tester.tap(swap);
    for (var ms = 0; ms < 400; ms += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(key(tester, '5'), five);
    }
    await tester.pumpAndSettle();
    expect(key(tester, '5'), five);
    expect(tester.takeException(), isNull);
  });

  testWidgets("where Use stood, a swap says why there isn't one", (
    tester,
  ) async {
    await pump(tester, converter());
    final use = find.byKey(const Key('convertUse'));
    final why = find.byKey(const Key('convertNoUse'));
    expect(use, findsOneWidget);
    expect(why, findsNothing);

    await tester.tap(swap);
    await tester.pumpAndSettle();
    expect(use, findsNothing);
    expect(
      tester.widget<Text>(why).data,
      'Dollars can’t go into a rupee budget.',
    );

    await tester.tap(swap);
    await tester.pumpAndSettle();
    expect(find.text('Use ₹44,210 in a new expense'), findsNothing);
    expect(use, findsOneWidget);
    expect(why, findsNothing);
  });

  testWidgets('a second tap mid-move turns the two round from where they are', (
    tester,
  ) async {
    await pump(tester, converter());
    final top = tester.getCenter(from);
    final bottom = tester.getCenter(to);
    await tester.tap(swap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final rupees = tester.getCenter(from);
    final dollars = tester.getCenter(to);

    await tester.tap(swap);
    await tester.pump();
    // Dollars are From again, and nothing jumped.
    expect(inside(from, 'USD'), findsOneWidget);
    expect((tester.getCenter(from) - dollars).distance, lessThan(1));
    expect((tester.getCenter(to) - rupees).distance, lessThan(1));

    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getCenter(from).dy, lessThan(dollars.dy));
    expect(tester.getCenter(to).dy, greaterThan(rupees.dy));
    await tester.pumpAndSettle();
    expect((tester.getCenter(from) - top).distance, lessThan(0.1));
    expect((tester.getCenter(to) - bottom).distance, lessThan(0.1));
    expect(find.text('₹44,210.00'), findsOneWidget);
  });

  testWidgets('taps in quick succession end on the last pair', (tester) async {
    final bloc = converter();
    await pump(tester, bloc);
    for (var i = 0; i < 5; i++) {
      await tester.tap(swap);
      await tester.pump(const Duration(milliseconds: 45));
    }
    await tester.pumpAndSettle();
    expect(bloc.state.source.code, 'INR');
    expect(inside(from, 'INR'), findsOneWidget);
    expect(find.text(r'$5.65'), findsOneWidget);
    expect(find.text('₹44,210.00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the old answer leaves as the new one comes, on every swap', (
    tester,
  ) async {
    await pump(tester, converter());
    for (final (old, now) in [
      ('₹44,210.00', r'$5.65'),
      (r'$5.65', '₹44,210.00'),
    ]) {
      await tester.tap(swap);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text(old), findsOneWidget);
      expect(find.text(now), findsOneWidget);
      // Each pill carries its own code; no other shows through.
      expect(
        find.descendant(of: from, matching: find.byType(Text)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: to, matching: find.byType(Text)),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(find.text(old), findsNothing);
      expect(find.text(now), findsOneWidget);
    }
  });

  testWidgets('no frame draws both answers, or both signs, at full strength', (
    tester,
  ) async {
    await pump(tester, converter());

    /// How strongly [text] was drawn in the last frame, 0 to 255. The fade
    /// reads its value on a tick, so what it says now may not be on screen.
    int drawn(Finder text) {
      if (text.evaluate().isEmpty) return 0;
      final fade = find
          .ancestor(of: text, matching: find.byType(FadeTransition))
          .first;
      final layer = tester.renderObject(fade).debugLayer;
      return layer is OpacityLayer ? layer.alpha ?? 255 : 0;
    }

    final amount = find.byKey(const Key('convertAmount'));
    for (var i = 0; i < 2; i++) {
      var turned = false;
      await tester.tap(swap);
      for (var ms = 0; ms < 400; ms += 8) {
        await tester.pump(const Duration(milliseconds: 8));
        for (final (rupees, dollars) in [
          (find.text('₹44,210.00'), find.text(r'$5.65')),
          (inside(amount, '₹'), inside(amount, r'$')),
        ]) {
          final both = [drawn(rupees), drawn(dollars)]..sort();
          expect(both.first, lessThan(80), reason: 'swap $i, $ms ms: $both');
          turned |= both.last < 200;
        }
      }
      expect(turned, isTrue, reason: 'the fades are being read');
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a rate that takes its time: the last answer holds, then the '
      'line says so, and the sheet keeps its height', (tester) async {
    await pump(tester, converter());
    final header = tester.getTopLeft(find.text('Convert a price'));
    // A saved rate serves both ways; this one has to be asked for.
    local.rates.clear();
    final gate = remote.gate = Completer<void>();

    await tester.tap(swap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('₹44,210.00'), findsOneWidget);
    expect(find.text("Getting today's rate…"), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Getting today's rate…"), findsOneWidget);
    expect(find.text('₹44,210.00'), findsNothing);
    expect(tester.getTopLeft(find.text('Convert a price')), header);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(r'$5.66'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Convert a price')), header);
  });

  testWidgets('offline with no rate for the other way: why, beside the pill', (
    tester,
  ) async {
    await pump(tester, converter());
    final five = key(tester, '5');
    local.rates.clear();
    remote.failWith = ExchangeRateFailure.noConnection;
    await tester.tap(swap);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('convertNoRate')), findsOneWidget);
    expect(find.text("Get today's rate"), findsOneWidget);
    expect(inside(to, 'USD'), findsOneWidget);
    expect(tester.getRect(to).right, 340);
    expect(key(tester, '5'), five);
  });

  testWidgets('a long sign and a long amount fit, and the digits still stay', (
    tester,
  ) async {
    await pump(
      tester,
      converter(
        source: 'CHF',
        amount: '1234567.89',
        rates: {'CHF_INR': '104.5', 'INR_CHF': '0.00957'},
      ),
    );
    final number = find.descendant(
      of: find.byKey(const Key('convertAmount')),
      matching: find.textContaining('.89'),
    );
    final x = tester.getTopLeft(number).dx;
    await tester.tap(swap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    // The line is fitted to its width, so within the pills' difference.
    expect(tester.getTopLeft(number).dx, closeTo(x, 3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion: everything is in place at once', (tester) async {
    await pump(tester, converter(), reduced: true);
    final top = tester.getCenter(from).dy;
    final five = key(tester, '5');
    await tester.tap(swap);
    await tester.pump();
    expect(inside(from, 'INR'), findsOneWidget);
    expect(tester.getCenter(from).dy, top);
    await tester.pump();
    expect(find.text(r'$5.65'), findsOneWidget);
    expect(find.byKey(const Key('convertNoUse')), findsOneWidget);
    expect(find.byKey(const Key('convertUse')), findsNothing);
    expect(key(tester, '5'), five);
  });

  testWidgets('leaving mid-move throws nothing', (tester) async {
    await pump(tester, converter());
    await tester.tap(swap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears the new answer once, and never a mix of '
      'the two', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, converter());
    final answer = find.byKey(const Key('convertAnswer'));
    final said = <String>[tester.getSemantics(answer).label];
    await tester.tap(swap);
    for (var ms = 0; ms < 400; ms += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      final label = tester.getSemantics(answer).label;
      if (label != said.last) said.add(label);
    }
    expect(said, hasLength(2));
    expect(said.last, contains('5.65'));
    expect(tester.getSemantics(swap).label, 'Swap: convert from USD to INR');
    semantics.dispose();
  });

  final answerBox = find.byKey(const Key('convertAnswer'));

  /// The answer's figures now drawn and how solid each is.
  Map<String, double> drawn(WidgetTester tester, Finder of) => {
    for (final e
        in find.descendant(of: of, matching: find.byType(Text)).evaluate())
      (e.widget as Text).data!: e
          .findAncestorWidgetOfExactType<FadeTransition>()!
          .opacity
          .value,
  };

  testWidgets('an answer that goes and comes back inside its fade', (
    tester,
  ) async {
    // Cleared, then another digit 60 ms later.
    await pump(tester, converter(amount: '5'));
    await tester.tap(find.bySemanticsLabel('Delete digit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byKey(const Key('amountPad_6')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(inside(answerBox, '₹530.52'), findsOneWidget);
    expect(find.text('Type an amount'), findsNothing);
  });

  testWidgets('a rate that lands just after the hold', (tester) async {
    await pump(tester, converter());
    local.rates.clear();
    final gate = remote.gate = Completer<void>();
    await tester.tap(swap);
    for (var i = 0; i < 11; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text("Getting today's rate…"), findsOneWidget);
    gate.complete();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(inside(answerBox, r'$5.66'), findsOneWidget);
    expect(find.text("Getting today's rate…"), findsNothing);
  });

  for (final fails in [false, true]) {
    testWidgets('a swap never shows an answer of another pair, its own '
        '${fails ? 'failed' : 'still on its way'}', (tester) async {
      final semantics = tester.ensureSemantics();
      final bloc = converter();
      await pump(tester, bloc);
      if (fails) {
        remote.failWith = ExchangeRateFailure.noConnection;
      } else {
        remote.gate = Completer<void>();
      }
      bloc.add(const CurrencyConverterTargetSelected('THB'));
      await tester.pumpAndSettle();
      expect(find.text('₹44,210.00'), findsNothing);

      if (fails) remote.gate = Completer<void>();
      await tester.tap(swap);
      for (var ms = 0; ms < 240; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(bloc.state.source.code, 'THB');
        expect(find.text('₹44,210.00'), findsNothing);
        expect(tester.getSemantics(answerBox).label, "Getting today's rate…");
      }
      remote.failWith = null;
      remote.gate!.complete();
      await tester.pumpAndSettle();
      semantics.dispose();
    });
  }

  testWidgets('after a swap is turned round, the next change takes over from '
      'the figure and sign on show', (tester) async {
    await pump(tester, converter());
    final amountBox = find.byKey(const Key('convertAmount'));
    Future<void> thereAndBack() async {
      await tester.tap(swap);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(swap);
      await tester.pumpAndSettle();
      expect(inside(answerBox, '₹44,210.00'), findsOneWidget);
    }

    await thereAndBack();
    await tester.tap(find.byKey(const Key('amountPad_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    var figures = drawn(tester, answerBox)..remove('is about');
    expect(figures.keys, ['₹44,210.00', '₹442,188.42']);
    await tester.tap(find.bySemanticsLabel('Delete digit'));
    await tester.pumpAndSettle();

    await thereAndBack();
    await tester.tap(swap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    figures = drawn(tester, answerBox)..remove('is about');
    expect(figures.keys, ['₹44,210.00', r'$5.65']);
    final signs = [
      for (final t in tester.widgetList<Text>(
        find.descendant(of: amountBox, matching: find.byType(Text)),
      ))
        t.data,
    ];
    expect(signs, [r'$', '₹', '500']);
    await tester.pumpAndSettle();
  });

  group('larger text', () {
    setUpAll(loadAppFonts);

    for (final (amount, answer) in [
      ('500', '₹44,210.00'),
      ('5000', '₹442,100.00'),
      ('50000', '₹4,421,000.00'),
    ]) {
      testWidgets('never draws $answer smaller, and a swap moves nothing', (
        tester,
      ) async {
        var last = 0.0;
        for (final scale in [1.0, 1.15, 1.3, 1.45, 1.5, 2.0]) {
          await tester.pumpWidget(const SizedBox());
          await pump(tester, converter(amount: amount), scale: scale);
          final figure = find.text(answer);
          // As drawn: its own size by how far it was fitted down.
          final size =
              28 *
              scale *
              tester.getRect(figure).height /
              tester.getSize(figure).height;
          expect(size, greaterThanOrEqualTo(last - 0.1), reason: '$scale');
          expect(size, greaterThanOrEqualTo(27.9), reason: '$scale');
          last = size;

          final five = key(tester, '5');
          final header = tester.getTopLeft(find.text('Convert a price'));
          await tester.tap(swap);
          for (var ms = 0; ms < 400; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(key(tester, '5'), five);
            expect(
              tester.getTopLeft(find.text('Convert a price')),
              header,
              reason: '$scale at $ms',
            );
          }
          await tester.pumpAndSettle();
        }
      });
    }
  });
}
