import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';

/// One list row on Home: shape | title over sub | amount over state, and
/// a chevron when it opens something.
/// At least 60 dp tall; the whole row is one button with one sentence.
/// Used by Coming up and Pay later so the two lists read alike.
class LineListRow extends StatefulWidget {
  /// The whole row, spoken (already through `CurrencyFormatter.forSpeech`).
  final String semantics;
  final Widget leading;
  final String title;
  final String? sub;
  final String? amount;
  final String? state;

  /// The state in ink, not muted (overdue, not set aside).
  final bool loud;
  final VoidCallback? onTap;

  /// The room the leading shape gets (24 dp; a closed day's small platform
  /// is wider).
  final double leadingWidth;

  const LineListRow({
    super.key,
    required this.semantics,
    required this.leading,
    required this.title,
    this.sub,
    this.amount,
    this.state,
    this.loud = false,
    this.onTap,
    this.leadingWidth = 24,
  });

  @override
  State<LineListRow> createState() => _LineListRowState();
}

class _LineListRowState extends State<LineListRow> {
  final FocusNode _node = FocusNode(debugLabel: 'line list row');
  bool _pressed = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  /// Focus first, so closing a sheet the tap opened returns focus here.
  void _tap() {
    _node.requestFocus();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    final onTap = widget.onTap == null ? null : _tap;

    return Semantics(
      button: true,
      label: widget.semantics,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          focusNode: _node,
          onTap: onTap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedScale(
            scale: _pressed && !reduced ? 0.98 : 1,
            duration: reduced ? Duration.zero : AppMotion.micro,
            curve: AppMotion.lineOut,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: line.hair)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: widget.leadingWidth,
                        child: Center(child: widget.leading),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              style: LineType.rowTitle.copyWith(
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                            if (widget.sub != null)
                              Text(
                                widget.sub!,
                                style: LineType.meta.copyWith(color: muted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.amount != null)
                            Text(
                              widget.amount!,
                              style: AppTypography.figureAt(
                                type.moneyBody,
                                size: 16,
                                weight: FontWeight.w800,
                              ).copyWith(color: ink),
                            ),
                          if (widget.state != null)
                            Text(
                              widget.state!,
                              textAlign: TextAlign.end,
                              style: LineType.status.copyWith(
                                color: widget.loud ? ink : muted,
                              ),
                            ),
                        ],
                      ),
                      // It opens something: a chevron says so.
                      if (onTap != null) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: muted,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
