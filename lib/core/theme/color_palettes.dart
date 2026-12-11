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
    ColorPalette.auroraVioletPalette => _irisPalette,
    ColorPalette.midnightIndigo => _delftPalette,
    ColorPalette.lagoon => _lagoonPalette,
    ColorPalette.oliveGrove => _giltPalette,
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
// Iris (violet on slate): ColorPalette.auroraVioletPalette
// =============================================================================
//
// An iris-violet line over a slate-blue ground; slate dusk in dark. Bills
// teal blue, kept gold, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _irisPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF6949BA),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDFE8F8),
    onPrimaryContainer: Color(0xFF6949BA),
    secondary: Color(0xFF067F94),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDFE8F8),
    onSecondaryContainer: Color(0xFF007286),
    tertiary: Color(0xFF14874E),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFDFE8F8),
    onTertiaryContainer: Color(0xFF057742),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFCFDFF),
    onSurface: Color(0xFF09152C),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFBFB1FF),
    onPrimary: Color(0xFF0C1628),
    primaryContainer: Color(0xFF1C2941),
    onPrimaryContainer: Color(0xFFBFB1FF),
    secondary: Color(0xFF6ADDF7),
    onSecondary: Color(0xFF0C1628),
    secondaryContainer: Color(0xFF1C2941),
    onSecondaryContainer: Color(0xFF6ADDF7),
    tertiary: Color(0xFF66C189),
    onTertiary: Color(0xFF0C1628),
    tertiaryContainer: Color(0xFF1C2941),
    onTertiaryContainer: Color(0xFF66C189),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF141F35),
    onSurface: Color(0xFFF1F5FE),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF6949BA),
  primaryGradientEndLight: const Color(0xFF7758CB),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFAFA1EE),
  primaryGradientEndDark: const Color(0xFFBFB1FF),
);

// =============================================================================
// Delft (blue on porcelain): ColorPalette.midnightIndigo
// =============================================================================
//
// A Delft-blue line over warm porcelain; cocoa in dark. Bills teal, kept
// ochre, savings yellow-green, so nothing pink sits beside over.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _delftPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF335FB4),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFF2E6D7),
    onPrimaryContainer: Color(0xFF335FB4),
    secondary: Color(0xFF028380),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF2E6D7),
    onSecondaryContainer: Color(0xFF037472),
    tertiary: Color(0xFF4E822C),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF2E6D7),
    onTertiaryContainer: Color(0xFF41741C),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFFFCF9),
    onSurface: Color(0xFF0E1624),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF9BBEFE),
    onPrimary: Color(0xFF1B150C),
    primaryContainer: Color(0xFF30281C),
    onPrimaryContainer: Color(0xFF9BBEFE),
    secondary: Color(0xFF37BAB6),
    onSecondary: Color(0xFF1B150C),
    secondaryContainer: Color(0xFF30281C),
    onSecondaryContainer: Color(0xFF37BAB6),
    tertiary: Color(0xFF86BD67),
    onTertiary: Color(0xFF1B150C),
    tertiaryContainer: Color(0xFF30281C),
    onTertiaryContainer: Color(0xFF86BD67),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF261E14),
    onSurface: Color(0xFFFAF4EC),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF335FB4),
  primaryGradientEndLight: const Color(0xFF416EC5),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF8CAEED),
  primaryGradientEndDark: const Color(0xFF9BBEFE),
);

// =============================================================================
// Lagoon (aqua on deep teal): ColorPalette.lagoon
// =============================================================================
//
// A lagoon-aqua line over mint paper; deep teal water in dark, where over
// is a mid red so the bright line can sit above it. Bills violet, kept
// gold, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _lagoonPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF007176),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDAEBF1),
    onPrimaryContainer: Color(0xFF007176),
    secondary: Color(0xFF6B66B4),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDAEBF1),
    onSecondaryContainer: Color(0xFF645FAC),
    tertiary: Color(0xFF4E822C),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFDAEBF1),
    onTertiaryContainer: Color(0xFF41741C),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFAFDFF),
    onSurface: Color(0xFF001A21),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF67D1D7),
    onPrimary: Color(0xFF001A21),
    primaryContainer: Color(0xFF042F3A),
    onPrimaryContainer: Color(0xFF67D1D7),
    secondary: Color(0xFF9D99ED),
    onSecondary: Color(0xFF001A21),
    secondaryContainer: Color(0xFF042F3A),
    onSecondaryContainer: Color(0xFF9D99ED),
    tertiary: Color(0xFF89BC6D),
    onTertiary: Color(0xFF001A21),
    tertiaryContainer: Color(0xFF042F3A),
    onTertiaryContainer: Color(0xFF89BC6D),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF00242E),
    onSurface: Color(0xFFEDF7FB),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF007176),
  primaryGradientEndLight: const Color(0xFF208085),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF56C1C7),
  primaryGradientEndDark: const Color(0xFF67D1D7),
);

// =============================================================================
// Gilt (gold on bottle green): ColorPalette.oliveGrove
// =============================================================================
//
// A gilt line over a faint green paper; bottle green in dark, where over
// is a mid red so the bright gold can sit above it. Bills blue, kept
// mauve (gold is the line here), savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _giltPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF604A01),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE0EBE5),
    onPrimaryContainer: Color(0xFF604A01),
    secondary: Color(0xFF3275B4),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE0EBE5),
    onSecondaryContainer: Color(0xFF286CAA),
    tertiary: Color(0xFF448335),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE0EBE5),
    onTertiaryContainer: Color(0xFF377527),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBFDFC),
    onSurface: Color(0xFF001C11),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF0D081),
    onPrimary: Color(0xFF011C11),
    primaryContainer: Color(0xFF063223),
    onPrimaryContainer: Color(0xFFF0D081),
    secondary: Color(0xFF67AAED),
    onSecondary: Color(0xFF011C11),
    secondaryContainer: Color(0xFF063223),
    onSecondaryContainer: Color(0xFF67AAED),
    tertiary: Color(0xFF81BD74),
    onTertiary: Color(0xFF011C11),
    tertiaryContainer: Color(0xFF063223),
    onTertiaryContainer: Color(0xFF81BD74),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF01271A),
    onSurface: Color(0xFFEEF8F3),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF604A01),
  primaryGradientEndLight: const Color(0xFF6E5817),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFDFC071),
  primaryGradientEndDark: const Color(0xFFF0D081),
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
    primary: Color(0xFF014F39),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE1EAE9),
    onPrimaryContainer: Color(0xFF014F39),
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
    primary: Color(0xFF93E2C1),
    onPrimary: Color(0xFF111817),
    primaryContainer: Color(0xFF232B2A),
    onPrimaryContainer: Color(0xFF93E2C1),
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
  primaryGradientStartLight: const Color(0xFF014F39),
  primaryGradientEndLight: const Color(0xFF185D46),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF83D2B1),
  primaryGradientEndDark: const Color(0xFF93E2C1),
);
