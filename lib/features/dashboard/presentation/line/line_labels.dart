import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/money_shape.dart';
import 'line_copy.dart';
import 'line_direction.dart';
import 'line_styles.dart';

export 'line_styles.dart';
import 'line_stop.dart';

/// "Then 21 days" / "1 mark = 1 day", at the start above the row.
class ThenBlock extends StatelessWidget {
  final LineCopy copy;
  final LineStyles styles;

  const ThenBlock({super.key, required this.copy, required this.styles});

  static Size measure(LineCopy copy, LineStyles s, LineMeasure m) =>
      m.pair(copy.thenTitle, s.thenTitle, copy.thenSub, s.sub);

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(copy.thenTitle, style: styles.thenTitle, softWrap: false),
        if (copy.thenSub != null)
          Text(copy.thenSub!, style: styles.sub, softWrap: false),
      ],
    ),
  );
}

/// Width of the shape column beside an above label (shape + gap).
const double _shapeColumn = 14 + 7;

/// A stop's words above the row: a lone not-linked bill ("Netflix ₹649" /
/// "21 Dec, not set aside" + its dashed square) or the end ("30 Dec" /
/// "end"). Its button sits over it; the words are not read separately.
class AboveLabel extends StatelessWidget {
  final StopCopy stop;
  final LineStyles styles;

  const AboveLabel({super.key, required this.stop, required this.styles});

  bool get _isEnd => stop.mark.stops.single.kind == LineStopKind.end;

  static Size measure(StopCopy stop, LineStyles s, LineMeasure m) {
    final isEnd = stop.mark.stops.single.kind == LineStopKind.end;
    final words = m.pair(
      stop.aboveTitle!,
      isEnd ? s.endTitle : s.label,
      stop.aboveSub,
      s.sub,
    );
    return isEnd
        ? words
        : Size(words.width + _shapeColumn, math.max(words.height, 16));
  }

  @override
  Widget build(BuildContext context) {
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          stop.aboveTitle!,
          style: _isEnd ? styles.endTitle : styles.label,
          softWrap: false,
          textAlign: TextAlign.end,
        ),
        Text(
          stop.aboveSub!,
          style: styles.sub,
          softWrap: false,
          textAlign: TextAlign.end,
        ),
      ],
    );
    if (_isEnd) return words;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        words,
        const SizedBox(width: 7),
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: MoneyShape(kind: MoneyShapeKind.branch, size: 14),
        ),
      ],
    );
  }
}

/// "Bills unavailable" / "Amount may be high" with a warning, above the row
/// when bills could not load. Not a button.
class BillsUnavailableLabel extends StatelessWidget {
  final LineCopy copy;
  final LineStyles styles;

  const BillsUnavailableLabel({
    super.key,
    required this.copy,
    required this.styles,
  });

  static Size measure(LineCopy copy, LineStyles s, LineMeasure m) {
    final words = m.pair(
      copy.billsUnavailableTitle!,
      s.label,
      copy.billsUnavailableSub,
      s.sub,
    );
    return Size(words.width + 16 + 7, math.max(words.height, 17));
  }

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              copy.billsUnavailableTitle!,
              style: styles.label,
              softWrap: false,
            ),
            Text(copy.billsUnavailableSub!, style: styles.sub, softWrap: false),
          ],
        ),
        const SizedBox(width: 7),
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.warning_rounded,
            size: 16,
            color: styles.ink,
            semanticLabel: null,
          ),
        ),
      ],
    ),
  );
}

/// Start padding of a dated group's date, clear of its spine.
const double _dateInset = 22;

/// Minimum height of one line of a dated group.
const double _groupRow = 18;

/// A dated group under the row ("15 Dec", then [bill] Electricity, [tab]
/// Ravi’s tab) on a spine that continues the stop's pole. With [dateOnly]
/// (200 % text, or when labels fell back to the list) only the date.
class BelowGroup extends StatelessWidget {
  final StopCopy stop;
  final LineStyles styles;
  final bool dateOnly;

  const BelowGroup({
    super.key,
    required this.stop,
    required this.styles,
    this.dateOnly = false,
  });

  static Size measure(
    StopCopy stop,
    LineStyles s,
    LineMeasure m, {
    bool dateOnly = false,
    double maxWidth = double.infinity,
  }) {
    final date = m.text(stop.date, s.date, maxWidth: maxWidth - _dateInset);
    var w = _dateInset + date.width;
    var h = date.height;
    if (!dateOnly) {
      for (final r in stop.rows) {
        final t = m.text(r.label, s.label);
        w = math.max(w, 14 + 8 + t.width);
        h += math.max(_groupRow, t.height);
      }
    }
    return Size(w, h);
  }

  static MoneyShapeKind shapeOf(LineStopKind k) => switch (k) {
    LineStopKind.bill => MoneyShapeKind.bill,
    LineStopKind.loan => MoneyShapeKind.payBack,
    LineStopKind.tab => MoneyShapeKind.tab,
    LineStopKind.notLinked => MoneyShapeKind.branch,
    LineStopKind.end => MoneyShapeKind.end,
  };

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SpinePainter(
        color: styles.ink,
        toLastRow: !dateOnly,
        direction: Directionality.of(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: _dateInset),
            child: Text(stop.date, style: styles.date),
          ),
          if (!dateOnly)
            for (final r in stop.rows)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _groupRow),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: styles.ground,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(color: styles.ground, spreadRadius: 2),
                        ],
                      ),
                      child: MoneyShape(kind: shapeOf(r.kind), size: 14),
                    ),
                    const SizedBox(width: 8),
                    Text(r.label, style: styles.label, softWrap: false),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// The 2 dp spine down a dated group, centred on its shapes (6 dp from
/// the start), from the top to the middle of the last line (or of the date
/// alone).
class _SpinePainter extends CustomPainter {
  final Color color;
  final bool toLastRow;
  final TextDirection direction;

  const _SpinePainter({
    required this.color,
    required this.toLastRow,
    required this.direction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = toLastRow ? size.height - _groupRow / 2 : size.height / 2;
    paintInDirection(
      canvas,
      size,
      direction,
      () => canvas.drawRect(
        Rect.fromLTRB(6, 0, 8, bottom),
        Paint()..color = color,
      ),
    );
  }

  @override
  bool shouldRepaint(_SpinePainter old) =>
      old.color != color ||
      old.toLastRow != toLastRow ||
      old.direction != direction;
}

/// The dashed connector from a not-linked label's square down to the line.
class DashedConnector extends StatelessWidget {
  final Color color;

  const DashedConnector({super.key, required this.color});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _DashedPainter(color));
}

class _DashedPainter extends CustomPainter {
  final Color color;

  const _DashedPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, 2, math.min(3, size.height - y)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.color != color;
}

/// The bracket's words: "₹568.18 left today" (in the morning the whole
/// "₹868.18 left today"), or [over] "₹131.82 over today", right-aligned.
class BracketWords extends StatelessWidget {
  final LineCopy copy;
  final LineStyles styles;

  /// The day has closed (spec §5 demo 7): "[check] Closed ₹568.18 under",
  /// over "[over] Closed ₹131.82 over".
  final bool closed;

  /// How wrapped lines align: to the end under the row's bracket, from the
  /// start on Home's map, where the words start under the bracket's start.
  final TextAlign align;

  const BracketWords({
    super.key,
    required this.copy,
    required this.styles,
    this.closed = false,
    this.align = TextAlign.end,
  });

  static Size measure(
    LineCopy copy,
    LineStyles s,
    LineMeasure m,
    double maxWidth,
  ) {
    final figure = copy.bracketFigure;
    final painter = TextPainter(
      text: TextSpan(
        children: [
          if (figure != null)
            TextSpan(
              text: figure,
              style: copy.isOver ? s.overFigure : s.bracketFigure,
            ),
          TextSpan(
            text: figure == null ? copy.bracketWords : ' ${copy.bracketWords}',
            style: copy.isOver ? s.overWords : s.bracketWords,
          ),
        ],
        style: m.base,
      ),
      textDirection: m.direction,
      textScaler: m.scaler,
    )..layout(maxWidth: maxWidth - (copy.isOver ? 22 : 0));
    final size = Size(painter.width + (copy.isOver ? 22 : 0), painter.height);
    painter.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) {
    final closedFigure = copy.closedFigure;
    if (closed && closedFigure != null) {
      // A day over closes too (the spec's "closed at midnight"), with the
      // over shape and words.
      final over = copy.isOver;
      final wordsStyle = over ? styles.overWords : styles.bracketWords;
      final closedSpan = TextSpan(
        children: [
          TextSpan(text: '${LineCopy.closedLead} ', style: wordsStyle),
          TextSpan(
            text: closedFigure,
            style: over ? styles.overFigure : styles.bracketFigure,
          ),
          TextSpan(
            text: ' ${over ? LineCopy.closedOverTail : LineCopy.closedTail}',
            style: wordsStyle,
          ),
        ],
      );
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6, end: 6),
            child: over
                ? const MoneyShape(kind: MoneyShapeKind.over)
                : Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: styles.bracketWords.color,
                  ),
          ),
          Flexible(
            child: Text.rich(
              closedSpan,
              semanticsLabel: CurrencyFormatter.speechLabel(
                closedSpan.toPlainText(),
              ),
              textAlign: align,
            ),
          ),
        ],
      );
    }
    final figure = copy.bracketFigure;
    final span = TextSpan(
      children: [
        if (figure != null)
          TextSpan(
            text: figure,
            style: copy.isOver ? styles.overFigure : styles.bracketFigure,
          ),
        TextSpan(
          text: figure == null ? copy.bracketWords : ' ${copy.bracketWords}',
          style: copy.isOver ? styles.overWords : styles.bracketWords,
        ),
      ],
    );
    final words = Text.rich(
      span,
      semanticsLabel: CurrencyFormatter.speechLabel(span.toPlainText()),
      textAlign: align,
    );
    if (!copy.isOver) return words;
    // The over shape sits beside the words (22 dp, as measured), so the
    // words wrap in the same width the layout measured.
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.only(top: 6, end: 6),
          child: MoneyShape(kind: MoneyShapeKind.over),
        ),
        Flexible(child: words),
      ],
    );
  }
}

/// One line of the stop list: its shape, the date in bold, then what it is.
class StopListLineView extends StatelessWidget {
  final Widget shape;
  final String date;
  final String text;
  final LineStyles styles;

  const StopListLineView({
    super.key,
    required this.shape,
    required this.date,
    required this.text,
    required this.styles,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: SizedBox.square(dimension: 14, child: shape),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: date, style: styles.listDate),
              TextSpan(text: ' $text', style: styles.listText),
            ],
          ),
        ),
      ),
    ],
  );
}
