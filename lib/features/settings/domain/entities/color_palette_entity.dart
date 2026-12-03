import 'package:equatable/equatable.dart';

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

/// Display metadata for a palette shown in the selection UI.
class PaletteOption extends Equatable {
  final ColorPalette palette;
  final String label;
  final String description;

  const PaletteOption({
    required this.palette,
    required this.label,
    required this.description,
  });

  @override
  List<Object?> get props => [palette, label, description];
}

/// The list of palette options presented to the user.
const List<PaletteOption> paletteOptions = [
  PaletteOption(
    palette: ColorPalette.defaultPalette,
    label: 'Default',
    description: 'Tangerine & navy',
  ),
  PaletteOption(
    palette: ColorPalette.auroraVioletPalette,
    label: 'Aurora Violet',
    description: 'Violet, cyan & mint', // Fixed the "Voilet" typo
  ),
  PaletteOption(
    palette: ColorPalette.midnightIndigo,
    label: 'Midnight Indigo',
    description: 'Indigo & saffron',
  ),
  PaletteOption(
    palette: ColorPalette.lagoon,
    label: 'Lagoon',
    description: 'Teal & apricot',
  ),
  PaletteOption(
    palette: ColorPalette.oliveGrove,
    label: 'Olive Grove',
    description: 'Olive & plum',
  ),
  PaletteOption(
    palette: ColorPalette.graphiteCopper,
    label: 'Graphite Copper',
    description: 'Graphite & copper',
  ),
];
