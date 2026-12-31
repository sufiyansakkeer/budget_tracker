import 'package:flutter/material.dart';

import '../../features/settings/domain/entities/color_palette_entity.dart';
import 'color_palettes.dart';

import 'contrast.dart';

/// Semantic color tokens that adapt to the selected [ColorPalette] and
/// current [Brightness].
///
/// These tokens are the single source every theme is built from. A palette
/// supplies *identity* (hues chosen to look like "Butter" or "Rose"); the
/// tokens turn that identity into colours that are guaranteed to be legible
/// on the surfaces they are drawn on, in both light and dark:
///
/// * Text-bearing accents (primary, error, success, warning, info, income,
///   expense) reach WCAG AA for body text (4.5:1) against [surface].
/// * Decorative accents (secondary, tertiary) reach the non-text minimum
///   (3:1) so chips, swatches and chart marks stay visible.
/// * [textSecondary] is legible on the darkest/lightest container it can be
///   placed on, not just on the base surface.
/// * [outline] reaches 3:1 and [divider] 1.6:1 so borders, hairlines, drag
///   handles and unselected switch tracks never vanish into the background.
///
/// Only lightness is moved when a colour needs adjusting (see
/// [Contrast.ensureContrast]); hue and saturation are preserved so the palette
/// still reads as itself.
///
/// Access via `context.appColors` after importing this file.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  // Brand — Primary
  final Color primary;

  // Brand — Secondary
  final Color secondary;

  // Brand — Tertiary
  final Color tertiary;

  // Semantic
  final Color income;
  final Color expense;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  // Surfaces
  final Color background;
  final Color surface;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color card;

  // Text
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  // Dividers / outlines
  final Color divider;
  final Color outline;

  // Status containers: the fill behind a status chip or notice, and the
  // text/icon colour that is legible on that fill (≥ 4.5:1).
  final Color successContainer;
  final Color warningContainer;
  final Color errorContainer;
  final Color infoContainer;
  final Color onSuccessContainer;
  final Color onWarningContainer;
  final Color onErrorContainer;
  final Color onInfoContainer;

  const AppColorTokens({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.income,
    required this.expense,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.background,
    required this.surface,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.divider,
    required this.outline,
    required this.successContainer,
    required this.warningContainer,
    required this.errorContainer,
    required this.infoContainer,
    required this.onSuccessContainer,
    required this.onWarningContainer,
    required this.onErrorContainer,
    required this.onInfoContainer,
  });

  /// Minimum ratio of a status/brand tint container against the surface, so
  /// tinted chips and banners are visible as shapes in both themes.
  static const double _tintAlphaLight = 0.14;
  static const double _tintAlphaDark = 0.22;

  /// Alpha of an accent's tint over the surface in a theme of [brightness]:
  /// the status containers, icon tiles and the date-range selection all use
  /// it, so a tint looks the same weight wherever it is drawn.
  static double tintAlpha(Brightness brightness) =>
      brightness == Brightness.dark ? _tintAlphaDark : _tintAlphaLight;

  /// Builds tokens from a [ColorPalette] and [Brightness].
  factory AppColorTokens.fromPalette(
    ColorPalette palette,
    Brightness brightness,
  ) {
    final colors = getPaletteColors(palette);
    final scheme = brightness == Brightness.light
        ? colors.lightScheme
        : colors.darkScheme;
    final isDark = brightness == Brightness.dark;
    final written = _authored[palette];
    final authored = written != null;
    final neutrals = written == null
        ? null
        : (isDark ? written.dark : written.light);
    // Dark surfaces keep the palette's hue but not its full saturation: a
    // saturated dark surface turns vivid as the container levels lighten
    // (the retired Violet palette reached 60% saturation at 36% lightness),
    // and colour should come from the accents, not from every card.
    // Authored palettes ([_authored]) ship their grounds as written:
    // Default's midnight enamel and the others' tinted enamels are
    // saturated on purpose.
    final surface = isDark && !authored
        ? _capSaturation(scheme.surface, _darkSurfaceMaxSaturation)
        : scheme.surface;

    // -------------------------------------------------------------------------
    // Surface hierarchy.
    //
    // Light: white-ish cards sit on a slightly darker page so a card is a
    // visible shape even without elevation, and each container level steps
    // further away from the card.
    //
    // Dark: the palette surface is the page (darkened a touch), and every
    // container level steps *lighter* — Material's "closer to the light
    // source" model — so cards, inputs and menus read as raised, not as holes.
    // -------------------------------------------------------------------------
    //
    // Each level is a fixed lightness step *and* a minimum ratio against the
    // surface. The step keeps the hierarchy gentle on mid-luminance surfaces;
    // the floor keeps it visible on the very dark palettes, where the same
    // step in lightness barely changes luminance.
    Color step(Color candidate, double minRatio) =>
        Contrast.ensureContrast(candidate, surface, minRatio: minRatio);

    // A level [amount] of lightness away from the surface. Light levels keep
    // the surface's hue but only a whisper of its saturation: near white, a
    // tint of two or three units is already 100% HSL saturation, so stepping
    // the surface as-is turned a blush card into a pink page and pink inputs.
    // The cap goes after the step, because a capped near-white surface rounds
    // straight back to full saturation in 8 bits.
    Color away(double amount) => isDark
        ? _lighten(surface, amount)
        : _capSaturation(_darken(surface, amount), _lightLevelMaxSaturation);

    final bg = isDark ? _darken(surface, 0.04) : step(away(0.035), 1.07);
    final cardColor = isDark ? step(away(0.045), 1.15) : surface;
    final container = isDark ? step(away(0.08), 1.3) : step(away(0.06), 1.12);
    // Authored palettes' levels are written; their accents are held to
    // their own deepest text container.
    final containerHigh = neutrals != null
        ? neutrals.insetHigh
        : isDark
        ? step(away(0.13), 1.55)
        : step(away(0.10), 1.22);
    final containerHighest = isDark
        ? step(away(0.18), 1.85)
        : step(away(0.14), 1.35);

    // -------------------------------------------------------------------------
    // Accents, made legible on the surfaces they are drawn on.
    //
    // Text-bearing accents are checked against the *deepest* container an
    // amount, status or link can sit on (input fills, chips, menus, tracks);
    // passing there guarantees every lighter surface above it — cards, sheets
    // and the page itself.
    // -------------------------------------------------------------------------
    Color legible(Color c) => Contrast.ensureContrast(c, containerHigh);
    Color visible(Color c) =>
        Contrast.ensureContrast(c, surface, minRatio: Contrast.large);

    final primary = legible(scheme.primary);
    final secondary = visible(scheme.secondary);
    final tertiary = visible(scheme.tertiary);
    final error = legible(scheme.error);
    final success = legible(colors.success(brightness));
    final warning = legible(colors.warning(brightness));
    final info = legible(colors.info(brightness));
    final income = legible(colors.income(brightness));
    final expense = legible(colors.expense(brightness));

    // Supporting text is a muted onSurface. Muting it far enough to look
    // secondary takes it under WCAG AA on the deeper containers (input
    // fills, chips, menus), so mute first, then pull back only as far as
    // legibility on the *deepest* container needs. That also guarantees it
    // on every lighter surface above it.
    final textSecondary = Contrast.ensureContrast(
      _interpolate(scheme.onSurface, surface, isDark ? 0.35 : 0.45),
      containerHigh,
    );
    // Tertiary text is for small incidental labels; it still has to be
    // readable as text, just visibly quieter than [textSecondary].
    // It is checked on the lightest (light) / darkest-but-raised (dark)
    // surface a small label sits on, so it holds on both page and card.
    final textTertiary = Contrast.ensureContrast(
      _interpolate(scheme.onSurface, surface, isDark ? 0.55 : 0.65),
      isDark ? cardColor : bg,
    );

    // Material 3 draws outlines at ~3:1 and hairlines at ~1.6:1 against the
    // surface. Derive both from onSurface so they stay tinted like the
    // palette, then hold them to those minimums.
    final outline = Contrast.ensureContrast(
      _interpolate(scheme.onSurface, surface, isDark ? 0.55 : 0.62),
      surface,
      minRatio: Contrast.large,
    );
    final divider = Contrast.ensureContrast(
      _interpolate(scheme.onSurface, surface, isDark ? 0.78 : 0.84),
      surface,
      minRatio: 1.6,
    );

    final alpha = tintAlpha(brightness);
    Color tint(Color c) =>
        Color.alphaBlend(c.withValues(alpha: alpha), surface);
    final successFill = tint(success);
    final warningFill = tint(warning);
    final errorFill = tint(error);
    final infoFill = tint(info);
    // The accent itself, made legible on its own fill, so a chip keeps its
    // hue instead of collapsing to black or white.
    Color onFill(Color accent, Color fill) =>
        Contrast.ensureContrast(accent, fill);

    // Authored palettes are written, not derived: Default's neutrals
    // (docs/design/design-spec.md §1.1) and the blueprint's status fills
    // (docs/design/monivo-blueprint.html, :root), and the other palettes'
    // own, exactly.
    if (neutrals != null) {
      final n = neutrals;
      return AppColorTokens(
        primary: primary,
        secondary: secondary,
        tertiary: tertiary,
        income: income,
        expense: expense,
        success: success,
        warning: warning,
        error: error,
        info: info,
        background: n.page,
        // The base surface is barely painted (cards, sheets and dialogs use
        // the card tone); it stays the palette's, so its accents don't move.
        surface: surface,
        surfaceContainer: n.inset,
        surfaceContainerHigh: n.insetHigh,
        // The trough behind progress fills, quiet like the spec's hairline.
        surfaceContainerHighest: n.track,
        card: n.card,
        textPrimary: scheme.onSurface,
        textSecondary: n.ink2,
        textTertiary: n.ink3,
        divider: n.hairline,
        // The track is the 3:1 border for chips and fields.
        outline: n.border,
        successContainer: n.okFill,
        warningContainer: n.cautionFill,
        errorContainer: n.errorFill,
        infoContainer: n.infoFill,
        // The blueprint's tone on its fill falls just short of AA for
        // 12 pt chip text; only the text moves, the fill stays exact.
        onSuccessContainer: onFill(success, n.okFill),
        onWarningContainer: onFill(warning, n.cautionFill),
        onErrorContainer: onFill(error, n.errorFill),
        onInfoContainer: onFill(info, n.infoFill),
      );
    }

    return AppColorTokens(
      primary: primary,
      secondary: secondary,
      tertiary: tertiary,
      income: income,
      expense: expense,
      success: success,
      warning: warning,
      error: error,
      info: info,
      background: bg,
      surface: surface,
      surfaceContainer: container,
      surfaceContainerHigh: containerHigh,
      surfaceContainerHighest: containerHighest,
      card: cardColor,
      textPrimary: scheme.onSurface,
      textSecondary: textSecondary,
      textTertiary: textTertiary,
      divider: divider,
      outline: outline,
      successContainer: successFill,
      warningContainer: warningFill,
      errorContainer: errorFill,
      infoContainer: infoFill,
      onSuccessContainer: onFill(success, successFill),
      onWarningContainer: onFill(warning, warningFill),
      onErrorContainer: onFill(error, errorFill),
      onInfoContainer: onFill(info, infoFill),
    );
  }

  @override
  AppColorTokens copyWith({
    Color? primary,
    Color? secondary,
    Color? tertiary,
    Color? income,
    Color? expense,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? background,
    Color? surface,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? card,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? divider,
    Color? outline,
    Color? successContainer,
    Color? warningContainer,
    Color? errorContainer,
    Color? infoContainer,
    Color? onSuccessContainer,
    Color? onWarningContainer,
    Color? onErrorContainer,
    Color? onInfoContainer,
  }) {
    return AppColorTokens(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      card: card ?? this.card,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      divider: divider ?? this.divider,
      outline: outline ?? this.outline,
      successContainer: successContainer ?? this.successContainer,
      warningContainer: warningContainer ?? this.warningContainer,
      errorContainer: errorContainer ?? this.errorContainer,
      infoContainer: infoContainer ?? this.infoContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    );
  }

  @override
  AppColorTokens lerp(AppColorTokens? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      tertiary: Color.lerp(tertiary, other.tertiary, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceContainer: Color.lerp(
        surfaceContainer,
        other.surfaceContainer,
        t,
      )!,
      surfaceContainerHigh: Color.lerp(
        surfaceContainerHigh,
        other.surfaceContainerHigh,
        t,
      )!,
      surfaceContainerHighest: Color.lerp(
        surfaceContainerHighest,
        other.surfaceContainerHighest,
        t,
      )!,
      card: Color.lerp(card, other.card, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      onErrorContainer: Color.lerp(
        onErrorContainer,
        other.onErrorContainer,
        t,
      )!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
    );
  }

  // ---------------------------------------------------------------------------
  // Color manipulation helpers
  // ---------------------------------------------------------------------------

  /// The most saturation a dark-theme surface keeps.
  static const double _darkSurfaceMaxSaturation = 0.3;

  /// The Default palette's neutrals (docs/design/design-spec.md §1.1: `bg` →
  /// page, `surface` → card, `raised` → inset, `hair` → hairline, `track` →
  /// border, `muted` → ink2) and the blueprint's status fills
  /// (docs/design/monivo-blueprint.html, `:root`). The spec has two text
  /// levels, so ink3 is `muted` too. [insetHigh] has no spec name; it sits halfway
  /// between `raised` and `hair`.
  ///
  /// The `track` is a 3:1 border and stroke ([_Neutrals.border], the
  /// outline), not a fill: as the trough behind progress fills it left the
  /// fills under 3:1 against it. The trough ([_Neutrals.track],
  /// surfaceContainerHighest) is the quiet `hair` instead, which every fill
  /// the app draws on it clears by 3:1.
  static const _defaultLight = _Neutrals(
    page: Color(0xFFF4F5F9),
    card: Color(0xFFFFFFFF),
    inset: Color(0xFFE9EBF2),
    insetHigh: Color(0xFFE2E4ED),
    track: Color(0xFFDADDE8),
    border: Color(0xFF7E87A5),
    hairline: Color(0xFFDADDE8),
    ink2: Color(0xFF4A5372),
    ink3: Color(0xFF4A5372),
    okFill: Color(0xFFD7EDE1),
    cautionFill: Color(0xFFF5E6D3),
    errorFill: Color(0xFFEED3D4),
    infoFill: Color(0xFFD8E6F1),
  );
  static const _defaultDark = _Neutrals(
    page: Color(0xFF0A1230),
    card: Color(0xFF111B40),
    inset: Color(0xFF18244F),
    insetHigh: Color(0xFF212E5B),
    track: Color(0xFF2A3766),
    border: Color(0xFF5E6CA3),
    hairline: Color(0xFF2A3766),
    ink2: Color(0xFFB3BBDD),
    ink3: Color(0xFFB3BBDD),
    okFill: Color(0xFF173A2A),
    cautionFill: Color(0xFF45331C),
    errorFill: Color(0xFF6E2B2E),
    infoFill: Color(0xFF1F3546),
  );
  static const _lilacLight = _Neutrals(
    page: Color(0xFFE7DDFA),
    card: Color(0xFFFBF9FF),
    inset: Color(0xFFEAE0FF),
    insetHigh: Color(0xFFE7DDFE),
    track: Color(0xFFD3C6ED),
    border: Color(0xFF867A9E),
    hairline: Color(0xFFD3C6ED),
    ink2: Color(0xFF564771),
    ink3: Color(0xFF564771),
    okFill: Color(0xFFD3ECDD),
    cautionFill: Color(0xFFF4E1CF),
    errorFill: Color(0xFFFADDDB),
    infoFill: Color(0xFFD3E8F9),
  );
  static const _lilacDark = _Neutrals(
    page: Color(0xFF231038),
    card: Color(0xFF2A1742),
    inset: Color(0xFF35204F),
    insetHigh: Color(0xFF3B2656),
    track: Color(0xFF493267),
    border: Color(0xFF7C6D93),
    hairline: Color(0xFF493267),
    ink2: Color(0xFFC5B6D8),
    ink3: Color(0xFFC5B6D8),
    okFill: Color(0xFF163E2D),
    cautionFill: Color(0xFF473012),
    errorFill: Color(0xFF4E292B),
    infoFill: Color(0xFF17394F),
  );
  static const _butterLight = _Neutrals(
    page: Color(0xFFFEECB8),
    card: Color(0xFFFFFBEF),
    inset: Color(0xFFFBE5A9),
    insetHigh: Color(0xFFF8E1A6),
    track: Color(0xFFEBD08D),
    border: Color(0xFF8F8259),
    hairline: Color(0xFFEBD08D),
    ink2: Color(0xFF5C4E2F),
    ink3: Color(0xFF5C4E2F),
    okFill: Color(0xFFD3ECDD),
    cautionFill: Color(0xFFF4E1CF),
    errorFill: Color(0xFFFADDDB),
    infoFill: Color(0xFFD3E8F9),
  );
  static const _butterDark = _Neutrals(
    page: Color(0xFF281C0A),
    card: Color(0xFF30220D),
    inset: Color(0xFF3C2C13),
    insetHigh: Color(0xFF43321A),
    track: Color(0xFF523E23),
    border: Color(0xFF8B7558),
    hairline: Color(0xFF523E23),
    ink2: Color(0xFFCEC4A0),
    ink3: Color(0xFFCEC4A0),
    okFill: Color(0xFF163E2D),
    cautionFill: Color(0xFF473012),
    errorFill: Color(0xFF4E292B),
    infoFill: Color(0xFF17394F),
  );
  static const _poolLight = _Neutrals(
    page: Color(0xFFCCEAF4),
    card: Color(0xFFF2FBFE),
    inset: Color(0xFFCBEDF8),
    insetHigh: Color(0xFFC8E9F5),
    track: Color(0xFFAED5E2),
    border: Color(0xFF638894),
    hairline: Color(0xFFAED5E2),
    ink2: Color(0xFF265769),
    ink3: Color(0xFF265769),
    okFill: Color(0xFFD3ECDD),
    cautionFill: Color(0xFFF4E1CF),
    errorFill: Color(0xFFFADDDB),
    infoFill: Color(0xFFD3E8F9),
  );
  static const _poolDark = _Neutrals(
    page: Color(0xFF00222D),
    card: Color(0xFF002834),
    inset: Color(0xFF053340),
    insetHigh: Color(0xFF0E3A47),
    track: Color(0xFF1A4756),
    border: Color(0xFF517E8E),
    hairline: Color(0xFF1A4756),
    ink2: Color(0xFF9DC6CE),
    ink3: Color(0xFF9DC6CE),
    okFill: Color(0xFF163E2D),
    cautionFill: Color(0xFF473012),
    errorFill: Color(0xFF4E292B),
    infoFill: Color(0xFF17394F),
  );
  static const _pistachioLight = _Neutrals(
    page: Color(0xFFE3EBC9),
    card: Color(0xFFF9FBF1),
    inset: Color(0xFFE3ECC5),
    insetHigh: Color(0xFFDFE8C2),
    track: Color(0xFFCBD5A9),
    border: Color(0xFF7F885F),
    hairline: Color(0xFFCBD5A9),
    ink2: Color(0xFF3E5838),
    ink3: Color(0xFF3E5838),
    okFill: Color(0xFFD3ECDD),
    cautionFill: Color(0xFFF4E1CF),
    errorFill: Color(0xFFFADDDB),
    infoFill: Color(0xFFD3E8F9),
  );
  static const _pistachioDark = _Neutrals(
    page: Color(0xFF10220C),
    card: Color(0xFF142910),
    inset: Color(0xFF1D3518),
    insetHigh: Color(0xFF233B1E),
    track: Color(0xFF2F4929),
    border: Color(0xFF64805E),
    hairline: Color(0xFF2F4929),
    ink2: Color(0xFFB2C9A6),
    ink3: Color(0xFFB2C9A6),
    okFill: Color(0xFF163E2D),
    cautionFill: Color(0xFF473012),
    errorFill: Color(0xFF4E292B),
    infoFill: Color(0xFF17394F),
  );
  static const _roseLight = _Neutrals(
    page: Color(0xFFFADADA),
    card: Color(0xFFFFF8F8),
    inset: Color(0xFFFFDDDD),
    insetHigh: Color(0xFFFDDADA),
    track: Color(0xFFECC2C2),
    border: Color(0xFF9C7677),
    hairline: Color(0xFFECC2C2),
    ink2: Color(0xFF6D4454),
    ink3: Color(0xFF6D4454),
    okFill: Color(0xFFD3ECDD),
    cautionFill: Color(0xFFF4E1CF),
    errorFill: Color(0xFFFADDDB),
    infoFill: Color(0xFFD3E8F9),
  );
  static const _roseDark = _Neutrals(
    page: Color(0xFF360B17),
    card: Color(0xFF3F121D),
    inset: Color(0xFF4C1A26),
    insetHigh: Color(0xFF53212D),
    track: Color(0xFF642D39),
    border: Color(0xFF966870),
    hairline: Color(0xFF642D39),
    ink2: Color(0xFFE2B7C0),
    ink3: Color(0xFFE2B7C0),
    okFill: Color(0xFF163E2D),
    cautionFill: Color(0xFF473012),
    errorFill: Color(0xFF4E292B),
    infoFill: Color(0xFF17394F),
  );

  /// The written neutrals of every authored palette, by palette. Each sits
  /// in the same places as Default's ([_defaultLight]): `insetHigh` and the
  /// status fills take Default's step from its own card, and each fill keeps
  /// its shared status colour at 4.5:1.
  static const Map<ColorPalette, ({_Neutrals light, _Neutrals dark})>
  _authored = {
    ColorPalette.defaultPalette: (light: _defaultLight, dark: _defaultDark),
    ColorPalette.auroraVioletPalette: (light: _lilacLight, dark: _lilacDark),
    ColorPalette.midnightIndigo: (light: _butterLight, dark: _butterDark),
    ColorPalette.lagoon: (light: _poolLight, dark: _poolDark),
    ColorPalette.oliveGrove: (light: _pistachioLight, dark: _pistachioDark),
    ColorPalette.graphiteCopper: (light: _roseLight, dark: _roseDark),
  };

  /// The most saturation the light page and container levels keep: enough
  /// for a warm or cool cast, not enough to read as a colour.
  static const double _lightLevelMaxSaturation = 0.12;

  static Color _capSaturation(Color color, double max) {
    final hsl = HSLColor.fromColor(color);
    return hsl.saturation <= max ? color : hsl.withSaturation(max).toColor();
  }

  static Color _lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    final lightened = hsl.withLightness((hsl.lightness + amount).clamp(0, 1));
    return lightened.toColor();
  }

  static Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    final darkened = hsl.withLightness((hsl.lightness - amount).clamp(0, 1));
    return darkened.toColor();
  }

  static Color _interpolate(Color a, Color b, double t) {
    return Color.lerp(a, b, t)!;
  }
}

/// Convenience extension on [BuildContext] for accessing the semantic tokens.
extension AppColorTokensExtension on BuildContext {
  /// Semantic color tokens for the current theme.
  ///
  /// Falls back to the default palette when the enclosing [ThemeData] was not
  /// built by `AppTheme` (e.g. in isolated widget tests), so widgets never
  /// throw for a missing extension.
  AppColorTokens get appColors {
    final theme = Theme.of(this);
    return theme.extension<AppColorTokens>() ??
        AppColorTokens.fromPalette(
          ColorPalette.defaultPalette,
          theme.brightness,
        );
  }
}

/// One theme's authored neutrals (see [AppColorTokens._defaultLight]). [track]
/// is the trough fill behind progress; [border] the 3:1 outline.
class _Neutrals {
  final Color page;
  final Color card;
  final Color inset;
  final Color insetHigh;
  final Color track;
  final Color border;
  final Color hairline;
  final Color ink2;
  final Color ink3;
  final Color okFill;
  final Color cautionFill;
  final Color errorFill;
  final Color infoFill;

  const _Neutrals({
    required this.page,
    required this.card,
    required this.inset,
    required this.insetHigh,
    required this.track,
    required this.border,
    required this.hairline,
    required this.ink2,
    required this.ink3,
    required this.okFill,
    required this.cautionFill,
    required this.errorFill,
    required this.infoFill,
  });
}
