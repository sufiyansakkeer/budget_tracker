import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../dashboard/presentation/line/home_figure.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import 'loan_change_motion.dart';

/// "₹7,000 still to come back", set as Home sets its figure. When a change
/// moves it the digits roll to the new amount, a changed length rolls as a
/// whole, and the word gives way to the new one, going where it was. Said
/// once, as it is now.
class LoanFigure extends StatefulWidget {
  final LoanChange change;

  /// The formatted amount.
  final String figure;
  final String word;

  /// Counts for nothing now: muted digits.
  final bool later;

  const LoanFigure({
    super.key,
    required this.change,
    required this.figure,
    required this.word,
    this.later = false,
  });

  @override
  State<LoanFigure> createState() => _LoanFigureState();
}

class _LoanFigureState extends State<LoanFigure> {
  /// After the end stop has begun to travel; at once on the way back.
  int get _wordDelay => widget.change.back ? 0 : 75;
  int get _rollDelay => widget.change.back ? 0 : 120;

  late int _id;

  /// The digits rolling: index → its digits and its piece of the clock.
  Map<int, (DigitRoll, LoanSpan)> _digits = const {};

  /// The figure leaving as a whole, and how the new one comes in.
  String? _whole;
  LoanSpan _wholeOut = const LoanSpan.still(0);
  LoanSpan _wholeIn = const LoanSpan.still(1);

  /// The word leaving, where it was, and how the new one comes in.
  (String, Rect)? _word;
  LoanSpan _wordOut = const LoanSpan.still(0);
  LoanSpan _wordIn = const LoanSpan.still(1);
  final GlobalKey _wordKey = GlobalKey();

  /// As last laid out: the room there was, and whether the word went under
  /// the figure for want of it.
  double _room = double.infinity;
  bool _under = false;

  @override
  void initState() {
    super.initState();
    _id = widget.change.id;
    widget.change.clock.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.change.clock.removeStatusListener(_onStatus);
    super.dispose();
  }

  bool get _moving => _digits.isNotEmpty || _whole != null || _word != null;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _moving) setState(_rest);
  }

  void _rest() {
    _digits = const {};
    _whole = null;
    _word = null;
    _wholeIn = _wordIn = const LoanSpan.still(1);
  }

  @override
  void didUpdateWidget(LoanFigure old) {
    super.didUpdateWidget(old);
    final change = widget.change;
    final began = change.id != _id;
    _id = change.id;
    if (!began || !change.running) {
      if (old.figure != widget.figure || old.word != widget.word || began) {
        _rest();
      }
      return;
    }
    _changeWord(old, change.was);
    _changeFigure(old.figure, change.was);
  }

  void _changeWord(LoanFigure old, double was) {
    final shown = _wordIn.at(was);
    final under = _goesUnder(widget.figure, widget.word, _room);
    // The same word fades over too when the figure sends it elsewhere.
    final stays =
        under == _under &&
        (under ||
            old.figure == widget.figure ||
            LineMotion.rollPlan(old.figure, widget.figure) != null);
    if (old.word == widget.word && stays) {
      _word = null;
      _wordIn = LoanSpan(shown, 1, length: LoanEnter.resume);
      return;
    }
    final at = _wordRect;
    _word = at == null ? null : (old.word, at);
    _wordOut = LoanSpan(
      shown,
      0,
      delay: _wordDelay,
      length: 60,
      curve: AppMotion.lineIn,
    );
    _wordIn = LoanSpan(
      0,
      1,
      // Under the figure, once what was there has moved down.
      delay: under && !_under ? 120 : _wordDelay + 45,
      length: 110,
    );
  }

  /// Where the word is now, before the new one is laid out.
  Rect? get _wordRect {
    final word = _wordKey.currentContext?.findRenderObject();
    if (word is! RenderBox || !word.hasSize) return null;
    final from = word.localToGlobal(
      Offset.zero,
      ancestor: context.findRenderObject(),
    );
    return from & word.size;
  }

  void _changeFigure(String old, double was) {
    final rolling = _digits;
    final shown = _wholeIn.at(was);
    _digits = const {};
    _whole = null;
    _wholeIn = LoanSpan(shown, 1, length: LoanEnter.resume);
    if (old == widget.figure) {
      // Something else changed: what was rolling rolls on to its end.
      _digits = {
        for (final MapEntry(:key, value: (roll, span)) in rolling.entries)
          key: (roll, LoanSpan(span.at(was), 1, length: LoanEnter.resume)),
      };
      return;
    }
    final plan = LineMotion.rollPlan(old, widget.figure);
    if (plan != null) {
      _digits = {
        for (final roll in plan)
          roll.index: (roll, _rollFrom(roll, rolling[roll.index], was)),
      };
      return;
    }
    if (!LineMotion.rollsWhole(old, widget.figure)) return;
    _whole = old;
    _wholeOut = LoanSpan(
      shown,
      0,
      delay: _rollDelay,
      length: 120,
      curve: AppMotion.lineIn,
    );
    _wholeIn = LoanSpan(0, 1, delay: _rollDelay + 60, length: 200);
  }

  /// A digit asked to go back while it rolls turns round where it is.
  LoanSpan _rollFrom(DigitRoll roll, (DigitRoll, LoanSpan)? was, double at) {
    final turns = was != null && was.$1.from == roll.to;
    return LoanSpan(
      turns ? 1 - was.$2.at(at) : 0,
      1,
      delay: _rollDelay + roll.delayMs,
      length: LineMotion.rollDigit.inMilliseconds,
    );
  }

  double get _px => math.min(MediaQuery.textScalerOf(context).scale(48), 76);

  /// The whole digits, without their colour.
  TextStyle get _base =>
      AppTypography.figureAt(context.appTypography.figure, size: _px).copyWith(
        letterSpacing:
            _px *
            (Theme.of(context).brightness == Brightness.dark ? -0.02 : -0.03),
      );

  /// Whether [word] doesn't fit beside [figure] in [room].
  bool _goesUnder(String figure, String word, double room) {
    double width(String text, TextStyle style, TextScaler scaler) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return width(figure, _base, TextScaler.noScaling) +
            8 +
            width(
              word,
              DefaultTextStyle.of(context).style.merge(LineType.word),
              MediaQuery.textScalerOf(context),
            ) >
        room;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = widget.later ? muted : theme.colorScheme.onSurface;
    final px = _px;
    final base = _base.copyWith(color: ink);
    final symbol = AppTypography.figureAt(
      type.figure,
      size: px * 0.5,
      weight: FontWeight.w700,
    ).copyWith(color: ink, letterSpacing: 0);
    final small = AppTypography.figureAt(
      type.figure,
      size: px * 0.42,
      weight: FontWeight.w700,
    ).copyWith(color: muted, letterSpacing: -0.01 * px * 0.42);

    // [part] starts at [at] in the figure; its rolling digits are boxes.
    List<InlineSpan> digits(String part, int at, TextStyle style, bool rolls) =>
        !rolls || _digits.isEmpty
        ? [TextSpan(text: part, style: style)]
        : [
            for (var i = 0; i < part.length; i++)
              if (_digits[at + i] case (final roll, final span))
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: _DigitRoll(
                    key: const Key('loanFigureRoll'),
                    from: roll.from,
                    to: roll.to,
                    style: style,
                    progress: span.on(widget.change),
                  ),
                )
              else
                TextSpan(text: part[i], style: style),
          ];

    Widget amount(String figure, {bool rolls = false}) {
      final (prefix, whole, fraction, suffix) = HomeFigure.parts(figure);
      final start = math.max(0, figure.indexOf(RegExp(r'\d')));
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text.rich(
          TextSpan(
            children: [
              if (prefix.isNotEmpty)
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Transform.translate(
                    offset: Offset(0, -px * 0.27),
                    child: Padding(
                      padding: EdgeInsets.only(right: px * 0.03),
                      child: Text(
                        prefix,
                        style: symbol,
                        textScaler: TextScaler.noScaling,
                      ),
                    ),
                  ),
                ),
              ...digits(whole, start, base, rolls),
              if (fraction.isNotEmpty)
                ...digits(fraction, start + whole.length, small, rolls),
              if (suffix.isNotEmpty) TextSpan(text: ' $suffix', style: small),
            ],
          ),
          // An amount reads left to right in every language.
          textDirection: TextDirection.ltr,
          softWrap: false,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
        ),
      );
    }

    final number = _whole == null
        ? amount(widget.figure, rolls: true)
        : _Leaving(
            old: _WholeRoll(
              progress: _wholeOut.on(widget.change),
              reach: -0.6,
              child: amount(_whole!),
            ),
            child: _WholeRoll(
              progress: _wholeIn.on(widget.change),
              reach: 0.5,
              child: amount(widget.figure),
            ),
          );
    Text said(String text) =>
        Text(text, style: LineType.word.copyWith(color: muted));
    final word = FadeTransition(
      key: _wordKey,
      opacity: _wordIn.on(widget.change),
      child: said(widget.word),
    );
    return Semantics(
      label: CurrencyFormatter.forSpeech('${widget.figure} ${widget.word}'),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, box) {
                _room = box.maxWidth;
                _under = _goesUnder(widget.figure, widget.word, _room);
                return _under
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [number, word],
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(child: number),
                          const SizedBox(width: 8),
                          word,
                        ],
                      );
              },
            ),
          ),
          if (_word case (final old, final at))
            Positioned.fromRect(
              rect: at,
              child: FadeTransition(
                opacity: _wordOut.on(widget.change),
                child: said(old),
              ),
            ),
        ],
      ),
    );
  }
}

/// [old] over [child] while it goes, taking no room of its own.
class _Leaving extends StatelessWidget {
  final Widget old;
  final Widget child;

  const _Leaving({required this.old, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      PositionedDirectional(start: 0, top: 0, child: old),
    ],
  );
}

/// A figure rolling as a whole: up into its place, or on up out of it.
class _WholeRoll extends StatelessWidget {
  /// How much of it shows.
  final Animation<double> progress;

  /// Where it is when nothing of it shows, in its own heights.
  final double reach;
  final Widget child;

  const _WholeRoll({
    required this.progress,
    required this.reach,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: progress,
    child: PaintShift(
      animation: progress,
      offset: (size) => Offset(0, reach * (1 - progress.value) * size.height),
      child: child,
    ),
  );
}

/// One digit's column: the old above the new, one line of it showing.
class _DigitRoll extends StatelessWidget {
  final String from;
  final String to;
  final TextStyle style;
  final Animation<double> progress;

  const _DigitRoll({
    super.key,
    required this.from,
    required this.to,
    required this.style,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    Text digit(String d) =>
        Text(d, style: style, textScaler: TextScaler.noScaling);
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 0.5,
        child: PaintShift(
          animation: progress,
          offset: (size) => Offset(0, -0.5 * progress.value * size.height),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [digit(from), digit(to)],
          ),
        ),
      ),
    );
  }
}
