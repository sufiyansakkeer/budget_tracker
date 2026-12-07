import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/settings/domain/entities/color_palette_entity.dart';
import '../constants/app_spacing.dart';
import 'app_colors_extension.dart';
import 'app_typography.dart';
import 'color_palettes.dart';
import 'contrast.dart';
import 'line_tokens.dart';

/// Central Material 3 theme for Monivo.
///
/// Both light and dark themes share the same typography scale and component
/// shapes so the whole app feels consistent, while the dark theme uses an
/// intentional surface hierarchy (not a simple inversion of light).
///
/// Component themes follow one shape language (spec §1.4):
/// * Buttons, chips and segments → fully round ([LineShapes.round])
/// * Sheet tops → [LineShapes.sheetTop]; snackbars → [LineShapes.notice]
/// * Cards & dialogs → [AppSpacing.radiusLg] / [AppSpacing.radiusXl]
/// * FAB, status cards, object cards → [AppSpacing.radiusMd]
/// * Fields → underlines in `track` (no box); menus, list-row ink →
///   [AppSpacing.radiusSm]
/// * Keyboard focus → a 3 dp [LineTokens.focus] ring on buttons and chips
///
/// Dark draws no shadows: raised surfaces (cards, sheets, dialogs, menus)
/// get a 1 dp hairline instead.
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // Typography scale
  // ---------------------------------------------------------------------------
  //
  // One bundled typeface, Bricolage Grotesque (static cuts), for every
  // role. Each style names the family itself because component themes
  // (buttons, chips, navigation labels) copy
  // these styles directly into a DefaultTextStyle, which would otherwise fall
  // back to the platform font.
  //
  // Money has its own roles with tabular figures in [AppTypography]; never
  // set an amount in these text styles.
  //
  // Hierarchy used across the app:
  //   displaySmall   → legacy hero value (moving to AppTypography.moneyHero)
  //   headlineMedium → primary value on detail screens
  //   headlineSmall  → large screen titles
  //   titleLarge     → screen titles
  //   titleMedium    → section titles
  //   titleSmall     → list item titles, emphasised labels
  //   bodyLarge/Medium → body copy
  //   bodySmall      → supporting descriptions, metadata
  //   labelLarge     → buttons
  //   labelMedium    → chips, eyebrows
  //   labelSmall     → tiny status text, navigation labels
  //
  // Body text is 400 (spec §1.3: 800 figures, 700 titles, 600 labels, 400
  // text). Dark compensates for light-on-dark (spec §1.3): body line height
  // 1.5 and +0.006 em tracking, supporting text (bodySmall) +0.012 em. The
  // spec's 420 dark body weight rounds to the nearest static cut, 400.
  static const String _family = AppTypography.fontFamily;
  static const List<String> _fallback = AppTypography.fontFamilyFallback;

  static const TextTheme _textTheme = TextTheme(
    displaySmall: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 36,
      fontWeight: FontWeight.w800,
      height: 1.12,
      letterSpacing: -1.0,
    ),
    headlineMedium: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 28,
      fontWeight: FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.6,
    ),
    headlineSmall: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: -0.4,
    ),
    titleLarge: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: -0.3,
    ),
    titleMedium: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      height: 1.375,
      letterSpacing: -0.1,
    ),
    titleSmall: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.43,
    ),
    bodyLarge: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.5,
    ),
    bodyMedium: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.5,
    ),
    bodySmall: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.45,
      letterSpacing: 0.1,
    ),
    labelLarge: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: 0.1,
    ),
    labelMedium: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.33,
      letterSpacing: 0.2,
    ),
    labelSmall: TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      height: 1.36,
      letterSpacing: 0.3,
    ),
  );

  /// The text theme for [brightness]: [_textTheme], with the dark
  /// compensation applied in dark.
  static TextTheme textThemeFor(Brightness brightness) {
    if (brightness == Brightness.light) return _textTheme;
    TextStyle? loosen(TextStyle? style, double em, {double? height}) =>
        style?.copyWith(
          height: height ?? style.height,
          letterSpacing: (style.letterSpacing ?? 0) + em * style.fontSize!,
        );
    return _textTheme.copyWith(
      bodyLarge: loosen(_textTheme.bodyLarge, 0.006, height: 1.5),
      bodyMedium: loosen(_textTheme.bodyMedium, 0.006, height: 1.5),
      bodySmall: loosen(_textTheme.bodySmall, 0.012, height: 1.5),
    );
  }

  /// Convenience getters that use the Default palette.
  static ThemeData get lightTheme =>
      buildLightTheme(ColorPalette.defaultPalette);
  static ThemeData get darkTheme => buildDarkTheme(ColorPalette.defaultPalette);

  /// Blueprint .btn.ton: the primary container with its own ink. The filled
  /// button theme would otherwise paint FilledButton.tonal in primary.
  static ButtonStyle tonal(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(
      backgroundColor: c.primaryContainer,
      foregroundColor: c.onPrimaryContainer,
    );
  }

  /// The ink of an icon on a chip (spec §1.4): `bg` on a chosen chip's `fg`
  /// fill, `fg` otherwise. The chip theme can't resolve its icon colour by
  /// state, so a chip's avatar sets it.
  static Color chipInk(BuildContext context, {required bool selected}) {
    final theme = Theme.of(context);
    return selected
        ? theme.scaffoldBackgroundColor
        : theme.colorScheme.onSurface;
  }

  /// System bar styling for a theme of the given [brightness].
  ///
  /// The app draws edge-to-edge, so the status and navigation bars show the
  /// app's own background. Android does not infer the icon colour from that
  /// background — it has to be told. Without this the status bar keeps light
  /// (white) icons, so on the light theme the clock, the battery and any
  /// notification icons turn white-on-white and disappear.
  ///
  /// Note the two status-bar fields mean opposite things: Android's
  /// [SystemUiOverlayStyle.statusBarIconBrightness] is the brightness of the
  /// *icons*, while iOS's [SystemUiOverlayStyle.statusBarBrightness] is the
  /// brightness of the *background* behind them.
  static SystemUiOverlayStyle systemOverlayStyle(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  /// Builds a light [ThemeData] for the given [palette].
  static ThemeData buildLightTheme(ColorPalette palette) =>
      _buildTheme(Brightness.light, palette);

  /// Builds a dark [ThemeData] for the given [palette].
  static ThemeData buildDarkTheme(ColorPalette palette) =>
      _buildTheme(Brightness.dark, palette);

  static ThemeData _buildTheme(Brightness brightness, ColorPalette palette) {
    final isDark = brightness == Brightness.dark;
    final colors = getPaletteColors(palette);
    final baseScheme = isDark ? colors.darkScheme : colors.lightScheme;

    // Semantic tokens are computed exactly once per theme build. They are
    // the single source of truth: every ColorScheme role below is mapped from
    // a token, and the tokens already guarantee legibility (see
    // [AppColorTokens.fromPalette]).
    final tokens = AppColorTokens.fromPalette(palette, brightness);
    final line = LineTokens.derive(palette, brightness, tokens);
    final textTheme = textThemeFor(brightness);
    final bg = tokens.background;
    final surface = tokens.surface;
    final surfaceContainer = tokens.surfaceContainer;
    final surfaceContainerHigh = tokens.surfaceContainerHigh;
    final surfaceContainerHighest = tokens.surfaceContainerHighest;
    final outline = tokens.outline;
    final dividerColor = tokens.divider;
    final textSecondary = tokens.textSecondary;
    final cardColor = tokens.card;

    // "On" colours are held to AA against the colour they sit on. Palettes
    // author container "on" colours as the accent's own hue, deep enough
    // to read on its container, so a tinted chip, segment or icon tile
    // keeps the brand hue instead of collapsing to near-black / near-white.
    // Palettes are authored at these floors (see color_palette_test), so
    // [on] is a safety net here, not where the colour is decided.
    Color on(Color foreground, Color background) =>
        Contrast.ensureContrast(foreground, background);

    final inverseSurface = isDark
        ? colors.lightScheme.surface
        : colors.darkScheme.surface;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.primary,
      onPrimary: on(baseScheme.onPrimary, tokens.primary),
      primaryContainer: baseScheme.primaryContainer,
      onPrimaryContainer: on(
        baseScheme.onPrimaryContainer,
        baseScheme.primaryContainer,
      ),
      secondary: tokens.secondary,
      onSecondary: on(baseScheme.onSecondary, tokens.secondary),
      secondaryContainer: baseScheme.secondaryContainer,
      onSecondaryContainer: on(
        baseScheme.onSecondaryContainer,
        baseScheme.secondaryContainer,
      ),
      tertiary: tokens.tertiary,
      onTertiary: on(baseScheme.onTertiary, tokens.tertiary),
      tertiaryContainer: baseScheme.tertiaryContainer,
      onTertiaryContainer: on(
        baseScheme.onTertiaryContainer,
        baseScheme.tertiaryContainer,
      ),
      error: tokens.error,
      onError: on(baseScheme.onError, tokens.error),
      errorContainer: baseScheme.errorContainer,
      onErrorContainer: on(
        baseScheme.onErrorContainer,
        baseScheme.errorContainer,
      ),
      surface: surface,
      onSurface: baseScheme.onSurface,
      onSurfaceVariant: textSecondary,
      surfaceContainerLowest: isDark ? bg : surface,
      surfaceContainerLow: cardColor,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      surfaceContainerHighest: surfaceContainerHighest,
      // Every component theme below disables surface tint explicitly; making
      // the scheme value transparent keeps any un-themed Material honest too.
      surfaceTint: Colors.transparent,
      outline: outline,
      outlineVariant: dividerColor,
      shadow: Colors.black,
      inverseSurface: inverseSurface,
      onInverseSurface: isDark
          ? colors.lightScheme.onSurface
          : colors.darkScheme.onSurface,
      inversePrimary: on(
        isDark ? colors.lightScheme.primary : colors.darkScheme.primary,
        inverseSurface,
      ),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      // Material widgets with no colour of their own (a chip's body) take
      // the page tone, so an unchosen chip is clear like the blueprint's.
      canvasColor: bg,
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      textTheme: textTheme,
      extensions: [tokens, AppTypography.of(brightness), line],
      visualDensity: VisualDensity.standard,
    );

    // Controls (fields, buttons, menus, snackbars, list-row ink) share the
    // small radius; cards, sheets and dialogs use the large one.
    final controlShape = RoundedRectangleBorder(
      borderRadius: AppSpacing.borderRadiusSm,
    );
    final lgShape = RoundedRectangleBorder(
      borderRadius: AppSpacing.borderRadiusLg,
    );
    // Buttons, chips and segments are fully round (24 at the 48 dp
    // target); fields 12, dialogs 28.
    const roundRadius = BorderRadius.all(Radius.circular(LineShapes.round));
    const buttonShape = RoundedRectangleBorder(borderRadius: roundRadius);
    // Keyboard focus: a 3 dp ring in the focus colour on the control's own
    // shape (spec §1.4). Flutter has no outline offset, so the ring sits on
    // the edge rather than 2 dp outside it.
    final focusSide = BorderSide(
      color: line.focus,
      width: LineShapes.focusWidth,
    );
    BorderSide? focusOr(Set<WidgetState> states, BorderSide? otherwise) =>
        states.contains(WidgetState.focused) ? focusSide : otherwise;
    // Dark draws no shadows: raised surfaces get a hairline instead.
    final darkEdge = isDark ? BorderSide(color: dividerColor) : BorderSide.none;
    final xlShape = RoundedRectangleBorder(
      borderRadius: AppSpacing.borderRadiusXl,
    );
    // Blueprint button label: 15/700.
    final buttonText = base.textTheme.labelLarge?.copyWith(fontSize: 15);

    final appBarTheme = AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      // The bar is transparent, so Material cannot derive readable status-bar
      // icons from its background — pin them to the theme instead.
      systemOverlayStyle: systemOverlayStyle(brightness),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: colorScheme.onSurface,
      ),
      iconTheme: IconThemeData(color: colorScheme.onSurface),
      actionsIconTheme: IconThemeData(color: colorScheme.onSurface),
    );

    final cardTheme = CardThemeData(
      color: cardColor,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        // Blueprint: a hairline in dark; in light the card is lifted by a
        // shadow instead (AppCard draws it), so no border.
        side: isDark ? BorderSide(color: dividerColor) : BorderSide.none,
      ),
    );

    // Fields are underlines (spec §1.4): no fill and no box, a 1.5 dp
    // `track` line (3:1 against every surface a field sits on), 2 dp `fg`
    // when focused. Labels are `muted` (13/600 when floating) and turn
    // `fg` with focus: tangerine is a fill, never text.
    UnderlineInputBorder underline(Color color, double width) =>
        UnderlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );
    final fieldLabel = WidgetStateTextStyle.resolveWith((states) {
      final color = states.contains(WidgetState.error)
          ? colorScheme.error
          : states.contains(WidgetState.focused)
          ? colorScheme.onSurface
          : textSecondary;
      return TextStyle(color: color);
    });
    final inputDecorationTheme = InputDecorationTheme(
      filled: false,
      contentPadding: const EdgeInsets.fromLTRB(0, AppSpacing.sm, 0, 10),
      border: underline(line.track, LineShapes.border),
      enabledBorder: underline(line.track, LineShapes.border),
      disabledBorder: underline(
        line.track.withValues(alpha: 0.5),
        LineShapes.border,
      ),
      focusedBorder: underline(colorScheme.onSurface, 2),
      errorBorder: underline(colorScheme.error, LineShapes.border),
      focusedErrorBorder: underline(colorScheme.error, 2),
      labelStyle: fieldLabel,
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => fieldLabel
            .resolve(states)
            .copyWith(fontWeight: FontWeight.w600),
      ),
      hintStyle: TextStyle(color: textSecondary),
      helperStyle: textTheme.bodySmall?.copyWith(color: textSecondary),
      errorStyle: textTheme.bodySmall?.copyWith(color: colorScheme.error),
      prefixIconColor: textSecondary,
      suffixIconColor: textSecondary,
    );

    final primaryButtonStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colorScheme.onSurface.withValues(alpha: 0.12);
        }
        // The main action is the action fill with its on-brand ink
        // (for derived palettes, their primary and onPrimary).
        return line.action;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          // Material's 38% reads as barely-there on a tinted fill; 50% keeps
          // the label understandable while still clearly not actionable.
          return colorScheme.onSurface.withValues(alpha: 0.5);
        }
        return line.onBrand;
      }),
      overlayColor: WidgetStatePropertyAll(line.onBrand.withValues(alpha: 0.1)),
      side: WidgetStateProperty.resolveWith((s) => focusOr(s, null)),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(Size(64, AppSizes.touchTarget)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.smd,
        ),
      ),
      shape: const WidgetStatePropertyAll(buttonShape),
      textStyle: WidgetStatePropertyAll(buttonText),
    );

    final filledButtonTheme = FilledButtonThemeData(style: primaryButtonStyle);

    // ElevatedButton is themed identically to FilledButton so legacy call sites
    // (and widget tests that cast to ElevatedButton) share one primary style.
    final elevatedButtonTheme = ElevatedButtonThemeData(
      style: primaryButtonStyle,
    );

    // Text button (spec §1.4, "Try again"): `fg` words, 15/700, underlined
    // in `brand` (the underline is a fill; the words stay ink). Flutter has
    // no underline offset, so the line sits at the font's own position.
    final textButtonTheme = TextButtonThemeData(
      style:
          TextButton.styleFrom(
            foregroundColor: colorScheme.onSurface,
            disabledForegroundColor: colorScheme.onSurface.withValues(
              alpha: 0.38,
            ),
            minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.smd),
            shape: buttonShape,
            textStyle: buttonText?.copyWith(
              decoration: TextDecoration.underline,
              decorationColor: line.brand,
              decorationThickness: 2,
            ),
            splashFactory: NoSplash.splashFactory,
          ).copyWith(
            overlayColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.pressed) ? line.raised : null,
            ),
            side: WidgetStateProperty.resolveWith((s) => focusOr(s, null)),
          ),
    );

    // Outline button (spec §1.4, base .btn): 48 dp, fully round, a 1.5 dp
    // `fg` border and `fg` words 15/700; pressed it fills `raised`.
    final outlinedButtonTheme = OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: colorScheme.onSurface,
            disabledForegroundColor: colorScheme.onSurface.withValues(
              alpha: 0.38,
            ),
            minimumSize: const Size(64, AppSizes.touchTarget),
            padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 22, 0),
            shape: buttonShape,
            textStyle: buttonText,
            splashFactory: NoSplash.splashFactory,
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.pressed) ? line.raised : null,
            ),
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            side: WidgetStateProperty.resolveWith(
              (s) => focusOr(
                s,
                BorderSide(
                  color: s.contains(WidgetState.disabled)
                      ? colorScheme.onSurface.withValues(alpha: 0.38)
                      : colorScheme.onSurface,
                  width: LineShapes.border,
                ),
              ),
            ),
          ),
    );

    final iconButtonTheme = IconButtonThemeData(
      style:
          IconButton.styleFrom(
            foregroundColor: colorScheme.onSurface,
            minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
            shape: const CircleBorder(),
          ).copyWith(
            side: WidgetStateProperty.resolveWith((s) => focusOr(s, null)),
          ),
    );

    // Segments (spec §1.4, base .seg): a 1.5 dp `track` outline; the
    // chosen one is filled `fg` with `bg` words (700), the rest `fg` words
    // (600) on no fill. No check mark.
    final segmentedButtonTheme = SegmentedButtonThemeData(
      selectedIcon: const SizedBox.shrink(),
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onSurface;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return colorScheme.onSurface.withValues(alpha: 0.38);
          }
          if (states.contains(WidgetState.selected)) return bg;
          return colorScheme.onSurface;
        }),
        overlayColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed) &&
                  !s.contains(WidgetState.selected)
              ? line.raised
              : null,
        ),
        side: WidgetStateProperty.resolveWith(
          (s) => focusOr(
            s,
            BorderSide(color: line.track, width: LineShapes.border),
          ),
        ),
        shape: const WidgetStatePropertyAll(buttonShape),
        textStyle: WidgetStateProperty.resolveWith(
          (s) => textTheme.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
          ),
        ),
        minimumSize: const WidgetStatePropertyAll(
          Size(0, AppSizes.touchTarget),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: AppSpacing.smd),
        ),
      ),
    );

    // Navigation bar: Material 3 places it on surfaceContainer so it reads
    // as its own surface over the page. The indicator is the primary
    // container held to a visible ratio against that bar, and the selected
    // icon is primary made legible on the indicator — so both themes keep a
    // brand-coloured selected tab that is guaranteed readable.
    final navBackground = surfaceContainer;
    // Near black, equal ratios look fainter, so the dark floor is higher.
    final navIndicator = Contrast.ensureContrast(
      colorScheme.primaryContainer,
      navBackground,
      minRatio: isDark ? 1.8 : 1.4,
    );
    final navSelectedIcon = Contrast.ensureContrast(
      colorScheme.primary,
      navIndicator,
    );

    // No Material NavigationBar is built (the dock is
    // AnimatedBottomNavigation), but the palette picker's preview and the
    // contrast tests read these colours, so the theme keeps them.
    final navigationBarTheme = NavigationBarThemeData(
      backgroundColor: navBackground,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      indicatorColor: navIndicator,
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return textTheme.labelSmall?.copyWith(
          color: selected ? colorScheme.onSurface : textSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: AppSizes.iconLg,
          color: selected ? navSelectedIcon : textSecondary,
        );
      }),
    );

    // Chips (spec §1.4, Add sheet grammar): fully round, a 1.5 dp `track`
    // border, `fg` words 15/600 on no fill; chosen = `fg` fill with `bg`
    // words (700) and a `fg` border. Chip icons are `fg`; an icon on a
    // chosen chip takes [chipInk] at the call site (the chip theme has one
    // icon colour for every state).
    final chipLabel = WidgetStateColor.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return colorScheme.onSurface.withValues(alpha: 0.38);
      }
      return states.contains(WidgetState.selected) ? bg : colorScheme.onSurface;
    });
    final chipTheme = ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colorScheme.onSurface
            : Colors.transparent,
      ),
      backgroundColor: Colors.transparent,
      selectedColor: colorScheme.onSurface,
      secondarySelectedColor: colorScheme.onSurface,
      disabledColor: Colors.transparent,
      labelStyle: base.textTheme.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: chipLabel,
      ),
      secondaryLabelStyle: base.textTheme.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: chipLabel,
      ),
      checkmarkColor: bg,
      showCheckmark: false,
      shape: const RoundedRectangleBorder(borderRadius: roundRadius),
      side: WidgetStateBorderSide.resolveWith(
        (states) => focusOr(
          states,
          BorderSide(
            color: states.contains(WidgetState.selected)
                ? colorScheme.onSurface
                : line.track,
            width: LineShapes.border,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      iconTheme: IconThemeData(
        size: AppSizes.iconSm,
        color: colorScheme.onSurface,
      ),
    );

    // Raised surfaces (sheets, dialogs, pickers). In light they are the
    // plain surface; in dark they use the card tone so they sit *above* the
    // page and the inputs inside them still step lighter again.
    final raisedSurface = isDark ? cardColor : surface;

    final bottomSheetTheme = BottomSheetThemeData(
      backgroundColor: raisedSurface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: raisedSurface,
      showDragHandle: true,
      // The 3:1 outline (Default: the track slate).
      dragHandleColor: outline,
      dragHandleSize: const Size(
        AppSizes.dragHandleWidth,
        AppSizes.dragHandleHeight,
      ),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(LineShapes.sheetTop),
        ),
        side: darkEdge,
      ),
    );

    final dialogTheme = DialogThemeData(
      backgroundColor: raisedSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: xlShape.copyWith(side: darkEdge),
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: colorScheme.onSurface,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: textSecondary,
        height: 1.5,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
    );

    final popupMenuTheme = PopupMenuThemeData(
      color: isDark ? surfaceContainerHigh : surface,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 0 : 3,
      shadowColor: isDark
          ? Colors.transparent
          : Colors.black.withValues(alpha: 0.12),
      shape: controlShape.copyWith(side: darkEdge),
      textStyle: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
    );

    final snackBarTheme = SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      // Blueprint .snack: ink with page-tone text in both themes; the
      // action is the accent mixed 55% into the page tone.
      backgroundColor: colorScheme.onSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: bg,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: Color.lerp(colorScheme.primary, bg, 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(LineShapes.notice)),
      ),
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
    );

    // Tracks use the highest container so they stay visible on a card (the
    // "high" step is only ~1.2:1 against it in light).
    final progressIndicatorTheme = ProgressIndicatorThemeData(
      color: colorScheme.primary,
      linearTrackColor: surfaceContainerHighest,
      circularTrackColor: surfaceContainerHighest,
    );

    final listTileTheme = ListTileThemeData(
      shape: controlShape,
      iconColor: textSecondary,
      textColor: colorScheme.onSurface,
      // The same title role as AppListRow, so a plain ListTile (settings,
      // pickers, sheets) and an app row read as one kind of row.
      titleTextStyle: textTheme.titleSmall,
      subtitleTextStyle: textTheme.bodySmall?.copyWith(color: textSecondary),
      minVerticalPadding: AppSpacing.sm,
    );

    final dividerTheme = DividerThemeData(
      color: dividerColor,
      thickness: 1,
      space: 1,
    );

    // The Add button is the action fill; dark has no shadows.
    final floatingActionButtonTheme = FloatingActionButtonThemeData(
      backgroundColor: line.action,
      foregroundColor: line.onBrand,
      elevation: isDark ? 0 : 2,
      focusElevation: isDark ? 0 : 2,
      hoverElevation: isDark ? 0 : 3,
      highlightElevation: isDark ? 0 : 2,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
      extendedTextStyle: textTheme.labelLarge,
      extendedPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.mlg),
    );

    // Blueprint .swt: off = track tone with a card-tone thumb, on = the
    // accent; no outline.
    final switchTheme = SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return colorScheme.onPrimary;
        return cardColor;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return colorScheme.primary;
        // Default: the track slate, so the card-tone thumb stands 3:1
        // apart from it; derived palettes keep the trough.
        return palette == ColorPalette.defaultPalette
            ? outline
            : surfaceContainerHighest;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );

    final checkboxTheme = CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: BorderSide(color: tokens.textTertiary, width: 2),
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return colorScheme.primary;
        return Colors.transparent;
      }),
      checkColor: WidgetStatePropertyAll(colorScheme.onPrimary),
    );

    final radioTheme = RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return colorScheme.primary;
        return tokens.textTertiary;
      }),
    );

    final tabBarTheme = TabBarThemeData(
      labelColor: colorScheme.onSurface,
      unselectedLabelColor: textSecondary,
      labelStyle: textTheme.labelLarge,
      unselectedLabelStyle: textTheme.labelLarge,
      indicatorColor: colorScheme.primary,
      dividerColor: dividerColor,
    );

    final sliderTheme = SliderThemeData(
      activeTrackColor: colorScheme.primary,
      inactiveTrackColor: surfaceContainerHighest,
      thumbColor: colorScheme.primary,
      overlayColor: colorScheme.primary.withValues(alpha: 0.12),
    );

    final tooltipTheme = TooltipThemeData(
      decoration: BoxDecoration(
        color: isDark ? surfaceContainerHigh : colorScheme.inverseSurface,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      textStyle: textTheme.bodySmall?.copyWith(
        color: isDark ? colorScheme.onSurface : colorScheme.onInverseSurface,
      ),
    );

    // Days inside a chosen range sit on the primary tint (the same weight
    // as the status containers), so their numbers keep the page's text
    // contrast; M3's secondaryContainer default is not held to that.
    final rangeSelection = Color.alphaBlend(
      colorScheme.primary.withValues(
        alpha: AppColorTokens.tintAlpha(brightness),
      ),
      raisedSurface,
    );
    // Spec: tangerine is a fill, never text, and a chosen thing is `fg`
    // filled with `bg` words, like a selected chip. So the header, today
    // and every day number are `fg`; the chosen day and year are `fg`
    // filled. Disabled days keep M3's 38 %.
    Color pickerInk(Set<WidgetState> states) {
      if (states.contains(WidgetState.selected)) return bg;
      if (states.contains(WidgetState.disabled)) {
        return colorScheme.onSurface.withValues(alpha: 0.38);
      }
      return colorScheme.onSurface;
    }

    Color? pickerFill(Set<WidgetState> states) =>
        states.contains(WidgetState.selected) ? colorScheme.onSurface : null;

    final datePickerTheme = DatePickerThemeData(
      backgroundColor: raisedSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: lgShape,
      headerBackgroundColor: raisedSurface,
      headerForegroundColor: colorScheme.onSurface,
      dividerColor: dividerColor,
      dayShape: const WidgetStatePropertyAll(CircleBorder()),
      dayForegroundColor: WidgetStateProperty.resolveWith(pickerInk),
      dayBackgroundColor: WidgetStateProperty.resolveWith(pickerFill),
      todayBorder: BorderSide(color: colorScheme.onSurface, width: 1.5),
      todayForegroundColor: WidgetStateProperty.resolveWith(pickerInk),
      todayBackgroundColor: WidgetStateProperty.resolveWith(pickerFill),
      yearForegroundColor: WidgetStateProperty.resolveWith(pickerInk),
      yearBackgroundColor: WidgetStateProperty.resolveWith(pickerFill),
      // The full-screen range picker: the same surface and header as the
      // single-date picker, instead of M3's primary (light) / plain
      // surface (dark) header.
      rangePickerBackgroundColor: raisedSurface,
      rangePickerSurfaceTintColor: Colors.transparent,
      rangePickerShadowColor: Colors.transparent,
      rangePickerElevation: 0,
      rangePickerHeaderBackgroundColor: raisedSurface,
      rangePickerHeaderForegroundColor: colorScheme.onSurface,
      rangeSelectionBackgroundColor: rangeSelection,
    );

    // Count and dot badges in the brand colour: M3's default is the error
    // red, which reads as a problem (a filter that is on is a choice).
    final badgeTheme = BadgeThemeData(
      backgroundColor: colorScheme.primary,
      textColor: colorScheme.onPrimary,
      textStyle: textTheme.labelSmall,
    );

    final timePickerTheme = TimePickerThemeData(
      backgroundColor: raisedSurface,
      elevation: 0,
      shape: lgShape,
      dialBackgroundColor: surfaceContainer,
      hourMinuteShape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      dayPeriodShape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusSm,
      ),
    );

    final dropdownMenuTheme = DropdownMenuThemeData(
      inputDecorationTheme: inputDecorationTheme,
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
          isDark ? surfaceContainerHigh : surface,
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(controlShape),
      ),
    );

    const pageTransitionsTheme = PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
      },
    );

    return base.copyWith(
      appBarTheme: appBarTheme,
      cardTheme: cardTheme,
      inputDecorationTheme: inputDecorationTheme,
      filledButtonTheme: filledButtonTheme,
      elevatedButtonTheme: elevatedButtonTheme,
      textButtonTheme: textButtonTheme,
      outlinedButtonTheme: outlinedButtonTheme,
      iconButtonTheme: iconButtonTheme,
      segmentedButtonTheme: segmentedButtonTheme,
      navigationBarTheme: navigationBarTheme,
      chipTheme: chipTheme,
      bottomSheetTheme: bottomSheetTheme,
      dialogTheme: dialogTheme,
      popupMenuTheme: popupMenuTheme,
      snackBarTheme: snackBarTheme,
      progressIndicatorTheme: progressIndicatorTheme,
      listTileTheme: listTileTheme,
      dividerTheme: dividerTheme,
      floatingActionButtonTheme: floatingActionButtonTheme,
      switchTheme: switchTheme,
      checkboxTheme: checkboxTheme,
      radioTheme: radioTheme,
      tabBarTheme: tabBarTheme,
      sliderTheme: sliderTheme,
      tooltipTheme: tooltipTheme,
      datePickerTheme: datePickerTheme,
      badgeTheme: badgeTheme,
      timePickerTheme: timePickerTheme,
      dropdownMenuTheme: dropdownMenuTheme,
      pageTransitionsTheme: pageTransitionsTheme,
    );
  }
}
