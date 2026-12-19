import 'package:flutter/material.dart';
import '../../../../core/category_icons/category_glyph.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../../l10n/l10n.dart';

/// One category as Activity draws it (spec: categories are ink, colour is
/// kept for money): the 22 dp ink icon, the name with a "Custom" tag when
/// the person made it, an optional line under it, and what ends the row.
/// At least 60 dp tall with a hairline above; the whole row is one button
/// that settles to 0.98 over 120 ms when pressed (in place with reduced
/// motion). Without [onTap] it is plain text.
class CategoryInkRow extends StatefulWidget {
  final ExpenseCategory category;

  /// The line under the name ("Used by 4 expenses").
  final String? sub;

  /// After the text: a pencil ([CategoryEditMark]), a tick, or nothing.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Muted icon and name (an archived category).
  final bool quiet;

  /// The row is a choice in a radio group (Choose a category).
  final bool? selected;

  /// What the row does, after its name ("Edit").
  final String? hint;

  /// No hairline above (the first row of a list).
  final bool first;

  const CategoryInkRow({
    super.key,
    required this.category,
    this.sub,
    this.trailing,
    this.onTap,
    this.quiet = false,
    this.selected,
    this.hint,
    this.first = false,
  });

  /// "Used by 4 expenses", "Used by 1 expense", or "Not used yet".
  static String usedBy(int? count) => count == null || count == 0
      ? L10n.current.categoryNotUsedYet
      : L10n.current.categoryUsedBy(count);

  @override
  State<CategoryInkRow> createState() => _CategoryInkRowState();
}

class _CategoryInkRowState extends State<CategoryInkRow> {
  bool _pressed = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final c = widget.category;
    final custom = !c.isSystem;
    final label = [
      c.name,
      if (custom) context.l10n.categoryCustomSpoken,
      ?widget.sub?.toLowerCase(),
    ].join(context.l10n.commonListSeparator);

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            CategoryIcon(
              c.icon,
              color: widget.quiet ? muted : ink,
              name: c.name,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: 2,
                    children: [
                      Text(
                        c.name,
                        style: LineType.rowTitle.copyWith(
                          color: ink,
                          fontWeight: widget.selected == true
                              ? FontWeight.w800
                              : null,
                        ),
                      ),
                      if (custom) const _CustomTag(),
                    ],
                  ),
                  if (widget.sub != null)
                    Text(
                      widget.sub!,
                      style: LineType.meta.copyWith(color: muted),
                    ),
                ],
              ),
            ),
            if (widget.trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              IconTheme.merge(
                data: IconThemeData(color: muted, size: 18),
                child: widget.trailing!,
              ),
            ],
          ],
        ),
      ),
    );

    final framed = DecoratedBox(
      decoration: BoxDecoration(
        border: widget.first ? null : Border(top: BorderSide(color: line.hair)),
      ),
      child: row,
    );

    final onTap = widget.onTap;
    if (onTap == null) {
      return Semantics(label: label, excludeSemantics: true, child: framed);
    }
    final reduced = AppMotion.isReduced(context);
    return Semantics(
      button: widget.selected == null,
      inMutuallyExclusiveGroup: widget.selected != null,
      checked: widget.selected,
      label: label,
      hint: widget.hint,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          onHighlightChanged: _press,
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedScale(
            scale: _pressed && !reduced ? AppMotion.pressedScale : 1,
            duration: reduced ? Duration.zero : AppMotion.micro,
            curve: AppMotion.lineOut,
            child: framed,
          ),
        ),
      ),
    );
  }
}

/// The end of a row that opens its edit sheet (the spec): a pencil in a
/// 36 dp `raised` circle, the mark people read as "edit". It presses with
/// the row. In dark themes a hairline rings it, as the fill sits close to
/// the ground.
class CategoryEditMark extends StatelessWidget {
  const CategoryEditMark({super.key});

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: Container(
        key: const Key('categoryEditMark'),
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: line.raised,
          shape: BoxShape.circle,
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: Icon(
          Icons.edit_outlined,
          size: 18,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// "Custom": a 22 dp outline tag after a name the person made.
class _CustomTag extends StatelessWidget {
  const _CustomTag();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: context.line.track, width: 1.5),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text(
            context.l10n.categoryCustomBadge,
            style: TextStyle(
              fontSize: 12,
              height: 1,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
