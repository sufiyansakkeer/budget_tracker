import 'package:monivo/features/settings/domain/entities/app_language.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/entities/theme_mode_entity.dart';
import 'package:monivo/features/settings/domain/repository/theme_repository.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_state.dart';
import 'dart:ui';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeThemeRepository implements ThemeRepository {
  AppThemeMode stored = AppThemeMode.system;
  ColorPalette storedPalette = ColorPalette.defaultPalette;

  @override
  Future<AppThemeMode> getTheme() async => stored;

  @override
  Future<void> saveTheme(AppThemeMode mode) async {
    stored = mode;
  }

  @override
  Future<ColorPalette> getPalette() async => storedPalette;

  @override
  Future<void> savePalette(ColorPalette palette) async {
    storedPalette = palette;
  }

  AppLanguage storedLanguage = AppLanguage.system;

  @override
  Future<AppLanguage> getLanguage() async => storedLanguage;

  @override
  Future<void> saveLanguage(AppLanguage language) async =>
      storedLanguage = language;
}

void main() {
  group('ThemeBloc', () {
    blocTest<ThemeBloc, ThemeState>(
      'emits system by default when nothing is persisted',
      build: () => ThemeBloc(
        themeRepository: _FakeThemeRepository()..stored = AppThemeMode.system,
      ),
      expect: () => [const ThemeState(mode: AppThemeMode.system)],
    );

    blocTest<ThemeBloc, ThemeState>(
      'loads persisted dark theme on start',
      build: () => ThemeBloc(
        themeRepository: _FakeThemeRepository()..stored = AppThemeMode.dark,
      ),
      expect: () => [const ThemeState(mode: AppThemeMode.dark)],
    );

    blocTest<ThemeBloc, ThemeState>(
      'transitions light -> dark',
      build: () => ThemeBloc(
        themeRepository: _FakeThemeRepository()..stored = AppThemeMode.light,
      ),
      seed: () => const ThemeState(mode: AppThemeMode.light),
      act: (bloc) => bloc.add(const ThemeChanged(AppThemeMode.dark)),
      expect: () => [const ThemeState(mode: AppThemeMode.dark)],
    );

    blocTest<ThemeBloc, ThemeState>(
      'transitions dark -> light',
      build: () => ThemeBloc(
        themeRepository: _FakeThemeRepository()..stored = AppThemeMode.dark,
      ),
      seed: () => const ThemeState(mode: AppThemeMode.dark),
      act: (bloc) => bloc.add(const ThemeChanged(AppThemeMode.light)),
      expect: () => [const ThemeState(mode: AppThemeMode.light)],
    );

    test('persists the selected theme', () async {
      final repo = _FakeThemeRepository()..stored = AppThemeMode.system;
      final bloc = ThemeBloc(themeRepository: repo);
      await Future<void>.delayed(Duration.zero);

      bloc.add(const ThemeChanged(AppThemeMode.dark));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.mode, AppThemeMode.dark);
      expect(repo.stored, AppThemeMode.dark);

      await bloc.close();
      expect(repo.stored, AppThemeMode.dark);
    });

    blocTest<ThemeBloc, ThemeState>(
      'loads the persisted language on start',
      build: () => ThemeBloc(
        themeRepository: _FakeThemeRepository()
          ..storedLanguage = AppLanguage.arabic,
      ),
      expect: () => [const ThemeState(language: AppLanguage.arabic)],
    );

    test('switches and persists the language', () async {
      final repo = _FakeThemeRepository();
      final bloc = ThemeBloc(themeRepository: repo);
      await Future<void>.delayed(Duration.zero);

      bloc.add(const LanguageChanged(AppLanguage.hindi));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.language, AppLanguage.hindi);
      expect(bloc.state.language.locale, const Locale('hi'));
      expect(repo.storedLanguage, AppLanguage.hindi);
      await bloc.close();
    });

    test('an unknown stored language follows the phone', () {
      expect(AppLanguage.fromString(null), AppLanguage.system);
      expect(AppLanguage.fromString('klingon'), AppLanguage.system);
      expect(AppLanguage.fromString('arabic'), AppLanguage.arabic);
      expect(AppLanguage.system.locale, isNull);
    });
  });
}
