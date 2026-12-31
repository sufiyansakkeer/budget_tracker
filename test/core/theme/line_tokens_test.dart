import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_colors_extension.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';

/// The line tokens (docs/design/design-spec.md §1.1 and §1.2).
void main() {
  ThemeData themeOf(ColorPalette palette, Brightness brightness) =>
      brightness == Brightness.light
      ? AppTheme.buildLightTheme(palette)
      : AppTheme.buildDarkTheme(palette);

  LineTokens lineOf(ThemeData theme) => theme.extension<LineTokens>()!;

  String hex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  Map<String, String> fields(LineTokens t) => {
    'brand': hex(t.brand),
    'action': hex(t.action),
    'onBrand': hex(t.onBrand),
    'brandInk': hex(t.brandInk),
    'bills': hex(t.bills),
    'kept': hex(t.kept),
    'keptInk': hex(t.keptInk),
    'savings': hex(t.savings),
    'over': hex(t.over),
    'spent': hex(t.spent),
    'raised': hex(t.raised),
    'hair': hex(t.hair),
    'track': hex(t.track),
    'focus': hex(t.focus),
    'navBg': hex(t.navBg),
    'scrim': hex(t.scrim),
  };

  test('default_light_matches_spec', () {
    final theme = themeOf(ColorPalette.defaultPalette, Brightness.light);
    final t = lineOf(theme);
    expect(t.brand, const Color(0xFFF5501A));
    expect(t.brandInk, const Color(0xFFB83A0B));
    expect(fields(t), {
      'brand': '#F5501A',
      'action': '#F5501A',
      'onBrand': '#0E1530',
      'brandInk': '#B83A0B',
      'bills': '#2E5BFF',
      'kept': '#F2B700',
      'keptInk': '#7A5A00',
      'savings': '#009670',
      'over': '#7A0A28',
      'spent': '#0E1530',
      'raised': '#E9EBF2',
      'hair': '#DADDE8',
      'track': '#7E87A5',
      'focus': '#2348D9',
      'navBg': '#FFFFFF',
      'scrim': '#0E1530',
    });
    expect(t.scrimOpacity, 0.5);
    // The neutrals the tokens sit on: bg, surface, fg and muted.
    expect(hex(theme.scaffoldBackgroundColor), '#F4F5F9');
    expect(hex(theme.cardTheme.color!), '#FFFFFF');
    expect(hex(theme.colorScheme.onSurface), '#0E1530');
    expect(hex(theme.colorScheme.onSurfaceVariant), '#4A5372');
    expect(LineTokens.light, t);
  });

  test('default_dark_matches_spec', () {
    final theme = themeOf(ColorPalette.defaultPalette, Brightness.dark);
    final t = lineOf(theme);
    expect(t.brand, const Color(0xFFF5501A));
    expect(t.action, const Color(0xFFF5501A));
    expect(t.over, const Color(0xFFFFC4D9));
    expect(t.spent, const Color(0xFF6B76BD));
    expect(fields(t), {
      'brand': '#F5501A',
      'action': '#F5501A',
      'onBrand': '#0A1230',
      'brandInk': '#FF915F',
      'bills': '#7E9BFF',
      'kept': '#FFD042',
      'keptInk': '#FFD042',
      'savings': '#2BB88C',
      'over': '#FFC4D9',
      'spent': '#6B76BD',
      'raised': '#18244F',
      'hair': '#2A3766',
      'track': '#5E6CA3',
      'focus': '#9DB2FF',
      'navBg': '#0E1738',
      'scrim': '#000000',
    });
    expect(t.scrimOpacity, 0.6);
    expect(hex(theme.scaffoldBackgroundColor), '#0A1230');
    expect(hex(theme.cardTheme.color!), '#111B40');
    expect(hex(theme.colorScheme.onSurface), '#F2F4FF');
    expect(hex(theme.colorScheme.onSurfaceVariant), '#B3BBDD');
    expect(LineTokens.dark, t);
  });

  /// Spec §1.2, `[fg, bg, kind, label]`: body pairs are text (4.5:1), ui
  /// pairs are graphics (3:1). [floors] raises a pair's floor to what the
  /// reviewer measured on the Default palette.
  void expectPairs(
    ThemeData theme,
    String where, {
    Map<String, double> floors = const {},
  }) {
    final t = lineOf(theme);
    final bg = theme.scaffoldBackgroundColor;
    final surface = theme.cardTheme.color!;
    final fg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final pairs = <String, (Color, Color, double)>{
      // body
      'fg/bg': (fg, bg, Contrast.text),
      'fg/surface': (fg, surface, Contrast.text),
      'muted/bg': (muted, bg, Contrast.text),
      'muted/surface': (muted, surface, Contrast.text),
      'bg/fg': (bg, fg, Contrast.text),
      'onBrand/action': (t.onBrand, t.action, Contrast.text),
      'brandInk/bg': (t.brandInk, bg, Contrast.text),
      'brandInk/surface': (t.brandInk, surface, Contrast.text),
      'brandInk/raised': (t.brandInk, t.raised, Contrast.text),
      'over/bg (text)': (t.over, bg, Contrast.text),
      'over/surface': (t.over, surface, Contrast.text),
      'fg/raised': (fg, t.raised, Contrast.text),
      // ui
      'brand/bg': (t.brand, bg, Contrast.large),
      'spent/bg': (t.spent, bg, Contrast.large),
      'track/surface': (t.track, surface, Contrast.large),
      'keptInk/bg': (t.keptInk, bg, Contrast.large),
      'savings/bg': (t.savings, bg, Contrast.large),
      'bills/bg': (t.bills, bg, Contrast.large),
      'over/bg (overrun)': (t.over, bg, Contrast.large),
      'over/brand': (t.over, t.brand, Contrast.large),
      'onBrand/brand': (t.onBrand, t.brand, Contrast.large),
      'focus/bg': (t.focus, bg, Contrast.large),
    };
    for (final MapEntry(key: label, value: (a, b, min)) in pairs.entries) {
      final floor = floors[label] ?? min;
      expect(
        Contrast.ratio(a, b),
        greaterThanOrEqualTo(floor - 0.005),
        reason: '$where $label: ${hex(a)} on ${hex(b)} under $floor:1',
      );
    }
  }

  test('contrast_pairs_hold', () {
    expectPairs(
      themeOf(ColorPalette.defaultPalette, Brightness.light),
      'default/light',
      floors: {'over/brand': 3.18, 'brandInk/bg': 5.28},
    );
    expectPairs(
      themeOf(ColorPalette.defaultPalette, Brightness.dark),
      'default/dark',
      floors: {
        'onBrand/action': 5.28,
        'brand/bg': 5.28,
        'over/brand': 2.33,
        'brandInk/bg': 8.29,
      },
    );
  });

  test('every_palette_line_tokens_pass_contrast', () {
    for (final palette in ColorPalette.values) {
      for (final brightness in Brightness.values) {
        expectPairs(
          themeOf(palette, brightness),
          '${palette.name}/${brightness.name}',
          // The spec's target for the line against over is 2:1 (§1.2), and
          // the palettes are written to it. Default's light clears 3:1.
          floors:
              palette == ColorPalette.defaultPalette &&
                  brightness == Brightness.light
              ? const {}
              : const {'over/brand': 2.0},
        );
      }
    }
  });

  // Lightness alone can't tell the line from spent in dark (they sit close
  // in most palettes, Default included), so hue has to: the line stays at
  // least ΔE 35 from every money colour in every palette and theme.
  test('every_palette_line_stands_apart_from_the_money_colours', () {
    for (final palette in ColorPalette.values) {
      for (final brightness in Brightness.values) {
        final t = lineOf(themeOf(palette, brightness));
        final where = '${palette.name}/${brightness.name}';
        for (final MapEntry(key: name, value: money) in {
          'spent': t.spent,
          'bills': t.bills,
          'kept': t.kept,
          'savings': t.savings,
          'over': t.over,
        }.entries) {
          expect(
            Contrast.deltaE(t.brand, money),
            greaterThanOrEqualTo(Contrast.distinct),
            reason:
                '$where line ${hex(t.brand)} is close to $name ${hex(money)}',
          );
        }
      }
    }
  });

  // The line is what you can still spend: in dark it must not look duller
  // than what is gone.
  test('in Default dark the line outshines spent', () {
    final theme = themeOf(ColorPalette.defaultPalette, Brightness.dark);
    final t = lineOf(theme);
    final bg = theme.scaffoldBackgroundColor;
    expect(
      Contrast.ratio(t.brand, bg),
      greaterThan(Contrast.ratio(t.spent, bg) * 1.1),
    );
  });

  test('deltaE matches CIE76 reference values', () {
    expect(Contrast.deltaE(Colors.white, Colors.white), 0);
    expect(Contrast.deltaE(Colors.black, Colors.white), closeTo(100, 0.01));
    // Measured in the audit: Graphite Copper's old dark line vs spent.
    expect(
      Contrast.deltaE(const Color(0xFF5C79A2), const Color(0xFFAFBDF0)),
      closeTo(27.6, 0.05),
    );
  });

  // Every shipped palette is authored like Default: its scheme primary is
  // its brandInk (the line's text ink), and its AppColorTokens levels sit
  // where its line tokens put them (raised = inset, hair = hairline,
  // track = the 3:1 border).
  test('every palette is authored, with its scheme and levels in step', () {
    for (final palette in ColorPalette.values) {
      expect(LineTokens.isAuthored(palette), isTrue, reason: palette.name);
      for (final brightness in Brightness.values) {
        final theme = themeOf(palette, brightness);
        final t = lineOf(theme);
        final tokens = theme.extension<AppColorTokens>()!;
        final where = '${palette.name}/${brightness.name}';
        expect(theme.colorScheme.primary, t.brandInk, reason: where);
        expect(tokens.surfaceContainer, t.raised, reason: where);
        expect(tokens.divider, t.hair, reason: where);
        expect(tokens.outline, t.track, reason: where);
      }
    }
  });

  // The picked line of each palette (light, dark), so a value edit that
  // moves it is a decision, not an accident.
  test('each palette keeps its picked line', () {
    const picked = {
      ColorPalette.defaultPalette: ('#F5501A', '#F5501A'),
      ColorPalette.auroraVioletPalette: ('#438500', '#A3E157'),
      ColorPalette.midnightIndigo: ('#5253F9', '#666AF9'),
      ColorPalette.lagoon: ('#B11CA5', '#D446CD'),
      ColorPalette.oliveGrove: ('#D03580', '#D64090'),
      ColorPalette.graphiteCopper: ('#008268', '#69E2B2'),
    };
    expect(picked.keys.toSet(), ColorPalette.values.toSet());
    for (final MapEntry(key: palette, value: (light, dark)) in picked.entries) {
      expect(
        hex(lineOf(themeOf(palette, Brightness.light)).brand),
        light,
        reason: '${palette.name}/light',
      );
      expect(
        hex(lineOf(themeOf(palette, Brightness.dark)).brand),
        dark,
        reason: '${palette.name}/dark',
      );
    }
  });

  test('lerp_is_complete', () {
    // Default's line is one tangerine in both themes: a palette with no
    // colour in common shows that every field is lerped.
    const a = LineTokens.lilacLight;
    const b = LineTokens.dark;
    final mid = a.lerp(b, 0.5);
    final fa = fields(a), fm = fields(mid);
    for (final key in fa.keys) {
      expect(fm[key], isNot(fa[key]), reason: '$key is not lerped');
    }
    expect(mid.scrimOpacity, isNot(a.scrimOpacity));
    expect(a.lerp(null, 0.5), a);
    expect(a.copyWith(brand: const Color(0xFF000000)).brand, Colors.black);
    expect(a.copyWith().hair, a.hair);
  });

  testWidgets('of and context.line read the theme, with a Default fallback', (
    tester,
  ) async {
    late LineTokens viaOf, viaGetter, fallback;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) {
            viaOf = LineTokens.of(context);
            viaGetter = context.line;
            return Theme(
              data: ThemeData(brightness: Brightness.light),
              child: Builder(
                builder: (inner) {
                  fallback = inner.line;
                  return const SizedBox();
                },
              ),
            );
          },
        ),
      ),
    );
    expect(viaOf, LineTokens.dark);
    expect(viaGetter, LineTokens.dark);
    expect(fallback, LineTokens.light);
  });
}
