import 'package:flutter/material.dart';

/// Monivo's typography: Bricolage Grotesque for text and numbers
/// (docs/design/design-spec.md §1.3).
///
/// Two bundled families of the one typeface: [fontFamily] (static cuts,
/// 400 to 800) for all text, and [variableFamily] for every role that
/// needs an axis the static cuts lack (all amounts at 90 % width, a 650
/// weight in dark). Variable roles are built with [axes]; Flutter 3.32 does
/// not drive a variable font's weight from `fontWeight`, so resize or
/// reweight them with [figureAt], not `copyWith(fontSize:, fontWeight:)`.
///
/// Text roles are the Material [TextTheme] built in `AppTheme`. Money has its
/// own roles here, because amounts need things prose must not have:
/// tabular figures (every digit the same width, so an amount does not shift
/// when it changes and columns line up), tighter tracking at large sizes and
/// weights chosen for numerals.
///
/// | Role             | Size / line | Weight | Used for                                   |
/// | ---------------- | ----------- | ------ | ------------------------------------------ |
/// | [moneyHero]      | 48 / 50     | 800    | Today's Safe Spending only                 |
/// | [moneyDisplay]   | 32 / 36     | 800    | Report total, budget remaining, detail amount |
/// | [moneyTitle]     | 20 / 24     | 700    | Section totals, Free to spend, summaries   |
/// | [moneyBody]      | 15 / 20     | 700    | Every list amount, right-aligned           |
/// | [moneyCaption]   | 12 / 16     | 600    | Figures inside captions and chips          |
///
/// [eyebrow] is the small label above a figure or section ("Spent today").
///
/// Roles, all in [variableFamily] with tabular lining figures:
///
/// | Role            | Size / line | Weight | Width | Used for                                  |
/// | --------------- | ----------- | ------ | ----- | ----------------------------------------- |
/// | [figure]        | 48 / 1.05   | 800    | 90    | Home "left today" (tracking −0.03 em, dark −0.02 em) |
/// | [addAmount]     | 52 / 1.05   | 800    | 90    | The amount on Add expense                 |
/// | [sheetFigure]   | 32 / 1.1    | 800    | 90    | Sheet and budget totals                   |
/// | [bracketFigure] | 26 / 1.1    | 800    | 90    | The figure in the bracket words           |
/// | [figureMini]    | 22 / 1.1    | 800    | 90    | The bracket figure when over              |
/// | [lineLabel]     | 14 / 1.3    | 600 (dark 650) | 100 | Labels on the line                |
/// | [lineSub]       | 13 / 1.3    | 500    | 100   | Sub-labels on the line (muted)            |
///
/// The money roles use the figure cut too (spec §1.3: "Figures use width
/// 90 %. Numerals tabular + lining for all amounts."): [variableFamily] at
/// width 90 with tabular lining figures. Resize or reweight one with
/// [figureAt], so its font axes follow.
///
/// Colours are left unset: a role inherits the ambient text colour, and the
/// widget that draws it decides whether the figure is ink or a status tone.
/// Access with `context.appTypography`.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  /// The bundled static family declared in pubspec.yaml.
  static const String fontFamily = 'Bricolage';

  /// The bundled variable file (opsz 12–96, wdth 75–100, wght 200–800),
  /// only ever used with explicit [axes].
  static const String variableFamily = 'BricolageVariable';

  /// Axis settings for [variableFamily]: [weight] (`wght`), [width] (`wdth`,
  /// percent) and the optical size for [size], as CSS's
  /// `font-optical-sizing: auto` picks it (clamped to the font's 12–96).
  static List<FontVariation> axes({
    required double weight,
    required double size,
    double width = 100,
  }) => [
    FontVariation('wght', weight),
    FontVariation('wdth', width),
    FontVariation('opsz', size.clamp(12, 96).toDouble()),
  ];

  /// [style] at [size] and [weight], with its font axes moved to match
  /// when it is a [variableFamily] style (its width is kept). Other styles
  /// are simply copied. Use it instead of `copyWith(fontSize:, fontWeight:)`
  /// on a figure role, whose axes would otherwise keep the old values.
  static TextStyle figureAt(
    TextStyle style, {
    double? size,
    FontWeight? weight,
  }) {
    if (style.fontFamily != variableFamily) {
      return style.copyWith(fontSize: size, fontWeight: weight);
    }
    final newSize = size ?? style.fontSize ?? 14;
    final newWeight = weight ?? style.fontWeight ?? FontWeight.w400;
    final width =
        style.fontVariations
            ?.where((v) => v.axis == 'wdth')
            .firstOrNull
            ?.value ??
        100;
    return style.copyWith(
      fontSize: newSize,
      fontWeight: newWeight,
      fontVariations: axes(
        weight: newWeight.value.toDouble(),
        size: newSize,
        width: width,
      ),
    );
  }

  /// Bundled fonts for characters Bricolage lacks: the Omani rial sign
  /// (U+20C4), then the other currency signs (the UAE dirham and Saudi riyal
  /// signs, ₳, ₸, ₼ …), so every currency draws the same on every device
  /// instead of falling back to whatever the system has; then Arabic and
  /// Devanagari (Noto Sans), for العربية and हिन्दी. Every text style lists
  /// them.
  static const List<String> fontFamilyFallback = [
    'MonivoOmaniRial',
    'MonivoCurrencySigns',
    'MonivoNotoArabic',
    'MonivoNotoDevanagari',
  ];

  /// Tabular (fixed-width) figures, so an amount does not shift when it
  /// changes and columns line up; every money role switches this on.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Tabular lining figures, for the figure roles.
  static const List<FontFeature> figureFeatures = [
    FontFeature.tabularFigures(),
    FontFeature.liningFigures(),
  ];

  final TextStyle moneyHero;
  final TextStyle moneyDisplay;
  final TextStyle moneyTitle;
  final TextStyle moneyBody;
  final TextStyle moneyCaption;
  final TextStyle eyebrow;
  final TextStyle figure;
  final TextStyle figureMini;
  final TextStyle bracketFigure;
  final TextStyle sheetFigure;
  final TextStyle addAmount;
  final TextStyle lineLabel;
  final TextStyle lineSub;

  const AppTypography({
    required this.moneyHero,
    required this.moneyDisplay,
    required this.moneyTitle,
    required this.moneyBody,
    required this.moneyCaption,
    required this.eyebrow,
    required this.figure,
    required this.figureMini,
    required this.bracketFigure,
    required this.sheetFigure,
    required this.addAmount,
    required this.lineLabel,
    required this.lineSub,
  });

  /// The roles of the light theme. Also the fallback when a widget is
  /// pumped under a plain `ThemeData` in tests.
  static const AppTypography standard = AppTypography(
    moneyHero: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 48,
      height: 1.04,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.4,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 48),
      ],
    ),
    moneyDisplay: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 32,
      height: 1.12,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 32),
      ],
    ),
    moneyTitle: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 20,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 700),
        FontVariation('wdth', 90),
        FontVariation('opsz', 20),
      ],
    ),
    moneyBody: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 15,
      height: 1.33,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 700),
        FontVariation('wdth', 90),
        FontVariation('opsz', 15),
      ],
    ),
    moneyCaption: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 12,
      height: 1.33,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 600),
        FontVariation('wdth', 90),
        FontVariation('opsz', 12),
      ],
    ),
    eyebrow: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 12,
      height: 1.33,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    ),
    // Home figure: 3.2 em of 15, tracking −0.03 em.
    figure: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 48,
      height: 1.05,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.44,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 48),
      ],
    ),
    // The bracket figure when over.
    figureMini: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 22,
      height: 1.1,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 22),
      ],
    ),
    // The bracket figure.
    bracketFigure: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 26,
      height: 1.1,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 26),
      ],
    ),
    // Sheet figure and budget total.
    sheetFigure: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 32,
      height: 1.1,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 32),
      ],
    ),
    // Add expense amount.
    addAmount: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 52,
      height: 1.05,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 52),
      ],
    ),
    // Line labels: 600, 650 in dark.
    lineLabel: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 14,
      height: 1.3,
      fontWeight: FontWeight.w600,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 600),
        FontVariation('wdth', 100),
        FontVariation('opsz', 14),
      ],
    ),
    // Line sub-labels (drawn in muted).
    lineSub: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 13,
      height: 1.3,
      fontWeight: FontWeight.w500,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 500),
        FontVariation('wdth', 100),
        FontVariation('opsz', 13),
      ],
    ),
  );

  /// The dark theme's roles: the spec's dark compensation (spec §1.3) loosens
  /// the figure's tracking to −0.02 em and sets the line labels at 650.
  static const AppTypography dark = AppTypography(
    moneyHero: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 48,
      height: 1.04,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.4,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 48),
      ],
    ),
    moneyDisplay: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 32,
      height: 1.12,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 32),
      ],
    ),
    moneyTitle: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 20,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 700),
        FontVariation('wdth', 90),
        FontVariation('opsz', 20),
      ],
    ),
    moneyBody: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 15,
      height: 1.33,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 700),
        FontVariation('wdth', 90),
        FontVariation('opsz', 15),
      ],
    ),
    moneyCaption: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 12,
      height: 1.33,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 600),
        FontVariation('wdth', 90),
        FontVariation('opsz', 12),
      ],
    ),
    eyebrow: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 12,
      height: 1.33,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    ),
    // Home figure: 3.2 em of 15, tracking −0.02 em.
    figure: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 48,
      height: 1.05,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.96,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 48),
      ],
    ),
    // The bracket figure when over.
    figureMini: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 22,
      height: 1.1,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 22),
      ],
    ),
    // The bracket figure.
    bracketFigure: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 26,
      height: 1.1,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 26),
      ],
    ),
    // Sheet figure and budget total.
    sheetFigure: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 32,
      height: 1.1,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 32),
      ],
    ),
    // Add expense amount.
    addAmount: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 52,
      height: 1.05,
      fontWeight: FontWeight.w800,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 800),
        FontVariation('wdth', 90),
        FontVariation('opsz', 52),
      ],
    ),
    // Line labels: 650 in dark.
    lineLabel: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 14,
      height: 1.3,
      fontWeight: FontWeight.w600,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 650),
        FontVariation('wdth', 100),
        FontVariation('opsz', 14),
      ],
    ),
    // Line sub-labels (drawn in muted).
    lineSub: TextStyle(
      fontFamily: variableFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: 13,
      height: 1.3,
      fontWeight: FontWeight.w500,
      fontFeatures: figureFeatures,
      fontVariations: [
        FontVariation('wght', 500),
        FontVariation('wdth', 100),
        FontVariation('opsz', 13),
      ],
    ),
  );

  /// The roles for a theme of [brightness].
  static AppTypography of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : standard;

  @override
  AppTypography copyWith({
    TextStyle? moneyHero,
    TextStyle? moneyDisplay,
    TextStyle? moneyTitle,
    TextStyle? moneyBody,
    TextStyle? moneyCaption,
    TextStyle? eyebrow,
    TextStyle? figure,
    TextStyle? figureMini,
    TextStyle? bracketFigure,
    TextStyle? sheetFigure,
    TextStyle? addAmount,
    TextStyle? lineLabel,
    TextStyle? lineSub,
  }) {
    return AppTypography(
      moneyHero: moneyHero ?? this.moneyHero,
      moneyDisplay: moneyDisplay ?? this.moneyDisplay,
      moneyTitle: moneyTitle ?? this.moneyTitle,
      moneyBody: moneyBody ?? this.moneyBody,
      moneyCaption: moneyCaption ?? this.moneyCaption,
      eyebrow: eyebrow ?? this.eyebrow,
      figure: figure ?? this.figure,
      figureMini: figureMini ?? this.figureMini,
      bracketFigure: bracketFigure ?? this.bracketFigure,
      sheetFigure: sheetFigure ?? this.sheetFigure,
      addAmount: addAmount ?? this.addAmount,
      lineLabel: lineLabel ?? this.lineLabel,
      lineSub: lineSub ?? this.lineSub,
    );
  }

  @override
  AppTypography lerp(AppTypography? other, double t) {
    if (other is! AppTypography) return this;
    return AppTypography(
      moneyHero: TextStyle.lerp(moneyHero, other.moneyHero, t)!,
      moneyDisplay: TextStyle.lerp(moneyDisplay, other.moneyDisplay, t)!,
      moneyTitle: TextStyle.lerp(moneyTitle, other.moneyTitle, t)!,
      moneyBody: TextStyle.lerp(moneyBody, other.moneyBody, t)!,
      moneyCaption: TextStyle.lerp(moneyCaption, other.moneyCaption, t)!,
      eyebrow: TextStyle.lerp(eyebrow, other.eyebrow, t)!,
      figure: TextStyle.lerp(figure, other.figure, t)!,
      figureMini: TextStyle.lerp(figureMini, other.figureMini, t)!,
      bracketFigure: TextStyle.lerp(bracketFigure, other.bracketFigure, t)!,
      sheetFigure: TextStyle.lerp(sheetFigure, other.sheetFigure, t)!,
      addAmount: TextStyle.lerp(addAmount, other.addAmount, t)!,
      lineLabel: TextStyle.lerp(lineLabel, other.lineLabel, t)!,
      lineSub: TextStyle.lerp(lineSub, other.lineSub, t)!,
    );
  }
}

/// Access to [AppTypography] from a [BuildContext].
extension AppTypographyContext on BuildContext {
  /// Money, eyebrow and Home roles for the current theme, falling back to
  /// [AppTypography.standard] when the theme was not built by `AppTheme`.
  AppTypography get appTypography =>
      Theme.of(this).extension<AppTypography>() ?? AppTypography.standard;
}
