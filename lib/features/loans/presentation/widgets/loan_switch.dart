import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';

/// One answer of a [LoanSwitch]: drawn by [builder] in the ink it is given,
/// said as [semantics].
class LoanSwitchOption {
  final Key? key;
  final String semantics;
  final Widget Function(BuildContext context, Color ink) builder;

  const LoanSwitchOption({
    this.key,
    required this.semantics,
    required this.builder,
  });
}

/// Equal halves (or quarters), one of them chosen. The fill slides to a
/// tapped one over 200 ms and the words invert exactly where it covers
/// them; a tap mid-slide turns it round from where it is. Only the clip
/// moves, at paint time.
///
/// [quiet] has no outline: the chosen one sits on a soft pill. At large
/// text the answers stack and the fill shows at once.
class LoanSwitch extends StatefulWidget {
  /// The group's name, for screen readers.
  final String label;
  final List<LoanSwitchOption> options;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool quiet;

  const LoanSwitch({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.quiet = false,
  });

  static const double _radius = 26;

  @override
  State<LoanSwitch> createState() => _LoanSwitchState();
}

class _LoanSwitchState extends State<LoanSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _at;

  @override
  void initState() {
    super.initState();
    // Made here: stacked answers never read it before it is disposed.
    _at = AnimationController.unbounded(
      vsync: this,
      value: widget.selected.toDouble(),
    );
  }

  @override
  void didUpdateWidget(LoanSwitch old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    final to = widget.selected.toDouble();
    if (AppMotion.isReduced(context)) {
      _at.value = to;
    } else {
      _at.animateTo(to, duration: AppMotion.move, curve: AppMotion.lineOut);
    }
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  void _choose(int i) {
    if (i == widget.selected) return;
    AppHaptics.selection();
    widget.onChanged(i);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final ground = theme.scaffoldBackgroundColor;
    final quiet = widget.quiet;
    final stacked = AppSizes.isLargeText(context);
    final fill = quiet ? line.raised : ink;
    final onFill = quiet ? ink : ground;
    final n = widget.options.length;
    final radius = BorderRadius.circular(LoanSwitch._radius);

    Widget cells(Widget Function(int i) cell) => stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [for (var i = 0; i < n; i++) cell(i)],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (var i = 0; i < n; i++) Expanded(child: cell(i))],
          );

    Widget words(int i, Color color) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: quiet ? 2 : 8, vertical: 4),
        child: Center(
          heightFactor: 1,
          child: widget.options[i].builder(context, color),
        ),
      ),
    );

    // Between two answers, unless the fill is beside it.
    BoxDecoration edge(int i) => BoxDecoration(
      border: quiet || i == 0
          ? null
          : stacked
          ? Border(top: BorderSide(color: line.track, width: 1.5))
          : BorderDirectional(start: BorderSide(color: line.track, width: 1.5)),
    );

    Widget tap(int i) => MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: i == widget.selected,
        label: widget.options[i].semantics,
        child: InkWell(
          key: widget.options[i].key,
          onTap: () => _choose(i),
          splashFactory: NoSplash.splashFactory,
          highlightColor: i == widget.selected
              ? Colors.transparent
              : line.raised,
          borderRadius: quiet ? radius : null,
          child: DecoratedBox(
            decoration: edge(i),
            child: ExcludeSemantics(
              child: stacked
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: i == widget.selected ? fill : null,
                        borderRadius: quiet ? radius : null,
                      ),
                      child: words(i, i == widget.selected ? onFill : ink),
                    )
                  : words(i, ink),
            ),
          ),
        ),
      ),
    );

    Widget body = cells(tap);
    if (!stacked) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final clip = _SlideClipper(at: _at, count: n, rtl: rtl);
      body = IntrinsicHeight(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // The quiet pill sits behind the words; its ink never changes.
            if (quiet)
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _PillPainter(
                      at: _at,
                      count: n,
                      rtl: rtl,
                      color: fill,
                    ),
                  ),
                ),
              ),
            body,
            if (!quiet)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: ClipRect(
                        clipper: clip,
                        child: ColoredBox(
                          color: fill,
                          child: cells((i) => words(i, onFill)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.label,
      child: Material(
        color: quiet
            ? Colors.transparent
            : theme.cardTheme.color ?? theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: quiet
              ? BorderSide.none
              : BorderSide(color: line.track, width: 1.5),
        ),
        clipBehavior: quiet ? Clip.none : Clip.antiAlias,
        child: body,
      ),
    );
  }
}

/// The part the fill covers, moving with [at].
class _SlideClipper extends CustomClipper<Rect> {
  final Animation<double> at;
  final int count;
  final bool rtl;

  _SlideClipper({required this.at, required this.count, required this.rtl})
    : super(reclip: at);

  static Rect cell(Size size, double at, int count, bool rtl) {
    final w = size.width / count;
    final x = at * w;
    return Rect.fromLTWH(rtl ? size.width - x - w : x, 0, w, size.height);
  }

  @override
  Rect getClip(Size size) => cell(size, at.value, count, rtl);

  @override
  bool shouldReclip(_SlideClipper old) =>
      old.at != at || old.count != count || old.rtl != rtl;
}

class _PillPainter extends CustomPainter {
  final Animation<double> at;
  final int count;
  final bool rtl;
  final Color color;

  _PillPainter({
    required this.at,
    required this.count,
    required this.rtl,
    required this.color,
  }) : super(repaint: at);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      _SlideClipper.cell(size, at.value, count, rtl),
      const Radius.circular(LoanSwitch._radius),
    ),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_PillPainter old) =>
      old.at != at ||
      old.count != count ||
      old.rtl != rtl ||
      old.color != color;
}
