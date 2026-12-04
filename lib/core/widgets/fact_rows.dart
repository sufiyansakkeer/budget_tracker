import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../currency/currency_formatter.dart';
import '../theme/line_tokens.dart';

/// One fact on a details screen (C4): a muted label at the start and its
/// value at the end, with an optional muted [sub] under the value and an
/// optional [trailing] action (a text link) after it.
///
/// Give [value] for plain text, or [child] for anything else (tag chips).
class FactRow {
  final Key? key;
  final String label;
  final String? value;
  final Widget? child;
  final String? sub;
  final Widget? trailing;

  /// The value's colour when it carries a state (paid, missing).
  final Color? valueColor;

  /// Makes the whole row a button (a fact that opens what it names).
  final VoidCallback? onTap;

  const FactRow({
    this.key,
    required this.label,
    this.value,
    this.child,
    this.sub,
    this.trailing,
    this.valueColor,
    this.onTap,
  }) : assert(value != null || child != null);
}

/// A details screen's facts: each a 48 dp row, a hairline between rows, no
/// icons (the label already says what the fact is).
class FactRows extends StatelessWidget {
  final List<FactRow> rows;

  const FactRows({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final hair = context.line.hair;
    // At large text sizes the value goes under its label, so neither is
    // squeezed to a few letters a line.
    final stacked = AppSizes.isLargeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in rows.indexed)
          _tappable(
            context,
            row,
            DecoratedBox(
              key: row.key,
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: hair)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.touchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        // The label and its value are one fact to a screen
                        // reader ("Date, Wed 2 Dec 2026").
                        child: MergeSemantics(
                          child: _fact(row, stacked, ink, muted),
                        ),
                      ),
                      if (row.trailing != null) ...[
                        const SizedBox(width: 12),
                        row.trailing!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fact(FactRow row, bool stacked, Color ink, Color muted) {
    final align = stacked ? TextAlign.start : TextAlign.end;
    final label = Text(
      row.label,
      style: TextStyle(fontSize: 15, height: 1.45, color: muted),
    );
    final value = Column(
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        row.child ??
            Text(
              row.value!,
              textAlign: align,
              semanticsLabel: CurrencyFormatter.forSpeech(row.value!),
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: row.valueColor ?? ink,
              ),
            ),
        if (row.sub != null)
          Text(
            row.sub!,
            textAlign: align,
            style: TextStyle(fontSize: 13, height: 1.35, color: muted),
          ),
      ],
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, value],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label,
        const SizedBox(width: 16),
        Expanded(child: value),
      ],
    );
  }

  Widget _tappable(BuildContext context, FactRow row, Widget child) {
    final onTap = row.onTap;
    if (onTap == null) return child;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          highlightColor: context.line.raised,
          splashFactory: NoSplash.splashFactory,
          child: child,
        ),
      ),
    );
  }
}
