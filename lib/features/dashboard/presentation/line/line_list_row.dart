import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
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

  /// The shape goes above the words instead of beside them, so the words
  /// keep the row's width (a closed day's small platform is 96 dp wide).
  final bool leadingAbove;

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
    this.leadingAbove = false,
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
    final large = AppSizes.isLargeText(context);
    final titleStyle = LineType.rowTitle.copyWith(
      fontWeight: FontWeight.w700,
      color: ink,
    );
    final amountStyle = AppTypography.figureAt(
      type.moneyBody,
      size: 16,
      weight: FontWeight.w800,
    ).copyWith(color: ink);
    final stateStyle = LineType.status.copyWith(
      color: widget.loud ? ink : muted,
    );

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
                  child: _below(
                    large
                        ? _stacked(
                            context,
                            onTap: onTap,
                            muted: muted,
                            titleStyle: titleStyle,
                            amountStyle: amountStyle,
                            stateStyle: stateStyle,
                          )
                        : Row(
                            children: [
                              if (!widget.leadingAbove) ...[
                                SizedBox(
                                  width: 24,
                                  child: Center(child: widget.leading),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(widget.title, style: titleStyle),
                                    if (widget.sub != null)
                                      Text(
                                        widget.sub!,
                                        style: LineType.meta.copyWith(
                                          color: muted,
                                        ),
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
                                    Text(widget.amount!, style: amountStyle),
                                  if (widget.state != null)
                                    Text(
                                      widget.state!,
                                      textAlign: TextAlign.end,
                                      style: stateStyle,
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
      ),
    );
  }

  /// [words] under the shape with [LineListRow.leadingAbove]; as they are
  /// otherwise.
  Widget _below(Widget words) => widget.leadingAbove
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [widget.leading, const SizedBox(height: 8), words],
        )
      : words;

  /// At large text the row is one start-aligned column, so the title gets
  /// the whole width and no word is split: the title, then the amount and
  /// its state on one line ("₹2,200 · Set aside"), then the sub with its
  /// dates kept whole. The shape and the chevron stay at the two ends,
  /// beside the title's first line.
  Widget _stacked(
    BuildContext context, {
    required VoidCallback? onTap,
    required Color muted,
    required TextStyle titleStyle,
    required TextStyle amountStyle,
    required TextStyle stateStyle,
  }) {
    final firstLine = MediaQuery.textScalerOf(
      context,
    ).scale(titleStyle.fontSize! * titleStyle.height!);
    final amount = widget.amount;
    final state = widget.state;
    final sub = widget.sub;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.leadingAbove) ...[
          SizedBox(
            width: 24,
            height: firstLine,
            child: Center(child: widget.leading),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.title, style: titleStyle),
              if (amount != null || state != null)
                Text.rich(
                  TextSpan(
                    children: [
                      if (amount != null) TextSpan(text: amount),
                      if (amount != null && state != null)
                        TextSpan(
                          text: ' · ',
                          style: stateStyle.copyWith(color: muted),
                        ),
                      if (state != null)
                        TextSpan(text: state, style: stateStyle),
                    ],
                  ),
                  style: amountStyle,
                ),
              if (sub != null)
                Text(
                  AppDates.keepTogether(sub),
                  style: LineType.meta.copyWith(color: muted),
                ),
            ],
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 4),
          SizedBox(
            height: firstLine,
            child: Center(
              child: Icon(
                Icons.chevron_right_rounded,
                size: AppSizes.inlineIcon(context, 18),
                color: muted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
