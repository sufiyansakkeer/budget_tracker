import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../currency/currency_formatter.dart';
import '../theme/line_tokens.dart';

/// The app's one way to show a snackbar, with one duration policy:
///
/// * a plain message stays [messageDuration] (4 s);
/// * one with an action (Undo, Retry, Make active) stays [actionDuration]
///   (6 s), so there is time to reach the button;
/// * Undo after an add ([presentUndo], spec §5) stays [undoDuration]
///   (4 s) with a countdown line, and moves on its own (see there).
///
/// A new snackbar always replaces the one on screen rather than queueing
/// behind it, so the message shown is about what the user just did.
/// Placement comes from the theme (`snackBarTheme`, which `AppShell` lifts
/// above a tab's add button).
abstract final class AppSnack {
  /// How long a message without an action stays on screen.
  static const Duration messageDuration = Duration(seconds: 4);

  /// How long a message with an action stays on screen.
  static const Duration actionDuration = Duration(seconds: 6);

  /// The snackbar [show] shows, for a caller that needs the [SnackBar]
  /// itself (to choose between two, say). [actionLabel] and [onAction] go
  /// together.
  static SnackBar bar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
    Key? actionKey,
  }) {
    assert(
      (actionLabel == null) == (onAction == null),
      'actionLabel and onAction go together',
    );
    final hasAction = actionLabel != null && onAction != null;
    return SnackBar(
      key: key,
      content: Text(
        message,
        semanticsLabel: CurrencyFormatter.speechLabel(message),
      ),
      duration: hasAction ? actionDuration : messageDuration,
      action: hasAction
          ? SnackBarAction(
              key: actionKey,
              label: actionLabel,
              onPressed: onAction,
            )
          : null,
    );
  }

  /// Shows [message] on the nearest [ScaffoldMessenger] of [context],
  /// replacing the current snackbar.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
    Key? actionKey,
  }) => showOn(
    ScaffoldMessenger.of(context),
    message,
    actionLabel: actionLabel,
    onAction: onAction,
    key: key,
    actionKey: actionKey,
  );

  /// [show] for a messenger captured before an `await` or before the
  /// screen closed.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showOn(
    ScaffoldMessengerState messenger,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
    Key? actionKey,
  }) => present(
    messenger,
    bar(
      message,
      actionLabel: actionLabel,
      onAction: onAction,
      key: key,
      actionKey: actionKey,
    ),
  );

  /// Replaces the current snackbar with [snackBar] (one built by [bar]).
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> present(
    ScaffoldMessengerState messenger,
    SnackBar snackBar,
  ) {
    // With reduced motion the snackbar appears and goes in place (spec §5);
    // it still stays its full time. The old one goes at once too, so the
    // messenger's controller is idle when its style changes below.
    final reduced = AppMotion.isReduced(messenger.context);
    if (reduced) {
      messenger.removeCurrentSnackBar();
    } else {
      messenger.hideCurrentSnackBar();
    }
    // Named every time: [presentUndo] runs the messenger's controller with
    // no animation, and the messenger keeps a controller until a different
    // style is asked for.
    return messenger.showSnackBar(
      snackBar,
      snackBarAnimationStyle: reduced
          ? AnimationStyle.noAnimation
          : _materialStyle,
    );
  }

  /// The messenger's own snackbar transition, on the undo snackbar's
  /// timing (in 200 ms, out 160 ms); none with reduced motion.
  static const _materialStyle = AnimationStyle(
    duration: undoEnter,
    reverseDuration: undoExit,
  );

  /// How long Undo after an add stays on screen (spec §5 demo 8).
  static const Duration undoDuration = Duration(seconds: 4);

  /// The undo snackbar's entrance and exit (spec §5 demo 8).
  static const Duration undoEnter = Duration(milliseconds: 200);
  static const Duration undoExit = Duration(milliseconds: 160);

  /// "Dinner ₹250 added. Left today **₹318.18**" with Undo (spec §5):
  /// `fg` with `bg` text, radius 14, 12 dp in from the sides and above the
  /// dock, a 48 dp Undo underlined in `brand`, and a 3 dp `brand` countdown
  /// line under the text that shrinks linearly to nothing over
  /// [undoDuration] (the only linear motion; it runs with reduced motion
  /// too).
  ///
  /// It moves itself: it rises 16 dp and fades in over 200 ms (ease-out)
  /// and, when the countdown ends, drops and fades over 160 ms (ease-in),
  /// then leaves; with reduced motion it appears and goes in place. Each
  /// is on its own layer. Undo runs [onUndo] at once, then the snackbar
  /// leaves over its 160 ms exit (in place with reduced motion). With
  /// a screen reader on it waits for Undo or a swipe, as Material's action
  /// snackbars do, and shows no countdown.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> presentUndo(
    ScaffoldMessengerState messenger, {
    required InlineSpan message,
    required VoidCallback onUndo,
    String undoLabel = 'Undo',
    Key? key,
    Key actionKey = const Key('undoAddAction'),
  }) {
    // At once, so the messenger's controller is idle when its style
    // changes below.
    messenger.removeCurrentSnackBar();
    final persist =
        MediaQuery.maybeAccessibleNavigationOf(messenger.context) ?? false;
    return messenger.showSnackBar(
      SnackBar(
        key: key,
        content: _UndoSnack(
          message: message,
          onUndo: onUndo,
          undoLabel: undoLabel,
          actionKey: actionKey,
          persist: persist,
        ),
        // The snackbar ends itself when its countdown and exit are done;
        // this is a backstop.
        duration: persist
            ? const Duration(days: 1)
            : undoDuration + undoExit + const Duration(milliseconds: 500),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        // 104 dp from the screen's foot: 19 above the 85 dp dock.
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 19),
        clipBehavior: Clip.none,
        shape: const RoundedRectangleBorder(),
        dismissDirection: DismissDirection.down,
      ),
      snackBarAnimationStyle: AnimationStyle.noAnimation,
    );
  }
}

class _UndoSnack extends StatefulWidget {
  final InlineSpan message;
  final VoidCallback onUndo;
  final String undoLabel;
  final Key actionKey;
  final bool persist;

  const _UndoSnack({
    required this.message,
    required this.onUndo,
    required this.undoLabel,
    required this.actionKey,
    required this.persist,
  });

  @override
  State<_UndoSnack> createState() => _UndoSnackState();
}

class _UndoSnackState extends State<_UndoSnack> with TickerProviderStateMixin {
  /// 0 = below and clear, 1 = in place.
  late final AnimationController _shown = AnimationController(
    vsync: this,
    duration: AppSnack.undoEnter,
    reverseDuration: AppSnack.undoExit,
  );

  /// 0 → 1 over [AppSnack.undoDuration], linear.
  ///
  /// Preserved: with Android's "Remove animations" on, a normal controller
  /// runs at 0.05× its duration, which would take Undo away after 200 ms.
  /// The spec keeps it 4 s with reduced motion.
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: AppSnack.undoDuration,
    animationBehavior: AnimationBehavior.preserve,
  );

  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _countdown.addStatusListener((status) {
      if (status == AnimationStatus.completed) _leave();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AppMotion.isReduced(context)) {
        _shown.value = 1;
      } else {
        _shown.forward();
      }
      // A frame after the snackbar is built, so the countdown never
      // starts alongside the heavy work that made it.
      if (!widget.persist) _countdown.forward();
    });
  }

  @override
  void dispose() {
    _shown.dispose();
    _countdown.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_closing || !mounted) return;
    _closing = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (!AppMotion.isReduced(context)) {
      await _shown.reverse().orCancel.catchError((_) {});
    }
    if (mounted) {
      messenger?.removeCurrentSnackBar(reason: SnackBarClosedReason.timeout);
    }
  }

  /// Undo applies at once; the snackbar then leaves over its 160 ms exit
  /// instead of vanishing.
  Future<void> _undo() async {
    if (_closing) return;
    _closing = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    widget.onUndo();
    _countdown.stop();
    if (!AppMotion.isReduced(context)) {
      await _shown.reverse().orCancel.catchError((_) {});
    }
    if (mounted) {
      messenger?.removeCurrentSnackBar(reason: SnackBarClosedReason.action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    final bg = theme.scaffoldBackgroundColor;
    final dark = theme.brightness == Brightness.dark;
    final text = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      fontSize: 14,
      height: 1.35,
      fontWeight: FontWeight.w500,
      color: bg,
    );

    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: fg,
        borderRadius: BorderRadius.circular(LineShapes.notice),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: line.scrim,
                  offset: const Offset(0, 8),
                  blurRadius: 20,
                  spreadRadius: -10,
                ),
              ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 4, 9),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    widget.message,
                    semanticsLabel: CurrencyFormatter.speechLabel(
                      widget.message.toPlainText(),
                    ),
                    style: text,
                  ),
                ),
                const SizedBox(width: 8),
                _UndoButton(
                  key: widget.actionKey,
                  label: widget.undoLabel,
                  color: bg,
                  underline: line.brand,
                  focus: line.focus,
                  onPressed: _undo,
                ),
              ],
            ),
          ),
          if (!widget.persist)
            Positioned(
              left: 14,
              right: 14,
              bottom: 3,
              height: 3,
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _countdown,
                    builder: (context, child) => Transform(
                      key: const Key('undoCountdown'),
                      alignment: AlignmentDirectional.centerStart,
                      transform: Matrix4.diagonal3Values(
                        1 - _countdown.value,
                        1,
                        1,
                      ),
                      child: child,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: line.brand,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _shown,
        builder: (context, child) {
          final t = _shown.status == AnimationStatus.reverse
              ? AppMotion.lineIn.flipped.transform(_shown.value)
              : AppMotion.lineOut.transform(_shown.value);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - t)),
              child: child,
            ),
          );
        },
        child: body,
      ),
    );
  }
}

/// Undo: 48 dp tall, at least 64 wide, 800 weight, underlined in `brand`.
class _UndoButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color underline;
  final Color focus;
  final VoidCallback onPressed;

  const _UndoButton({
    super.key,
    required this.label,
    required this.color,
    required this.underline,
    required this.focus,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final style = (Theme.of(context).textTheme.labelLarge ?? const TextStyle())
        .copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: color,
          decoration: TextDecoration.underline,
          decorationColor: underline,
          decorationThickness: 2,
        );
    return TextButton(
      onPressed: onPressed,
      style:
          TextButton.styleFrom(
            minimumSize: const Size(64, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            foregroundColor: color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: style,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.focused)
                  ? BorderSide(color: focus, width: 3)
                  : null,
            ),
          ),
      child: Text(label, style: style),
    );
  }
}
