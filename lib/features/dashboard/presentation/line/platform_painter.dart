import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import 'line_geometry.dart';
import 'line_motion.dart';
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
///
/// Home's map ([LineGeometry.isMap], spec §3.1) is the platform alone as
/// the whole row, with the bracket under it: no stub, break or days.
///
/// With a [playback] (Home, spec §5 demos 1 and 7) the platform's marks are
/// drawn from the transition in flight ([LineFrame]) and the days from the
/// midnight step, repainting on its ticks without a build or a layout.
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

  /// The motion in flight; null draws [geometry] at rest.
  final LinePlayback? playback;

  /// Home's shapes-only line (no labels around it): a branch ends in its
  /// own 14 dp dashed square above the line, where a label would carry it.
  final bool branchSquares;

  PlatformPainter({
    required this.geometry,
    required this.line,
    required this.ground,
    required this.ink,
    required this.muted,
    required this.dark,
    this.poles = const {},
    this.branches = const {},
    this.playback,
    this.branchSquares = false,
  }) : super(repaint: playback?.repaint);

  /// The platform's marks as they would be drawn now.
  @visibleForTesting
  LineFrame get debugFrame =>
      playback?.frameFor(geometry) ?? LineFrame.of(geometry);

  /// Colour [c] at [opacity] of its own alpha.
  static Color _faded(Color c, double opacity) =>
      opacity >= 1 ? c : c.withValues(alpha: c.a * opacity);

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final w = g.rowWidth;
    final frame = debugFrame;
    final play = playback;
    final step = play?.step;
    // The midnight step: each day of the new line, where it is now.
    double at(double x) => step == null ? x : x + play!.dayOffset(x);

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
      _platform(canvas, frame);
      _bracket(canvas, frame);
      return;
    }

    if (g.isMap) {
      _platform(canvas, frame);
      _bracket(canvas, frame);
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

    _days(canvas, frame, at);

    _platform(canvas, frame);
    _bracket(canvas, frame);
  }

  /// The day line after today: the line, the overspend's share line, the
  /// ticks, the day slipping under at midnight, and the stops. [at] maps a
  /// day's x to where the midnight step has it now.
  void _days(Canvas canvas, LineFrame frame, double Function(double) at) {
    final g = geometry;
    final w = g.rowWidth;
    final days = g.daysAfterToday;
    final play = playback;
    final step = play?.step;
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
      final share = frame.share;
      if (share != null && share.opacity > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(share.x, 19, share.w, 2),
            const Radius.circular(1),
          ),
          _fill(_faded(line.over, share.opacity)),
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
      final every = g.weeklyMarks ? 7 : 1;
      for (var d = every; d < days; d += every) {
        if (onLine.contains(d)) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(at(g.xOfDay(d)) - 1, 8, 2, 10),
            const Radius.circular(1),
          ),
          _fill(line.onBrand),
        );
      }
      if (step != null) {
        // The day that has just become today: its tick (or its stops)
        // slips under the platform's end, fading.
        final o = DayStep.slippingTickOpacity(play!.stepMs);
        final shaped = step.slipping?.stops.any(
          (s) => s.kind == LineStopKind.bill || s.kind == LineStopKind.tab,
        );
        final slipping = shaped == true ? step.slipping : null;
        if (o > 0 && slipping == null) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(at(g.dayStart) - 1, 8, 2, 10),
              const Radius.circular(1),
            ),
            _fill(_faded(line.onBrand, o)),
          );
        } else if (o > 0) {
          final x = at(g.dayStart);
          canvas.saveLayer(
            Rect.fromLTRB(x - 14, 0, x + 14, rowHeight),
            Paint()..color = Color.fromRGBO(0, 0, 0, o),
          );
          // No pole or branch: its labels have already gone.
          _stop(
            canvas,
            StopMark(dayIndex: -1, x: x, stops: slipping!.stops),
            x,
          );
          canvas.restore();
        }
      }

      for (final m in g.stopMarks) {
        _stop(canvas, m, at(m.x));
      }
    }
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

  void _stop(Canvas canvas, StopMark m, double x) {
    final kinds = m.stops.map((s) => s.kind).toSet();
    if (poles.contains(m.dayIndex)) {
      canvas.drawRect(Rect.fromLTRB(x - 1, 13, x + 1, height), _fill(ink));
    }
    final branch = branches.contains(m.dayIndex);
    if (branch && branchSquares) {
      final sq = Rect.fromCenter(center: Offset(x, -9), width: 14, height: 14);
      canvas.drawRRect(
        RRect.fromRectAndRadius(sq, const Radius.circular(3)),
        _fill(ground),
      );
      _dashedPath(
        canvas,
        Path()..addRRect(
          RRect.fromRectAndRadius(sq.deflate(1), const Radius.circular(3)),
        ),
        muted,
        2,
        3,
      );
      _dashedLine(canvas, Offset(x, -2), Offset(x, 12), muted, 2, 3);
    } else if (branch) {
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

  void _platform(Canvas canvas, LineFrame f) {
    final g = geometry;
    canvas.save();
    // The midnight step moves the platform's own marks out and back.
    if (f.platformShift != 0) canvas.translate(f.platformShift, 0);

    RRect shape(Rect r) => r.left < 0.5
        ? RRect.fromRectAndCorners(
            r,
            topLeft: const Radius.circular(7),
            bottomLeft: const Radius.circular(7),
          )
        : RRect.fromRectAndRadius(r, Radius.zero);

    // The tangerine rest: what is left of today's amount. Drawn first, so
    // pieces leaving at midnight fade off it as it stretches back.
    final rest = f.rest;
    if (rest != null && rest.w > 0) {
      canvas.drawRRect(
        shape(Rect.fromLTWH(rest.x, 6, rest.w, 14)),
        _fill(_faded(line.brand, rest.opacity)),
      );
    }

    for (final p in f.pieces) {
      if (p.w <= 0) continue;
      final rr = shape(Rect.fromLTWH(p.x, 6, p.w, 14));
      if (p.isDraft) {
        canvas.drawRRect(rr, _fill(_faded(ground, p.opacity)));
        final path = Path()..addRRect(rr.deflate(1));
        _dashedPath(canvas, path, _faded(line.spent, p.opacity), 2, 3);
      } else {
        canvas.drawRRect(rr, _fill(_faded(line.spent, p.opacity)));
      }
    }

    // Notches: cuts between pieces.
    final nw = g.notchWidth;
    for (final p in f.pieces) {
      if (!p.notch || p.notchOpacity <= 0) continue;
      canvas.drawRect(
        Rect.fromLTWH(p.x - nw / 2, 4, nw, 18),
        _fill(_faded(ground, p.notchOpacity)),
      );
    }

    // The buffer stop: the end of today's amount. Spending never moves it;
    // at midnight it steps with the rest of the platform (as in the mockup).
    // On Home's map it comes in when the row goes over ([LineFrame.stop]).
    final stopX = f.stop?.x ?? g.stopX;
    final stop = g.isPreview
        ? Rect.fromLTWH(stopX - 2.5, previewStopTop, 5, previewStopHeight)
        : Rect.fromLTWH(stopX - 2.5, 0, 5, rowHeight);
    final stopHalo = dark ? 3.0 : 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop.inflate(stopHalo), const Radius.circular(4)),
      _fill(ground),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop, const Radius.circular(2)),
      _fill(ink),
    );

    final over = f.overrun;
    if (over != null && over.opacity > 0) {
      final width = over.w;
      final o = over.opacity;
      // On Home's map a new overspend swells once (to 1.4× its height and
      // back) as it grows; the words under it carry the over shape.
      final swell = g.isMap && f.crossOpacity < 1
          ? 1 + 0.4 * math.sin(math.pi * f.crossOpacity)
          : 1.0;
      if (width > 0) {
        final r = Rect.fromCenter(
          center: Offset(over.x + width / 2, 13),
          width: width,
          height: 16 * swell,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            r.inflate(1),
            topRight: const Radius.circular(4),
            bottomRight: const Radius.circular(4),
          ),
          _fill(_faded(ground, o)),
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            r,
            topRight: const Radius.circular(3),
            bottomRight: const Radius.circular(3),
          ),
          _fill(_faded(line.over, o)),
        );
      }
      // The crossed ring, right-aligned to the overrun's end (never back
      // over the buffer stop); it fades in as a new overrun grows.
      final cross = g.isMap ? 0.0 : f.crossOpacity;
      if (cross > 0) {
        final cx = math.max(over.x + width - 10, over.x + 10);
        final c = Offset(cx, 13);
        if (cross < 1) {
          canvas.saveLayer(
            Rect.fromCircle(center: c, radius: 11),
            Paint()..color = Color.fromRGBO(0, 0, 0, cross),
          );
        }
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
        if (cross < 1) canvas.restore();
      }
    }

    // "Here": where today's spending has reached. At day close its centre
    // fills with `spent`.
    final here = f.ring;
    if (here != null && here.opacity > 0) {
      final o = here.opacity;
      final c = Offset(here.x, 13);
      canvas.drawCircle(c, 12, _fill(_faded(ground, o)));
      canvas.drawCircle(c, 10, _fill(_faded(line.brand, o)));
      canvas.drawCircle(c, 5, _fill(_faded(ink, o)));
      final closed = playback?.closedFill ?? 0;
      if (closed > 0) {
        canvas.drawCircle(c, 5, _fill(_faded(line.spent, o * closed)));
      }
    }
    canvas.restore();
  }

  void _bracket(Canvas canvas, LineFrame f) {
    final g = geometry;
    final b = f.bracket;
    if (b == null || b.opacity <= 0 || b.w <= 0) return;
    final from = b.x;
    final to = b.x + b.w;
    final top = g.isPreview ? previewBracketTop : rowHeight + bracketGap;
    final tall = g.isPreview ? previewBracketHeight : bracketHeight;
    final bottom = top + tall;
    final paint = _fill(_faded(ink, b.opacity));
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
      old.geometry != geometry ||
      !identical(old.playback, playback) ||
      old.line != line ||
      old.ground != ground ||
      old.ink != ink ||
      old.muted != muted ||
      old.dark != dark ||
      !_sameSet(old.poles, poles) ||
      !_sameSet(old.branches, branches) ||
      old.branchSquares != branchSquares;

  static bool _sameSet(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}
