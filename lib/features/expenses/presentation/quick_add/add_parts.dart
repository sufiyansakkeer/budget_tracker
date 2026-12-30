import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/category_icons/category_glyph.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/expense_category.dart';
import 'add_copy.dart';
import '../../../../l10n/l10n.dart';

// The parts the New expense sheet and the full expense form share (spec
// §3.2): the ink chip, the most-used category row with More, and Paid's
// Now | Pay later segments.

/// A chip (spec §1.4, §3.2.4): 48 dp, fully round, a 1.5 dp `track`
/// border, its icon and label in `fg`; chosen, `fg` with `bg` icon and
/// text. Pressing scales it to 0.96 over
/// 160 ms (spec §5 demo 3); the choice itself shows at once.
class AddChip extends StatefulWidget {
  final String label;
  final String? semanticsLabel;
  final IconData? icon;

  /// Drawn in place of [icon], in the chip's ink (a category's own icon).
  final Widget? leading;

  /// After the label: the × of a removable chip ("#work ×").
  final IconData? trailingIcon;

  /// Draws a 2 dp ink outline: the tag a duplicate was caught as.
  final bool outlined;

  /// Null: an action, not a choice.
  final bool? selected;
  final bool compact;
  final String? tooltip;
  final VoidCallback onTap;

  const AddChip({
    super.key,
    required this.label,
    this.semanticsLabel,
    this.icon,
    this.leading,
    this.trailingIcon,
    this.outlined = false,
    this.selected,
    this.compact = false,
    this.tooltip,
    required this.onTap,
  });

  @override
  State<AddChip> createState() => _AddChipState();
}

class _AddChipState extends State<AddChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final on = widget.selected ?? false;
    final ink = on
        ? theme.scaffoldBackgroundColor
        : theme.colorScheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LineShapes.round),
      side: on || widget.outlined
          ? BorderSide(
              color: theme.colorScheme.onSurface,
              width: widget.outlined ? 2 : 1.5,
            )
          : BorderSide(color: line.track, width: 1.5),
    );
    final reduced = AppMotion.isReduced(context);
    // One node: the chip's name, its state, and the ink well's tap and
    // focus.
    Widget chip = MergeSemantics(
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: widget.semanticsLabel ?? widget.label,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.96 : 1,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 160),
          curve: AppMotion.lineOut,
          child: Material(
            color: on ? theme.colorScheme.onSurface : Colors.transparent,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (v) => setState(() => _pressed = v),
              splashFactory: NoSplash.splashFactory,
              highlightColor: on ? Colors.transparent : line.raised,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    widget.icon == null && widget.leading == null ? 16 : 12,
                    0,
                    14,
                    0,
                  ),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      // Centred when it is given a width to fill.
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.leading != null) ...[
                          IconTheme(
                            data: IconThemeData(color: ink, size: 18),
                            child: widget.leading!,
                          ),
                          const SizedBox(width: 6),
                        ] else if (widget.icon != null) ...[
                          Icon(widget.icon, size: 18, color: ink),
                          const SizedBox(width: 6),
                        ],
                        // Shrinks with an ellipsis in a bounded row, so
                        // the × always shows.
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (theme.textTheme.titleSmall ??
                                        const TextStyle())
                                    .copyWith(
                                      fontSize: widget.compact ? 14 : 15,
                                      fontWeight: FontWeight.w600,
                                      color: ink,
                                    ),
                          ),
                        ),
                        if (widget.trailingIcon != null) ...[
                          const SizedBox(width: 6),
                          Icon(widget.trailingIcon, size: 16, color: ink),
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
    if (widget.tooltip != null) {
      chip = Tooltip(
        message: widget.tooltip!,
        excludeFromSemantics: true,
        child: chip,
      );
    }
    return chip;
  }
}

/// The most used categories as chips in one scrolling row (spec §3.2.4),
/// plus the one chosen from the full list when it is not among them, and
/// More.
class AddCategoryChoice extends StatelessWidget {
  final bool loaded;
  final List<ExpenseCategory> frequent;
  final List<ExpenseCategory> all;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onMore;

  /// Starts each chip's key ("quick" gives `quickCategory_food`).
  final String keyPrefix;

  /// Around the row; the sheet's chips start at its 20 dp edge.
  final EdgeInsets padding;

  const AddCategoryChoice({
    super.key,
    this.keyPrefix = 'quick',
    this.padding = const EdgeInsets.fromLTRB(20, 10, 20, 2),
    required this.loaded,
    required this.frequent,
    required this.all,
    required this.selectedId,
    required this.onSelected,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return Padding(
        padding: padding,
        child: Shimmer(
          semanticsLabel: context.l10n.addLoadingCategories,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final w in [88.0, 104.0, 72.0, 96.0])
                SkeletonBox(width: w, height: 48, radius: LineShapes.round),
            ],
          ),
        ),
      );
    }
    final shown = [...frequent];
    if (selectedId != null && !shown.any((c) => c.id == selectedId)) {
      for (final c in all) {
        if (c.id == selectedId) shown.add(c);
      }
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AddCopy.categories,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          children: [
            for (final c in shown) ...[
              AddChip(
                key: Key('${keyPrefix}Category_${c.id}'),
                label: c.name,
                // The spec's 18 dp; chosen, its solid (spec §1.5).
                leading: CategoryIcon(
                  c.icon,
                  size: CategoryIcon.chip,
                  selected: c.id == selectedId,
                  name: c.name,
                ),
                selected: c.id == selectedId,
                onTap: () => onSelected(c.id),
              ),
              const SizedBox(width: 8),
            ],
            AddChip(
              key: Key('${keyPrefix}Category_all'),
              label: AddCopy.more,
              semanticsLabel: AddCopy.allCategories,
              icon: Icons.more_horiz_rounded,
              tooltip: AddCopy.allCategories,
              onTap: onMore,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Paid" and its two segments, Now | Pay later (spec §3.2.5): a radio
/// group of 48 dp segments, the chosen one `fg`. From 1.5× text "Paid"
/// moves above, and the segments stay on one line.
class AddPaidChoice extends StatelessWidget {
  final bool payLater;
  final ValueChanged<bool> onChanged;

  /// Starts each segment's key ("quick" gives `quickPaid_now`).
  final String keyPrefix;

  /// Off for a bill payment, which can't go on a tab.
  final bool laterEnabled;

  const AddPaidChoice({
    super.key,
    required this.payLater,
    required this.onChanged,
    this.keyPrefix = 'quick',
    this.laterEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final label = ExcludeSemantics(
      child: Text(
        AddCopy.paid,
        style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: muted,
        ),
      ),
    );
    final segments = Semantics(
      container: true,
      explicitChildNodes: true,
      label: AddCopy.paid,
      child: _AddSegments(
        payLater: payLater,
        onChanged: onChanged,
        keyPrefix: keyPrefix,
        laterEnabled: laterEnabled,
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(1) >= 1.5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, const SizedBox(height: 4), segments],
      );
    }
    return Row(
      children: [
        label,
        const SizedBox(width: 10),
        Expanded(child: segments),
      ],
    );
  }
}

class _AddSegments extends StatelessWidget {
  final bool payLater;
  final ValueChanged<bool> onChanged;
  final String keyPrefix;
  final bool laterEnabled;

  const _AddSegments({
    required this.payLater,
    required this.onChanged,
    required this.keyPrefix,
    required this.laterEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Equal halves, unless a label needs more: then each gets its own
        // width and they share what is left; never two lines.
        double need(String s) {
          final p = TextPainter(
            text: TextSpan(
              text: s,
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final w = p.width + 28 + 4;
          p.dispose();
          return w;
        }

        final a = need(AddCopy.paidNow);
        final b = need(AddCopy.paidLater);
        final room = constraints.maxWidth;
        final int flexA;
        final int flexB;
        if (math.max(a, b) * 2 <= room) {
          flexA = flexB = 1;
        } else {
          final spare = math.max(0.0, room - a - b) / 2;
          flexA = ((a + spare) * 10).round();
          flexB = ((b + spare) * 10).round();
        }
        return Row(
          children: [
            Expanded(
              flex: flexA,
              child: _AddSegment(
                key: Key('${keyPrefix}Paid_now'),
                label: AddCopy.paidNow,
                selected: !payLater,
                first: true,
                style: style,
                onTap: () => onChanged(false),
              ),
            ),
            Expanded(
              flex: flexB,
              child: _AddSegment(
                key: Key('${keyPrefix}Paid_later'),
                label: AddCopy.paidLater,
                selected: payLater,
                first: false,
                style: style,
                onTap: laterEnabled ? () => onChanged(true) : null,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AddSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final bool first;
  final TextStyle style;
  final VoidCallback? onTap;

  const _AddSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.first,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    const r = Radius.circular(LineShapes.round);
    final shape = RoundedRectangleBorder(
      borderRadius: first
          ? const BorderRadiusDirectional.horizontal(start: r)
          : const BorderRadiusDirectional.horizontal(end: r),
      side: BorderSide(color: selected ? fg : line.track, width: 1.5),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: onTap != null,
      button: false,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        pressedScale: 0.98,
        child: Material(
          color: selected ? fg : Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            highlightColor: selected ? Colors.transparent : line.raised,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: style.copyWith(
                        color: selected
                            ? theme.scaffoldBackgroundColor
                            : onTap == null
                            ? theme.colorScheme.onSurfaceVariant
                            : fg,
                      ),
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
}
