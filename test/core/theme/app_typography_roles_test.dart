import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/app_typography.dart';

/// Type roles (docs/design/design-spec.md §1.3): Bricolage Grotesque, figures
/// at 800 and 90 % width with tabular lining numerals, dark compensation.
void main() {
  Map<String, double> axesOf(TextStyle s) => {
    for (final v in s.fontVariations!) v.axis: v.value,
  };

  test('the text family is Bricolage, with the currency and script '
      'fallbacks', () {
    expect(AppTypography.fontFamily, 'Bricolage');
    expect(AppTypography.fontFamilyFallback, [
      'MonivoOmaniRial',
      'MonivoCurrencySigns',
      'MonivoNotoArabic',
      'MonivoNotoDevanagari',
    ]);
    final theme = AppTheme.lightTheme;
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Bricolage');
    expect(theme.textTheme.bodyMedium!.fontWeight, FontWeight.w400);
  });

  test('figure roles: size, 800, width 90, optical size, tabular lining', () {
    const t = AppTypography.standard;
    final roles = <String, (TextStyle, double)>{
      'figure': (t.figure, 48),
      'figureMini': (t.figureMini, 22),
      'bracketFigure': (t.bracketFigure, 26),
      'sheetFigure': (t.sheetFigure, 32),
      'addAmount': (t.addAmount, 52),
    };
    for (final MapEntry(key: name, value: (style, size)) in roles.entries) {
      expect(style.fontFamily, AppTypography.variableFamily, reason: name);
      expect(style.fontSize, size, reason: name);
      expect(style.fontWeight, FontWeight.w800, reason: name);
      expect(axesOf(style), {
        'wght': 800,
        'wdth': 90,
        'opsz': size,
      }, reason: name);
      expect(style.fontFeatures, AppTypography.figureFeatures, reason: name);
      expect(style.fontFamilyFallback, AppTypography.fontFamilyFallback);
    }
    expect(t.figure.height, 1.05);
    expect(t.figure.letterSpacing, closeTo(-0.03 * 48, 1e-9));
  });

  test('line labels: 14/600 and 13/500, dark labels at 650', () {
    const light = AppTypography.standard;
    const dark = AppTypography.dark;
    expect(light.lineLabel.fontSize, 14);
    expect(axesOf(light.lineLabel)['wght'], 600);
    expect(light.lineSub.fontSize, 13);
    expect(axesOf(light.lineSub)['wght'], 500);
    expect(axesOf(dark.lineLabel)['wght'], 650);
    expect(dark.figure.letterSpacing, closeTo(-0.02 * 48, 1e-9));
  });

  test('axes clamps the optical size to the font range', () {
    final small = AppTypography.axes(weight: 400, size: 8);
    final big = AppTypography.axes(weight: 800, size: 120, width: 90);
    expect(small.last.value, 12);
    expect(big.last.value, 96);
    expect(big[1].value, 90);
  });

  test('each theme registers its own roles; dark body text is loosened', () {
    final light = AppTheme.lightTheme;
    final dark = AppTheme.darkTheme;
    expect(light.extension<AppTypography>(), AppTypography.standard);
    expect(dark.extension<AppTypography>(), AppTypography.dark);
    final body = dark.textTheme.bodyMedium!;
    expect(body.height, 1.5);
    expect(body.letterSpacing, closeTo(0.006 * body.fontSize!, 1e-9));
    final small = dark.textTheme.bodySmall!;
    expect(
      small.letterSpacing,
      closeTo(
        light.textTheme.bodySmall!.letterSpacing! + 0.012 * small.fontSize!,
        1e-9,
      ),
    );
  });

  // Spec §1.3: "Figures use width 90 %. Numerals tabular + lining for all
  // amounts." The existing money roles keep their sizes and weights.
  test('money roles use the figure cut: width 90, tabular lining', () {
    for (final t in [AppTypography.standard, AppTypography.dark]) {
      final roles = <String, (TextStyle, double, FontWeight)>{
        'moneyHero': (t.moneyHero, 48, FontWeight.w800),
        'moneyDisplay': (t.moneyDisplay, 32, FontWeight.w800),
        'moneyTitle': (t.moneyTitle, 20, FontWeight.w700),
        'moneyBody': (t.moneyBody, 15, FontWeight.w700),
        'moneyCaption': (t.moneyCaption, 12, FontWeight.w600),
      };
      for (final MapEntry(key: name, value: (style, size, weight))
          in roles.entries) {
        expect(style.fontFamily, AppTypography.variableFamily, reason: name);
        expect(style.fontSize, size, reason: name);
        expect(style.fontWeight, weight, reason: name);
        expect(axesOf(style), {
          'wght': weight.value.toDouble(),
          'wdth': 90,
          'opsz': size,
        }, reason: name);
        expect(style.fontFeatures, AppTypography.figureFeatures, reason: name);
        expect(style.fontFamilyFallback, AppTypography.fontFamilyFallback);
      }
    }
  });

  test('figureAt resizes and reweights a figure with its axes', () {
    final symbol = AppTypography.figureAt(
      AppTypography.standard.moneyHero,
      size: 24,
      weight: FontWeight.w700,
    );
    expect(symbol.fontSize, 24);
    expect(symbol.fontWeight, FontWeight.w700);
    expect(axesOf(symbol), {'wght': 700, 'wdth': 90, 'opsz': 24});
    // Only the size: the weight stays.
    final paise = AppTypography.figureAt(
      AppTypography.standard.moneyHero,
      size: 20,
    );
    expect(axesOf(paise), {'wght': 800, 'wdth': 90, 'opsz': 20});
    // A static-family style is just copied.
    const body = TextStyle(fontFamily: 'Bricolage', fontSize: 14);
    final bigger = AppTypography.figureAt(body, size: 18);
    expect(bigger.fontSize, 18);
    expect(bigger.fontVariations, isNull);
  });

  test('lerp covers the roles', () {
    final mid = AppTypography.standard.lerp(AppTypography.dark, 0.5);
    expect(mid.figure.letterSpacing, closeTo(-1.2, 1e-9));
  });
}
