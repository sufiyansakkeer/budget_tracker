import 'package:equatable/equatable.dart';

import '../../../../l10n/l10n.dart';

/// Available color palettes for the application.
///
/// Each palette has a distinct visual identity. The user selects a palette,
/// and the active ThemeMode (Light / Dark / System) determines which variant
/// is displayed.
enum ColorPalette {
  defaultPalette,
  auroraVioletPalette,
  midnightIndigo,
  lagoon,
  oliveGrove,
  graphiteCopper;

  /// Parses a persisted string back to a [ColorPalette].
  static ColorPalette fromString(String? value) {
    return ColorPalette.values.firstWhere(
      (p) => p.name == value,
      orElse: () => ColorPalette.defaultPalette,
    );
  }
}

/// Display metadata for a palette shown in the selection UI. Its name and
/// description are read in the app's language.
class PaletteOption extends Equatable {
  final ColorPalette palette;

  const PaletteOption({required this.palette});

  String get label => switch (palette) {
    ColorPalette.defaultPalette => L10n.current.paletteDefault,
    ColorPalette.auroraVioletPalette => L10n.current.paletteIris,
    ColorPalette.midnightIndigo => L10n.current.paletteDelft,
    ColorPalette.lagoon => L10n.current.paletteLagoon,
    ColorPalette.oliveGrove => L10n.current.paletteGilt,
    ColorPalette.graphiteCopper => L10n.current.paletteJade,
  };

  String get description => switch (palette) {
    ColorPalette.defaultPalette => L10n.current.paletteDefaultDetail,
    ColorPalette.auroraVioletPalette => L10n.current.paletteIrisDetail,
    ColorPalette.midnightIndigo => L10n.current.paletteDelftDetail,
    ColorPalette.lagoon => L10n.current.paletteLagoonDetail,
    ColorPalette.oliveGrove => L10n.current.paletteGiltDetail,
    ColorPalette.graphiteCopper => L10n.current.paletteJadeDetail,
  };

  @override
  List<Object?> get props => [palette];
}

/// The list of palette options presented to the user.
const List<PaletteOption> paletteOptions = [
  PaletteOption(palette: ColorPalette.defaultPalette),
  PaletteOption(palette: ColorPalette.auroraVioletPalette),
  PaletteOption(palette: ColorPalette.midnightIndigo),
  PaletteOption(palette: ColorPalette.lagoon),
  PaletteOption(palette: ColorPalette.oliveGrove),
  PaletteOption(palette: ColorPalette.graphiteCopper),
];
