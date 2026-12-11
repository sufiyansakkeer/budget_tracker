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

  /// Iris (violet on slate), light.
  static const LineTokens irisLight = LineTokens(
    brand: Color(0xFF926DF9),
    action: Color(0xFF926DF9),
    onBrand: Color(0xFF09152C),
    brandInk: Color(0xFF6949BA),
    bills: Color(0xFF067F94),
    kept: Color(0xFFEDB417),
    keptInk: Color(0xFF7E5E01),
    savings: Color(0xFF14874E),
    over: Color(0xFF88032D),
    spent: Color(0xFF09152C),
    raised: Color(0xFFDFE8F8),
    hair: Color(0xFFCEDAEE),
    track: Color(0xFF6D81A5),
    focus: Color(0xFF016F82),
    navBg: Color(0xFFFCFDFF),
    scrim: Color(0xFF09152C),
    scrimOpacity: 0.5,
  );

  /// Iris (violet on slate), dark.
  static const LineTokens irisDark = LineTokens(
    brand: Color(0xFFA286FD),
    action: Color(0xFFAD97FF),
    onBrand: Color(0xFF070F1F),
    brandInk: Color(0xFFBFB1FF),
    bills: Color(0xFF6ADDF7),
    kept: Color(0xFFF7C243),
    keptInk: Color(0xFFF7C243),
    savings: Color(0xFF66C189),
    over: Color(0xFFFECBD7),
    spent: Color(0xFF9DABC5),
    raised: Color(0xFF1C2941),
    hair: Color(0xFF2F3D58),
    track: Color(0xFF617291),
    focus: Color(0xFF11CDED),
    navBg: Color(0xFF101B2F),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Delft (blue on porcelain), light.
  static const LineTokens delftLight = LineTokens(
    brand: Color(0xFF457CE5),
    action: Color(0xFF457CE5),
    onBrand: Color(0xFF0E1624),
    brandInk: Color(0xFF335FB4),
    bills: Color(0xFF028380),
    kept: Color(0xFFE8B616),
    keptInk: Color(0xFF7B5F01),
    savings: Color(0xFF4E822C),
    over: Color(0xFF88032D),
    spent: Color(0xFF0E1624),
    raised: Color(0xFFF2E6D7),
    hair: Color(0xFFE5D7C3),
    track: Color(0xFF967B57),
    focus: Color(0xFF08726F),
    navBg: Color(0xFFFFFCF9),
    scrim: Color(0xFF0E1624),
    scrimOpacity: 0.5,
  );

  /// Delft (blue on porcelain), dark.
  static const LineTokens delftDark = LineTokens(
    brand: Color(0xFF6496F4),
    action: Color(0xFF72A3FE),
    onBrand: Color(0xFF140E07),
    brandInk: Color(0xFF9BBEFE),
    bills: Color(0xFF37BAB6),
    kept: Color(0xFFF3C443),
    keptInk: Color(0xFFF3C443),
    savings: Color(0xFF86BD67),
    over: Color(0xFFFECAD7),
    spent: Color(0xFFAC9F91),
    raised: Color(0xFF30281C),
    hair: Color(0xFF453B2F),
    track: Color(0xFF7B7061),
    focus: Color(0xFF13D1CD),
    navBg: Color(0xFF211A10),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Lagoon (aqua on deep teal), light.
  static const LineTokens lagoonLight = LineTokens(
    brand: Color(0xFF029AA1),
    action: Color(0xFF029AA1),
    onBrand: Color(0xFF001A21),
    brandInk: Color(0xFF007176),
    bills: Color(0xFF6B66B4),
    kept: Color(0xFFEDB417),
    keptInk: Color(0xFF7E5E01),
    savings: Color(0xFF4E822C),
    over: Color(0xFF88032D),
    spent: Color(0xFF001A21),
    raised: Color(0xFFDAEBF1),
    hair: Color(0xFFC7DEE5),
    track: Color(0xFF5B8897),
    focus: Color(0xFF5D52B4),
    navBg: Color(0xFFFAFDFF),
    scrim: Color(0xFF001A21),
    scrimOpacity: 0.5,
  );

  /// Lagoon (aqua on deep teal), dark.
  static const LineTokens lagoonDark = LineTokens(
    brand: Color(0xFF42E5ED),
    action: Color(0xFF4EF3FC),
    onBrand: Color(0xFF001218),
    brandInk: Color(0xFF67D1D7),
    bills: Color(0xFF9D99ED),
    kept: Color(0xFFF7C243),
    keptInk: Color(0xFFF7C243),
    savings: Color(0xFF89BC6D),
    over: Color(0xFFE66E6D),
    spent: Color(0xFFBEAE9D),
    raised: Color(0xFF042F3A),
    hair: Color(0xFF1A434F),
    track: Color(0xFF4E7987),
    focus: Color(0xFFB0ADFF),
    navBg: Color(0xFF001F28),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Gilt (gold on bottle green), light.
  static const LineTokens giltLight = LineTokens(
    brand: Color(0xFFAC8501),
    action: Color(0xFFAC8501),
    onBrand: Color(0xFF001C11),
    brandInk: Color(0xFF604A01),
    bills: Color(0xFF3275B4),
    kept: Color(0xFFE0A4EE),
    keptInk: Color(0xFF814A8D),
    savings: Color(0xFF448335),
    over: Color(0xFF88032D),
    spent: Color(0xFF001C11),
    raised: Color(0xFFE0EBE5),
    hair: Color(0xFFCFDDD6),
    track: Color(0xFF6D877B),
    focus: Color(0xFF0465AF),
    navBg: Color(0xFFFBFDFC),
    scrim: Color(0xFF001C11),
    scrimOpacity: 0.5,
  );

  /// Gilt (gold on bottle green), dark.
  static const LineTokens giltDark = LineTokens(
    brand: Color(0xFFFBCB4C),
    action: Color(0xFFFFD66E),
    onBrand: Color(0xFF01140C),
    brandInk: Color(0xFFF0D081),
    bills: Color(0xFF67AAED),
    kept: Color(0xFFEDB1FB),
    keptInk: Color(0xFFEDB1FB),
    savings: Color(0xFF81BD74),
    over: Color(0xFFE76E6E),
    spent: Color(0xFFA0B7AC),
    raised: Color(0xFF063223),
    hair: Color(0xFF1C4636),
    track: Color(0xFF507D69),
    focus: Color(0xFF7CBDFF),
    navBg: Color(0xFF012116),
    scrim: Color(0xFF000000),
    scrimOpacity: 0.6,
  );

  /// Jade (jade on graphite), light.
  static const LineTokens jadeLight = LineTokens(
    brand: Color(0xFF049E74),
    action: Color(0xFF049E74),
    onBrand: Color(0xFF101817),
    brandInk: Color(0xFF014F39),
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
    brandInk: Color(0xFF93E2C1),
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
    ColorPalette.auroraVioletPalette: (light: irisLight, dark: irisDark),
    ColorPalette.midnightIndigo: (light: delftLight, dark: delftDark),
    ColorPalette.lagoon: (light: lagoonLight, dark: lagoonDark),
    ColorPalette.oliveGrove: (light: giltLight, dark: giltDark),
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
