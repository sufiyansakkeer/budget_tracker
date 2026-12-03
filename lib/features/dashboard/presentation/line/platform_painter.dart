import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import 'line_geometry.dart';
import 'line_stop.dart';

/// Paints Home's row from [LineGeometry] alone (spec §2.2), in its layers
/// left to right: the thin stub, the scale break, the days (share line,
/// ticks, stops, poles, the end), then the platform (pieces, the rest,
/// notches, the buffer stop, the overrun or the "here" ring), then the
/// bracket under what matters.
///
/// The row is [rowHeight] tall; the bracket row sits [bracketGap] below it,
/// [bracketHeight] tall, so the painter is [height] tall. Geometry numbers
/// are drawn exactly; only the overrun and strip pieces get a 2 dp minimum
/// visible width so a tiny overspend is still seen.
///
/// Add's preview ([LineGeometry.isPreview], spec §2.11) draws the platform
/// alone: the thin stub runs on to the row's right edge (its end rounded)
/// with the slashes 3 px in from it, there is no today-end tick and no
/// days, the buffer stop reaches 5 px above and below the platform, and
/// the bracket (8 tall) hangs 2 px under it: [previewHeight] in all.
class PlatformPainter extends CustomPainter {
  static const double rowHeight = 26;
  static const double bracketGap = 3;
  static const double bracketHeight = 9;
  static const double height = rowHeight + bracketGap + bracketHeight;

  /// Add's preview: the buffer stop's top and height (the platform's 14 px
  /// plus 5 above and below), and the bracket's top and height.
  static const double previewStopTop = 1;
  static const double previewStopHeight = 24;
  static const double previewBracketTop = 22;
  static const double previewBracketHeight = 8;
  static const double previewHeight = previewBracketTop + previewBracketHeight;

  /// The painter's height for [g].
  static double heightFor(LineGeometry g) =>
      g.isPreview ? previewHeight : height;

  /// Smallest width an overrun or strip piece is drawn at.
  static const double minVisible = 2;

  final LineGeometry geometry;
  final LineTokens line;

  /// The screen ground (`bg`): cuts, halos and ring fills.
  final Color ground;

  /// Primary text (`fg`): the buffer stop, ticks, poles, end, bracket.
  final Color ink;

  /// Secondary text (`muted`): the slashes, the tab ring, the branch.
  final Color muted;
  final bool dark;

  /// Days (after today) whose dated group hangs below the row: a pole runs
  /// from the line down through the bracket row to it.
  final Set<int> poles;

  /// Days whose lone not-linked stop rises off the line as a dashed branch.
  final Set<int> branches;

  const PlatformPainter({
    required this.geometry,
    required this.line,
    required this.ground,
    required this.ink,
    required this.muted,
    required this.dark,
    this.poles = const {},
    this.branches = const {},
  });

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final w = g.rowWidth;
    final days = g.daysAfterToday;

    if (g.isPreview) {
      // The thin stub runs on to the row's right edge.
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(g.stopX, 10, w, 16),
          topRight: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        _fill(line.brand),
      );
      _scaleBreak(canvas);
      _platform(canvas);
      _bracket(canvas);
      return;
    }

    // Thin stub from the buffer stop to the end of today.
    canvas.drawRect(
      Rect.fromLTRB(g.stopX, 10, g.dayStart, 16),
      _fill(line.brand),
    );
    _scaleBreak(canvas);

    // Today-end tick.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(g.dayStart - 1, 6, 2, 14),
        const Radius.circular(1),
      ),
      _fill(ink),
    );

    if (days > 0) {
      // The day line, its right end rounded.
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(g.dayStart, 10, w, 16),
          topRight: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        _fill(line.brand),
      );

      // The overspend, shared thinly by every day after today.
      if (g.overrun != null && g.strip != null) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(g.xOfDay(1) - 3, 19, w, 21),
            const Radius.circular(1),
          ),
          _fill(line.over),
        );
      }

      // Ticks: every day (or every 7th when weekly), except the end and
      // days that carry a stop shape on the line.
      final onLine = {
        for (final m in g.stopMarks)
          if (m.stops.any(
            (s) => s.kind == LineStopKind.bill || s.kind == LineStopKind.tab,
          ))
            m.dayIndex,
      };
      final step = g.weeklyMarks ? 7 : 1;
      for (var d = step; d < days; d += step) {
        if (onLine.contains(d)) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(g.xOfDay(d) - 1, 8, 2, 10),
            const Radius.circular(1),
          ),
          _fill(line.onBrand),
        );
      }

      for (final m in g.stopMarks) {
        _stop(canvas, m);
      }
    }

    _platform(canvas);
    _bracket(canvas);
  }

  void _scaleBreak(Canvas canvas) {
    final g = geometry;
    final box = Rect.fromLTWH(g.breakStart, 3, g.breakEnd - g.breakStart, 20);
    // A 115° CSS gradient: bands across the box, perpendicular to it.
    const angle = 115 * math.pi / 180;
    final dir = Offset(math.sin(angle), -math.cos(angle));
    final length =
        box.width * math.sin(angle).abs() + box.height * math.cos(angle).abs();
    canvas.save();
    canvas.clipRect(box);
    canvas.translate(box.center.dx, box.center.dy);
    canvas.rotate(math.atan2(dir.dy, dir.dx));
    final bands = <(double, double, Color)>[
      (0.22, 0.34, ground),
      (0.34, 0.46, muted),
      (0.46, 0.58, ground),
      (0.58, 0.70, muted),
      (0.70, 0.82, ground),
    ];
    for (final (a, b, color) in bands) {
      canvas.drawRect(
        Rect.fromLTRB(
          -length / 2 + a * length,
          -40,
          -length / 2 + b * length,
          40,
        ),
        _fill(color),
      );
    }
    canvas.restore();
  }

  void _stop(Canvas canvas, StopMark m) {
    final x = m.x;
    final kinds = m.stops.map((s) => s.kind).toSet();
    if (poles.contains(m.dayIndex)) {
      canvas.drawRect(Rect.fromLTRB(x - 1, 13, x + 1, height), _fill(ink));
    }
    if (branches.contains(m.dayIndex)) {
      _dashedLine(canvas, Offset(x, 0), Offset(x, 12), muted, 2, 3);
    }
    final halo = dark ? 4.0 : 3.0;
    if (kinds.contains(LineStopKind.bill)) {
      final r = Rect.fromCenter(center: Offset(x, 13), width: 14, height: 14);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(halo), Radius.circular(3 + halo)),
        _fill(ground),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(3)),
        _fill(line.bills),
      );
    } else if (kinds.contains(LineStopKind.tab)) {
      final c = Offset(x, 13);
      canvas.drawCircle(c, 7 + 3, _fill(ground));
      canvas.drawCircle(
        c,
        7 - 1.5,
        Paint()
          ..color = muted
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..isAntiAlias = true,
      );
    }
    if (kinds.contains(LineStopKind.end)) {
      final r = Rect.fromLTWH(x - 3, 2, 6, 22);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(6)),
        _fill(ground),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(3)),
        _fill(ink),
      );
    }
  }

  void _platform(Canvas canvas) {
    final g = geometry;
    final first = g.pieces.isEmpty ? null : g.pieces.first;
    for (final p in g.pieces) {
      final r = Rect.fromLTWH(p.x, 6, p.width, 14);
      final rr = identical(p, first)
          ? RRect.fromRectAndCorners(
              r,
              topLeft: const Radius.circular(7),
              bottomLeft: const Radius.circular(7),
            )
          : RRect.fromRectAndRadius(r, Radius.zero);
      if (p.isDraft) {
        canvas.drawRRect(rr, _fill(ground));
        final inner = rr.deflate(1);
        final path = Path()..addRRect(inner);
        _dashedPath(canvas, path, line.spent, 2, 3);
      } else {
        canvas.drawRRect(rr, _fill(line.spent));
      }
    }

    // The tangerine rest: what is left of today's amount.
    if (g.restStart < g.platformWidth) {
      final r = Rect.fromLTRB(g.restStart, 6, g.platformWidth, 14 + 6);
      canvas.drawRRect(
        first == null
            ? RRect.fromRectAndCorners(
                r,
                topLeft: const Radius.circular(7),
                bottomLeft: const Radius.circular(7),
              )
            : RRect.fromRectAndRadius(r, Radius.zero),
        _fill(line.brand),
      );
    }

    // Notches: cuts between pieces.
    final nw = g.notchWidth;
    for (final x in g.notches) {
      canvas.drawRect(Rect.fromLTWH(x - nw / 2, 4, nw, 18), _fill(ground));
    }

    // The buffer stop: the end of today's amount. Never moves.
    final stop = g.isPreview
        ? Rect.fromLTWH(g.stopX - 2.5, previewStopTop, 5, previewStopHeight)
        : Rect.fromLTWH(g.stopX - 2.5, 0, 5, rowHeight);
    final stopHalo = dark ? 3.0 : 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop.inflate(stopHalo), const Radius.circular(4)),
      _fill(ground),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop, const Radius.circular(2)),
      _fill(ink),
    );

    final over = g.overrun;
    if (over != null) {
      final width = math.max(over.width, minVisible);
      final r = Rect.fromLTWH(over.start, 5, width, 16);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r.inflate(1),
          topRight: const Radius.circular(4),
          bottomRight: const Radius.circular(4),
        ),
        _fill(ground),
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topRight: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        _fill(line.over),
      );
      // The crossed ring, right-aligned to the overrun's end (never back
      // over the buffer stop).
      final cx = math.max(over.start + width - 10, over.start + 10);
      final c = Offset(cx, 13);
      canvas.drawCircle(c, 10, _fill(ground));
      canvas.save();
      canvas.translate(cx - 9, 13 - 9.0);
      MoneyShapePainter(
        kind: MoneyShapeKind.over,
        line: line,
        ground: ground,
        ink: ink,
        muted: muted,
        solidKept: !dark,
      ).paint(canvas, const Size.square(18));
      canvas.restore();
    }

    // "Here": where today's spending has reached.
    final here = g.ringX;
    if (here != null) {
      final c = Offset(here, 13);
      canvas.drawCircle(c, 12, _fill(ground));
      canvas.drawCircle(c, 10, _fill(line.brand));
      canvas.drawCircle(c, 5, _fill(ink));
    }
  }

  void _bracket(Canvas canvas) {
    final g = geometry;
    final over = g.overrun;
    double from;
    double to;
    if (over != null) {
      from = over.start;
      to = over.start + math.max(over.width, minVisible);
    } else {
      if (g.restStart >= g.platformWidth - 1e-9) return;
      from = g.restStart;
      to = g.platformWidth;
    }
    final top = g.isPreview ? previewBracketTop : rowHeight + bracketGap;
    final tall = g.isPreview ? previewBracketHeight : bracketHeight;
    final bottom = top + tall;
    final paint = _fill(ink);
    canvas.drawRect(Rect.fromLTRB(from, bottom - 2, to, bottom), paint);
    for (final x in [from, to - 3]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, 3, tall),
          const Radius.circular(1),
        ),
        paint,
      );
    }
  }

  void _dashedLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    double width,
    double dash,
  ) {
    _dashedPath(
      canvas,
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy),
      color,
      width,
      dash,
    );
  }

  void _dashedPath(
    Canvas canvas,
    Path path,
    Color color,
    double width,
    double dash,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..isAntiAlias = true;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(d + dash, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d = end + dash;
      }
    }
  }

  @override
  bool shouldRepaint(PlatformPainter old) =>
      !identical(old.geometry, geometry) ||
      old.line != line ||
      old.ground != ground ||
      old.ink != ink ||
      old.muted != muted ||
      old.dark != dark ||
      !_sameSet(old.poles, poles) ||
      !_sameSet(old.branches, branches);

  static bool _sameSet(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}
