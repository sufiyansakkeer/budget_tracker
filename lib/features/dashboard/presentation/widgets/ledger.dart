import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';

/// One line of a [Ledger]: a label, its figure, and an optional operator
/// ("−", "=") set in front of the label.
class LedgerLine {
  final String label;
  final String value;
  final String? op;

  /// Set in the muted colour (a secondary line).
  final bool muted;

  /// The result line: a heavier rule above it, as under a sum.
  final bool result;

  /// The figure's colour; defaults to ink.
  final Color? valueColor;

  const LedgerLine(
    this.label,
    this.value, {
    this.op,
    this.muted = false,
    this.result = false,
    this.valueColor,
  });
}

/// Figures as a short sum on the page (Home): label at the start, figure at
/// the end edge, a hairline between lines and a heavier rule above the
/// result. Not a card. Each line is read as one phrase by screen readers.
class Ledger extends StatelessWidget {
  final List<LedgerLine> lines;

  const Ledger({super.key, required this.lines});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labelStyle = theme.textTheme.bodyMedium;
    final valueStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // A figure never wraps or clips: past 60% of the width (huge amounts at
    // large text) it scales down instead.
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < lines.length; i++)
            _row(
              context,
              lines[i],
              first: i == 0,
              maxValueWidth: constraints.maxWidth * 0.6,
              labelStyle,
              valueStyle,
              scheme,
            ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    LedgerLine line,
    TextStyle? labelStyle,
    TextStyle? valueStyle,
    ColorScheme scheme, {
    required bool first,
    required double maxValueWidth,
  }) {
    final muted = scheme.onSurfaceVariant;
    final border = first
        ? null
        : Border(
            top: BorderSide(
              color: line.result ? scheme.onSurface : scheme.outlineVariant,
              width: line.result ? 1.5 : 1,
            ),
          );
    return Semantics(
      container: true,
      label: CurrencyFormatter.forSpeech(
        '${line.op == '−' ? 'minus ' : ''}${line.label}, ${line.value}',
      ),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(border: border),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.smd - 2),
          child: Row(
            children: [
              if (line.op != null)
                SizedBox(
                  // Grows with the text, so the sign never touches its label.
                  width: MediaQuery.textScalerOf(context).scale(AppSpacing.mlg),
                  child: Text(
                    line.op!,
                    style: labelStyle?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Expanded(
                child: Text(
                  line.label,
                  style: labelStyle?.copyWith(color: line.muted ? muted : null),
                ),
              ),
              const SizedBox(width: AppSpacing.smd),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxValueWidth),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    line.value,
                    maxLines: 1,
                    style: valueStyle?.copyWith(color: line.valueColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
