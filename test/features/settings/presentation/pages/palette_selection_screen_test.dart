import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_spacing.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/entities/theme_mode_entity.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_state.dart';
import 'package:monivo/features/settings/presentation/pages/palette_selection_screen.dart';
import 'package:monivo/features/settings/presentation/widgets/palette_preview.dart';

import 'settings_test_harness.dart';

void main() {
  final now = DateTime(2026, 12, 9, 10);

  Future<StaticThemeBloc> pump(
    WidgetTester tester, {
    ColorPalette selected = ColorPalette.defaultPalette,
    AppThemeMode mode = AppThemeMode.light,
    Brightness brightness = Brightness.light,
    double width = 360,
    double height = 1600,
    double textScale = 1,
  }) async {
    final bloc = StaticThemeBloc(ThemeState(palette: selected, mode: mode));
    addTearDown(bloc.close);
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = Size(width * 2, height * 2);
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.light
            ? AppTheme.lightTheme
            : AppTheme.darkTheme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: BlocProvider<ThemeBloc>.value(
              value: bloc,
              child: PaletteSelectionScreen(clock: () => now),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  Finder chip(ColorPalette palette) =>
      find.byKey(PaletteSelectionScreen.chipKey(palette));

  testWidgets('Today is the preview, drawn from the engine’s figures', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text(PalettePreviewBand.text), findsOneWidget);
    final label = tester
        .getSemantics(find.byKey(const Key('palettePreview')))
        .label;
    expect(label, contains('Preview of Today in Default, light'));
    expect(label, contains('₹868.18 today'));
    expect(label, contains('₹568.18 left'));
    expect(label, contains('Electricity ₹1,850 set aside'));
    expect(label, contains('Nothing changes until you tap Use'));
    for (final option in paletteOptions) {
      expect(chip(option.palette), findsOneWidget);
    }
  });

  testWidgets('a chip tries the palette on the preview, not the app', (
    tester,
  ) async {
    final bloc = await pump(tester);

    await tester.tap(chip(ColorPalette.midnightIndigo));
    await tester.pump();

    expect(bloc.received, isEmpty, reason: 'nothing changes until Use');
    final preview = find.byKey(const Key('palettePreview'));
    expect(
      Theme.of(tester.element(preview)).extension<LineTokens>()!.brand,
      AppTheme.buildLightTheme(
        ColorPalette.midnightIndigo,
      ).extension<LineTokens>()!.brand,
    );
    // The chooser stays in the look the app uses now.
    expect(
      Theme.of(
        tester.element(chip(ColorPalette.lagoon)),
      ).scaffoldBackgroundColor,
      AppTheme.lightTheme.scaffoldBackgroundColor,
    );
    expect(
      tester.getSemantics(find.byKey(const Key('palettePreview'))).label,
      contains('Butter'),
    );
  });

  testWidgets('Use applies the palette and the theme, then leaves', (
    tester,
  ) async {
    final bloc = await pump(tester);
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(find.text('Use this theme'), findsOneWidget);

    await tester.tap(chip(ColorPalette.graphiteCopper));
    await tester.pump();
    expect(find.text('Use Rose'), findsOneWidget);

    await tester.tap(find.byKey(PaletteSelectionScreen.useKey));
    await tester.pump();

    expect(bloc.received, [
      const ThemeChanged(AppThemeMode.dark),
      const ColorPaletteChanged(ColorPalette.graphiteCopper),
    ]);
  });

  test('the button says what Use does', () {
    expect(
      PaletteSelectionScreen.useLabel(
        palette: 'Rose',
        paletteChanged: true,
        themeChanged: true,
      ),
      'Use Rose',
    );
    expect(
      PaletteSelectionScreen.useLabel(
        palette: 'Rose',
        paletteChanged: false,
        themeChanged: true,
      ),
      'Use this theme',
    );
    expect(
      PaletteSelectionScreen.useLabel(
        palette: 'Rose',
        paletteChanged: false,
        themeChanged: false,
      ),
      'Done',
    );
  });

  testWidgets('Undo puts back the palette and the theme', (tester) async {
    final bloc = await pump(tester);
    await tester.tap(find.text('Dark'));
    await tester.tap(chip(ColorPalette.graphiteCopper));
    await tester.pump();
    await tester.tap(find.byKey(PaletteSelectionScreen.useKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Rose is on'), findsOneWidget);
    await tester.tap(find.byKey(PaletteSelectionScreen.undoKey));
    await tester.pump();

    expect(bloc.received, [
      const ThemeChanged(AppThemeMode.dark),
      const ColorPaletteChanged(ColorPalette.graphiteCopper),
      const ThemeChanged(AppThemeMode.light),
      const ColorPaletteChanged(ColorPalette.defaultPalette),
    ]);
    await tester.pumpAndSettle();
  });

  testWidgets('a new theme alone shows no notice', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.tap(find.byKey(PaletteSelectionScreen.useKey));
    await tester.pump();

    expect(find.byKey(PaletteSelectionScreen.undoKey), findsNothing);
  });

  testWidgets('the check stays on the palette in use while another is tried', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, selected: ColorPalette.lagoon);
    Finder check(ColorPalette p) => find.descendant(
      of: chip(p),
      matching: find.byIcon(Icons.check_rounded),
    );
    Finder outline(ColorPalette p) => find.descendant(
      of: chip(p),
      matching: find.byKey(const ValueKey('tried')),
    );
    expect(outline(ColorPalette.lagoon), findsOneWidget);

    await tester.tap(chip(ColorPalette.oliveGrove));
    await tester.pumpAndSettle();

    expect(check(ColorPalette.lagoon), findsOneWidget);
    expect(check(ColorPalette.oliveGrove), findsNothing);
    expect(outline(ColorPalette.lagoon), findsNothing);
    expect(outline(ColorPalette.oliveGrove), findsOneWidget);
    expect(
      tester.getSemantics(chip(ColorPalette.lagoon)),
      containsSemantics(
        label: 'Pool palette, Grape on pool blue, in use',
        isSelected: false,
        isButton: true,
      ),
    );
    expect(
      tester.getSemantics(chip(ColorPalette.oliveGrove)),
      containsSemantics(
        label: 'Pistachio palette, Raspberry on pistachio',
        isSelected: true,
        isButton: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('each tile is painted in its own page, in the tried theme', (
    tester,
  ) async {
    await pump(tester);
    Color page(ColorPalette p) => tester
        .widget<Material>(
          find.descendant(of: chip(p), matching: find.byType(Material)).first,
        )
        .color!;
    for (final p in ColorPalette.values) {
      expect(page(p), AppTheme.buildLightTheme(p).scaffoldBackgroundColor);
    }
    await tester.tap(find.text('Dark'));
    await tester.pump();
    for (final p in ColorPalette.values) {
      expect(page(p), AppTheme.buildDarkTheme(p).scaffoldBackgroundColor);
    }
  });

  testWidgets('System says which way the phone is set', (tester) async {
    await pump(tester, mode: AppThemeMode.system, brightness: Brightness.dark);

    expect(find.text('Follows your phone, dark now.'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('palettePreview'))).label,
      contains('Default, dark'),
    );
  });

  test(
    'a close-pair note shows exactly when the line nears a money colour',
    () {
      for (final p in ColorPalette.values) {
        for (final b in Brightness.values) {
          final line = PaletteLooks.line(p, b);
          final close = line.money.any(
            (m) => Contrast.deltaE(line.brand, m) < Contrast.distinct,
          );
          expect(
            PaletteLooks.closeNote(p, b) != null,
            close,
            reason: '${p.name} ${b.name}',
          );
        }
      }
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('meets tap target, label and contrast guidelines '
        '(${brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        brightness: brightness,
        mode: AppThemeMode.system,
        selected: ColorPalette.lagoon,
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }

  testWidgets('fits a small screen at twice the text size, in dark', (
    tester,
  ) async {
    await pump(
      tester,
      brightness: Brightness.dark,
      mode: AppThemeMode.dark,
      width: 320,
      height: 2400,
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text(paletteOptions.last.label), findsOneWidget);
  });

  testWidgets('on a tablet the chooser keeps to the content width', (
    tester,
  ) async {
    await pump(tester, width: 1024);

    final first = tester.getRect(chip(ColorPalette.defaultPalette));
    final last = tester.getRect(chip(ColorPalette.graphiteCopper));
    expect(last.right - first.left, lessThan(AppSizes.contentMaxWidth));
    expect((first.left + last.right) / 2, closeTo(512, 1));
  });
}
