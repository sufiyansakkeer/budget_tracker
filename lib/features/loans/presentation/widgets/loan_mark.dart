import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/line_tokens.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';

/// What a mark on a loan's line stands for. Shape carries the meaning, not
/// colour alone: money out is a hollow ring with an arrow leaving, money in
/// a filled disc with an arrow arriving.
enum LoanMarkKind {
  lent,
  borrowed,

  /// Repaid, or the whole loan settled.
  done,

  /// Let go: no money moved.
  letGo,
  cancelled,

  /// Due later.
  due,

  /// Due later, and a budget keeps the money aside for it.
  setAside,
  noDate,
  overdue,
  today;

  /// How a loan stands, as its row shows it.
  static LoanMarkKind of(LoanLedger l) => switch (l.status) {
    LoanStatus.overdue => overdue,
    LoanStatus.settled => done,
    LoanStatus.cancelled => cancelled,
    LoanStatus.active =>
      l.loan.dueDate == null
          ? noDate
          : LoanCopy.isSetAside(l)
          ? setAside
          : due,
  };
}

/// A 24 dp mark on a loan's line or beside its row. Drawn only: the words
/// next to it say what it means.
class LoanMark extends StatelessWidget {
  final LoanMarkKind kind;
  final double size;

  /// What a hollow mark is filled with: the page by default, so the line
  /// never shows through.
  final Color? ground;

  const LoanMark(this.kind, {super.key, this.size = 24, this.ground});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    return CustomPaint(
      size: Size.square(size),
      painter: LoanMarkPainter(
        kind: kind,
        color: switch (kind) {
          LoanMarkKind.letGo ||
          LoanMarkKind.cancelled ||
          LoanMarkKind.noDate => theme.colorScheme.onSurfaceVariant,
          LoanMarkKind.setAside => line.bills,
          LoanMarkKind.overdue => line.over,
          LoanMarkKind.today => line.brand,
          _ => ink,
        },
        ground: ground ?? theme.scaffoldBackgroundColor,
        rtl: Directionality.of(context) == TextDirection.rtl,
      ),
    );
  }
}

class LoanMarkPainter extends CustomPainter {
  final LoanMarkKind kind;
  final Color color;
  final Color ground;
  final bool rtl;

  const LoanMarkPainter({
    required this.kind,
    required this.color,
    required this.ground,
    this.rtl = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24 grid.
    canvas.save();
    canvas.scale(size.width / 24);
    const c = Offset(12, 12);
    final fill = Paint()..color = color;
    final back = Paint()..color = ground;
    Paint stroke(double w, [Color? paint]) => Paint()
      ..color = paint ?? color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void ring(double w) {
      canvas.drawCircle(c, 12, back);
      canvas.drawCircle(c, 12 - w / 2, stroke(w));
    }

    void dashed(double w) {
      canvas.drawCircle(c, 12, back);
      const dashes = 9;
      final rect = Rect.fromCircle(center: c, radius: 12 - w / 2);
      const step = 2 * math.pi / dashes;
      for (var i = 0; i < dashes; i++) {
        canvas.drawArc(
          rect,
          i * step - math.pi / 2,
          step * 0.5,
          false,
          stroke(w),
        );
      }
    }

    void cross(double reach, double w) {
      canvas
        ..drawLine(
          c.translate(-reach, -reach),
          c.translate(reach, reach),
          stroke(w),
        )
        ..drawLine(
          c.translate(reach, -reach),
          c.translate(-reach, reach),
          stroke(w),
        );
    }

    // An arrow leaves towards the end of the line of text; it arrives from
    // there.
    void arrow({required bool out, required Color ink}) {
      canvas.save();
      if (rtl) {
        canvas
          ..translate(24, 0)
          ..scale(-1, 1);
      }
      final path = out
          ? (Path()
              ..moveTo(8.6, 15.4)
              ..lineTo(15.4, 8.6)
              ..moveTo(10, 8.6)
              ..lineTo(15.4, 8.6)
              ..lineTo(15.4, 14))
          : (Path()
              ..moveTo(15.4, 8.6)
              ..lineTo(8.6, 15.4)
              ..moveTo(14, 15.4)
              ..lineTo(8.6, 15.4)
              ..lineTo(8.6, 10));
      canvas
        ..drawPath(path, stroke(1.8, ink))
        ..restore();
    }

    switch (kind) {
      case LoanMarkKind.lent:
        ring(2);
        arrow(out: true, ink: color);
      case LoanMarkKind.borrowed:
        canvas.drawCircle(c, 12, fill);
        arrow(out: false, ink: ground);
      case LoanMarkKind.done:
        canvas
          ..drawCircle(c, 12, fill)
          ..drawPath(
            Path()
              ..moveTo(7.6, 12.4)
              ..lineTo(10.7, 15.4)
              ..lineTo(16.4, 9),
            stroke(2, ground),
          );
      case LoanMarkKind.letGo:
        dashed(2);
        canvas.drawLine(
          const Offset(8.5, 12),
          const Offset(15.5, 12),
          stroke(2),
        );
      case LoanMarkKind.cancelled:
        dashed(2);
        cross(3, 2);
      case LoanMarkKind.noDate:
        dashed(2.5);
      case LoanMarkKind.due || LoanMarkKind.setAside || LoanMarkKind.today:
        ring(5);
      case LoanMarkKind.overdue:
        ring(3);
        cross(3.4, 2.8);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LoanMarkPainter old) =>
      old.kind != kind ||
      old.color != color ||
      old.ground != ground ||
      old.rtl != rtl;
}

/// The small overdue cross beside words ("₹4,500 overdue"), in [color].
class LoanOverdueCross extends StatelessWidget {
  final Color color;
  final double size;

  const LoanOverdueCross({super.key, required this.color, this.size = 16});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: LoanMarkPainter(
      kind: LoanMarkKind.overdue,
      color: color,
      ground: Colors.transparent,
    ),
  );
}
