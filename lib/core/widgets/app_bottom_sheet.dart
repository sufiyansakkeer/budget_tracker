import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../currency/currency_formatter.dart';
import '../theme/line_type.dart';
import '../../l10n/l10n.dart';

/// Convenience helper for showing a consistent modal bottom sheet.
///
/// Every sheet respects the top safe area, resizes above the keyboard and can
/// always be dismissed by dragging the handle (a form can ask first, see
/// [show]'s `confirmClose`). The content sits inside a bottom-only [SafeArea]
/// *within* the sheet, so the drag gesture (owned by the sheet itself) is
/// never intercepted.
///
/// Sheets open on the root navigator so they cover the bottom navigation
/// bar (and the tabs cannot be switched underneath an open sheet).
class AppBottomSheet {
  AppBottomSheet._();

  /// Shows a bottom sheet and returns its typed result.
  ///
  /// The [builder]'s content is wrapped so it sits above the keyboard and
  /// inside the bottom safe area. Use [isScrollControlled] (default true) for
  /// sheets whose height depends on content.
  ///
  /// [enter] and [exit] are how long the sheet takes to rise and drop
  /// (none with reduced motion).
  ///
  /// [confirmClose], when given, runs before the sheet closes without a
  /// result (a swipe down, back, a tap outside), and the sheet closes only
  /// if it completes with true: a form uses it to ask before discarding what
  /// was typed. [PopScope] can't do this, as a swipe pops the sheet
  /// directly.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = true,
    bool showDragHandle = true,
    bool useSafeArea = true,
    bool isDismissible = true,
    bool useRootNavigator = true,
    Future<bool> Function()? confirmClose,
    Duration enter = AppMotion.sheet,
    Duration exit = AppMotion.sheetExit,
  }) {
    final animationStyle = AnimationStyle(
      duration: AppMotion.respectReducedMotion(context, enter),
      reverseDuration: AppMotion.respectReducedMotion(context, exit),
    );
    Widget content(BuildContext sheetContext) {
      // The keyboard inset already changes frame by frame as the keyboard
      // slides; animating it again would make the sheet trail behind.
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SafeArea(top: false, child: builder(sheetContext)),
      );
    }

    if (confirmClose == null) {
      return showModalBottomSheet<T>(
        context: context,
        useRootNavigator: useRootNavigator,
        isScrollControlled: isScrollControlled,
        showDragHandle: showDragHandle,
        useSafeArea: useSafeArea,
        isDismissible: isDismissible,
        enableDrag: true,
        sheetAnimationStyle: animationStyle,
        builder: content,
      );
    }

    // The route showModalBottomSheet pushes, with the close guard.
    final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    final localizations = MaterialLocalizations.of(context);
    return navigator.push(
      _GuardedSheetRoute<T>(
        confirmClose: confirmClose,
        builder: content,
        capturedThemes: InheritedTheme.capture(
          from: context,
          to: navigator.context,
        ),
        isScrollControlled: isScrollControlled,
        barrierLabel: localizations.scrimLabel,
        barrierOnTapHint: localizations.scrimOnTapHint(
          localizations.bottomSheetLabel,
        ),
        modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
        isDismissible: isDismissible,
        showDragHandle: showDragHandle,
        useSafeArea: useSafeArea,
        sheetAnimationStyle: animationStyle,
      ),
    );
  }
}

/// A sheet that runs [confirmClose] before closing without a result.
///
/// Every way of closing a sheet ends in [didPop]: a swipe or a tap on the
/// handle pops it directly, back and a tap outside through
/// [Navigator.maybePop]. Returning false there keeps the route.
class _GuardedSheetRoute<T> extends ModalBottomSheetRoute<T> {
  final Future<bool> Function() confirmClose;
  bool _asking = false;
  bool _closeConfirmed = false;

  _GuardedSheetRoute({
    required this.confirmClose,
    required super.builder,
    required super.capturedThemes,
    required super.isScrollControlled,
    required super.barrierLabel,
    required super.barrierOnTapHint,
    required super.modalBarrierColor,
    required super.isDismissible,
    required super.showDragHandle,
    required super.useSafeArea,
    required super.sheetAnimationStyle,
  });

  @override
  bool didPop(T? result) {
    if (result != null || _closeConfirmed) return super.didPop(result);
    if (!_asking) _ask();
    return false;
  }

  Future<void> _ask() async {
    _asking = true;
    // didPop runs while the navigator is mid-update: ask after it.
    final close = await Future.microtask(confirmClose);
    _asking = false;
    if (!isActive) return;
    if (close) {
      _closeConfirmed = true;
      isCurrent ? navigator!.pop() : navigator!.removeRoute(this);
    } else {
      // A swipe had already started sliding the sheet away.
      controller!.forward();
    }
  }
}

/// Standard title block at the top of a bottom sheet (spec §3.1 sheets):
/// a 56 dp header with the title (20/700) and a 48 dp Close (X) that takes
/// focus when the sheet opens, so every sheet can be closed without a
/// swipe. Close pops the sheet without a result, so a guarded form still
/// asks before discarding (see [AppBottomSheet.show]'s `confirmClose`).
class AppSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Shown before Close (a "Reset" text button).
  final Widget? trailing;

  /// Whether Close takes focus when the sheet opens. A sheet whose first
  /// field should take focus (and open the keyboard) passes false.
  final bool autofocusClose;

  /// Around the header; by default lined up with a sheet whose body has
  /// [AppSpacing.lg] sides. A sheet that pads its whole body passes less.
  final EdgeInsetsGeometry padding;

  const AppSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.autofocusClose = true,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      AppSpacing.lg,
      0,
      AppSpacing.sm,
      AppSpacing.smd,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      semanticsLabel: CurrencyFormatter.speechLabel(title),
                      style: LineType.sheetTitle.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle!,
                      semanticsLabel: CurrencyFormatter.speechLabel(subtitle!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              key: const Key('sheetClose'),
              autofocus: autofocusClose,
              tooltip: context.l10n.commonClose,
              constraints: const BoxConstraints(
                minWidth: AppSizes.touchTarget,
                minHeight: AppSizes.touchTarget,
              ),
              icon: const Icon(Icons.close_rounded, size: 22),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
