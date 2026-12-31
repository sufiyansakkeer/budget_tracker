import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../dashboard/presentation/line/coming_up.dart';

/// The words of one budget giving way to another's when [period] changes:
/// the old copy is gone in 60 ms, then the new one fades in and rises 4 dp
/// into place, 200 ms in all, so the two never print over each other. The
/// space is the new copy's from the first frame, the old one staying where
/// it was seen; what stands below glides ([Glide]).
///
/// With [parts], the new copy's pieces arrive by themselves: those in a
/// [PeriodPart] fade in, a [CarriedText] rolls on from [carried] as the old
/// copy had it, and the rest is there at once.
///
/// A change mid-way fades the arriving copy out from where it is. Only the
/// new copy is said and takes taps. With reduced motion it is there at once.
class PeriodSwap extends StatefulWidget {
  final Object? period;
  final bool parts;
  final String? carried;
  final Widget child;

  const PeriodSwap({
    super.key,
    required this.period,
    this.parts = false,
    this.carried,
    required this.child,
  });

  static const Duration duration = Duration(milliseconds: 200);

  /// The part of [duration] in which the old copy leaves.
  static const double _leave = 0.3;

  /// How far the new copy rises.
  static const double _rise = 4;

  @override
  State<PeriodSwap> createState() => _PeriodSwapState();
}

class _PeriodSwapState extends State<PeriodSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: PeriodSwap.duration,
    value: 1,
  )..addStatusListener(_onStatus);
  late final CurvedAnimation _in = CurvedAnimation(
    parent: _c,
    curve: const Interval(PeriodSwap._leave, 1, curve: AppMotion.lineOut),
  );
  late final CurvedAnimation _leaving = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, PeriodSwap._leave),
  );
  Animation<double> _out = kAlwaysDismissedAnimation;

  /// Which copy this is: the leaving one keeps its element, so what was
  /// moving in it doesn't start again.
  int _copy = 0;
  PeriodSwap? _old;
  String? _carriedFrom;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _old != null && mounted) {
      setState(() => _old = null);
    }
  }

  @override
  void didUpdateWidget(PeriodSwap old) {
    super.didUpdateWidget(old);
    if (old.period == widget.period) return;
    _copy++;
    if (AppMotion.isReduced(context)) {
      _old = null;
      _carriedFrom = null;
      _c.value = 1;
      return;
    }
    _out = Tween(begin: _in.value, end: 0.0).animate(_leaving);
    _old = old;
    _carriedFrom = old.carried;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    _leaving.dispose();
    _c.dispose();
    super.dispose();
  }

  Widget _copyOf(PeriodSwap swap, int copy, {required bool leaving}) =>
      // Out of the layout while it leaves: the space is the new copy's.
      Positioned(
        key: ValueKey(copy),
        top: leaving ? 0 : null,
        left: leaving ? 0 : null,
        right: leaving ? 0 : null,
        child: ExcludeSemantics(
          excluding: leaving,
          child: IgnorePointer(
            ignoring: leaving,
            child: _StayPut(
              leaving: leaving,
              child: FadeTransition(
                opacity: leaving
                    ? _out
                    : (swap.parts ? kAlwaysCompleteAnimation : _in),
                // Said from the first frame, before it shows.
                alwaysIncludeSemantics: true,
                child: _Rise(
                  animation: leaving || swap.parts
                      ? kAlwaysCompleteAnimation
                      : _in,
                  child: _PeriodScope(
                    arriving: _in,
                    leaving: leaving,
                    carriedFrom: leaving ? null : _carriedFrom,
                    child: swap.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        if (old != null) _copyOf(old, _copy - 1, leaving: true),
        _copyOf(widget, _copy, leaving: false),
      ],
    );
  }
}

/// Paints [child] where it was last seen once it is [leaving], though the
/// layout around it has moved on. It takes no taps then.
class _StayPut extends SingleChildRenderObjectWidget {
  final bool leaving;

  const _StayPut({required this.leaving, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStayPut(leaving);

  @override
  void updateRenderObject(BuildContext context, _RenderStayPut renderObject) =>
      renderObject.leaving = leaving;
}

class _RenderStayPut extends RenderProxyBox {
  _RenderStayPut(this._leaving);

  bool _leaving;
  Offset? _seen;

  set leaving(bool v) {
    if (v == _leaving) return;
    _leaving = v;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_leaving) _seen = offset;
    super.paint(context, _seen ?? offset);
  }
}

/// [child] rising [PeriodSwap._rise] into place, at paint time.
class _Rise extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const _Rise({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) => PaintShift(
    animation: animation,
    offset: (_) => Offset(0, PeriodSwap._rise * (1 - animation.value)),
    child: child,
  );
}

class _PeriodScope extends InheritedWidget {
  final Animation<double> arriving;
  final bool leaving;
  final String? carriedFrom;

  const _PeriodScope({
    required this.arriving,
    required this.leaving,
    required this.carriedFrom,
    required super.child,
  });

  static _PeriodScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PeriodScope>();

  @override
  bool updateShouldNotify(_PeriodScope old) =>
      old.leaving != leaving || old.carriedFrom != carriedFrom;
}

/// A piece that fades in with the new copy of a [PeriodSwap] in parts.
class PeriodPart extends StatelessWidget {
  final Widget child;

  const PeriodPart({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scope = _PeriodScope.of(context);
    if (scope == null) return child;
    final arriving = scope.leaving ? kAlwaysCompleteAnimation : scope.arriving;
    return FadeTransition(
      opacity: arriving,
      alwaysIncludeSemantics: true,
      child: _Rise(animation: arriving, child: child),
    );
  }
}

/// A figure both copies of a [PeriodSwap] hold ("Spent ₹6,000"): it stays
/// and rolls from the old text to [text] ([RollingText]); the leaving
/// copy's own gives way at once.
class CarriedText extends StatefulWidget {
  final String text;
  final TextStyle style;

  const CarriedText(this.text, {super.key, required this.style});

  @override
  State<CarriedText> createState() => _CarriedTextState();
}

class _CarriedTextState extends State<CarriedText> {
  /// What the old copy said, for this copy's first frame.
  String? _from;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _from = _PeriodScope.of(context)?.carriedFrom;
    if (_from == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _from = null);
    });
  }

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: _PeriodScope.of(context)?.leaving ?? false ? 0 : 1,
    child: RollingText(_from ?? widget.text, style: widget.style),
  );
}

/// A part of a page that opens and closes in place: its space unfolds from
/// the top over 200 ms on [AppMotion.lineOut], its rows uncovered as it
/// does, and folds back the same way. Closed, [child] isn't built. A tap
/// mid-way turns it round. With reduced motion it opens and closes at once.
class ReportFold extends StatefulWidget {
  final bool open;
  final Widget child;

  const ReportFold({super.key, required this.open, required this.child});

  @override
  State<ReportFold> createState() => _ReportFoldState();
}

class _ReportFoldState extends State<ReportFold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: widget.open ? 1 : 0,
  )..addStatusListener(_onStatus);
  late final CurvedAnimation _size = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
    reverseCurve: AppMotion.lineOut.flipped,
  );

  void _onStatus(AnimationStatus status) {
    if (!status.isAnimating && mounted) setState(() {});
  }

  @override
  void didUpdateWidget(ReportFold old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    if (AppMotion.isReduced(context)) {
      // Not a listener's setState: this runs inside a build.
      _c.removeStatusListener(_onStatus);
      _c.value = widget.open ? 1 : 0;
      _c.addStatusListener(_onStatus);
    } else if (widget.open) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _size.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.open && _c.isDismissed) return const SizedBox.shrink();
    return ExcludeSemantics(
      excluding: !widget.open,
      child: IgnorePointer(
        ignoring: !widget.open,
        child: SizeTransition(
          sizeFactor: _size,
          // Opens from its top edge.
          axisAlignment: -1,
          child: widget.child,
        ),
      ),
    );
  }
}
