import 'package:flutter/material.dart';

import '../../features/settings/domain/entities/color_palette_entity.dart';
import 'color_palettes.dart';

import 'contrast.dart';

/// Semantic color tokens that adapt to the selected [ColorPalette] and
/// current [Brightness].
///
/// These tokens are the single source every theme is built from. A palette
/// supplies *identity* (hues chosen to look like "Delft" or "Gilt"); the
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
  static const _irisLight = _Neutrals(
    page: Color(0xFFEFF4FE),
    card: Color(0xFFFCFDFF),
    inset: Color(0xFFDFE8F8),
    insetHigh: Color(0xFFD9E2F3),
    track: Color(0xFFCEDAEE),
    border: Color(0xFF6D81A5),
    hairline: Color(0xFFCEDAEE),
    ink2: Color(0xFF465671),
    ink3: Color(0xFF465671),
    okFill: Color(0xFFD4EBE1),
    cautionFill: Color(0xFFF2E4D3),
    errorFill: Color(0xFFF5DBDE),
    infoFill: Color(0xFFD5E4F1),
  );
  static const _irisDark = _Neutrals(
    page: Color(0xFF0C1628),
    card: Color(0xFF141F35),
    inset: Color(0xFF1C2941),
    insetHigh: Color(0xFF25334C),
    track: Color(0xFF2F3D58),
    border: Color(0xFF617291),
    hairline: Color(0xFF2F3D58),
    ink2: Color(0xFFB3BED2),
    ink3: Color(0xFFB3BED2),
    okFill: Color(0xFF1F3B19),
    cautionFill: Color(0xFF493400),
    errorFill: Color(0xFF692211),
    infoFill: Color(0xFF243739),
  );
  static const _delftLight = _Neutrals(
    page: Color(0xFFF9F3EA),
    card: Color(0xFFFFFCF9),
    inset: Color(0xFFF2E6D7),
    insetHigh: Color(0xFFECE0D2),
    track: Color(0xFFE5D7C3),
    border: Color(0xFF967B57),
    hairline: Color(0xFFE5D7C3),
    ink2: Color(0xFF5F5343),
    ink3: Color(0xFF5F5343),
    okFill: Color(0xFFD7EADB),
    cautionFill: Color(0xFFF5E3CD),
    errorFill: Color(0xFFFADBD9),
    infoFill: Color(0xFFD8E3EB),
  );
  static const _delftDark = _Neutrals(
    page: Color(0xFF1B150C),
    card: Color(0xFF261E14),
    inset: Color(0xFF30281C),
    insetHigh: Color(0xFF3A3226),
    track: Color(0xFF453B2F),
    border: Color(0xFF7B7061),
    hairline: Color(0xFF453B2F),
    ink2: Color(0xFFC4BDB3),
    ink3: Color(0xFFC4BDB3),
    okFill: Color(0xFF353601),
    cautionFill: Color(0xFF4A3302),
    errorFill: Color(0xFF602B00),
    infoFill: Color(0xFF3A340D),
  );
  static const _lagoonLight = _Neutrals(
    page: Color(0xFFEBF6F9),
    card: Color(0xFFFAFDFF),
    inset: Color(0xFFDAEBF1),
    insetHigh: Color(0xFFD5E6ED),
    track: Color(0xFFC7DEE5),
    border: Color(0xFF5B8897),
    hairline: Color(0xFFC7DEE5),
    ink2: Color(0xFF335C69),
    ink3: Color(0xFF335C69),
    okFill: Color(0xFFD2EBE1),
    cautionFill: Color(0xFFF0E4D3),
    errorFill: Color(0xFFF5DCDF),
    infoFill: Color(0xFFD3E4F1),
  );
  static const _lagoonDark = _Neutrals(
    page: Color(0xFF001A21),
    card: Color(0xFF00242E),
    inset: Color(0xFF042F3A),
    insetHigh: Color(0xFF103945),
    track: Color(0xFF1A434F),
    border: Color(0xFF4E7987),
    hairline: Color(0xFF1A434F),
    ink2: Color(0xFFA9C3CB),
    ink3: Color(0xFFA9C3CB),
    okFill: Color(0xFF063F0A),
    cautionFill: Color(0xFF3F3903),
    errorFill: Color(0xFF5E2B02),
    infoFill: Color(0xFF103C31),
  );
  static const _giltLight = _Neutrals(
    page: Color(0xFFEFF6F2),
    card: Color(0xFFFBFDFC),
    inset: Color(0xFFE0EBE5),
    insetHigh: Color(0xFFD9E4E0),
    track: Color(0xFFCFDDD6),
    border: Color(0xFF6D877B),
    hairline: Color(0xFFCFDDD6),
    ink2: Color(0xFF3A5E4E),
    ink3: Color(0xFF3A5E4E),
    okFill: Color(0xFFD3EBDE),
    cautionFill: Color(0xFFF1E4D0),
    errorFill: Color(0xFFF6DCDC),
    infoFill: Color(0xFFD4E4EE),
  );
  static const _giltDark = _Neutrals(
    page: Color(0xFF011C11),
    card: Color(0xFF01271A),
    inset: Color(0xFF063223),
    insetHigh: Color(0xFF123C2E),
    track: Color(0xFF1C4636),
    border: Color(0xFF507D69),
    hairline: Color(0xFF1C4636),
    ink2: Color(0xFFABC5B8),
    ink3: Color(0xFFABC5B8),
    okFill: Color(0xFF1F3D00),
    cautionFill: Color(0xFF3E3A02),
    errorFill: Color(0xFF533303),
    infoFill: Color(0xFF143E16),
  );
  static const _jadeLight = _Neutrals(
    page: Color(0xFFF0F5F4),
    card: Color(0xFFFBFDFD),
    inset: Color(0xFFE1EAE9),
    insetHigh: Color(0xFFDAE3E4),
    track: Color(0xFFD0DCDA),
    border: Color(0xFF6F8682),
    hairline: Color(0xFFD0DCDA),
    ink2: Color(0xFF4E5856),
    ink3: Color(0xFF4E5856),
    okFill: Color(0xFFD3EBDF),
    cautionFill: Color(0xFFF1E4D1),
    errorFill: Color(0xFFF6DCDD),
    infoFill: Color(0xFFD4E4EF),
  );
  static const _jadeDark = _Neutrals(
    page: Color(0xFF111817),
    card: Color(0xFF1A2120),
    inset: Color(0xFF232B2A),
    insetHigh: Color(0xFF2C3535),
    track: Color(0xFF363F3E),
    border: Color(0xFF6A7472),
    hairline: Color(0xFF363F3E),
    ink2: Color(0xFFB9BFBE),
    ink3: Color(0xFFB9BFBE),
    okFill: Color(0xFF2B3902),
    cautionFill: Color(0xFF473500),
    errorFill: Color(0xFF5E2B02),
    infoFill: Color(0xFF2C381F),
  );

  /// The written neutrals of every authored palette, by palette. Each sits
  /// in the same places as Default's ([_defaultLight]): `insetHigh` and the
  /// status fills take Default's step from its own card, and each fill keeps
  /// its shared status colour at 4.5:1.
  static const Map<ColorPalette, ({_Neutrals light, _Neutrals dark})>
  _authored = {
    ColorPalette.defaultPalette: (light: _defaultLight, dark: _defaultDark),
    ColorPalette.auroraVioletPalette: (light: _irisLight, dark: _irisDark),
    ColorPalette.midnightIndigo: (light: _delftLight, dark: _delftDark),
    ColorPalette.lagoon: (light: _lagoonLight, dark: _lagoonDark),
    ColorPalette.oliveGrove: (light: _giltLight, dark: _giltDark),
    ColorPalette.graphiteCopper: (light: _jadeLight, dark: _jadeDark),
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
