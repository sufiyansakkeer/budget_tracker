import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../domain/entities/theme_mode_entity.dart';
import '../../../../l10n/l10n.dart';
import '../../../../core/feedback/app_haptics.dart';

/// The theme mode as one segmented control (spec §1.4): System, Light and
/// Dark inside a `track` outline, the chosen one filled `fg` with `bg`
/// words. What each does is read out, not shown. From 1.5× text the
/// segments stack into three rows, so no word touches the pill's edge.
class ThemeSelector extends StatelessWidget {
  final AppThemeMode selectedMode;
  final ValueChanged<AppThemeMode> onChanged;

  const ThemeSelector({
    super.key,
    required this.selectedMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final selected = themeOptions.indexWhere((o) => o.mode == selectedMode);
    final last = themeOptions.length - 1;
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final segments = [
      for (var i = 0; i < themeOptions.length; i++)
        _Segment(
          option: themeOptions[i],
          selected: i == selected,
          stacked: stacked,
          onTap: () {
            if (i != selected) AppHaptics.selection();
            onChanged(themeOptions[i].mode);
          },
        ),
    ];
    // Stacked, the rows keep the pill's look with a gentler corner.
    final radius = stacked ? 18.0 : LineShapes.round;
    final position = last == 0 ? 0.0 : -1 + 2 * selected / last;
    // Spec §1.4 segments (base .seg): a 1.5 dp `track` outline, 3 dp
    // inside it the chosen segment is filled `fg`. The track is a Material
    // so the segments' ink shows on it.
    return Material(
      type: MaterialType.transparency,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        side: BorderSide(color: line.track, width: LineShapes.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: IntrinsicHeight(
          child: Stack(
            children: [
              if (selected >= 0)
                Positioned.fill(
                  child: AnimatedAlign(
                    alignment: stacked
                        ? AlignmentDirectional(0, position)
                        : AlignmentDirectional(position, 0),
                    duration: AppMotion.respectReducedMotion(
                      context,
                      AppMotion.move,
                    ),
                    curve: AppMotion.lineOut,
                    child: FractionallySizedBox(
                      widthFactor: stacked ? 1 : 1 / themeOptions.length,
                      heightFactor: stacked ? 1 / themeOptions.length : 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface,
                          borderRadius: BorderRadius.all(
                            Radius.circular(radius - 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (stacked)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: segments,
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final segment in segments) Expanded(child: segment),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final ThemeOption option;
  final bool selected;

  /// One of three rows (large text): the word starts the row.
  final bool stacked;
  final VoidCallback onTap;

  const _Segment({
    required this.option,
    required this.selected,
    this.stacked = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // `bg` words on the `fg` fill; `fg` words on no fill (spec §1.2
    // "Selected chip, segment and snackbar text").
    final strong = selected ? theme.scaffoldBackgroundColor : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: [
        option.label,
        option.description,
      ].join(context.l10n.commonListSeparator),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.all(
          Radius.circular(stacked ? 15 : LineShapes.round - 3),
        ),
        highlightColor: context.line.raised,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: stacked ? AppSpacing.md : AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          // A 48 dp target; the label sits centred in it.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Align(
              alignment: stacked
                  ? AlignmentDirectional.centerStart
                  : Alignment.center,
              // The colour changes at once (spec §5); the pill moves.
              child: DefaultTextStyle(
                style: theme.textTheme.labelLarge!.copyWith(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: strong,
                ),
                textAlign: TextAlign.center,
                // One word: shrinks to fit at large text sizes rather than
                // losing letters.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(option.label, maxLines: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
