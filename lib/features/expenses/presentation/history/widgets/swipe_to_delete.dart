import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/theme/line_tokens.dart';

/// A row that swipes toward its start to ask about deleting it.
///
/// The row follows the finger over [background] (drawn only while the row
/// is moved). Past [threshold] of its width [onReached] runs once (a tick
/// and the bin's nudge). Letting go there no longer deletes: the row
/// settles at the reveal width, raised, and [confirm] asks. Keep (false)
/// springs the row back from where it is; Delete (true) slides it out,
/// folds its height away and then calls [onDeleted], which must take the
/// row off the list in the same frame (as `Dismissible.onDismissed` does).
/// Letting go short of the threshold springs back. [leaving] sends the row
/// away the same way without a swipe (deleted from its actions). Reduced
/// motion: each move happens at once.
class SwipeToDelete extends StatefulWidget {
  final Widget child;
  final Widget background;

  /// Asked once the row is held open; true deletes.
  final Future<bool> Function() confirm;

  /// The row has folded away: remove it now.
  final VoidCallback onDeleted;

  /// Deleted without a swipe: once true, the row leaves as a swiped one.
  final bool leaving;

  /// The swipe passed the point where letting go asks.
  final VoidCallback? onReached;

  /// The fraction of the row's width a swipe must pass.
  final double threshold;

  const SwipeToDelete({
    super.key,
    required this.child,
    required this.background,
    required this.confirm,
    required this.onDeleted,
    this.leaving = false,
    this.onReached,
    this.threshold = 0.4,
  });

  /// How far the row is held open while it asks: wide enough for the
  /// underlay's "Delete" and its bin at the text size in use.
  static double holdExtent(BuildContext context, double width) =>
      math.min(width * 0.45, 64 + MediaQuery.textScalerOf(context).scale(48));

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete>
    with TickerProviderStateMixin {
  /// How far the row has moved toward its start, in logical pixels (≥ 0).
  late final AnimationController _move = AnimationController.unbounded(
    vsync: this,
  );

  /// 1 while the row stands, 0 once it has folded away.
  late final AnimationController _size = AnimationController(
    vsync: this,
    value: 1,
  );

  double _width = 0;
  bool _reached = false;
  bool _asking = false;

  /// The row is held open (raised) while the question is up.
  bool get _held => _asking;

  @override
  void didUpdateWidget(SwipeToDelete old) {
    super.didUpdateWidget(old);
    if (widget.leaving && !old.leaving && !_asking) {
      _asking = true;
      // Not mid-build: with reduced motion it is gone at once.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _leave();
      });
    }
  }

  @override
  void dispose() {
    _move.dispose();
    _size.dispose();
    super.dispose();
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  Duration _d(Duration d) => AppMotion.respectReducedMotion(context, d);

  void _onStart(DragStartDetails _) {
    if (_asking) return;
    _move.stop();
  }

  void _onUpdate(DragUpdateDetails details) {
    if (_asking || _width == 0) return;
    // Toward the start is left in LTR, right in RTL.
    final delta = _rtl ? details.primaryDelta! : -details.primaryDelta!;
    _move.value = (_move.value + delta).clamp(0.0, _width);
    final reached = _move.value >= _width * widget.threshold;
    if (reached && !_reached) widget.onReached?.call();
    _reached = reached;
  }

  Future<void> _onEnd(DragEndDetails details) async {
    if (_asking) return;
    final v = details.primaryVelocity ?? 0;
    final fling = (_rtl ? v : -v) > 700;
    if (!_reached && !(fling && _move.value > 0)) {
      _springBack();
      return;
    }
    _reached = false;
    setState(() => _asking = true);
    // Held at the reveal width on the frame the finger lifts.
    final hold = SwipeToDelete.holdExtent(context, _width);
    _move.animateTo(
      hold,
      duration: _d(AppMotion.standard),
      curve: AppMotion.lineOut,
    );
    final delete = await widget.confirm();
    if (!mounted) return;
    if (!delete) {
      setState(() => _asking = false);
      _springBack();
      return;
    }
    await _leave();
  }

  /// Slides the row out, folds its height away, then hands it over.
  Future<void> _leave() async {
    await _move
        .animateTo(
          _width,
          duration: _d(AppMotion.dialogExit),
          curve: AppMotion.lineIn,
        )
        .orCancel
        .catchError((_) {});
    if (!mounted) return;
    await _size
        .animateTo(
          0,
          duration: _d(AppMotion.standard),
          curve: AppMotion.lineOut,
        )
        .orCancel
        .catchError((_) {});
    if (!mounted) return;
    widget.onDeleted();
  }

  void _springBack() {
    _reached = false;
    _move.animateTo(
      0,
      duration: _d(AppMotion.standard),
      curve: AppMotion.lineOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final ground = Theme.of(context).scaffoldBackgroundColor;
    return SizeTransition(
      sizeFactor: _size,
      axisAlignment: -1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            dragStartBehavior: DragStartBehavior.start,
            onHorizontalDragStart: _onStart,
            onHorizontalDragUpdate: _onUpdate,
            onHorizontalDragEnd: _onEnd,
            onHorizontalDragCancel: () {
              if (!_asking) _springBack();
            },
            child: AnimatedBuilder(
              animation: _move,
              child: widget.child,
              builder: (context, child) {
                final dx = _move.value;
                if (dx == 0 && !_held) return child!;
                return Stack(
                  children: [
                    Positioned.fill(child: widget.background),
                    Transform.translate(
                      offset: Offset(_rtl ? dx : -dx, 0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _held ? line.raised : ground,
                        ),
                        child: child,
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
