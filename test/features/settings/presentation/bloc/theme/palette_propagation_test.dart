import 'package:monivo/core/theme/app_colors_extension.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/settings/domain/entities/app_language.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/entities/theme_mode_entity.dart';
import 'package:monivo/features/settings/domain/repository/theme_repository.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeThemeRepository implements ThemeRepository {
  AppThemeMode stored = AppThemeMode.system;
  ColorPalette storedPalette = ColorPalette.defaultPalette;

  @override
  Future<AppThemeMode> getTheme() async => stored;

  @override
  Future<void> saveTheme(AppThemeMode mode) async => stored = mode;

  @override
  Future<ColorPalette> getPalette() async => storedPalette;

  @override
  Future<void> savePalette(ColorPalette palette) async =>
      storedPalette = palette;

  AppLanguage storedLanguage = AppLanguage.system;

  @override
  Future<AppLanguage> getLanguage() async => storedLanguage;

  @override
  Future<void> saveLanguage(AppLanguage language) async =>
      storedLanguage = language;
}

/// Displays the current Theme primary color so we can verify propagation.
class _ThemeProbe extends StatelessWidget {
  const _ThemeProbe();

  @override
  Widget build(BuildContext context) {
    final schemePrimary = Theme.of(context).colorScheme.primary.toARGB32();
    final appColorsPrimary = context.appColors.primary.toARGB32();
    return Text('primary:$schemePrimary:appColors:$appColorsPrimary');
  }
}

void main() {
  testWidgets(
    'Palette switch propagates through BlocBuilder → MaterialApp → Theme',
    (tester) async {
      final repo = _FakeThemeRepository()
        ..stored = AppThemeMode.light
        ..storedPalette = ColorPalette.defaultPalette;
      final bloc = ThemeBloc(themeRepository: repo);

      await tester.pumpWidget(
        BlocProvider<ThemeBloc>(
          create: (_) => bloc,
          child: BlocBuilder<ThemeBloc, ThemeState>(
            builder: (context, state) {
              return MaterialApp(
                key: ValueKey('theme_${state.palette}_${state.mode}'),
                theme: AppTheme.buildLightTheme(state.palette),
                darkTheme: AppTheme.buildDarkTheme(state.palette),
                themeMode: state.mode.toThemeMode(),
                home: const Scaffold(body: _ThemeProbe()),
              );
            },
          ),
        ),
      );

      await tester.pump();
      await tester.pump();

      // Verify initial Default palette.
      expect(bloc.state.palette, ColorPalette.defaultPalette);
      // Expected values come from the *built* theme: the token layer may
      // adjust a palette's primary for legibility, and that adjusted colour
      // is what must reach Theme.of and context.appColors.
      final defaultPrimary = AppTheme.buildLightTheme(
        ColorPalette.defaultPalette,
      ).colorScheme.primary.toARGB32();
      expect(
        find.text('primary:$defaultPrimary:appColors:$defaultPrimary'),
        findsOneWidget,
        reason: 'Initial palette should be Default',
      );

      // ── Switch to Pool (lagoon) ──
      bloc.add(const ColorPaletteChanged(ColorPalette.lagoon));
      await tester.pump();
      await tester.pump();

      final lagoonPrimary = AppTheme.buildLightTheme(
        ColorPalette.lagoon,
      ).colorScheme.primary.toARGB32();
      final allTexts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .toList();

      expect(
        allTexts.any((t) => t.contains('$lagoonPrimary')),
        isTrue,
        reason:
            'After switching to Lagoon, theme primary should be $lagoonPrimary but got $allTexts',
      );

      // ── Switch to Pistachio (oliveGrove) ──
      bloc.add(const ColorPaletteChanged(ColorPalette.oliveGrove));
      await tester.pump();
      await tester.pump();

      final oliveGrovePrimary = AppTheme.buildLightTheme(
        ColorPalette.oliveGrove,
      ).colorScheme.primary.toARGB32();
      final texts2 = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .toList();

      expect(
        texts2.any((t) => t.contains('$oliveGrovePrimary')),
        isTrue,
        reason:
            'After switching to Pistachio, theme primary should be $oliveGrovePrimary but got $texts2',
      );

      // Closing is fire-and-forget: awaiting a bloc close inside the fake
      // async zone never resolves without a pump, and BlocProvider disposes
      // the bloc when the tree is torn down anyway.
      bloc.close();
    },
  );

  testWidgets('Dark mode + palette switch uses correct dark scheme', (
    tester,
  ) async {
    final repo = _FakeThemeRepository()
      ..stored = AppThemeMode.dark
      ..storedPalette = ColorPalette.defaultPalette;
    final bloc = ThemeBloc(themeRepository: repo);

    await tester.pumpWidget(
      BlocProvider<ThemeBloc>(
        create: (_) => bloc,
        child: BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, state) {
            return MaterialApp(
              key: ValueKey('theme_${state.palette}_${state.mode}'),
              theme: AppTheme.buildLightTheme(state.palette),
              darkTheme: AppTheme.buildDarkTheme(state.palette),
              themeMode: state.mode.toThemeMode(),
              home: const Scaffold(body: _ThemeProbe()),
            );
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pump();

    final defaultDarkPrimary = AppTheme.buildDarkTheme(
      ColorPalette.defaultPalette,
    ).colorScheme.primary.toARGB32();
    expect(
      find.text('primary:$defaultDarkPrimary:appColors:$defaultDarkPrimary'),
      findsOneWidget,
    );

    // Switch to Lagoon in dark mode.
    bloc.add(const ColorPaletteChanged(ColorPalette.lagoon));
    await tester.pump();
    await tester.pump();

    final lagoonDarkPrimary = AppTheme.buildDarkTheme(
      ColorPalette.lagoon,
    ).colorScheme.primary.toARGB32();
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();

    expect(
      texts.any((t) => t.contains('$lagoonDarkPrimary')),
      isTrue,
      reason: 'Dark mode + Lagoon should use Lagoon dark scheme primary',
    );

    // See note above: never await bloc.close() inside testWidgets.
    bloc.close();
  });

  test('All 6 palettes produce distinct primary colors', () {
    final results = <ColorPalette, int>{};
    for (final palette in ColorPalette.values) {
      results[palette] = AppTheme.buildLightTheme(
        palette,
      ).colorScheme.primary.toARGB32();
    }
    expect(
      results.values.toSet().length,
      ColorPalette.values.length,
      reason: 'Each palette should have a unique primary color',
    );
  });
}
