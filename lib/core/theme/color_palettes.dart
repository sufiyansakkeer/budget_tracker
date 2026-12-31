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
    ColorPalette.auroraVioletPalette => _lilacPalette,
    ColorPalette.midnightIndigo => _butterPalette,
    ColorPalette.lagoon => _poolPalette,
    ColorPalette.oliveGrove => _pistachioPalette,
    ColorPalette.graphiteCopper => _rosePalette,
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
// Lilac (leaf green on lilac): ColorPalette.auroraVioletPalette
// =============================================================================
//
// A leaf-green line over a lilac page; plum in dark. Spent is violet, bills
// blue, kept amber, savings teal.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _lilacPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2C5B00),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFEAE0FF),
    onPrimaryContainer: Color(0xFF2C5B00),
    secondary: Color(0xFF314DE2),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFEAE0FF),
    onSecondaryContainer: Color(0xFF314DE2),
    tertiary: Color(0xFF005A61),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFEAE0FF),
    onTertiaryContainer: Color(0xFF005A61),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFBF9FF),
    onSurface: Color(0xFF291345),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFACE767),
    onPrimary: Color(0xFF231038),
    primaryContainer: Color(0xFF35204F),
    onPrimaryContainer: Color(0xFFACE767),
    secondary: Color(0xFF6D9DF5),
    onSecondary: Color(0xFF231038),
    secondaryContainer: Color(0xFF35204F),
    onSecondaryContainer: Color(0xFF6D9DF5),
    tertiary: Color(0xFF26D3E1),
    onTertiary: Color(0xFF231038),
    tertiaryContainer: Color(0xFF35204F),
    onTertiaryContainer: Color(0xFF26D3E1),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF2A1742),
    onSurface: Color(0xFFF5EFFD),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF2C5B00),
  primaryGradientEndLight: const Color(0xFF386815),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF9ED858),
  primaryGradientEndDark: const Color(0xFFACE767),
);

// =============================================================================
// Butter (ultramarine on butter): ColorPalette.midnightIndigo
// =============================================================================
//
// An ultramarine line over a butter-yellow page; toasted brown in dark. Spent
// is brown, bills teal, kept orange, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _butterPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3C31D0),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFBE5A9),
    onPrimaryContainer: Color(0xFF3C31D0),
    secondary: Color(0xFF007E94),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFBE5A9),
    onSecondaryContainer: Color(0xFF007084),
    tertiary: Color(0xFF4F730F),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFBE5A9),
    onTertiaryContainer: Color(0xFF4D710A),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFFFBEF),
    onSurface: Color(0xFF1B1C36),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFADB3FF),
    onPrimary: Color(0xFF281C0A),
    primaryContainer: Color(0xFF3C2C13),
    onPrimaryContainer: Color(0xFFADB3FF),
    secondary: Color(0xFF43D2FF),
    onSecondary: Color(0xFF281C0A),
    secondaryContainer: Color(0xFF3C2C13),
    onSecondaryContainer: Color(0xFF43D2FF),
    tertiary: Color(0xFF4AB678),
    onTertiary: Color(0xFF281C0A),
    tertiaryContainer: Color(0xFF3C2C13),
    onTertiaryContainer: Color(0xFF4AB678),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF30220D),
    onSurface: Color(0xFFFAF6DF),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF3C31D0),
  primaryGradientEndLight: const Color(0xFF4642E0),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF9FA5F0),
  primaryGradientEndDark: const Color(0xFFADB3FF),
);

// =============================================================================
// Pool (grape on pool blue): ColorPalette.lagoon
// =============================================================================
//
// A grape line over a pool-blue page; deep teal in dark. Spent is navy, bills
// teal, kept gold, savings green.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _poolPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF920D88),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFCBEDF8),
    onPrimaryContainer: Color(0xFF920D88),
    secondary: Color(0xFF005C6A),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCBEDF8),
    onSecondaryContainer: Color(0xFF005C6A),
    tertiary: Color(0xFF537300),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFCBEDF8),
    onTertiaryContainer: Color(0xFF517100),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFF2FBFE),
    onSurface: Color(0xFF002839),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF4A5EC),
    onPrimary: Color(0xFF00222D),
    primaryContainer: Color(0xFF053340),
    onPrimaryContainer: Color(0xFFF4A5EC),
    secondary: Color(0xFF71BEEF),
    onSecondary: Color(0xFF00222D),
    secondaryContainer: Color(0xFF053340),
    onSecondaryContainer: Color(0xFF71BEEF),
    tertiary: Color(0xFF89D966),
    onTertiary: Color(0xFF00222D),
    tertiaryContainer: Color(0xFF053340),
    onTertiaryContainer: Color(0xFF89D966),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF002834),
    onSurface: Color(0xFFE3F6F8),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF920D88),
  primaryGradientEndLight: const Color(0xFFA12496),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFE597DD),
  primaryGradientEndDark: const Color(0xFFF4A5EC),
);

// =============================================================================
// Pistachio (raspberry on pistachio): ColorPalette.oliveGrove
// =============================================================================
//
// A raspberry line over a pistachio page; bottle green in dark. Spent is
// forest green, bills blue, kept gold, savings teal.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _pistachioPalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFA00B69),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE3ECC5),
    onPrimaryContainer: Color(0xFFA00B69),
    secondary: Color(0xFF0059F9),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE3ECC5),
    onSecondaryContainer: Color(0xFF0057F5),
    tertiary: Color(0xFF007977),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE3ECC5),
    onTertiaryContainer: Color(0xFF007371),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFF9FBF1),
    onSurface: Color(0xFF092C13),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFAA0CF),
    onPrimary: Color(0xFF10220C),
    primaryContainer: Color(0xFF1D3518),
    onPrimaryContainer: Color(0xFFFAA0CF),
    secondary: Color(0xFF6FA6E7),
    onSecondary: Color(0xFF10220C),
    secondaryContainer: Color(0xFF1D3518),
    onSecondaryContainer: Color(0xFF6FA6E7),
    tertiary: Color(0xFF00DDDD),
    onTertiary: Color(0xFF10220C),
    tertiaryContainer: Color(0xFF1D3518),
    onTertiaryContainer: Color(0xFF00DDDD),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF142910),
    onSurface: Color(0xFFF0F9E7),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFFA00B69),
  primaryGradientEndLight: const Color(0xFFAF2376),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFFEB92C1),
  primaryGradientEndDark: const Color(0xFFFAA0CF),
);

// =============================================================================
// Rose (bottle green on rose): ColorPalette.graphiteCopper
// =============================================================================
//
// A bottle-green line over a rose page; burgundy in dark. Spent is plum, bills
// blue, kept gold, savings teal.
// Authored like Default: primary is brandInk, every container is raised.

final PaletteColors _rosePalette = PaletteColors(
  lightScheme: const ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF00483D),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFDDDD),
    onPrimaryContainer: Color(0xFF00483D),
    secondary: Color(0xFF144FD7),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFDDDD),
    onSecondaryContainer: Color(0xFF144FD7),
    tertiary: Color(0xFF005770),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFDDDD),
    onTertiaryContainer: Color(0xFF005770),
    error: _errorLight,
    onError: _onErrorLight,
    errorContainer: _errorContainerLight,
    onErrorContainer: _onErrorContainerLight,
    surface: Color(0xFFFFF8F8),
    onSurface: Color(0xFF361426),
  ),
  darkScheme: const ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFA4E7DB),
    onPrimary: Color(0xFF360B17),
    primaryContainer: Color(0xFF4C1A26),
    onPrimaryContainer: Color(0xFFA4E7DB),
    secondary: Color(0xFFAD5BFF),
    onSecondary: Color(0xFF360B17),
    secondaryContainer: Color(0xFF4C1A26),
    onSecondaryContainer: Color(0xFFB572FF),
    tertiary: Color(0xFF81AEF5),
    onTertiary: Color(0xFF360B17),
    tertiaryContainer: Color(0xFF4C1A26),
    onTertiaryContainer: Color(0xFF81AEF5),
    error: _errorDark,
    onError: _onErrorDark,
    errorContainer: _errorContainerDark,
    onErrorContainer: _onErrorContainerDark,
    surface: Color(0xFF3F121D),
    onSurface: Color(0xFFFFF1F3),
  ),
  incomeLight: _incomeLight,
  expenseLight: _expenseLight,
  successLight: _successLight,
  warningLight: _warningLight,
  infoLight: _infoLight,
  primaryGradientStartLight: const Color(0xFF00483D),
  primaryGradientEndLight: const Color(0xFF145449),
  incomeDark: _incomeDark,
  expenseDark: _expenseDark,
  successDark: _successDark,
  warningDark: _warningDark,
  infoDark: _infoDark,
  primaryGradientStartDark: const Color(0xFF96D8CC),
  primaryGradientEndDark: const Color(0xFFA4E7DB),
);
