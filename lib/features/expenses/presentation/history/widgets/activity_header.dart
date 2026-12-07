import 'package:flutter/material.dart';

import '../../../../../core/constants/app_spacing.dart';

/// The top of Activity and of Reports: the title with its actions. Since
/// decision D3 Reports is a dock tab of its own, so there is no Stream |
/// Insights switch under the title any more.
class ActivityHeader extends StatelessWidget {
  /// The page's title.
  final String title;

  /// Icon buttons at the end of the title row.
  final List<Widget> actions;

  /// Lines under the title (the budgets viewed together, a caption).
  final List<Widget> below;

  /// Replaces the title's style (Activity: the app bar's 22/700).
  final TextStyle? titleStyle;

  /// The title's start inset (Activity: the page's 20 dp side padding).
  final double start;

  const ActivityHeader({
    super.key,
    this.title = 'Activity',
    this.actions = const [],
    this.below = const [],
    this.titleStyle,
    this.start = AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            start,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // As tall as the buttons beside it, so the title sits
                    // on their centre line instead of above it. With very
                    // large text the title shrinks to fit beside the
                    // buttons rather than breaking mid-word.
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.touchTarget,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Semantics(
                          header: true,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              title,
                              style:
                                  titleStyle ??
                                  theme.textTheme.headlineMedium?.copyWith(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.7,
                                  ),
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    ...below,
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ],
    );
  }
}
