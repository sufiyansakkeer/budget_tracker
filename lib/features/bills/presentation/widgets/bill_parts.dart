import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';

/// A text link in the spec's grammar (§1.4): `fg` words, 15/600, under a
/// 2 dp `brand` underline, with a 48 dp target. [semanticLabel] names it
/// for screen readers when the words alone are too short ("Change" →
/// "Change budget").
class BillTextLink extends StatelessWidget {
  final String label;
  final String? semanticLabel;
  final VoidCallback? onPressed;

  const BillTextLink({
    super.key,
    required this.label,
    this.semanticLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Semantics(
      button: true,
      label: CurrencyFormatter.speechLabel(semanticLabel ?? label),
      excludeSemantics: true,
      onTap: onPressed,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          foregroundColor: ink,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        child: Text(
          label,
          style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: ink,
            decoration: TextDecoration.underline,
            decorationColor: context.line.brand,
            decorationThickness: 2,
          ),
        ),
      ),
    );
  }
}

/// One answer of a [BillChoice].
typedef BillChoiceOption<T> = ({T value, String label});

/// A short set of exclusive answers (spec §3.2, the "Paid" grammar): one
/// row of segments when every label fits at its own width, otherwise
/// (large text, long budget names) the same answers as chips that wrap
/// onto two rows, so no label is ever cut. [disabled] answers are shown
/// but can't be picked; say why next to the group.
class BillChoice<T> extends StatelessWidget {
  /// The group's name, for screen readers.
  final String label;
  final List<BillChoiceOption<T>> options;
  final T selected;
  final Set<T> disabled;
  final ValueChanged<T> onChanged;

  const BillChoice({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    this.disabled = const {},
    required this.onChanged,
  });

  /// Each segment's inner padding at the sides.
  static const double _segmentPad = 8;

  /// From this text scale on, the answers always wrap as chips.
  static const double wrapScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final style = (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double need(String s) {
            final p = TextPainter(
              text: TextSpan(
                text: s,
                style: DefaultTextStyle.of(context).style.merge(style),
              ),
              textDirection: Directionality.of(context),
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            final w = p.width;
            p.dispose();
            // The segment's padding and outline.
            return w + 2 * _segmentPad + 3;
          }

          final widest = options.map((o) => need(o.label)).fold(0.0, _max);
          final fits =
              scaler.scale(1) < wrapScale &&
              widest * options.length <= constraints.maxWidth;
          if (fits) {
            return SizedBox(
              width: double.infinity,
              child: SegmentedButton<T>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: _segmentPad),
                  ),
                ),
                segments: [
                  for (final o in options)
                    ButtonSegment<T>(
                      value: o.value,
                      enabled: !disabled.contains(o.value),
                      label: Text(
                        o.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                ],
                selected: {selected},
                onSelectionChanged: (s) => onChanged(s.first),
              ),
            );
          }
          return Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final o in options)
                ChoiceChip(
                  label: Text(o.label),
                  selected: o.value == selected,
                  onSelected: disabled.contains(o.value)
                      ? null
                      : (_) => onChanged(o.value),
                ),
            ],
          );
        },
      ),
    );
  }

  static double _max(double a, double b) => a > b ? a : b;
}
