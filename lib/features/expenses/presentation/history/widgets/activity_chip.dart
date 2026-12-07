import 'package:flutter/material.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/theme/line_tokens.dart';

/// A chip on Activity (spec §1.4, §3.3): 48 dp, fully round, outlined
/// 1.5 dp in `track`; chosen, filled `fg` with `bg` text. A removable chip
/// ("Fuel ×") is always drawn chosen and ends in an × (spec §3.3 empty
/// state). Pressed it scales to 0.96 over 120 ms (spec §5); the choice
/// itself shows at once and colours never animate.
class ActivityChip extends StatefulWidget {
  final String label;
  final bool selected;

  /// Ends the chip in an × and makes tapping it remove the filter.
  final bool removable;

  /// What a screen reader says, when not [label] ("Remove filter: Fuel").
  final String? semanticsLabel;

  /// A small figure after the label: how many expenses the choice leaves
  /// (the Sort and filter sheet's live counts).
  final int? count;

  /// Before the label (the calendar on "Dates…").
  final IconData? icon;
  final VoidCallback onTap;

  const ActivityChip({
    super.key,
    required this.label,
    this.selected = false,
    this.removable = false,
    this.semanticsLabel,
    this.count,
    this.icon,
    required this.onTap,
  });

  @override
  State<ActivityChip> createState() => _ActivityChipState();
}

class _ActivityChipState extends State<ActivityChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final on = widget.selected || widget.removable;
    final fg = theme.colorScheme.onSurface;
    final ink = on ? theme.scaffoldBackgroundColor : fg;
    final shape = StadiumBorder(
      side: BorderSide(color: on ? fg : line.track, width: LineShapes.border),
    );
    final reduced = AppMotion.isReduced(context);
    return Semantics(
      button: true,
      selected: widget.removable ? null : widget.selected,
      label:
          widget.semanticsLabel ??
          (widget.count == null
              ? widget.label
              : '${widget.label}, ${widget.count} '
                    '${widget.count == 1 ? 'expense' : 'expenses'}'),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed && !reduced ? 0.96 : 1,
        duration: reduced ? Duration.zero : AppMotion.micro,
        curve: AppMotion.lineOut,
        child: Material(
          color: on ? fg : Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            splashFactory: NoSplash.splashFactory,
            highlightColor: on ? Colors.transparent : line.raised,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 16,
                  end: widget.removable ? 12 : 16,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 18, color: ink),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      widget.label,
                      maxLines: 1,
                      softWrap: false,
                      style: (theme.textTheme.titleSmall ?? const TextStyle())
                          .copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                    ),
                    if (widget.count != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${widget.count}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: on ? ink : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (widget.removable) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.close_rounded, size: 18, color: ink),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
