import 'package:flutter/material.dart';

import '../constants/app_motion.dart';

/// Shows dialogs with a C4 fade + scale entrance and exit.
///
/// The same route [showGeneralDialog] pushes, keeping [showDialog]'s
/// behaviour (captured inherited themes, safe area, root navigator, barrier
/// colour and label), with a gentle scale-and-fade: in over
/// [AppMotion.dialog] on [AppMotion.lineOut], out over [AppMotion.dialogExit]
/// on [AppMotion.lineIn]. Respects reduced-motion settings.
class AppDialog {
  AppDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    bool useRootNavigator = true,
    bool useSafeArea = true,
    Color? barrierColor,
  }) {
    final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    final reduce = AppMotion.isReduced(context);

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
                  scale: eased.drive(Tween<double>(begin: 0.96, end: 1)),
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
