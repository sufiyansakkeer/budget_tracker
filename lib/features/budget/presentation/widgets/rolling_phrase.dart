import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;

import '../../../../core/constants/app_motion.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../dashboard/presentation/line/line_motion.dart';

/// A figure with the words around it on one line of text ("₹30,000 budget",
/// "₹868.18  from Thu 31 Dec"), whose figure rolls to a new one
/// ([RollingText]) while the words change at once. A change mid-roll goes on
/// from what is on screen; with reduced motion the new figure is there at
/// once. Said once, as [semanticsLabel].
///
/// At rest it is one plain run of text, so its words wrap and measure as
/// any other text; only a rolling figure is a box of its own.
class RollingPhrase extends StatefulWidget {
  final String before;
  final String figure;
  final String after;

  /// The words' style, which the figure's builds on.
  final TextStyle? style;
  final TextStyle figureStyle;
  final TextStyle? afterStyle;
  final String semanticsLabel;

  /// When given, a new figure rolls only if this changed with it.
  final Object? rollKey;

  /// Names the text itself.
  final Key? textKey;

  const RollingPhrase({
    super.key,
    this.before = '',
    required this.figure,
    this.after = '',
    this.style,
    required this.figureStyle,
    this.afterStyle,
    required this.semanticsLabel,
    this.rollKey,
    this.textKey,
  });

  @override
  State<RollingPhrase> createState() => _RollingPhraseState();
}

class _RollingPhraseState extends State<RollingPhrase>
    with SingleTickerProviderStateMixin {
  /// How long the figure keeps its box: the longest roll and the frame it
  /// starts in.
  late final AnimationController _c;

  /// What the figure's box shows while it rolls; null at rest.
  String? _rolling;

  /// The roll is digit by digit, each digit a box: those read left to right
  /// in every language, as the figure does.
  bool _byDigit = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: AppMotion.emphasized + const Duration(milliseconds: 40),
    )..addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _rolling = null);
    }
  }

  @override
  void didUpdateWidget(RollingPhrase old) {
    super.didUpdateWidget(old);
    if (old.figure == widget.figure) return;
    final held = widget.rollKey != null && old.rollKey == widget.rollKey;
    _byDigit = LineMotion.rollPlan(old.figure, widget.figure) != null;
    // A figure with an Arabic sign has no one direction to lay boxes in.
    final rolls = _byDigit
        ? !Bidi.hasAnyRtl(widget.figure)
        : LineMotion.rollsWhole(old.figure, widget.figure);
    if (held ||
        !rolls ||
        AppMotion.isReduced(context) ||
        !_fits(old.figure) ||
        !_fits(widget.figure)) {
      _c.stop();
      _rolling = null;
      return;
    }
    // The box opens on the figure on screen, then is given the new one.
    _rolling ??= old.figure;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _rolling == null) return;
      setState(() => _rolling = widget.figure);
      _c.forward(from: 0);
    });
  }

  /// Whether [figure] keeps to one line while it rolls. At rest a longer one
  /// breaks over two, which a box can't: it then changes without rolling.
  bool _fits(String figure) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final style = DefaultTextStyle.of(context).style.merge(widget.figureStyle);
    final painter = TextPainter(
      text: TextSpan(text: figure, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    // Each rolling digit is a box of its own, up to 1 dp wider.
    final width = painter.width + figure.length;
    painter.dispose();
    final size = style.fontSize ?? kDefaultFontSize;
    final scale = MediaQuery.textScalerOf(context).scale(size) / size;
    return width * scale <= box.constraints.maxWidth;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rolling = _rolling;
    final span = TextSpan(
      children: [
        if (widget.before.isNotEmpty) TextSpan(text: widget.before),
        if (rolling == null)
          TextSpan(text: widget.figure, style: widget.figureStyle)
        else
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            style: widget.figureStyle,
            // The line of text scales the box itself.
            child: MediaQuery.withNoTextScaling(
              // As wide as its digits: a rolling digit would otherwise
              // take the whole line it is given.
              child: UnconstrainedBox(
                constrainedAxis: Axis.vertical,
                child: Directionality(
                  textDirection: _byDigit
                      ? TextDirection.ltr
                      : Directionality.of(context),
                  child: RollingText(rolling, style: widget.figureStyle),
                ),
              ),
            ),
          ),
        if (widget.after.isNotEmpty)
          TextSpan(text: widget.after, style: widget.afterStyle),
      ],
    );
    return Semantics(
      label: widget.semanticsLabel,
      excludeSemantics: true,
      child: Text.rich(key: widget.textKey, span, style: widget.style),
    );
  }
}
