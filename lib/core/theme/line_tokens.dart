import 'package:flutter/material.dart';

import '../../features/settings/domain/entities/color_palette_entity.dart';
import 'app_colors_extension.dart';
import 'color_palettes.dart';
import 'contrast.dart';

/// The line colour tokens (docs/design/design-spec.md §1.1).
///
/// "Tangerine marks the money you can spend, the line and the main action;
/// navy is what you spent; cobalt, amber and green each mark one other kind
/// of money; crimson is kept for over. Tangerine never carries text: a
/// darker [brandInk] does."
///
/// The ground, surface and text colours the tokens sit on are not repeated
/// here: they are the theme's page (`scaffoldBackgroundColor`, spec `bg`),
/// card (`cardTheme.color`, spec `surface`), `colorScheme.onSurface` (spec
/// `fg`) and `colorScheme.onSurfaceVariant` (spec `muted`).
///
/// Every shipped palette is authored: Default to the spec exactly ([light],
/// [dark]), the others with their own line and money colours, chosen with
/// their ground and held to the spec's contrast pairs (§1.2), line against
/// over at the spec's 2:1. A palette with no written tokens derives them
/// ([LineTokens.derive]): its primary becomes [brand], [action] and
/// [brandInk], and the money colours are Default's.
///
/// Access with `context.line` or [LineTokens.of].
@immutable
class LineTokens extends ThemeExtension<LineTokens> {
  /// The line, its marks and the left piece of the platform. Fill only,
  /// never text.
  final Color brand;

  /// Add (+), filled buttons and selection.
  final Color action;

  /// Text and icons on [action]; day ticks cut into the line.
  final Color onBrand;

  /// Tangerine as text (the "free to spend" figure).
  final Color brandInk;

  /// Bill stop (square) and bill piece.
  final Color bills;

  /// Kept-aside piece.
  final Color kept;

  /// Kept-aside diamond (light fills the diamond with it).
  final Color keptInk;

  /// Savings goal thick ring and piece.
  final Color savings;

  /// Over today, over days, the overrun, share line and strip.
  final Color over;

  /// Spent pieces, ticks of days travelled, the Activity line.
  final Color spent;

  /// Pressed fills, error notice, selected budget chip, active nav pill.
  final Color raised;

  /// Hairlines; in dark also the 1 dp borders that replace shadows.
  final Color hair;

  /// Chip and field borders (3:1) and future day cells.
  final Color track;

  /// Focus ring.
  final Color focus;

  /// Bottom bar and number-pad dock.
  final Color navBg;

  /// Behind sheets, drawn at [scrimOpacity].
  final Color scrim;

  /// Opacity of [scrim]: 0.5 light, 0.6 dark.
  final double scrimOpacity;

  const LineTokens({
    required this.brand,
    required this.action,
    required this.onBrand,
    required this.brandInk,
    required this.bills,
    required this.kept,
    required this.keptInk,
    required this.savings,
    required this.over,
    required this.spent,
    required this.raised,
    required this.hair,
    required this.track,
    required this.focus,
    required this.navBg,
    required this.scrim,
    required this.scrimOpacity,
  });

  /// Spec §1.1, light (porcelain).
  static const LineTokens light = LineTokens(
    brand: Color(0xFFF5501A),
    action: Color(0xFFF5501A),
    onBrand: Color(0xFF0E1530),
    brandInk: Color(0xFFB83A0B),
    bills: Color(0xFF2E5BFF),
    kept: Color(0xFFF2B700),
    keptInk: Color(0xFF7A5A00),
    savings: Color(0xFF009670),
    over: Color(0xFF7A0A28),
    spent: Color(0xFF0E1530),
    raised: Color(0xFFE9EBF2),
    hair: Color(0xFFDADDE8),
    track: Color(0xFF7E87A5),
    focus: Color(0xFF2348D9),
    navBg: Color(0xFFFFFFFF),
    scrim: Color(0xFF0E1530),
    scrimOpacity: 0.5,
  );

  /// Spec §1.1, dark (midnight enamel).
  static const LineTokens dark = LineTokens(
    brand: Color(0xFFC94716),
    action: Color(0xFFE0531B),
    onBrand: Color(0xFF0A1230),
    brandInk: Color(0xFFFF915F),
    bills: Color(0xFF7E9BFF),
    kept: Color(0xFFFFD042),
    keptInk: Color(0xFFFFD042),
    savings: Color(0xFF2BB88C),
    over: Color(0xFFFFC4D9),
    spent: Color(0xFFAFBDF0),
    raised: Color(0xFF18244F),
    hair: Color(0xFF2A3766),
    track: Color(0xFF5E6CA3),
    focus: Color(0xFF9DB2FF),
    navBg: Color(0xFF0E1738),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Borealis (violet on deep teal), light.
  static const LineTokens borealisLight = LineTokens(
    brand: Color(0xFFA760F8),
    action: Color(0xFFA760F8),
    onBrand: Color(0xFF011A1F),
    brandInk: Color(0xFF793DB9),
    bills: Color(0xFF0779B2),
    kept: Color(0xFFEBB517),
    keptInk: Color(0xFF7D5E01),
    savings: Color(0xFF028758),
    over: Color(0xFF88032D),
    spent: Color(0xFF011A1F),
    raised: Color(0xFFCFEEF5),
    hair: Color(0xFFB9E1EA),
    track: Color(0xFF548A95),
    focus: Color(0xFF026A9D),
    navBg: Color(0xFFF9FEFF),
    scrim: Color(0xFF011A1F),
    scrimOpacity: 0.5,
  );

  /// Borealis (violet on deep teal), dark.
  static const LineTokens borealisDark = LineTokens(
    brand: Color(0xFFB381F5),
    action: Color(0xFFBE90FE),
    onBrand: Color(0xFF011317),
    brandInk: Color(0xFFCCABFE),
    bills: Color(0xFF5EADE2),
    kept: Color(0xFFF6C343),
    keptInk: Color(0xFFF6C343),
    savings: Color(0xFF5DC291),
    over: Color(0xFFFECDCA),
    spent: Color(0xFFA4C5C8),
    raised: Color(0xFF003139),
    hair: Color(0xFF104650),
    track: Color(0xFF487C87),
    focus: Color(0xFF65C1FE),
    navBg: Color(0xFF002127),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Orchid (orchid on sea green), light.
  static const LineTokens orchidLight = LineTokens(
    brand: Color(0xFFC74FC0),
    action: Color(0xFFC74FC0),
    onBrand: Color(0xFF001C11),
    brandInk: Color(0xFF953490),
    bills: Color(0xFF0779B2),
    kept: Color(0xFFE1B767),
    keptInk: Color(0xFF805C03),
    savings: Color(0xFF068472),
    over: Color(0xFF8A0013),
    spent: Color(0xFF001C11),
    raised: Color(0xFFE2EAE6),
    hair: Color(0xFFD2DCD7),
    track: Color(0xFF72867C),
    focus: Color(0xFF026A9D),
    navBg: Color(0xFFFBFDFC),
    scrim: Color(0xFF001C11),
    scrimOpacity: 0.5,
  );

  /// Orchid (orchid on sea green), dark.
  static const LineTokens orchidDark = LineTokens(
    brand: Color(0xFFE06ED8),
    action: Color(0xFFEE7BE5),
    onBrand: Color(0xFF00140C),
    brandInk: Color(0xFFF09BE8),
    bills: Color(0xFF5EADE2),
    kept: Color(0xFFEEC474),
    keptInk: Color(0xFFEEC474),
    savings: Color(0xFF3CC3AB),
    over: Color(0xFFFFCEBD),
    spent: Color(0xFFAEC1B6),
    raised: Color(0xFF023524),
    hair: Color(0xFF194A37),
    track: Color(0xFF4E816B),
    focus: Color(0xFF65C1FE),
    navBg: Color(0xFF002418),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Reef (magenta on deep teal), light.
  static const LineTokens reefLight = LineTokens(
    brand: Color(0xFFBA5FD5),
    action: Color(0xFFBA5FD5),
    onBrand: Color(0xFF011B15),
    brandInk: Color(0xFF883E9D),
    bills: Color(0xFF0177BC),
    kept: Color(0xFFEDB417),
    keptInk: Color(0xFF7E5E01),
    savings: Color(0xFF298646),
    over: Color(0xFF88032D),
    spent: Color(0xFF011B15),
    raised: Color(0xFFDFEBE7),
    hair: Color(0xFFCEDDD8),
    track: Color(0xFF6A887F),
    focus: Color(0xFF0568A4),
    navBg: Color(0xFFFBFDFD),
    scrim: Color(0xFF011B15),
    scrimOpacity: 0.5,
  );

  /// Reef (magenta on deep teal), dark.
  static const LineTokens reefDark = LineTokens(
    brand: Color(0xFFD074EC),
    action: Color(0xFFDC84F6),
    onBrand: Color(0xFF01140F),
    brandInk: Color(0xFFE1A2F5),
    bills: Color(0xFF4DACF6),
    kept: Color(0xFFF7C243),
    keptInk: Color(0xFFF7C243),
    savings: Color(0xFF6FC082),
    over: Color(0xFFFECDCA),
    spent: Color(0xFFA5C5C3),
    raised: Color(0xFF003329),
    hair: Color(0xFF0E493C),
    track: Color(0xFF478071),
    focus: Color(0xFF71BFFF),
    navBg: Color(0xFF00231B),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Damson (plum on olive), light.
  static const LineTokens damsonLight = LineTokens(
    brand: Color(0xFFA469B6),
    action: Color(0xFFA469B6),
    onBrand: Color(0xFF1C1600),
    brandInk: Color(0xFF7D4D8C),
    bills: Color(0xFF197D99),
    kept: Color(0xFFFEA92F),
    keptInk: Color(0xFF8A5601),
    savings: Color(0xFF028758),
    over: Color(0xFF88032D),
    spent: Color(0xFF1C1600),
    raised: Color(0xFFEFE8CF),
    hair: Color(0xFFE2D9B9),
    track: Color(0xFF8B8057),
    focus: Color(0xFF026E89),
    navBg: Color(0xFFFEFDF8),
    scrim: Color(0xFF1C1600),
    scrimOpacity: 0.5,
  );

  /// Damson (plum on olive), dark.
  static const LineTokens damsonDark = LineTokens(
    brand: Color(0xFFB97DCC),
    action: Color(0xFFC58BD7),
    onBrand: Color(0xFF120F05),
    brandInk: Color(0xFFD7ACE4),
    bills: Color(0xFF59B2CF),
    kept: Color(0xFFFFBB69),
    keptInk: Color(0xFFFFBB69),
    savings: Color(0xFF5DC291),
    over: Color(0xFFFECBD7),
    spent: Color(0xFFCABE92),
    raised: Color(0xFF2E2918),
    hair: Color(0xFF423D2A),
    track: Color(0xFF77725C),
    focus: Color(0xFF01CBF9),
    navBg: Color(0xFF1F1B0C),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Jade (jade on graphite), light.
  static const LineTokens jadeLight = LineTokens(
    brand: Color(0xFF049E74),
    action: Color(0xFF049E74),
    onBrand: Color(0xFF101817),
    brandInk: Color(0xFF027369),
    bills: Color(0xFF4371B7),
    kept: Color(0xFFE7B369),
    keptInk: Color(0xFF855904),
    savings: Color(0xFF9256A0),
    over: Color(0xFF88032D),
    spent: Color(0xFF101817),
    raised: Color(0xFFE1EAE9),
    hair: Color(0xFFD0DCDA),
    track: Color(0xFF6F8682),
    focus: Color(0xFF2460B7),
    navBg: Color(0xFFFBFDFD),
    scrim: Color(0xFF101817),
    scrimOpacity: 0.5,
  );

  /// Jade (jade on graphite), dark.
  static const LineTokens jadeDark = LineTokens(
    brand: Color(0xFF00AE80),
    action: Color(0xFF41B88E),
    onBrand: Color(0xFF0B1110),
    brandInk: Color(0xFF79D1BB),
    bills: Color(0xFF74A6EF),
    kept: Color(0xFFF5C076),
    keptInk: Color(0xFFF5C076),
    savings: Color(0xFFCC91DA),
    over: Color(0xFFFECBD7),
    spent: Color(0xFFADBFBF),
    raised: Color(0xFF232B2A),
    hair: Color(0xFF363F3E),
    track: Color(0xFF6A7472),
    focus: Color(0xFF8AB9FF),
    navBg: Color(0xFF161D1C),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// The written tokens of every authored palette. Each palette here keeps
  /// its own money colours (they are chosen with its ground, not copied
  /// from Default), and its line stands 2:1 from over, the spec's target
  /// (§1.2). A palette missing from this map is derived ([LineTokens.derive]).
  static const Map<ColorPalette, ({LineTokens light, LineTokens dark})>
  _authored = {
    ColorPalette.defaultPalette: (light: light, dark: dark),
    ColorPalette.auroraVioletPalette: (
      light: borealisLight,
      dark: borealisDark,
    ),
    ColorPalette.midnightIndigo: (light: orchidLight, dark: orchidDark),
    ColorPalette.lagoon: (light: reefLight, dark: reefDark),
    ColorPalette.oliveGrove: (light: damsonLight, dark: damsonDark),
    ColorPalette.graphiteCopper: (light: jadeLight, dark: jadeDark),
  };

  /// Whether [palette]'s tokens are written out rather than derived.
  static bool isAuthored(ColorPalette palette) =>
      _authored.containsKey(palette);

  /// The Default palette's tokens for [brightness].
  static LineTokens standard(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// The tokens for [palette] in [brightness].
  factory LineTokens.fromPalette(ColorPalette palette, Brightness brightness) =>
      LineTokens.derive(
        palette,
        brightness,
        AppColorTokens.fromPalette(palette, brightness),
      );

  /// The tokens for [palette], from its already-built [tokens] (the theme
  /// builder has them, so they are not computed twice).
  factory LineTokens.derive(
    ColorPalette palette,
    Brightness brightness,
    AppColorTokens tokens,
  ) {
    final written = _authored[palette];
    if (written != null) {
      return brightness == Brightness.dark ? written.dark : written.light;
    }
    final reference = standard(brightness);

    final bg = tokens.background;
    final surface = tokens.card;
    final raised = tokens.surfaceContainer;
    final scheme = brightness == Brightness.dark
        ? getPaletteColors(palette).darkScheme
        : getPaletteColors(palette).lightScheme;

    // The palette's primary, already legible as text on its deepest
    // container, carries the main action with its own "on" colour.
    final action = tokens.primary;
    final onBrand = Contrast.ensureContrast(scheme.onPrimary, action);

    // As text it must hold on the page, the card and the raised fill.
    var brandInk = Contrast.ensureContrast(tokens.primary, raised);
    brandInk = Contrast.ensureContrast(brandInk, surface);
    brandInk = Contrast.ensureContrast(brandInk, bg);

    return LineTokens(
      brand: _lineColour(
        tokens.primary,
        ground: bg,
        over: reference.over,
        ticks: onBrand,
        money: reference.money,
      ),
      action: action,
      onBrand: onBrand,
      brandInk: brandInk,
      bills: reference.bills,
      kept: reference.kept,
      keptInk: reference.keptInk,
      savings: reference.savings,
      over: reference.over,
      spent: reference.spent,
      raised: raised,
      hair: tokens.divider,
      // Chip and field borders sit on the page as well as on cards and
      // sheets: 3:1 against both.
      track: Contrast.ensureContrast(
        Contrast.ensureContrast(
          tokens.outline,
          surface,
          minRatio: Contrast.large,
        ),
        bg,
        minRatio: Contrast.large,
      ),
      focus: Contrast.ensureContrast(
        reference.focus,
        bg,
        minRatio: Contrast.large,
      ),
      navBg: surface,
      scrim: reference.scrim,
      scrimOpacity: reference.scrimOpacity,
    );
  }

  /// The money colours the line must never be mistaken for: spent, bills,
  /// kept aside, savings and over.
  List<Color> get money => [spent, bills, kept, savings, over];

  /// [primary] at the lightness nearest its own that keeps the line a
  /// graphic on the [ground] (3:1), apart from [over] (3:1, so an overrun is
  /// told from the line), under its day [ticks] (3:1), and at least
  /// [Contrast.distinct] (ΔE) from every [money] colour, so the line never
  /// reads as spent, bills, kept aside or savings. Lightness alone can't
  /// always do the last (in dark the line and spent sit about 2.5:1 apart in
  /// every palette), so when no lightness fits, the hue stays and the
  /// colour nearest the lightness-only line (by ΔE) with less saturation is
  /// taken.
  static Color _lineColour(
    Color primary, {
    required Color ground,
    required Color over,
    required Color ticks,
    required List<Color> money,
  }) {
    bool legible(Color c) =>
        Contrast.ratio(c, ground) >= Contrast.large &&
        Contrast.ratio(c, over) >= Contrast.large &&
        Contrast.ratio(c, ticks) >= Contrast.large;
    bool fits(Color c) =>
        legible(c) &&
        money.every((m) => Contrast.deltaE(c, m) >= Contrast.distinct);
    if (fits(primary)) return primary;

    final hsl = HSLColor.fromColor(primary);
    Color? nearestLightness(bool Function(Color) test) {
      Color? best;
      var bestGap = double.infinity;
      for (var i = 0; i <= 400; i++) {
        final lightness = i / 400;
        final candidate = hsl.withLightness(lightness).toColor();
        final gap = (lightness - hsl.lightness).abs();
        if (gap < bestGap && test(candidate)) {
          best = candidate;
          bestGap = gap;
        }
      }
      return best;
    }

    final byLightness = nearestLightness(fits);
    if (byLightness != null) return byLightness;

    // The line lightness alone would give, then the nearest colour to it
    // of the same hue that also stands apart from the money colours.
    final target =
        nearestLightness(legible) ??
        Contrast.ensureContrast(primary, ground, minRatio: Contrast.large);
    Color? best;
    var bestDistance = double.infinity;
    for (var s = 0; s <= 40; s++) {
      for (var l = 0; l <= 200; l++) {
        final candidate = hsl
            .withSaturation(s / 40)
            .withLightness(l / 200)
            .toColor();
        if (!fits(candidate)) continue;
        final distance = Contrast.deltaE(candidate, target);
        if (distance < bestDistance) {
          best = candidate;
          bestDistance = distance;
        }
      }
    }
    return best ?? target;
  }

  /// The tokens of the enclosing theme, or the Default palette's for its
  /// brightness when the theme was not built by `AppTheme`.
  static LineTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<LineTokens>() ?? standard(theme.brightness);
  }

  @override
  LineTokens copyWith({
    Color? brand,
    Color? action,
    Color? onBrand,
    Color? brandInk,
    Color? bills,
    Color? kept,
    Color? keptInk,
    Color? savings,
    Color? over,
    Color? spent,
    Color? raised,
    Color? hair,
    Color? track,
    Color? focus,
    Color? navBg,
    Color? scrim,
    double? scrimOpacity,
  }) {
    return LineTokens(
      brand: brand ?? this.brand,
      action: action ?? this.action,
      onBrand: onBrand ?? this.onBrand,
      brandInk: brandInk ?? this.brandInk,
      bills: bills ?? this.bills,
      kept: kept ?? this.kept,
      keptInk: keptInk ?? this.keptInk,
      savings: savings ?? this.savings,
      over: over ?? this.over,
      spent: spent ?? this.spent,
      raised: raised ?? this.raised,
      hair: hair ?? this.hair,
      track: track ?? this.track,
      focus: focus ?? this.focus,
      navBg: navBg ?? this.navBg,
      scrim: scrim ?? this.scrim,
      scrimOpacity: scrimOpacity ?? this.scrimOpacity,
    );
  }

  @override
  LineTokens lerp(LineTokens? other, double t) {
    if (other is! LineTokens) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return LineTokens(
      brand: mix(brand, other.brand),
      action: mix(action, other.action),
      onBrand: mix(onBrand, other.onBrand),
      brandInk: mix(brandInk, other.brandInk),
      bills: mix(bills, other.bills),
      kept: mix(kept, other.kept),
      keptInk: mix(keptInk, other.keptInk),
      savings: mix(savings, other.savings),
      over: mix(over, other.over),
      spent: mix(spent, other.spent),
      raised: mix(raised, other.raised),
      hair: mix(hair, other.hair),
      track: mix(track, other.track),
      focus: mix(focus, other.focus),
      navBg: mix(navBg, other.navBg),
      scrim: mix(scrim, other.scrim),
      scrimOpacity: scrimOpacity + (other.scrimOpacity - scrimOpacity) * t,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LineTokens &&
      other.brand == brand &&
      other.action == action &&
      other.onBrand == onBrand &&
      other.brandInk == brandInk &&
      other.bills == bills &&
      other.kept == kept &&
      other.keptInk == keptInk &&
      other.savings == savings &&
      other.over == over &&
      other.spent == spent &&
      other.raised == raised &&
      other.hair == hair &&
      other.track == track &&
      other.focus == focus &&
      other.navBg == navBg &&
      other.scrim == scrim &&
      other.scrimOpacity == scrimOpacity;

  @override
  int get hashCode => Object.hash(
    brand,
    action,
    onBrand,
    brandInk,
    bills,
    kept,
    keptInk,
    savings,
    over,
    spent,
    raised,
    hair,
    track,
    focus,
    navBg,
    scrim,
    scrimOpacity,
  );
}

/// Shapes and strokes (spec §1.4), shared by the component themes and
/// the line's own widgets.
abstract final class LineShapes {
  /// Chips, buttons and segments: fully round at the 48 dp target.
  static const double round = 24;

  /// The save button.
  static const double save = 26;

  /// Top corners of a bottom sheet.
  static const double sheetTop = 20;

  /// Chart and working card.
  static const double card = 16;

  /// Notice and snackbar.
  static const double notice = 14;

  /// Number-pad keys.
  static const double key = 14;

  /// The active nav pill.
  static const double navPill = 15;

  /// Focus ring: 3 dp in [LineTokens.focus], 2 dp clear of the control,
  /// radius 8 where the control has no shape of its own.
  static const double focusWidth = 3;
  static const double focusOffset = 2;
  static const double focusRadius = 8;

  /// Chip and field borders in [LineTokens.track].
  static const double border = 1.5;
}

/// Access to [LineTokens] from a [BuildContext].
extension LineTokensContext on BuildContext {
  /// The tokens of the current theme (see [LineTokens.of]).
  LineTokens get line => LineTokens.of(this);
}
