import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/theme/app_colors_extension.dart';
import '../../../../core/widgets/app_list.dart';
import 'settings_tile.dart';

/// A labelled group of settings rows.
///
/// A header (blueprint .sh: title 17/700, optional description) over rows
/// that sit flat on the page, separated by hairlines that start where the
/// row text starts. The group sets the gap after each row's leading tile, so
/// every row inside lines up whatever widget draws it (see [SettingsTile]).
class SettingsSection extends StatelessWidget {
  final String title;
  final String? description;
  final List<Widget> children;

  /// Below the rows, outside their hairlines: a link for a rare job
  /// ("Check for updates").
  final Widget? footer;

  /// Shows a thin progress line above the rows while the group's action
  /// runs (an export, a restore).
  final bool busy;

  /// The gap between a row's leading icon and its text, as on Tools.
  static const double leadingGap = 14;

  /// Hairlines start under the row text, past the leading icon.
  static const double dividerIndent = SettingsIcon.width + leadingGap;

  const SettingsSection({
    super.key,
    required this.title,
    this.description,
    required this.children,
    this.footer,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = context.appColors.textTertiary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // Blueprint .sh: the rows sit on the page, so the header lines
          // up with them at the gutter.
          padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (description != null)
                Text(
                  description!,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
            ],
          ),
        ),
        AppAnimatedSize(
          duration: AppMotion.respectReducedMotion(context, AppMotion.fast),
          alignment: Alignment.topCenter,
          child: busy
              ? Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: LinearProgressIndicator(
                    minHeight: AppSizes.progressThin,
                    borderRadius: AppSpacing.borderRadiusXs,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        ListTileTheme.merge(
          contentPadding: EdgeInsets.zero,
          horizontalTitleGap: leadingGap,
          minLeadingWidth: SettingsIcon.width,
          child: AppGroupedList(
            dividerIndent: dividerIndent,
            children: children,
          ),
        ),
        if (footer != null)
          // The link's words start on the page's start edge, with the
          // section's title and rows; its 48 dp target is kept.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButtonTheme(
              data: TextButtonThemeData(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: AlignmentDirectional.centerStart,
                ).merge(Theme.of(context).textButtonTheme.style),
              ),
              child: footer!,
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
