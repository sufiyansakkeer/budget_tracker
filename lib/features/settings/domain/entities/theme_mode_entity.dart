import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';

/// Application theme preference options.
enum AppThemeMode {
  system,
  light,
  dark;

  /// Converts to a Flutter [ThemeMode].
  ThemeMode toThemeMode() {
    switch (this) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  /// Parses a persisted string back to an [AppThemeMode].
  static AppThemeMode fromString(String? value) {
    return AppThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => AppThemeMode.system,
    );
  }
}

/// Label + icon shown in the theme selector UI; the words are read in the
/// app's language.
class ThemeOption extends Equatable {
  final AppThemeMode mode;
  final IconData icon;

  const ThemeOption({required this.mode, required this.icon});

  String get label => switch (mode) {
    AppThemeMode.system => L10n.current.settingsThemeSystem,
    AppThemeMode.light => L10n.current.settingsThemeLight,
    AppThemeMode.dark => L10n.current.settingsThemeDark,
  };

  String get description => switch (mode) {
    AppThemeMode.system => L10n.current.themeSystemDetail,
    AppThemeMode.light => L10n.current.themeLightDetail,
    AppThemeMode.dark => L10n.current.themeDarkDetail,
  };

  @override
  List<Object?> get props => [mode, icon];
}

/// The list of theme options presented to the user.
const List<ThemeOption> themeOptions = [
  ThemeOption(mode: AppThemeMode.system, icon: Icons.brightness_auto),
  ThemeOption(mode: AppThemeMode.light, icon: Icons.light_mode),
  ThemeOption(mode: AppThemeMode.dark, icon: Icons.dark_mode),
];
