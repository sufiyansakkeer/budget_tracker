import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/platform/phone_settings.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/currency_converter/domain/entities/exchange_rate_failure.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/convert_sheet.dart';
import 'package:monivo/features/plan/presentation/pages/tools_tab_screen.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_event.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_state.dart';

import '../../../currency_converter/helpers/converter_fakes.dart';
import '../../helpers/tools_tab_fakes.dart';

/// Plan's Tools tab: "Convert a price" (the converter sheet), then the
/// widget, app lock, backup and export rows with their states in words.
void main() {
  final previousOpener = PhoneSettings.opener;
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

  group('the Convert row', () {
    testWidgets('names the last currency used; Convert opens the sheet with '
        'the budget\'s currency as To', (tester) async {
      final bloc = await converter(tester);
      await pump(
        tester,
        toolsTab(converter: bloc, settings: toolsSettingsBloc()),
      );

      expect(find.text('Convert a price'), findsOneWidget);
      expect(find.text('Any currency. Last used: US dollar.'), findsOneWidget);
      // The card and the full screen are gone: converting lives in the
      // sheet.
      expect(find.text('Full converter'), findsNothing);

      await tester.tap(find.byKey(const Key('toolsConvertOpen')));
      await tester.pumpAndSettle();
      expect(find.byType(ConvertSheet), findsOneWidget);
      expect(find.text('₹2,210.50'), findsOneWidget);
      expect(find.text('Use ₹2,210.50 in a new expense'), findsOneWidget);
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

    testWidgets('no screen lock on the phone: says so, with the way to '
        'set one up', (tester) async {
      final opened = <PhoneSettingsPage>[];
      PhoneSettings.opener = (page) async {
        opened.add(page);
        return false;
      };
      addTearDown(() => PhoneSettings.opener = previousOpener);
      final settings = toolsSettingsBloc(
        const SettingsState(
          status: SettingsStatus.loaded,
          biometricMessage: SettingsBloc.noScreenLockMessage,
        ),
      );
      await pump(
        tester,
        toolsTab(converter: await converter(tester), settings: settings),
      );
      expect(find.text(SettingsBloc.noScreenLockMessage), findsOne);
      expect(find.byKey(const Key('toolsTurnOnLock')), findsNothing);

      await tester.tap(find.byKey(const Key('toolsSetUpScreenLock')));
      await tester.pumpAndSettle();
      expect(opened, [PhoneSettingsPage.screenLock]);
      // Back from Settings, the row reads the lock again.
      expect(
        settings.added.whereType<SettingsRecheckLockEvent>(),
        hasLength(1),
      );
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
