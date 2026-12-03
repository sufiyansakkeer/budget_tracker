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
/// Tonal rules, in HCT tone (0 black, 100 white):
/// * Light: primary near 40, containers near 90, and each container's "on"
///   colour is its accent's own hue near 36.
/// * Dark: accents near 72 to 80, containers near 28 at lower chroma, and
///   surfaces near-neutral (tone 6.5, chroma 4), so the palette shows in
///   accents and selection rather than in every card.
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
  switch (palette) {
    case ColorPalette.defaultPalette:
      return _defaultPalette;
    case ColorPalette.auroraVioletPalette:
      return _auroraVioletPalette;

    // New palettes
    case ColorPalette.midnightIndigo:
      return _midnightIndigo;
    case ColorPalette.lagoon:
      return _lagoonPalette;
    case ColorPalette.oliveGrove:
      return _oliveGrove;
    case ColorPalette.graphiteCopper:
      return _graphiteCopper;
  }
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
// Default Palette  (C4 "Line": tangerine / cobalt / green on porcelain and
// midnight enamel)
// =============================================================================
//
// Authored from docs/design/c4-spec.md §1.1 (decision D1). Tangerine never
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

final PaletteColors _auroraVioletPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF5B3DF5), // Vivid violet brand color
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFECE8FF), // Soft lavender tint
    onPrimaryContainer: Color(0xFF3A22C4),
    secondary: Color(
      0xFF007C99,
    ), // Deep cyan (darkened so white text stays readable)
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDDF4FA),
    onSecondaryContainer: Color(0xFF005A70),
    tertiary: Color(0xFF0F9F6E), // Fresh mint accent
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFDDF6EC),
    onTertiaryContainer: Color(0xFF0A6B4A),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBFAFF), // Faint violet-white, softer than pure white
    onSurface: Color(0xFF15112B),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB3A4FF), // Light periwinkle: readable on dark
    onPrimary: Color(0xFF1B0F5C),
    primaryContainer: Color(0xFF2B2170),
    onPrimaryContainer: Color(0xFFD9D2FF),
    secondary: Color(0xFF5CD6F0),
    onSecondary: Color(0xFF00313D),
    secondaryContainer: Color(0xFF0B4556),
    onSecondaryContainer: Color(0xFFB5ECFA),
    tertiary: Color(0xFF4FDBA5),
    onTertiary: Color(0xFF003826),
    tertiaryContainer: Color(0xFF0D4F38),
    onTertiaryContainer: Color(0xFFA8F0D2),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF14102B), // Deep indigo-black
    onSurface: Color(0xFFEDE9FF),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF5B3DF5),
  primaryGradientEndLight: const Color(
    0xFF8A4DFF,
  ), // Violet drifting toward purple
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF8F7BFF),
  primaryGradientEndDark: const Color(0xFFC0A8FF),
);

// =============================================================================
// Ocean Palette  (deep ocean blue / muted cyan / soft coral)
// =============================================================================
//
// A deep, slightly green-leaning blue, clearly apart from Default's indigo,
// with a desaturated cyan beside it and coral as the one warm note.
// Surfaces carry a cool cast; the dark theme is graphite, not navy.

// =============================================================================
// Midnight Indigo Palette  (indigo / steel blue-grey / saffron)
// =============================================================================
//
// A deep, slightly violet-leaning indigo, kept away from Ocean's clear blue
// and Violet's purple. Steel blue-grey is the quiet supporting tone, and
// saffron is the one warm accent, held at a mid tone with dark labels.

final PaletteColors _midnightIndigo = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3F4AA8), // Brand indigo: buttons, FAB, active nav
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDADDF3), // Soft indigo tint for selected states
    onPrimaryContainer: Color(0xFF38429C),
    secondary: Color(0xFF5B6B8A), // Steel blue-grey: chips, toggles
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDCE2EF),
    onSecondaryContainer: Color(0xFF445470),
    tertiary: Color(0xFFC08A1E), // Saffron accent: badges, highlights
    onTertiary: Color(0xFF2A1A00), // Dark label: saffron is a mid tone
    tertiaryContainer: Color(0xFFF0E0C0),
    onTertiaryContainer: Color(0xFF6E4B00),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFCFCFF), // Cool off-white
    onSurface: Color(0xFF1A1B22),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB2BAFF), // Light periwinkle, readable on dark
    onPrimary: Color(0xFF1B2570),
    primaryContainer: Color(0xFF353E73),
    onPrimaryContainer: Color(0xFFD0D5FF),
    secondary: Color(0xFFB9C6E4),
    onSecondary: Color(0xFF223049),
    secondaryContainer: Color(0xFF3A4660),
    onSecondaryContainer: Color(0xFFCDD9F2),
    tertiary: Color(0xFFF2C46A),
    onTertiary: Color(0xFF3A2700),
    tertiaryContainer: Color(0xFF54401D),
    onTertiaryContainer: Color(0xFFF7D283),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF121318), // Near-neutral, faint blue
    onSurface: Color(0xFFEDEDF3),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF343F9A), // Hero cards and headers
  primaryGradientEndLight: const Color(0xFF5560C2),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF9AA3F0),
  primaryGradientEndDark: const Color(0xFFC3C9FF),
);

// =============================================================================
// Lagoon Palette  (deep teal / pewter / apricot)
// =============================================================================
//
// A deep green-leaning teal, darker and greener than Ocean's blue and cooler
// than the shared success green, so a status chip never reads as a button.
// Pewter is nearly grey on purpose; apricot is the soft warm counterweight.

final PaletteColors _lagoonPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0F6B6B),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFCDE7E6),
    onPrimaryContainer: Color(0xFF135F5F),
    secondary: Color(0xFF5F7476), // Pewter: muted blue-grey-green
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDAE5E5),
    onSecondaryContainer: Color(0xFF465B5D),
    tertiary: Color(0xFFD08A5A), // Apricot, warm contrast to the teal
    onTertiary: Color(0xFF3B1A05), // Dark label on the mid-tone apricot
    tertiaryContainer: Color(0xFFF5DECF),
    onTertiaryContainer: Color(0xFF8A4A22),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBFEFE),
    onSurface: Color(0xFF151C1C),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF7FCFCB),
    onPrimary: Color(0xFF003836),
    primaryContainer: Color(0xFF234B4A),
    onPrimaryContainer: Color(0xFFA0E6E1),
    secondary: Color(0xFFB5CBCD),
    onSecondary: Color(0xFF1E3335),
    secondaryContainer: Color(0xFF384A4C),
    onSecondaryContainer: Color(0xFFCBE0E2),
    tertiary: Color(0xFFF6B58A),
    onTertiary: Color(0xFF4A2209),
    tertiaryContainer: Color(0xFF5E3C28),
    onTertiaryContainer: Color(0xFFFFCDB0),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF111514),
    onSurface: Color(0xFFEAEEED),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF0A5F5F),
  primaryGradientEndLight: const Color(0xFF2A8584),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF69BCB8),
  primaryGradientEndDark: const Color(0xFF93E0DC),
);

// =============================================================================
// Olive Grove Palette  (olive / stone / plum)
// =============================================================================
//
// A yellow-leaning olive, warmer than Forest's blue-green evergreen, with a
// warm stone grey and a dusty plum as the cool counterweight. The most
// earthy and editorial of the set.

final PaletteColors _oliveGrove = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF56651D),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE0E8C6),
    onPrimaryContainer: Color(0xFF4E5D17),
    secondary: Color(0xFF7A745F), // Warm stone, nearly grey
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE8E4D4),
    onSecondaryContainer: Color(0xFF5C5744),
    tertiary: Color(0xFF7D4A6B), // Dusty plum accent
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFEFD8E7),
    onTertiaryContainer: Color(0xFF65355A),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFDFDF9), // Warm paper white
    onSurface: Color(0xFF1B1C16),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFC0D27A),
    onPrimary: Color(0xFF2B3500),
    primaryContainer: Color(0xFF434F1E),
    onPrimaryContainer: Color(0xFFD6E78F),
    secondary: Color(0xFFCFC9B1),
    onSecondary: Color(0xFF322F1E),
    secondaryContainer: Color(0xFF494635),
    onSecondaryContainer: Color(0xFFE3DDC5),
    tertiary: Color(0xFFE3AFD0),
    onTertiary: Color(0xFF47173C),
    tertiaryContainer: Color(0xFF5E3452),
    onTertiaryContainer: Color(0xFFF3C8E3),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF13140F),
    onSurface: Color(0xFFEDEDE5),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF4B5A15),
  primaryGradientEndLight: const Color(0xFF6E7F32),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFAABD64),
  primaryGradientEndDark: const Color(0xFFD0E28A),
);

// =============================================================================
// Graphite Copper Palette  (graphite / silver blue / copper)
// =============================================================================
//
// The most restrained palette: a blue-leaning graphite primary and a cool
// silver secondary, so the only real colour on screen is the copper accent.
// Copper is lighter and browner than Mahogany's sienna, so the two stay apart.

final PaletteColors _graphiteCopper = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3A4654),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCE1E8),
    onPrimaryContainer: Color(0xFF343F4D),
    secondary: Color(0xFF6A7685),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE2E6EC),
    onSecondaryContainer: Color(0xFF4F5A68),
    tertiary: Color(0xFFB06A3B), // Copper: the single accent
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF2DDD0),
    onTertiaryContainer: Color(0xFF7A4220),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFCFCFD),
    onSurface: Color(0xFF1A1D21),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB7C4D6),
    onPrimary: Color(0xFF1F2A38),
    primaryContainer: Color(0xFF38424F),
    onPrimaryContainer: Color(0xFFD3DEEE),
    secondary: Color(0xFFC0C9D6),
    onSecondary: Color(0xFF2A333F),
    secondaryContainer: Color(0xFF414A56),
    onSecondaryContainer: Color(0xFFD6DEEA),
    tertiary: Color(0xFFEBA877),
    onTertiary: Color(0xFF42200A),
    tertiaryContainer: Color(0xFF5A3A26),
    onTertiaryContainer: Color(0xFFFFC8A3),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF121316),
    onSurface: Color(0xFFECEDF0),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF2F3A47),
  primaryGradientEndLight: const Color(0xFF4F5D6E),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFA3B2C6),
  primaryGradientEndDark: const Color(0xFFC9D5E5),
);
