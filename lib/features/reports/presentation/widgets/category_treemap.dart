import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../expenses/presentation/widgets/category_visuals.dart';
import '../../domain/entities/category_analytics.dart';

/// Splits [area] into one rectangle per value, each with the value's share
/// of the area: the first value takes its share along the longer side and
/// the rest are laid out the same way in what remains. Values are drawn in
/// the order given (largest first reads best). Empty when nothing is above
/// zero.
List<Rect> treemapLayout(List<double> values, Rect area) {
  final total = values.fold<double>(0, (sum, v) => sum + (v > 0 ? v : 0));
  if (total <= 0) return const [];
  final rects = <Rect>[];
  var rest = area;
  var remaining = total;
  for (var i = 0; i < values.length; i++) {
    final v = values[i] > 0 ? values[i] : 0.0;
    if (i == values.length - 1 || remaining <= 0) {
      rects.add(rest);
      break;
    }
    final share = v / remaining;
    if (rest.width >= rest.height) {
      final w = rest.width * share;
      rects.add(Rect.fromLTWH(rest.left, rest.top, w, rest.height));
      rest = Rect.fromLTWH(
        rest.left + w,
        rest.top,
        rest.width - w,
        rest.height,
      );
    } else {
      final h = rest.height * share;
      rects.add(Rect.fromLTWH(rest.left, rest.top, rest.width, h));
      rest = Rect.fromLTWH(
        rest.left,
        rest.top + h,
        rest.width,
        rest.height - h,
      );
    }
    remaining -= v;
  }
  return rects;
}

/// Where the money went, as areas: one block per category in its own
/// colour, sized by its share. The six largest get a block each; the rest
/// share "Other". Kept below C4's "Where it went" (decision D5), which
/// already states every amount and share, so the blocks carry names only
/// (each figure once per screen) and a screen reader hears the names.
class CategoryTreemap extends StatelessWidget {
  final List<CategoryAnalytics> analytics;

  const CategoryTreemap({super.key, required this.analytics});

  static const int _blocks = 6;
  // Blueprint .tm: 220 high.
  static const double _height = 220;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ranked = [...analytics]
      ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    final top = ranked.take(_blocks).toList();
    final otherAmount = ranked
        .skip(_blocks)
        .fold<double>(0, (sum, a) => sum + a.totalAmount);
    final others = ranked.length - _blocks;
    final blocks = [
      for (final a in top)
        (
          'treemap_${a.categoryId}',
          a.categoryName,
          a.totalAmount,
          CategoryVisuals.adaptiveColor(context, a.colorHex),
          a.categoryName,
        ),
      if (otherAmount > 0)
        (
          'treemap_other',
          '+$others',
          otherAmount,
          theme.colorScheme.outline,
          '$others more ${others == 1 ? 'category' : 'categories'}',
        ),
    ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final rects = treemapLayout([
              for (final b in blocks) b.$3,
            ], Offset.zero & Size(constraints.maxWidth, _height));
            return Stack(
              children: [
                for (var i = 0; i < rects.length; i++)
                  Positioned.fromRect(
                    key: Key(blocks[i].$1),
                    rect: rects[i],
                    child: _Block(
                      label: blocks[i].$2,
                      spoken: blocks[i].$5,
                      color: blocks[i].$4,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  final String label;

  /// What a screen reader says: the category's name.
  final String spoken;
  final Color color;

  const _Block({
    required this.label,
    required this.spoken,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Blueprint .tb2: the category's colour at 20% on the card, the name
    // in ink at the top. The area is the share; the figures are the
    // ranking's.
    final fill = Color.alphaBlend(
      color.withValues(alpha: 0.2),
      theme.cardTheme.color ?? theme.colorScheme.surface,
    );
    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: LayoutBuilder(
            builder: (context, c) => c.maxWidth < 56 || c.maxHeight < 28
                ? const SizedBox.expand()
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    // Large text shrinks to the block rather than spilling.
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.topStart,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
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
