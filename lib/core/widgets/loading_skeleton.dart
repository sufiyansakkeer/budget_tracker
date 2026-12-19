import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../theme/app_typography.dart';
import '../theme/line_type.dart';
import 'delayed_reveal.dart';
import '../../l10n/l10n.dart';

/// Wraps skeleton placeholders in a single, shared shimmer sweep.
///
/// One [AnimationController] drives every [SkeletonBox] beneath it, so a whole
/// loading layout costs one ticker. Honors reduced-motion settings by
/// rendering static placeholders.
///
/// Placeholders appear only after [delay] (300 ms): Monivo reads a local
/// database, so most loads finish sooner and a skeleton would only flash.
///
/// A screen reader hears the whole region once, as [semanticsLabel] ("Loading
/// expenses"), when the placeholders appear; the bones themselves are silent.
class Shimmer extends StatefulWidget {
  final Widget child;
  final Duration delay;

  /// What a screen reader announces for this loading region.
  final String? semanticsLabel;

  const Shimmer({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 300),
    this.semanticsLabel,
  });

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Start or stop the sweep as the accessibility setting changes; a static
    // placeholder must not keep a ticker alive.
    _reduced = AppMotion.isReduced(context);
    if (_reduced) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Inside the reveal, so the region is announced when it shows (an
    // invisible one has no semantics) and never for a load that beat it.
    final sweep = Semantics(
      container: true,
      liveRegion: true,
      label: widget.semanticsLabel ?? context.l10n.coreLoading,
      excludeSemantics: true,
      child: _sweep(context),
    );
    if (widget.delay == Duration.zero) return sweep;
    return DelayedReveal(delay: widget.delay, child: sweep);
  }

  Widget _sweep(BuildContext context) {
    if (_reduced) {
      return widget.child;
    }
    final theme = Theme.of(context);
    final base = theme.colorScheme.surfaceContainerHigh;
    final highlight = theme.brightness == Brightness.dark
        ? Color.lerp(base, theme.colorScheme.surface, -0.25)!
        : Color.lerp(base, theme.colorScheme.surface, 0.6)!;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            // The sweep runs the way the text reads.
            return LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [base, highlight, base],
              stops: const [0.35, 0.5, 0.65],
              transform: _SlideGradientTransform(t * 2 - 1),
            ).createShader(bounds, textDirection: Directionality.of(context));
          },
          child: child,
        );
      },
    );
  }
}

class _SlideGradientTransform extends GradientTransform {
  final double percent;
  const _SlideGradientTransform(this.percent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * percent, 0, 0);
  }
}

/// A placeholder block used to build skeleton loading states.
///
/// Place inside a [Shimmer] to animate.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppSpacing.radiusSm,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A placeholder one line of [style] tall, so a skeleton's text lines are
/// sized by the type scale they stand in for instead of by hand.
class SkeletonText extends StatelessWidget {
  final TextStyle? style;
  final double? width;

  const SkeletonText({super.key, required this.style, this.width});

  @override
  Widget build(BuildContext context) {
    final size = style?.fontSize ?? 14;
    final lineHeight = size * (style?.height ?? 1.2);
    // The glyph block sits inside the line box; the gap keeps stacked
    // placeholders from merging into one slab.
    return SizedBox(
      height: lineHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SkeletonBox(width: width, height: size * 0.8),
      ),
    );
  }
}

/// A single skeleton row shaped like a list tile (avatar + two lines + amount).
class SkeletonListTile extends StatelessWidget {
  /// Size of the leading tile.
  final double leadingSize;

  const SkeletonListTile({super.key, this.leadingSize = AppSizes.avatarMd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.smd),
      child: Row(
        children: [
          SkeletonBox(
            width: leadingSize,
            height: leadingSize,
            radius: AppSpacing.radiusSmd,
          ),
          const SizedBox(width: AppSpacing.smd),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 14),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(width: 90, height: 12),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.smd),
          const SkeletonBox(width: 64, height: 14),
        ],
      ),
    );
  }
}

/// Skeleton of Home (spec §3.1) at the loaded page's padding, sizes and
/// type, so the switch to content does not jump: the title bar, today's
/// figure and the line under it, the map (the platform, its bracket and the
/// words under the bracket), "Spent today" with two rows, then "Coming up"
/// with two.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  /// Home's page padding: 20 dp sides (spec §1.4).
  static const EdgeInsets padding = EdgeInsets.fromLTRB(20, 2, 20, 32);

  /// The map's platform row: a 14 dp bar 6 dp down a 26 dp row, then the
  /// bracket row (3 dp gap, 9 dp tall) with its 3 dp stroke at the foot.
  static const double _platformRow = 26;
  static const double _platformBar = 14;
  static const double _bracketRow = 12;

  /// Where the bracket starts, as a share of the row: today's rest on a
  /// day with a little spent.
  static const double _bracketShare = 0.66;

  @override
  Widget build(BuildContext context) {
    final type = context.appTypography;
    Widget ends(Widget start, Widget end) => Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [start, const Spacer(), end],
    );

    // A row of "Spent today": a 14 dp mark, the title and the time, the
    // amount at the end (48 dp tall).
    Widget spentRow(double title) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      child: Row(
        children: [
          const SkeletonBox(width: 14, height: 14, radius: 7),
          const SizedBox(width: 12),
          SkeletonText(style: LineType.rowTitle, width: title),
          const Spacer(),
          SkeletonText(style: type.moneyBody, width: 44),
        ],
      ),
    );

    // A row of "Coming up": the 16 dp shape in a 24 dp column, the title
    // over its date, the amount over its state (60 dp tall).
    Widget comingRow(double title) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const SizedBox(
              width: 24,
              child: Center(
                child: SkeletonBox(width: 16, height: 16, radius: 3),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonText(style: LineType.rowTitle, width: title),
                const SkeletonText(style: LineType.meta, width: 140),
              ],
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SkeletonText(style: type.moneyBody, width: 56),
                const SkeletonText(style: LineType.status, width: 64),
              ],
            ),
          ],
        ),
      ),
    );

    return Shimmer(
      semanticsLabel: L10n.current.coreLoadingHome,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The title bar: the budget's name, the date at the end.
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.touchTarget,
                    ),
                    child: ends(
                      const SkeletonText(style: LineType.word, width: 120),
                      const SkeletonText(style: LineType.body, width: 76),
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Today's figure and its status, then the fixed line.
                  ends(
                    SkeletonText(style: type.moneyHero, width: 168),
                    const SkeletonText(style: LineType.status, width: 72),
                  ),
                  const SkeletonText(style: LineType.meta, width: 250),
                  // The map starts where Home's does, under the fixed
                  // line and its chevron.
                  const SizedBox(height: 11),
                  // The map: the platform, the bracket under today's rest
                  // and the words under the bracket.
                  const SizedBox(
                    height: _platformRow,
                    child: Padding(
                      padding: EdgeInsets.only(top: 6, bottom: 6),
                      child: SkeletonBox(
                        height: _platformBar,
                        radius: _platformBar / 2,
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FractionallySizedBox(
                      widthFactor: _bracketShare,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(
                            height: _bracketRow,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: SkeletonBox(height: 3, radius: 1.5),
                            ),
                          ),
                          SkeletonText(style: type.figureMini, width: 170),
                        ],
                      ),
                    ),
                  ),
                  // Spent today.
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: 2,
                    ),
                    child: ends(
                      const SkeletonText(style: LineType.rowTitle, width: 96),
                      const SkeletonText(style: LineType.rowTitle, width: 44),
                    ),
                  ),
                  const SizedBox(height: 4),
                  spentRow(96),
                  spentRow(124),
                  // Coming up.
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.lg,
                      bottom: 2,
                    ),
                    child: ends(
                      const SkeletonText(style: LineType.heading, width: 112),
                      const SkeletonText(style: LineType.meta, width: 72),
                    ),
                  ),
                  comingRow(104),
                  comingRow(88),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton layout for a list of expense tiles. Not a scrollable: it sits
/// inside a scroll view's sliver that measures its child (Activity's
/// `SliverFillRemaining`), and a viewport can't report intrinsic sizes.
class ExpenseListSkeleton extends StatelessWidget {
  final int itemCount;

  const ExpenseListSkeleton({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      semanticsLabel: L10n.current.coreLoadingExpenses,
      child: Padding(
        padding: AppSpacing.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < itemCount; i++) const SkeletonListTile(),
          ],
        ),
      ),
    );
  }
}

/// Generic skeleton for a form or detail page: a header block followed by
/// several field-height rows.
class FormSkeleton extends StatelessWidget {
  final int rows;

  const FormSkeleton({super.key, this.rows = 4});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding,
        children: [
          const SkeletonBox(width: 200, height: 24),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < rows; i++) ...[
            const SkeletonBox(height: 56, radius: AppSpacing.radiusMd),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}
