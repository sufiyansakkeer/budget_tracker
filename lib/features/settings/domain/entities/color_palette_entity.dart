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
    ColorPalette.auroraVioletPalette => L10n.current.paletteLilac,
    ColorPalette.midnightIndigo => L10n.current.paletteButter,
    ColorPalette.lagoon => L10n.current.palettePool,
    ColorPalette.oliveGrove => L10n.current.palettePistachio,
    ColorPalette.graphiteCopper => L10n.current.paletteRose,
  };

  String get description => switch (palette) {
    ColorPalette.defaultPalette => L10n.current.paletteDefaultDetail,
    ColorPalette.auroraVioletPalette => L10n.current.paletteLilacDetail,
    ColorPalette.midnightIndigo => L10n.current.paletteButterDetail,
    ColorPalette.lagoon => L10n.current.palettePoolDetail,
    ColorPalette.oliveGrove => L10n.current.palettePistachioDetail,
    ColorPalette.graphiteCopper => L10n.current.paletteRoseDetail,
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
