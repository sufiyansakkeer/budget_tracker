import 'package:flutter/material.dart';

import '../../features/settings/domain/entities/color_palette_entity.dart';

/// Defines a complete light + dark color scheme pair for a palette.
///
/// A palette owns the brand: primary, secondary and tertiary with their
/// containers, and the surface and ink they sit on. Error, money and status
/// colours (income, expense, success, warning, info) are shared by every
/// palette, so their meaning never changes with the brand.
///
/// Every value is written as it ships. Text accents already meet the floors
/// in `AppColorTokens` (4.5:1 on the deepest container), secondary and
/// tertiary 3:1 on the surface, and every "on" colour 4.5:1 on its fill, so
/// the contrast engine never has to rewrite a palette colour.
/// `test/core/theme/color_palette_test.dart` holds palettes to that.
///
/// Every palette follows Default's recipe (docs/design/design-spec.md §1.1):
/// primary is the line's text ink (brandInk), secondary the bills colour,
/// tertiary the savings colour, every container the raised fill, and the
/// surface the card. Its line, money colours and neutrals are in
/// `LineTokens` and `AppColorTokens`.
class PaletteColors {
  final ColorScheme lightScheme;
  final ColorScheme darkScheme;

  // Semantic colors — light
  final Color incomeLight;
  final Color expenseLight;
  final Color successLight;
  final Color warningLight;
  final Color infoLight;
  final Color primaryGradientStartLight;
  final Color primaryGradientEndLight;

  // Semantic colors — dark
  final Color incomeDark;
  final Color expenseDark;
  final Color successDark;
  final Color warningDark;
  final Color infoDark;
  final Color primaryGradientStartDark;
  final Color primaryGradientEndDark;

  const PaletteColors({
    required this.lightScheme,
    required this.darkScheme,
    required this.incomeLight,
    required this.expenseLight,
    required this.successLight,
    required this.warningLight,
    required this.infoLight,
    required this.primaryGradientStartLight,
    required this.primaryGradientEndLight,
    required this.incomeDark,
    required this.expenseDark,
    required this.successDark,
    required this.warningDark,
    required this.infoDark,
    required this.primaryGradientStartDark,
    required this.primaryGradientEndDark,
  });

  /// Returns the semantic color for a given brightness.
  Color income(Brightness b) =>
      b == Brightness.light ? incomeLight : incomeDark;
  Color expense(Brightness b) =>
      b == Brightness.light ? expenseLight : expenseDark;
  Color success(Brightness b) =>
      b == Brightness.light ? successLight : successDark;
  Color warning(Brightness b) =>
      b == Brightness.light ? warningLight : warningDark;
  Color info(Brightness b) => b == Brightness.light ? infoLight : infoDark;
  Color primaryGradientStart(Brightness b) => b == Brightness.light
      ? primaryGradientStartLight
      : primaryGradientStartDark;
  Color primaryGradientEnd(Brightness b) =>
      b == Brightness.light ? primaryGradientEndLight : primaryGradientEndDark;
}

/// Retrieves the full [PaletteColors] for a given [ColorPalette].
PaletteColors getPaletteColors(ColorPalette palette) {
  return switch (palette) {
    ColorPalette.defaultPalette => _defaultPalette,
    ColorPalette.auroraVioletPalette => _borealisPalette,
    ColorPalette.midnightIndigo => _orchidPalette,
    ColorPalette.lagoon => _reefPalette,
    ColorPalette.oliveGrove => _damsonPalette,
    ColorPalette.graphiteCopper => _jadePalette,
  };
}

// =============================================================================
// Shared error, money and status families.
//
// These are meanings, not brand. A user who switches palette must still read
// "something went wrong", "over budget" and "paid" the same way, so every
// palette points at these constants. They keep Default's hues, set a touch
// deeper (light) or lighter (dark) than the contrast floor, so they pass AA
// on every palette's deepest container as written and ship identically
// everywhere.
//
// Gradients are the one per-palette extra: a short tonal sweep of the
// primary (about ±6 tones), never a second hue.
// =============================================================================
const Color _errorLight = Color(0xFFBC2D35);
const Color _onErrorLight = Color(0xFFFFFFFF);
const Color _errorContainerLight = Color(0xFFEED3D4);
const Color _onErrorContainerLight = Color(0xFFB22C33);

const Color _errorDark = Color(0xFFEA878B);
const Color _onErrorDark = Color(0xFF440E10);
const Color _errorContainerDark = Color(0xFF6E2B2E);
const Color _onErrorContainerDark = Color(0xFFEA9598);

const Color _incomeLight = Color(0xFF1E7249);
const Color _expenseLight = Color(0xFFB03E2A);
const Color _successLight = Color(0xFF1E724D);
const Color _warningLight = Color(0xFF8C591C);
const Color _infoLight = Color(0xFF296997);

const Color _incomeDark = Color(0xFF53C68C);
const Color _expenseDark = Color(0xFFDD8F82);
const Color _successDark = Color(0xFF5EC999);
const Color _warningDark = Color(0xFFDEB17C);
const Color _infoDark = Color(0xFF79ADD2);

// =============================================================================
// Default Palette  (tangerine / cobalt / green on porcelain and
// midnight enamel)
// =============================================================================
//
// Authored from docs/design/design-spec.md §1.1 (decision D1). Tangerine never
// carries text, so the scheme's primary, the colour the app writes links,
// accents and selected icons in, is brandInk (B83A0B light, FF915F dark);
// the tangerine fill itself (brand, action) lives in LineTokens. Secondary
// is the bills cobalt and tertiary the savings green. Every container is the
// raised fill, with its accent's ink on it (light cobalt and green are
// deepened to AA there: 2348D9 is the spec's focus cobalt, 00795B the green
// at 4.5:1). Light is porcelain, dark a deep enamel blue: the dark surface
// is saturated on purpose, so AppColorTokens leaves Default's uncapped.

final PaletteColors _defaultPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFB83A0B),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE9EBF2),
    onPrimaryContainer: Color(0xFFB83A0B),
    secondary: Color(0xFF2E5BFF),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE9EBF2),
    onSecondaryContainer: Color(0xFF2348D9),
    tertiary: Color(0xFF009670),
    onTertiary: Color(0xFF0E1530),
    tertiaryContainer: Color(0xFFE9EBF2),
    onTertiaryContainer: Color(0xFF00795B),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0E1530),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFF915F),
    onPrimary: Color(0xFF0A1230),
    primaryContainer: Color(0xFF18244F),
    onPrimaryContainer: Color(0xFFFF915F),
    secondary: Color(0xFF7E9BFF),
    onSecondary: Color(0xFF0A1230),
    secondaryContainer: Color(0xFF18244F),
    onSecondaryContainer: Color(0xFF7E9BFF),
    tertiary: Color(0xFF2BB88C),
    onTertiary: Color(0xFF0A1230),
    tertiaryContainer: Color(0xFF18244F),
    onTertiaryContainer: Color(0xFF2BB88C),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF111B40),
    onSurface: Color(0xFFF2F4FF),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFFB83A0B),
  primaryGradientEndLight: const Color(0xFFCF410C),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFFF7A3D),
  primaryGradientEndDark: const Color(0xFFFF915F),
);

// =============================================================================
// Borealis (violet on deep teal): ColorPalette.auroraVioletPalette
// =============================================================================
//
// A violet line over a teal-tinted ground; teal enamel in dark. Bills
// cobalt, kept gold, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _borealisPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF793DB9),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFCFEEF5),
    onPrimaryContainer: Color(0xFF793DB9),
    secondary: Color(0xFF0779B2),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCFEEF5),
    onSecondaryContainer: Color(0xFF066EA3),
    tertiary: Color(0xFF028758),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFCFEEF5),
    onTertiaryContainer: Color(0xFF01784E),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFF9FEFF),
    onSurface: Color(0xFF011A1F),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFCCABFE),
    onPrimary: Color(0xFF011B20),
    primaryContainer: Color(0xFF003139),
    onPrimaryContainer: Color(0xFFCCABFE),
    secondary: Color(0xFF5EADE2),
    onSecondary: Color(0xFF011B20),
    secondaryContainer: Color(0xFF003139),
    onSecondaryContainer: Color(0xFF5EADE2),
    tertiary: Color(0xFF5DC291),
    onTertiary: Color(0xFF011B20),
    tertiaryContainer: Color(0xFF003139),
    onTertiaryContainer: Color(0xFF5DC291),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF02262C),
    onSurface: Color(0xFFEDF7FA),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF793DB9),
  primaryGradientEndLight: const Color(0xFF884DCA),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFBC9BED),
  primaryGradientEndDark: const Color(0xFFCCABFE),
);

// =============================================================================
// Orchid (orchid on sea green): ColorPalette.midnightIndigo
// =============================================================================
//
// An orchid line over a faint sea-green ground; forest enamel in dark.
// Kept olive-gold, savings sea green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _orchidPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF953490),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE2EAE6),
    onPrimaryContainer: Color(0xFF953490),
    secondary: Color(0xFF0779B2),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE2EAE6),
    onSecondaryContainer: Color(0xFF066EA3),
    tertiary: Color(0xFF068472),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE2EAE6),
    onTertiaryContainer: Color(0xFF047565),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBFDFC),
    onSurface: Color(0xFF001C11),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF09BE8),
    onPrimary: Color(0xFF001E13),
    primaryContainer: Color(0xFF023524),
    onPrimaryContainer: Color(0xFFF09BE8),
    secondary: Color(0xFF5EADE2),
    onSecondary: Color(0xFF001E13),
    secondaryContainer: Color(0xFF023524),
    onSecondaryContainer: Color(0xFF5EADE2),
    tertiary: Color(0xFF3CC3AB),
    onTertiary: Color(0xFF001E13),
    tertiaryContainer: Color(0xFF023524),
    onTertiaryContainer: Color(0xFF3CC3AB),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF002A1C),
    onSurface: Color(0xFFEEF8F3),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF953490),
  primaryGradientEndLight: const Color(0xFFA544A0),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFDF8BD7),
  primaryGradientEndDark: const Color(0xFFF09BE8),
);

// =============================================================================
// Reef (magenta on deep teal): ColorPalette.lagoon
// =============================================================================
//
// A magenta line over a teal ground; deep reef teal in dark. Bills
// cobalt-blue, kept gold, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _reefPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF883E9D),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDFEBE7),
    onPrimaryContainer: Color(0xFF883E9D),
    secondary: Color(0xFF0177BC),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDFEBE7),
    onSecondaryContainer: Color(0xFF046DAB),
    tertiary: Color(0xFF298646),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFDFEBE7),
    onTertiaryContainer: Color(0xFF167839),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBFDFD),
    onSurface: Color(0xFF011B15),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE1A2F5),
    onPrimary: Color(0xFF001D16),
    primaryContainer: Color(0xFF003329),
    onPrimaryContainer: Color(0xFFE1A2F5),
    secondary: Color(0xFF4DACF6),
    onSecondary: Color(0xFF001D16),
    secondaryContainer: Color(0xFF003329),
    onSecondaryContainer: Color(0xFF4DACF6),
    tertiary: Color(0xFF6FC082),
    onTertiary: Color(0xFF001D16),
    tertiaryContainer: Color(0xFF003329),
    onTertiaryContainer: Color(0xFF6FC082),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF022820),
    onSurface: Color(0xFFEDF8F5),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF883E9D),
  primaryGradientEndLight: const Color(0xFF984DAD),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFD192E4),
  primaryGradientEndDark: const Color(0xFFE1A2F5),
);

// =============================================================================
// Damson (plum on olive): ColorPalette.oliveGrove
// =============================================================================
//
// A soft plum line over an olive-tinted ground. Bills slate blue, kept
// ochre, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _damsonPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF7D4D8C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFEFE8CF),
    onPrimaryContainer: Color(0xFF7D4D8C),
    secondary: Color(0xFF197D99),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFEFE8CF),
    onSecondaryContainer: Color(0xFF05718C),
    tertiary: Color(0xFF028758),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFEFE8CF),
    onTertiaryContainer: Color(0xFF01784E),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFEFDF8),
    onSurface: Color(0xFF1C1600),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFD7ACE4),
    onPrimary: Color(0xFF1A1608),
    primaryContainer: Color(0xFF2E2918),
    onPrimaryContainer: Color(0xFFD7ACE4),
    secondary: Color(0xFF59B2CF),
    onSecondary: Color(0xFF1A1608),
    secondaryContainer: Color(0xFF2E2918),
    onSecondaryContainer: Color(0xFF59B2CF),
    tertiary: Color(0xFF5DC291),
    onTertiary: Color(0xFF1A1608),
    tertiaryContainer: Color(0xFF2E2918),
    onTertiaryContainer: Color(0xFF5DC291),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF242010),
    onSurface: Color(0xFFF7F5EC),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF7D4D8C),
  primaryGradientEndLight: const Color(0xFF8C5B9B),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFC79CD4),
  primaryGradientEndDark: const Color(0xFFD7ACE4),
);

// =============================================================================
// Jade (jade on graphite): ColorPalette.graphiteCopper
// =============================================================================
//
// A jade line over cool graphite. Bills blue, kept ochre, savings violet
// (green is the line here).
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _jadePalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF027369),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE1EAE9),
    onPrimaryContainer: Color(0xFF027369),
    secondary: Color(0xFF4371B7),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE1EAE9),
    onSecondaryContainer: Color(0xFF3A68AD),
    tertiary: Color(0xFF9256A0),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE1EAE9),
    onTertiaryContainer: Color(0xFF8C509A),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBFDFD),
    onSurface: Color(0xFF101817),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF79D1BB),
    onPrimary: Color(0xFF111817),
    primaryContainer: Color(0xFF232B2A),
    onPrimaryContainer: Color(0xFF79D1BB),
    secondary: Color(0xFF74A6EF),
    onSecondary: Color(0xFF111817),
    secondaryContainer: Color(0xFF232B2A),
    onSecondaryContainer: Color(0xFF74A6EF),
    tertiary: Color(0xFFCC91DA),
    onTertiary: Color(0xFF111817),
    tertiaryContainer: Color(0xFF232B2A),
    onTertiaryContainer: Color(0xFFCC91DA),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF1A2120),
    onSurface: Color(0xFFEDF8F6),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF027369),
  primaryGradientEndLight: const Color(0xFF218277),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF69C1AB),
  primaryGradientEndDark: const Color(0xFF79D1BB),
);
