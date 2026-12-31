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
    brand: Color(0xFFF5501A),
    action: Color(0xFFF5501A),
    onBrand: Color(0xFF0A1230),
    brandInk: Color(0xFFFF915F),
    bills: Color(0xFF7E9BFF),
    kept: Color(0xFFFFD042),
    keptInk: Color(0xFFFFD042),
    savings: Color(0xFF2BB88C),
    over: Color(0xFFFFC4D9),
    spent: Color(0xFF6B76BD),
    raised: Color(0xFF18244F),
    hair: Color(0xFF2A3766),
    track: Color(0xFF5E6CA3),
    focus: Color(0xFF9DB2FF),
    navBg: Color(0xFF0E1738),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Lilac (leaf green on lilac), light.
  static const LineTokens lilacLight = LineTokens(
    brand: Color(0xFF438500),
    action: Color(0xFF438500),
    onBrand: Color(0xFFFFFFFF),
    brandInk: Color(0xFF2C5B00),
    bills: Color(0xFF314DE2),
    kept: Color(0xFFF9AD26),
    keptInk: Color(0xFF7F4F00),
    savings: Color(0xFF005A61),
    over: Color(0xFF89002A),
    spent: Color(0xFF421A71),
    raised: Color(0xFFEAE0FF),
    hair: Color(0xFFD3C6ED),
    track: Color(0xFF867A9E),
    focus: Color(0xFF2538CD),
    navBg: Color(0xFFFBF9FF),
    scrim: Color(0xFF291345),
    scrimOpacity: 0.5,
  );

  /// Lilac (leaf green on lilac), dark.
  static const LineTokens lilacDark = LineTokens(
    brand: Color(0xFFA3E157),
    action: Color(0xFFACEB61),
    onBrand: Color(0xFF10051D),
    brandInk: Color(0xFFACE767),
    bills: Color(0xFF6D9DF5),
    kept: Color(0xFFDD8A00),
    keptInk: Color(0xFFDD8A00),
    savings: Color(0xFF26D3E1),
    over: Color(0xFFF74C69),
    spent: Color(0xFF8B5FC7),
    raised: Color(0xFF35204F),
    hair: Color(0xFF493267),
    track: Color(0xFF7C6D93),
    focus: Color(0xFF86B1FF),
    navBg: Color(0xFF27133D),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Butter (ultramarine on butter), light.
  static const LineTokens butterLight = LineTokens(
    brand: Color(0xFF5253F9),
    action: Color(0xFF5253F9),
    onBrand: Color(0xFFFFFFFF),
    brandInk: Color(0xFF3C31D0),
    bills: Color(0xFF007E94),
    kept: Color(0xFFF67F2F),
    keptInk: Color(0xFFA14206),
    savings: Color(0xFF4F730F),
    over: Color(0xFF7C003A),
    spent: Color(0xFF483200),
    raised: Color(0xFFFBE5A9),
    hair: Color(0xFFEBD08D),
    track: Color(0xFF8F8259),
    focus: Color(0xFF006B7E),
    navBg: Color(0xFFFFFBEF),
    scrim: Color(0xFF1B1C36),
    scrimOpacity: 0.5,
  );

  /// Butter (ultramarine on butter), dark.
  static const LineTokens butterDark = LineTokens(
    brand: Color(0xFF666AF9),
    action: Color(0xFF7179FF),
    onBrand: Color(0xFF110A02),
    brandInk: Color(0xFFADB3FF),
    bills: Color(0xFF43D2FF),
    kept: Color(0xFFFECA29),
    keptInk: Color(0xFFFECA29),
    savings: Color(0xFF4AB678),
    over: Color(0xFFFF94B5),
    spent: Color(0xFF9B6E19),
    raised: Color(0xFF3C2C13),
    hair: Color(0xFF523E23),
    track: Color(0xFF8B7558),
    focus: Color(0xFF8FE1FF),
    navBg: Color(0xFF2C1F0B),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Pool (grape on pool blue), light.
  static const LineTokens poolLight = LineTokens(
    brand: Color(0xFFB11CA5),
    action: Color(0xFFB11CA5),
    onBrand: Color(0xFFFFFFFF),
    brandInk: Color(0xFF920D88),
    bills: Color(0xFF005C6A),
    kept: Color(0xFFF3BA25),
    keptInk: Color(0xFF7E5403),
    savings: Color(0xFF537300),
    over: Color(0xFF770002),
    spent: Color(0xFF0D305A),
    raised: Color(0xFFCBEDF8),
    hair: Color(0xFFAED5E2),
    track: Color(0xFF638894),
    focus: Color(0xFF004A55),
    navBg: Color(0xFFF2FBFE),
    scrim: Color(0xFF002839),
    scrimOpacity: 0.5,
  );

  /// Pool (grape on pool blue), dark.
  static const LineTokens poolDark = LineTokens(
    brand: Color(0xFFD446CD),
    action: Color(0xFFDE50D7),
    onBrand: Color(0xFF000E15),
    brandInk: Color(0xFFF4A5EC),
    bills: Color(0xFF71BEEF),
    kept: Color(0xFFFFECBA),
    keptInk: Color(0xFFFFECBA),
    savings: Color(0xFF89D966),
    over: Color(0xFFFFA4A3),
    spent: Color(0xFF537C89),
    raised: Color(0xFF053340),
    hair: Color(0xFF1A4756),
    track: Color(0xFF517E8E),
    focus: Color(0xFF8AD1FF),
    navBg: Color(0xFF002530),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Pistachio (raspberry on pistachio), light.
  static const LineTokens pistachioLight = LineTokens(
    brand: Color(0xFFD03580),
    action: Color(0xFFD03580),
    onBrand: Color(0xFFFFFFFF),
    brandInk: Color(0xFFA00B69),
    bills: Color(0xFF0059F9),
    kept: Color(0xFFF3BA25),
    keptInk: Color(0xFF7E5403),
    savings: Color(0xFF007977),
    over: Color(0xFF910000),
    spent: Color(0xFF2A4F3A),
    raised: Color(0xFFE3ECC5),
    hair: Color(0xFFCBD5A9),
    track: Color(0xFF7F885F),
    focus: Color(0xFF004AD5),
    navBg: Color(0xFFF9FBF1),
    scrim: Color(0xFF092C13),
    scrimOpacity: 0.5,
  );

  /// Pistachio (raspberry on pistachio), dark.
  static const LineTokens pistachioDark = LineTokens(
    brand: Color(0xFFD64090),
    action: Color(0xFFE54E9C),
    onBrand: Color(0xFF040E03),
    brandInk: Color(0xFFFAA0CF),
    bills: Color(0xFF6FA6E7),
    kept: Color(0xFFFFDC3A),
    keptInk: Color(0xFFFFDC3A),
    savings: Color(0xFF00DDDD),
    over: Color(0xFFFFA47A),
    spent: Color(0xFF568247),
    raised: Color(0xFF1D3518),
    hair: Color(0xFF2F4929),
    track: Color(0xFF64805E),
    focus: Color(0xFF82BAFB),
    navBg: Color(0xFF12250E),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Rose (bottle green on rose), light.
  static const LineTokens roseLight = LineTokens(
    brand: Color(0xFF008268),
    action: Color(0xFF008268),
    onBrand: Color(0xFFFFFFFF),
    brandInk: Color(0xFF00483D),
    bills: Color(0xFF144FD7),
    kept: Color(0xFFF3B01D),
    keptInk: Color(0xFF7E4F04),
    savings: Color(0xFF005770),
    over: Color(0xFF8D0006),
    spent: Color(0xFF371D3E),
    raised: Color(0xFFFFDDDD),
    hair: Color(0xFFECC2C2),
    track: Color(0xFF9C7677),
    focus: Color(0xFF013BC2),
    navBg: Color(0xFFFFF8F8),
    scrim: Color(0xFF361426),
    scrimOpacity: 0.5,
  );

  /// Rose (bottle green on rose), dark.
  static const LineTokens roseDark = LineTokens(
    brand: Color(0xFF69E2B2),
    action: Color(0xFF73ECBC),
    onBrand: Color(0xFF1B0307),
    brandInk: Color(0xFFA4E7DB),
    bills: Color(0xFFAD5BFF),
    kept: Color(0xFFF4CD4B),
    keptInk: Color(0xFFF4CD4B),
    savings: Color(0xFF81AEF5),
    over: Color(0xFFF45B4E),
    spent: Color(0xFFA76A8D),
    raised: Color(0xFF4C1A26),
    hair: Color(0xFF642D39),
    track: Color(0xFF966870),
    focus: Color(0xFFB97DFF),
    navBg: Color(0xFF3A0E1A),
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
    ColorPalette.auroraVioletPalette: (light: lilacLight, dark: lilacDark),
    ColorPalette.midnightIndigo: (light: butterLight, dark: butterDark),
    ColorPalette.lagoon: (light: poolLight, dark: poolDark),
    ColorPalette.oliveGrove: (light: pistachioLight, dark: pistachioDark),
    ColorPalette.graphiteCopper: (light: roseLight, dark: roseDark),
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
  /// always do the last (in dark the line and spent sit close in lightness in
  /// most palettes), so when no lightness fits, the hue stays and the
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
