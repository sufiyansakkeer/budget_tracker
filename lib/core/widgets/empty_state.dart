import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import 'app_state_switcher.dart';
import 'fade_slide_in.dart';
import 'line_outline_button.dart';
import '../theme/line_type.dart';
import '../../l10n/l10n.dart';

/// The empty state (spec §3.3, one style everywhere): an icon drawn in
/// `muted` on no disc, a 20/700 title, a `muted` sentence capped at 34 em
/// and, when there is something to do, one outline button. The screen's one
/// filled action stays the dock's +, so an empty state never adds another.
///
/// Use the default constructor for full-screen empties and [EmptyState.compact]
/// for an inline section placeholder. The whole state moves in once, as
/// one piece, when it appears; inside an [AppStateSwitcher] the switcher's
/// cross-fade is that entrance and it adds none of its own.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  /// Optional secondary, low-emphasis action (a text button).
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  final bool _compact;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  }) : _compact = false;

  /// A smaller inline variant for use inside a scrolling page.
  const EmptyState.compact({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  }) : _compact = true;

  @override
  Widget build(BuildContext context) {
    return _StateBody(
      compact: _compact,
      icon: icon,
      title: title,
      message: message,
      action: actionLabel != null && onAction != null
          ? LineOutlineButton(
              label: actionLabel!,
              icon: actionIcon ?? Icons.add_rounded,
              onPressed: onAction,
            )
          : null,
      secondary: secondaryActionLabel != null && onSecondaryAction != null
          ? TextButton(
              onPressed: onSecondaryAction,
              child: Text(secondaryActionLabel!),
            )
          : null,
    );
  }
}

/// Friendly error state with a retry action, in the empty state's style:
/// a plain icon, the title, the sentence and an outline "Try again".
///
/// It moves in as the empty state does, and the message is never hidden
/// behind the animation: only opacity and a few pixels of travel change.
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final String? retryLabel;
  final String title;

  const ErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.retryLabel,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return _StateBody(
      compact: false,
      icon: Icons.error_outline_rounded,
      title: title,
      message: message,
      action: LineOutlineButton(
        label: retryLabel ?? context.l10n.commonTryAgain,
        icon: Icons.refresh_rounded,
        onPressed: onRetry,
      ),
    );
  }
}

class _StateBody extends StatelessWidget {
  final bool compact;
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Widget? secondary;

  const _StateBody({
    required this.compact,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Icon(
            icon,
            size: compact ? AppSizes.iconLg : 40,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        Semantics(
          header: true,
          child: Text(
            title,
            style: (compact ? LineType.heading : LineType.sheetTitle).copyWith(
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ConstrainedBox(
          // Descriptions stop at 34 em (spec §1.3).
          constraints: const BoxConstraints(maxWidth: 34 * 15),
          child: Text(
            message,
            style: LineType.bodyLarge.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (action != null) ...[
          SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
          action!,
        ],
        if (secondary != null) ...[
          const SizedBox(height: AppSpacing.xs),
          secondary!,
        ],
      ],
    );
    // One entrance for the whole state, and none inside a switcher, whose
    // cross-fade already brings it in.
    final body = FadeSlideIn(
      animate: !AppStateSwitcher.isAround(context),
      child: column,
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.md,
        ),
        child: Center(child: body),
      );
    }

    return Center(
      child: SingleChildScrollView(padding: AppSpacing.paddingXl, child: body),
    );
  }
}
