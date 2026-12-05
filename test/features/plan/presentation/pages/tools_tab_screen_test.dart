import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/exact_decimal.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/currency_converter/domain/entities/exchange_rate_failure.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/converter_card.dart';
import 'package:monivo/features/plan/presentation/pages/tools_tab_screen.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_event.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_state.dart';

import '../../../currency_converter/helpers/converter_fakes.dart';
import '../../helpers/tools_tab_fakes.dart';

/// Plan's Tools tab: the converter working in place, then the widget,
/// app lock, backup and export rows with their states in words.
void main() {
  setUp(() => ToolsTabScreen.clock = () => toolsNoon);
  tearDown(() => ToolsTabScreen.clock = DateTime.now);

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<CurrencyConverterBloc> converter(
    WidgetTester tester, {
    String rate = '88.42',
    String amount = '25',
    ExchangeRateFailure? failWith,
    bool cachedOld = false,
  }) async {
    final bloc = toolsConverterBloc(
      rate: rate,
      amount: amount,
      failWith: failWith,
      cached: cachedOld
          ? rateOf(
              'USD',
              'INR',
              '88.42',
              rateDate: DateTime.utc(2026, 9, 23),
              fetchedAt: DateTime(2026, 9, 23, 12),
            )
          : null,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  group('the converter card', () {
    testWidgets('with a rate: the answer, the rate and its time, Swap and '
        '"Add as an expense"', (tester) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
        ),
      );

      expect(find.text('Convert'), findsOneWidget);
      expect(find.text(r'$25 is about ₹2,210.50'), findsOneWidget);
      expect(
        find.text('At ₹88.42, today 12:00 PM. Not a bank rate.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('toolsConverterSwap')), findsOneWidget);
      expect(find.text('Add as an expense'), findsOneWidget);
      expect(find.text('Full converter'), findsOneWidget);
    });

    testWidgets('after a swap the answer is not in the budget currency, so '
        '"Add as an expense" goes', (tester) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
        ),
      );
      await tester.tap(find.byKey(const Key('toolsConverterSwap')));
      await tester.pumpAndSettle();

      expect(find.text('Add as an expense'), findsNothing);
      expect(find.textContaining('is about'), findsOneWidget);
    });

    testWidgets('a budget in another currency gets no "Add as an expense"', (
      tester,
    ) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
          budgetCurrency: 'EUR',
        ),
      );
      expect(find.text('Add as an expense'), findsNothing);
    });

    testWidgets('an older saved rate, offline, shows its date', (
      tester,
    ) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(
            tester,
            failWith: ExchangeRateFailure.noConnection,
            cachedOld: true,
          ),
          settings: toolsSettingsBloc(),
        ),
      );
      expect(
        find.text('Offline. At ₹88.42, 23 Sep. Not a bank rate.'),
        findsOneWidget,
      );
      expect(find.text(r'$25 is about ₹2,210.50'), findsOneWidget);
    });

    testWidgets('offline with no rate saved: no figure, "Get today\'s rate"', (
      tester,
    ) async {
      final bloc = await converter(
        tester,
        failWith: ExchangeRateFailure.noConnection,
      );
      await pump(
        tester,
        toolsTab(converter: bloc, settings: toolsSettingsBloc()),
      );

      expect(find.text('No dollar rate on this phone yet'), findsOneWidget);
      expect(find.textContaining('Connect once'), findsOneWidget);
      expect(find.textContaining('is about'), findsNothing);
      expect(find.text('Add as an expense'), findsNothing);
      expect(find.text("Get today's rate"), findsOneWidget);
      // The rows below still work.
      expect(find.text('Back up'), findsWidgets);
    });

    testWidgets('"Add as an expense" rounds up to the paisa and notes the '
        'rate as shown', (tester) async {
      ({double amount, String note, String currency})? added;
      final bloc = await converter(tester, rate: '88.427', amount: '3');
      await pump(
        tester,
        BlocProvider.value(
          value: bloc,
          child: ConverterCard(
            budgetCurrency: 'INR',
            clock: () => toolsNoon,
            onAddExpense: (e) => added = e,
          ),
        ),
      );
      // On screen: the receipt rounding, ₹265.28.
      expect(find.text(r'$3 is about ₹265.28'), findsOneWidget);

      await tester.tap(find.text('Add as an expense'));
      expect(added?.amount, 265.29);
      expect(added?.note, r'$3 at ₹88.427');
      expect(added?.currency, 'INR');
    });

    test('the expense amount is rounded up, never down', () {
      expect(
        ConverterCard.expenseAmount(
          ExactDecimal.parse('3'),
          ExactDecimal.parse('88.427'),
          'INR',
        ).toString(),
        '265.29',
      );
      expect(
        ConverterCard.expenseAmount(
          ExactDecimal.parse('25'),
          ExactDecimal.parse('88.42'),
          'INR',
        ).toString(),
        '2210.5',
      );
    });
  });

  group('the widget row', () {
    testWidgets('added: "On your home screen", no button', (tester) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
          shortcut: FakeWidgetShortcut(added: true),
        ),
      );
      expect(find.text('On your home screen'), findsOneWidget);
      expect(find.byKey(const Key('toolsAddWidget')), findsNothing);
    });

    testWidgets('not added, pin supported: Add widget asks the launcher', (
      tester,
    ) async {
      final shortcut = FakeWidgetShortcut();
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
          shortcut: shortcut,
        ),
      );
      expect(
        find.text("Not added. Today's amount without opening Monivo."),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('toolsAddWidget')));
      await tester.pumpAndSettle();
      expect(shortcut.pinRequests, 1);
    });

    testWidgets('not added, no pinning: Add widget shows the steps', (
      tester,
    ) async {
      final shortcut = FakeWidgetShortcut(pinSupported: false);
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
          shortcut: shortcut,
        ),
      );
      await tester.tap(find.byKey(const Key('toolsAddWidget')));
      await tester.pumpAndSettle();
      expect(shortcut.pinRequests, 0);
      expect(find.textContaining('Touch and hold your home screen'), findsOne);
    });
  });

  group('the lock and backup rows', () {
    testWidgets('lock off: "Turn on" asks for the lock; never backed up', (
      tester,
    ) async {
      final settings = toolsSettingsBloc();
      await pump(
        tester,
        toolsTab(converter: await converter(tester), settings: settings),
      );
      expect(find.text('Off. Fingerprint, face or screen lock.'), findsOne);
      expect(find.text('Never backed up. One file you keep.'), findsOne);
      expect(find.text('Spreadsheet or data file'), findsOne);

      await tester.tap(find.byKey(const Key('toolsTurnOnLock')));
      expect(settings.added, [const SettingsUpdateBiometricEvent(true)]);
    });

    testWidgets('lock on, a saved backup date', (tester) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(
            SettingsState(
              status: SettingsStatus.loaded,
              settings: const AppSettings(biometricEnabled: true),
              lastBackupAt: DateTime(2026, 9, 24, 18),
            ),
          ),
        ),
      );
      expect(find.text('On'), findsOne);
      expect(find.byKey(const Key('toolsTurnOnLock')), findsNothing);
      expect(find.text('Last backed up Thu 24 Sep'), findsOne);
    });

    testWidgets('no screen lock on the phone: says so, no button', (
      tester,
    ) async {
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(
            const SettingsState(
              status: SettingsStatus.loaded,
              biometricMessage: SettingsBloc.noScreenLockMessage,
            ),
          ),
        ),
      );
      expect(find.text(SettingsBloc.noScreenLockMessage), findsOne);
      expect(find.byKey(const Key('toolsTurnOnLock')), findsNothing);
    });

    testWidgets('each row reads as one sentence', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        toolsTab(
          converter: await converter(tester),
          settings: toolsSettingsBloc(),
        ),
      );
      expect(find.bySemanticsLabel('App lock, off'), findsOneWidget);
      expect(find.bySemanticsLabel('Back up, never backed up'), findsOne);
      expect(find.bySemanticsLabel('Home-screen widget, not added'), findsOne);
      expect(
        find.bySemanticsLabel('Export, Spreadsheet or data file'),
        findsOne,
      );
      handle.dispose();
    });
  });
}
