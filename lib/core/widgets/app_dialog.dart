import 'package:flutter/material.dart';

import '../constants/app_motion.dart';

/// Shows dialogs with a fade + scale entrance and exit.
///
/// The same route [showGeneralDialog] pushes, keeping [showDialog]'s
/// behaviour (captured inherited themes, safe area, root navigator, barrier
/// colour and label), with a gentle scale-and-fade: in over
/// [AppMotion.dialog] on [AppMotion.lineOut], out over [AppMotion.dialogExit]
/// on [AppMotion.lineIn]. Respects reduced-motion settings.
///
/// With an [origin] (a point in global coordinates, such as the centre of
/// the row or button it is about) the dialog grows out of that point and
/// shrinks back into it.
class AppDialog {
  AppDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
    bool useSafeArea = true,
    Color? barrierColor,
    Offset? origin,
  }) {
    final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    final reduce = AppMotion.isReduced(context);
    final screen = MediaQuery.maybeSizeOf(navigator.context);
    final from = origin == null || screen == null || screen.isEmpty
        ? null
        : Alignment(
            (origin.dx / screen.width * 2 - 1).clamp(-1.0, 1.0),
            (origin.dy / screen.height * 2 - 1).clamp(-1.0, 1.0),
          );

    return navigator.push<T>(
      _AppDialogRoute<T>(
        barrierDismissible: barrierDismissible,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        barrierColor:
            barrierColor ??
            DialogTheme.of(context).barrierColor ??
            Colors.black54,
        transitionDuration: reduce ? Duration.zero : AppMotion.dialog,
        reverseTransitionDuration: reduce
            ? Duration.zero
            : AppMotion.dialogExit,
        pageBuilder: (dialogContext, animation, secondaryAnimation) {
          Widget dialog = themes.wrap(Builder(builder: builder));
          if (useSafeArea) dialog = SafeArea(child: dialog);
          return dialog;
        },
        transitionBuilder:
            (dialogContext, animation, secondaryAnimation, child) {
              if (reduce) return child;
              final eased = CurvedAnimation(
                parent: animation,
                curve: AppMotion.lineOut,
                reverseCurve: AppMotion.lineIn,
              );
              return FadeTransition(
                opacity: eased,
                child: ScaleTransition(
                  alignment: from ?? Alignment.center,
                  scale: eased.drive(
                    Tween<double>(begin: from == null ? 0.96 : 0.8, end: 1),
                  ),
                  child: child,
                ),
              );
            },
      ),
    );
  }
}

/// [RawDialogRoute] with its own exit length, which [showGeneralDialog]
/// cannot set.
class _AppDialogRoute<T> extends RawDialogRoute<T> {
  _AppDialogRoute({
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierLabel,
    required super.barrierColor,
    required super.transitionDuration,
    required this.reverseTransitionDuration,
    required super.transitionBuilder,
  });

  @override
  final Duration reverseTransitionDuration;
}
