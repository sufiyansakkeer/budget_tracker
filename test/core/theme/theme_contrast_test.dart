import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_colors_extension.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/core/theme/app_tone.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';

/// Guards the contrast contract of the built themes.
///
/// [AppColorTokens] promises that every colour the app draws text, icons,
/// outlines and navigation with is legible on the surfaces it is drawn on,
/// for every palette in both light and dark. This test checks the *built*
/// [ThemeData] — the ColorScheme and component themes widgets actually
/// resolve — so a palette edit or a theme-builder change that silently
/// breaks legibility fails here, not on a device.
void main() {
  Color over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

  void expectRatio(Color fg, Color bg, double min, String what, String where) {
    expect(
      Contrast.ratio(fg, bg),
      greaterThanOrEqualTo(min - 0.005),
      reason:
          '$what in $where: ${fg.toARGB32().toRadixString(16)} on '
          '${bg.toARGB32().toRadixString(16)}',
    );
  }

  // Default is authored to the spec (docs/design/design-spec.md §1.1,
  // decision D1) with the blueprint's status fills (docs/design/monivo-blueprint.html,
  // :root): its neutrals are pinned exactly, and its hairline and input fill
  // are as quiet as the spec draws them, so the derived palettes'
  // visibility floors don't apply to it. The spec has two text levels, so
  // ink3 is muted. The spec's `track` is the 3:1 slate border (the outline); the trough
  // behind progress fills (surfaceContainerHighest) is the quiet `hair`.
  group('Default palette is the blueprint', () {
    String hex(Color c) =>
        '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
    for (final (brightness, want) in [
      (
        Brightness.light,
        {
          'page': '#F4F5F9',
          'card': '#FFFFFF',
          'inset': '#E9EBF2',
          'trough': '#DADDE8',
          'outline': '#7E87A5',
          'hairline': '#DADDE8',
          'ink': '#0E1530',
          'ink2': '#4A5372',
          'ink3': '#4A5372',
          'okFill': '#D7EDE1',
          'cautionFill': '#F5E6D3',
          'errorFill': '#EED3D4',
          'infoFill': '#D8E6F1',
        },
      ),
      (
        Brightness.dark,
        {
          'page': '#0A1230',
          'card': '#111B40',
          'inset': '#18244F',
          'trough': '#2A3766',
          'outline': '#5E6CA3',
          'hairline': '#2A3766',
          'ink': '#F2F4FF',
          'ink2': '#B3BBDD',
          'ink3': '#B3BBDD',
          'okFill': '#173A2A',
          'cautionFill': '#45331C',
          'errorFill': '#6E2B2E',
          'infoFill': '#1F3546',
        },
      ),
    ]) {
      test(brightness.name, () {
        final theme = brightness == Brightness.light
            ? AppTheme.buildLightTheme(ColorPalette.defaultPalette)
            : AppTheme.buildDarkTheme(ColorPalette.defaultPalette);
        final c = theme.colorScheme;
        final t = theme.extension<AppColorTokens>()!;
        expect({
          'page': hex(theme.scaffoldBackgroundColor),
          'card': hex(theme.cardTheme.color!),
          'inset': hex(c.surfaceContainer),
          'trough': hex(c.surfaceContainerHighest),
          'outline': hex(c.outline),
          'hairline': hex(c.outlineVariant),
          'ink': hex(c.onSurface),
          'ink2': hex(c.onSurfaceVariant),
          'ink3': hex(t.textTertiary),
          'okFill': hex(t.successContainer),
          'cautionFill': hex(t.warningContainer),
          'errorFill': hex(t.errorContainer),
          'infoFill': hex(t.infoContainer),
        }, want);
      });
    }
  });

  // Progress fills sit on the trough (surfaceContainerHighest): AppTrack,
  // the budget and spending tracks, the target ring, LinearProgressIndicator
  // and the slider. Every fill colour the app draws there must stand 3:1
  // apart from it (WCAG 1.4.11), so used and remaining never read as one bar.
  group('Default progress fills stand apart from the trough', () {
    for (final brightness in Brightness.values) {
      test(brightness.name, () {
        final theme = brightness == Brightness.light
            ? AppTheme.buildLightTheme(ColorPalette.defaultPalette)
            : AppTheme.buildDarkTheme(ColorPalette.defaultPalette);
        final c = theme.colorScheme;
        final t = theme.extension<AppColorTokens>()!;
        final trough = c.surfaceContainerHighest;
        final fills = <String, Color>{
          'progress indicator': theme.progressIndicatorTheme.color!,
          'slider active': theme.sliderTheme.activeTrackColor!,
          'primary': c.primary,
          'onSurfaceVariant': c.onSurfaceVariant,
          'onSurface 72%': over(c.onSurface.withValues(alpha: 0.72), trough),
          for (final tone in AppTone.values) tone.name: t.tone(tone).accent,
        };
        for (final MapEntry(key: what, value: fill) in fills.entries) {
          expectRatio(fill, trough, 3.0, '$what/trough', brightness.name);
        }
        expect(theme.progressIndicatorTheme.linearTrackColor, trough);
        // The trough is still a visible shape on the card and the page.
        expectRatio(trough, theme.cardTheme.color!, 1.3, 'trough/card', '');
        expectRatio(
          trough,
          theme.scaffoldBackgroundColor,
          1.2,
          'trough/page',
          '',
        );
      });
    }
  });

  for (final palette in ColorPalette.values) {
    // Authored palettes write their hairline and trough as quiet as
    // Default's blueprint (spec `hair`), under the derived 1.5:1 and 1.3:1.
    final authored = LineTokens.isAuthored(palette);
    for (final brightness in Brightness.values) {
      final where = '$palette/${brightness.name}';
      final theme = brightness == Brightness.light
          ? AppTheme.buildLightTheme(palette)
          : AppTheme.buildDarkTheme(palette);
      final c = theme.colorScheme;
      final tokens = theme.extension<AppColorTokens>()!;
      final bg = theme.scaffoldBackgroundColor;
      final card = theme.cardTheme.color!;
      final sheet = theme.bottomSheetTheme.backgroundColor!;
      final dialog = theme.dialogTheme.backgroundColor!;
      final textSurfaces = <String, Color>{
        'surface': c.surface,
        'background': bg,
        'card': card,
        'sheet': sheet,
        'dialog': dialog,
        'surfaceContainer': c.surfaceContainer,
        'surfaceContainerHigh': c.surfaceContainerHigh,
      };

      group('$where text', () {
        test('primary and supporting text meet AA on every surface', () {
          for (final s in textSurfaces.entries) {
            expectRatio(c.onSurface, s.value, 4.5, 'onSurface/${s.key}', where);
            expectRatio(
              c.onSurfaceVariant,
              s.value,
              4.5,
              'onSurfaceVariant/${s.key}',
              where,
            );
          }
          expectRatio(tokens.textTertiary, c.surface, 4.5, 'tertiary', where);
          expectRatio(tokens.textTertiary, card, 4.5, 'tertiary/card', where);
          final hint = theme.inputDecorationTheme.hintStyle!.color!;
          for (final s in {'card': card, 'sheet': sheet}.entries) {
            expectRatio(hint, s.value, 4.5, 'hint/${s.key}', where);
          }
        });

        test('text-bearing accents meet AA on every surface', () {
          final accents = <String, Color>{
            'primary': c.primary,
            'error': c.error,
            'success': tokens.success,
            'warning': tokens.warning,
            'info': tokens.info,
            'income': tokens.income,
            'expense': tokens.expense,
          };
          for (final a in accents.entries) {
            for (final s in textSurfaces.entries) {
              expectRatio(a.value, s.value, 4.5, '${a.key}/${s.key}', where);
            }
          }
        });

        test('decorative accents are visible on the surface', () {
          expectRatio(c.secondary, c.surface, 3.0, 'secondary', where);
          expectRatio(c.tertiary, c.surface, 3.0, 'tertiary', where);
        });
      });

      group('$where fills', () {
        test('"on" colours meet AA on their fill', () {
          expectRatio(c.onPrimary, c.primary, 4.5, 'onPrimary', where);
          expectRatio(c.onSecondary, c.secondary, 4.5, 'onSecondary', where);
          expectRatio(c.onTertiary, c.tertiary, 4.5, 'onTertiary', where);
          expectRatio(c.onError, c.error, 4.5, 'onError', where);
          expectRatio(
            c.onPrimaryContainer,
            c.primaryContainer,
            4.5,
            'onPrimaryContainer',
            where,
          );
          expectRatio(
            c.onSecondaryContainer,
            c.secondaryContainer,
            4.5,
            'onSecondaryContainer',
            where,
          );
          expectRatio(
            c.onTertiaryContainer,
            c.tertiaryContainer,
            4.5,
            'onTertiaryContainer',
            where,
          );
          expectRatio(
            c.onErrorContainer,
            c.errorContainer,
            4.5,
            'onErrorContainer',
            where,
          );
          expectRatio(
            c.onInverseSurface,
            c.inverseSurface,
            4.5,
            'onInverseSurface',
            where,
          );
          expectRatio(
            c.inversePrimary,
            c.inverseSurface,
            4.5,
            'inversePrimary (snackbar action)',
            where,
          );
        });

        test('every status tone is legible on its own container', () {
          for (final tone in AppTone.values) {
            final t = tokens.tone(tone);
            expectRatio(
              t.onContainer,
              t.container,
              4.5,
              'on${tone.name}Container',
              where,
            );
          }
        });

        test('disabled buttons stay understandable', () {
          final style = theme.filledButtonTheme.style!;
          const disabled = {WidgetState.disabled};
          final fill = over(style.backgroundColor!.resolve(disabled)!, card);
          final label = over(style.foregroundColor!.resolve(disabled)!, fill);
          expectRatio(label, fill, 2.5, 'disabled label', where);
        });
      });

      group('$where surfaces and outlines', () {
        test('outlines and hairlines are visible', () {
          expectRatio(c.outline, c.surface, 3.0, 'outline', where);
          if (authored) return;
          expectRatio(c.outlineVariant, c.surface, 1.5, 'hairline', where);
          expectRatio(c.outlineVariant, card, 1.5, 'hairline/card', where);
          expectRatio(
            theme.bottomSheetTheme.dragHandleColor!,
            sheet,
            3.0,
            'drag handle',
            where,
          );
        });

        // Fields are underlines with no fill (spec §1.4), so the line alone
        // marks the field: 3:1 on every surface a field sits on (WCAG
        // 1.4.11), and its label is never the brand colour.
        test('field underlines are 3:1 on every surface', () {
          final input = theme.inputDecorationTheme;
          expect(input.filled, isFalse, reason: '$where fields are filled');
          final enabled = input.enabledBorder!;
          expect(enabled, isA<UnderlineInputBorder>(), reason: where);
          for (final s in {
            'background': bg,
            'card': card,
            'sheet': sheet,
            'dialog': dialog,
          }.entries) {
            expectRatio(
              enabled.borderSide.color,
              s.value,
              3.0,
              'field underline/${s.key}',
              where,
            );
          }
          final label = input.floatingLabelStyle!;
          for (final states in [
            <WidgetState>{},
            {WidgetState.focused},
          ]) {
            final color = WidgetStateProperty.resolveAs<TextStyle>(
              label,
              states,
            ).color;
            expect(color, isNot(c.primary), reason: '$where label $states');
            expect(
              color,
              isNot(theme.extension<LineTokens>()!.brand),
              reason: '$where label $states',
            );
          }
        });

        // Reports draws its bars flat on the page: the lead in primary,
        // the rest (and a zero day's tick) in onSurfaceVariant (UX-070,
        // WCAG 1.4.11). The outline is not enough on the light page.
        test('chart bars meet the 3:1 non-text floor on the page', () {
          for (final s in {'background': bg, 'surface': c.surface}.entries) {
            expectRatio(c.primary, s.value, 3.0, 'lead bar/${s.key}', where);
            expectRatio(
              c.onSurfaceVariant,
              s.value,
              3.0,
              'other bars/${s.key}',
              where,
            );
          }
        });

        test('the surface hierarchy is visible', () {
          expectRatio(card, bg, 1.05, 'card/background', where);
          if (authored) return;
          expectRatio(
            theme.progressIndicatorTheme.linearTrackColor!,
            card,
            1.3,
            'progress track/card',
            where,
          );
        });
      });

      group('$where navigation bar', () {
        final nav = theme.navigationBarTheme;
        final navBg = nav.backgroundColor!;
        final indicator = nav.indicatorColor!;
        const selected = {WidgetState.selected};
        const unselected = <WidgetState>{};

        test('indicator, icons and labels are legible', () {
          expectRatio(
            indicator,
            navBg,
            brightness == Brightness.dark ? 1.8 : 1.4,
            'indicator/bar',
            where,
          );
          expectRatio(
            nav.iconTheme!.resolve(selected)!.color!,
            indicator,
            4.5,
            'selected icon/indicator',
            where,
          );
          expectRatio(
            nav.iconTheme!.resolve(unselected)!.color!,
            navBg,
            4.5,
            'unselected icon/bar',
            where,
          );
          expectRatio(
            nav.labelTextStyle!.resolve(selected)!.color!,
            navBg,
            4.5,
            'selected label/bar',
            where,
          );
          expectRatio(
            nav.labelTextStyle!.resolve(unselected)!.color!,
            navBg,
            4.5,
            'unselected label/bar',
            where,
          );
        });
      });
    }
  }
}
