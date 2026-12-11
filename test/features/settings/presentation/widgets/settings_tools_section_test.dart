import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/convert_sheet.dart';
import 'package:monivo/features/settings/presentation/widgets/settings_tools_section.dart';

import '../../helpers/tools_fakes.dart';

/// Settings → Tools: "Convert a price" (the converter sheet) and the
/// home-screen widget, each with where it stands in words.
void main() {
  setUp(() => SettingsToolsSection.clock = () => toolsNoon);
  tearDown(() => SettingsToolsSection.clock = DateTime.now);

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

  CurrencyConverterBloc converter() {
    final bloc = toolsConverterBloc();
    addTearDown(bloc.close);
    return bloc;
  }

  testWidgets('the section is titled Tools', (tester) async {
    await pump(tester, toolsSection(converter: converter()));
    expect(find.text('Tools'), findsOneWidget);
  });

  testWidgets('Convert a price names the last currency used and opens the '
      "sheet with the budget's currency as To", (tester) async {
    await pump(tester, toolsSection(converter: converter()));

    expect(find.text('Convert a price'), findsOneWidget);
    expect(find.text('Last used: US dollar'), findsOneWidget);
    expect(find.text('Any currency, at the day’s reference rate'), findsOne);

    await tester.tap(find.byKey(const Key('settingsConvert')));
    await tester.pumpAndSettle();
    expect(find.byType(ConvertSheet), findsOneWidget);
    expect(find.text('₹2,210.50'), findsOneWidget);
  });

  group('the widget row', () {
    testWidgets('added: "On your home screen", nothing to tap', (tester) async {
      await pump(
        tester,
        toolsSection(
          converter: converter(),
          shortcut: FakeWidgetShortcut(added: true),
        ),
      );
      expect(find.text('On your home screen'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('settingsWidget')),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );
    });

    testWidgets('not added, pin supported: a tap asks the launcher', (
      tester,
    ) async {
      final shortcut = FakeWidgetShortcut();
      await pump(
        tester,
        toolsSection(converter: converter(), shortcut: shortcut),
      );
      expect(find.text('Not added'), findsOneWidget);
      await tester.tap(find.byKey(const Key('settingsWidget')));
      await tester.pumpAndSettle();
      expect(shortcut.pinRequests, 1);
    });

    testWidgets('not added, no pinning: a tap shows the steps', (tester) async {
      final shortcut = FakeWidgetShortcut(pinSupported: false);
      await pump(
        tester,
        toolsSection(converter: converter(), shortcut: shortcut),
      );
      await tester.tap(find.byKey(const Key('settingsWidget')));
      await tester.pumpAndSettle();
      expect(shortcut.pinRequests, 0);
      expect(find.textContaining('Touch and hold your home screen'), findsOne);
    });
  });
}
