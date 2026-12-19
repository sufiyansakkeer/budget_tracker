import 'package:equatable/equatable.dart';

import '../../../domain/entities/app_language.dart';
import '../../../domain/entities/color_palette_entity.dart';
import '../../../domain/entities/theme_mode_entity.dart';

/// Immutable state holding the current application theme mode, color
/// palette and language: what MaterialApp is built with.
class ThemeState extends Equatable {
  final AppThemeMode mode;
  final ColorPalette palette;
  final AppLanguage language;

  const ThemeState({
    this.mode = AppThemeMode.system,
    this.palette = ColorPalette.defaultPalette,
    this.language = AppLanguage.system,
  });

  ThemeState copyWith({
    AppThemeMode? mode,
    ColorPalette? palette,
    AppLanguage? language,
  }) {
    return ThemeState(
      mode: mode ?? this.mode,
      palette: palette ?? this.palette,
      language: language ?? this.language,
    );
  }

  @override
  List<Object?> get props => [mode, palette, language];
}
