import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../currency/currency_formatter.dart';
import '../theme/line_tokens.dart';
import '../../l10n/l10n.dart';

/// The app's one way to show a snackbar, with one duration policy:
///
/// * a plain message stays [messageDuration] (4 s);
/// * one with an action (Undo, Retry, Make active) stays [actionDuration]
///   (6 s), so there is time to reach the button;
/// * Undo after an add ([presentUndo], spec §5) stays [undoDuration]
///   (4 s) with a countdown line, and moves on its own (see there).
///
/// A new snackbar replaces the one on screen rather than queueing behind
/// it, so the message shown is about what the user just did. The one
/// exception is a live Undo ([presentUndo]): a plain message waits behind
/// it instead of taking that Undo away.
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
  ///
  /// While an Undo notice ([presentUndo]) is up, a plain message (no
  /// action) waits behind it and shows, in place, once that notice has
  /// gone; one with an action replaces it, as any other.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> present(
    ScaffoldMessengerState messenger,
    SnackBar snackBar,
  ) {
    if (_liveUndo[messenger] != null) {
      if (snackBar.action == null) {
        // The Undo notice runs the messenger's controller with no
        // animation; the same style keeps that controller.
        return messenger.showSnackBar(
          snackBar,
          snackBarAnimationStyle: AnimationStyle.noAnimation,
        );
      }
      // Plain messages waiting behind the Undo are older than this one.
      messenger.clearSnackBars();
    }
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
  ///
  /// [updates], when given, changes the notice in place while it is up:
  /// its words become [UndoNoticeUpdates.message] and its countdown starts
  /// again ([message] is then its first words).
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> presentUndo(
    ScaffoldMessengerState messenger, {
    required InlineSpan message,
    required VoidCallback onUndo,
    String? undoLabel,
    Key? key,
    Key actionKey = const Key('undoAddAction'),
    UndoNoticeUpdates? updates,
  }) {
    // Plain messages waiting behind a live Undo are older than this one.
    if (_liveUndo[messenger] != null) messenger.clearSnackBars();
    // At once, so the messenger's controller is idle when its style
    // changes below.
    messenger.removeCurrentSnackBar();
    final persist =
        MediaQuery.maybeAccessibleNavigationOf(messenger.context) ?? false;
    final controller = messenger.showSnackBar(
      SnackBar(
        key: key,
        content: _UndoSnack(
          message: message,
          onUndo: onUndo,
          undoLabel: undoLabel ?? L10n.current.commonUndo,
          actionKey: actionKey,
          persist: persist,
          updates: updates,
        ),
        // The snackbar ends itself when its countdown and exit are done;
        // this is a backstop. One whose countdown can start again
        // ([updates]) has none: the messenger's timer can't be restarted.
        duration: persist || updates != null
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
    _liveUndo[messenger] = controller;
    controller.closed.whenComplete(() {
      if (identical(_liveUndo[messenger], controller)) {
        _liveUndo[messenger] = null;
      }
    });
    return controller;
  }

  /// The Undo notice each messenger shows now, if any.
  static final Expando<
    ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
  >
  _liveUndo = Expando();
}

/// Changes a live [AppSnack.presentUndo] notice in place: [update] gives it
/// new words and starts its countdown again.
class UndoNoticeUpdates extends ChangeNotifier {
  InlineSpan _message;

  UndoNoticeUpdates(this._message);

  /// The words the notice shows now.
  InlineSpan get message => _message;

  void update(InlineSpan message) {
    _message = message;
    notifyListeners();
  }
}

class _UndoSnack extends StatefulWidget {
  final InlineSpan message;
  final VoidCallback onUndo;
  final String undoLabel;
  final Key actionKey;
  final bool persist;
  final UndoNoticeUpdates? updates;

  const _UndoSnack({
    required this.message,
    required this.onUndo,
    required this.undoLabel,
    required this.actionKey,
    required this.persist,
    this.updates,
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

  late InlineSpan _message = widget.updates?.message ?? widget.message;

  @override
  void initState() {
    super.initState();
    _countdown.addStatusListener((status) {
      if (status == AnimationStatus.completed) _leave();
    });
    widget.updates?.addListener(_updated);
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
    widget.updates?.removeListener(_updated);
    _shown.dispose();
    _countdown.dispose();
    super.dispose();
  }

  /// New words; the countdown starts again.
  void _updated() {
    if (_closing || !mounted) return;
    setState(() => _message = widget.updates!.message);
    if (!widget.persist) _countdown.forward(from: 0);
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
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 4, 9),
            child: Row(
              children: [
                Expanded(
                  // New words cross-fade in 120 ms (in place with reduced
                  // motion).
                  child: AnimatedSwitcher(
                    duration: AppMotion.isReduced(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 120),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [...previous, if (current != null) current],
                    ),
                    child: Text.rich(
                      _message,
                      key: ValueKey(_message.toPlainText()),
                      semanticsLabel: CurrencyFormatter.speechLabel(
                        _message.toPlainText(),
                      ),
                      style: text,
                    ),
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
