import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_labels.dart';
import 'line_stop.dart';
import 'platform_painter.dart';

/// A label (and, once laid out, its button) on the row.
class PlacedLabel {
  final StopCopy stop;
  final Rect label;
  Rect? target;

  PlacedLabel(this.stop, this.label);
}

/// Where everything on the row goes, worked out from measured text.
class RowLayout {
  final bool listMode;
  final double aboveH;
  final double underTop;
  final double height;
  final double bracketRight;
  final Size thenSize;
  final List<PlacedLabel> above;
  final Rect? billsNa;
  final List<PlacedLabel> below;

  const RowLayout({
    required this.listMode,
    required this.aboveH,
    required this.underTop,
    required this.height,
    required this.bracketRight,
    required this.thenSize,
    required this.above,
    required this.billsNa,
    required this.below,
  });

  /// Space kept between the words of two labels in a tier, and between
  /// dated groups.
  static const double gap = 8;

  /// A label's shape (the not-linked square, the warning) may come this
  /// close to the next label's words: the mockup has 3.7 dp between
  /// Netflix's square and "30 Dec". Shapes never overlap words.
  static const double shapeGap = 0;

  /// Width of the shape column at the right of a not-linked label (14 dp
  /// square + 7 dp gap) and of the warning label (16 + 7).
  static const double _branchColumn = 21;
  static const double _warningColumn = 23;

  /// "Bills unavailable" ends at x 267 of the 320 dp row (spec §2.4,
  /// margin-right 53), scaled with the row.
  static const double _warningRightShare = 267 / 320;

  /// Where the line's centre is, from the row's top: above and below
  /// targets meet here.
  static const double centre = 13;
  static const double target = 48;

  /// Room above the line for a branch's dashed square on the shapes-only
  /// row (the square is 14 dp, centred 9 dp above the row's top).
  static const double branchRoom = 22;

  /// Home's map: room above the platform.
  static const double mapAbove = 4;

  /// With [shapesOnly] (Home, option A) the row carries no labels and no
  /// stop buttons: the stops are named in Home's Coming up list instead.
  static RowLayout compute(
    LineGeometry g,
    LineCopy copy,
    LineStyles s,
    LineMeasure m, {
    bool shapesOnly = false,
  }) {
    final w = g.rowWidth;
    final bracketRight = math.max(0.0, g.dayStart - 4);
    final bracket = BracketWords.measure(copy, s, m, bracketRight);
    if (shapesOnly) {
      final branch = copy.stops.any(
        (st) => st.mark.stops.every((x) => x.kind == LineStopKind.notLinked),
      );
      final aboveH = branch ? branchRoom : 4.0;
      final underTop = aboveH + PlatformPainter.height + 1;
      return RowLayout(
        listMode: false,
        aboveH: aboveH,
        underTop: underTop,
        height: underTop + bracket.height,
        bracketRight: bracketRight,
        thenSize: Size.zero,
        above: const [],
        billsNa: null,
        below: const [],
      );
    }
    final thenSize = ThenBlock.measure(copy, s, m);
    final big = m.scaler.scale(1) >= 1.5;

    if (!big) {
      final labels = _labels(g, copy, s, m, thenSize, bracket, bracketRight);
      if (labels != null) return labels;
    }

    // The stop list: only "Then N days" above, dates below (when they fit).
    final aboveH = thenSize.height + 4;
    final underTop = aboveH + PlatformPainter.height + 1;
    var below = <PlacedLabel>[];
    for (final stop in copy.stops) {
      if (stop.placement != StopPlacement.below) continue;
      final left = stop.mark.x - 7;
      final size = BelowGroup.measure(
        stop,
        s,
        m,
        dateOnly: true,
        maxWidth: w - left,
      );
      below.add(
        PlacedLabel(
          stop,
          Rect.fromLTWH(left, underTop, size.width, size.height),
        ),
      );
    }
    if (!_fits(below.map((b) => b.label).toList(), bracketRight - 4, w)) {
      below = [];
    }
    final underH = [
      bracket.height,
      for (final b in below) b.label.height,
    ].reduce(math.max);
    return RowLayout(
      listMode: true,
      aboveH: aboveH,
      underTop: underTop,
      height: underTop + underH,
      bracketRight: bracketRight,
      thenSize: thenSize,
      above: const [],
      billsNa: null,
      below: below,
    );
  }

  /// Labels on the row, or null when they would collide.
  static RowLayout? _labels(
    LineGeometry g,
    LineCopy copy,
    LineStyles s,
    LineMeasure m,
    Size thenSize,
    Size bracket,
    double bracketRight,
  ) {
    final w = g.rowWidth;
    final aboveStops = [
      for (final st in copy.stops)
        if (st.placement == StopPlacement.above) st,
    ];
    final sizes = [for (final st in aboveStops) AboveLabel.measure(st, s, m)];
    final na = copy.billsUnavailableTitle == null
        ? null
        : BillsUnavailableLabel.measure(copy, s, m);
    final content = [
      thenSize.height,
      for (final z in sizes) z.height,
      ?na?.height,
    ].reduce(math.max);
    // Tall enough that a button reaching to the line's centre is 48 dp.
    final aboveH = math.max(content + 4, target - centre);
    double topFor(double h) => aboveH - 4 - h;

    final above = <PlacedLabel>[];
    for (final (i, st) in aboveStops.indexed) {
      final isEnd = st.mark.stops.single.kind == LineStopKind.end;
      final right = isEnd ? math.min(st.mark.x, w) : st.mark.x + 7;
      final z = sizes[i];
      above.add(
        PlacedLabel(
          st,
          Rect.fromLTWH(right - z.width, topFor(z.height), z.width, z.height),
        ),
      );
    }
    Rect? billsNa;
    if (na != null) {
      final right = w * _warningRightShare;
      billsNa = Rect.fromLTWH(
        right - na.width,
        topFor(na.height),
        na.width,
        na.height,
      );
    }
    final thenRect = Rect.fromLTWH(
      0,
      topFor(thenSize.height),
      thenSize.width,
      thenSize.height,
    );
    // Words keep [gap] apart; whole labels (shapes included) never overlap.
    Rect words(PlacedLabel a) =>
        a.stop.mark.stops.single.kind == LineStopKind.notLinked
        ? Rect.fromLTRB(
            a.label.left,
            a.label.top,
            a.label.right - _branchColumn,
            a.label.bottom,
          )
        : a.label;
    final naWords = billsNa == null
        ? null
        : Rect.fromLTRB(
            billsNa.left,
            billsNa.top,
            billsNa.right - _warningColumn,
            billsNa.bottom,
          );
    if (!_fits([thenRect, for (final a in above) words(a), ?naWords], 0, w) ||
        !_fits(
          [thenRect, for (final a in above) a.label, ?billsNa],
          0,
          w,
          gap: shapeGap,
        )) {
      return null;
    }

    final underTop = aboveH + PlatformPainter.height + 1;
    final below = <PlacedLabel>[];
    for (final st in copy.stops) {
      if (st.placement != StopPlacement.below) continue;
      final size = BelowGroup.measure(st, s, m);
      below.add(
        PlacedLabel(
          st,
          Rect.fromLTWH(st.mark.x - 7, underTop, size.width, size.height),
        ),
      );
    }
    if (!_fits([for (final b in below) b.label], bracketRight - 4, w)) {
      return null;
    }

    // Buttons: above ones reach down to the line's centre, below ones up
    // to it; none reaches over the platform (the listbox's place).
    final lo = g.stopX + 3;
    final aboveTargets = _resolve(
      [
        for (final a in above)
          Rect.fromLTRB(
            a.label.left,
            math.min(a.label.top, aboveH + centre - target),
            a.label.right,
            aboveH + centre,
          ),
      ],
      lo,
      w,
    );
    final belowTargets = _resolve(
      [
        for (final b in below)
          Rect.fromLTRB(
            b.label.left,
            aboveH + centre,
            b.label.right,
            math.max(b.label.bottom, aboveH + centre + target),
          ),
      ],
      lo,
      w,
    );
    if (aboveTargets == null || belowTargets == null) return null;
    for (final (i, a) in above.indexed) {
      a.target = aboveTargets[i];
    }
    for (final (i, b) in below.indexed) {
      b.target = belowTargets[i];
    }

    final underH = [
      bracket.height,
      for (final b in below) b.label.height,
    ].reduce(math.max);
    final height = [
      underTop + underH,
      for (final t in belowTargets) t.bottom,
    ].reduce(math.max);
    return RowLayout(
      listMode: false,
      aboveH: aboveH,
      underTop: underTop,
      height: height,
      bracketRight: bracketRight,
      thenSize: thenSize,
      above: above,
      billsNa: billsNa,
      below: below,
    );
  }

  /// Rects inside [lo, hi] horizontally, each [gap] clear of the next.
  static bool _fits(
    List<Rect> rects,
    double lo,
    double hi, {
    double gap = RowLayout.gap,
  }) {
    final sorted = [...rects]..sort((a, b) => a.left.compareTo(b.left));
    for (final (i, r) in sorted.indexed) {
      if (r.left < lo - 0.5 || r.right > hi + 0.5) return false;
      if (i > 0 && r.left < sorted[i - 1].right + gap) return false;
    }
    return true;
  }

  /// Widens each rect to [target] wide inside [lo, hi], then moves the edge
  /// between neighbours so none overlap while each keeps [target]. Null
  /// when that is impossible. Keeps the input order.
  static List<Rect>? _resolve(List<Rect> rects, double lo, double hi) {
    if (rects.isEmpty) return const [];
    final order = [for (var i = 0; i < rects.length; i++) i]
      ..sort((a, b) => rects[a].left.compareTo(rects[b].left));
    final ls = <double>[];
    final rs = <double>[];
    for (final i in order) {
      final r = rects[i];
      var l = math.max(r.left, lo);
      var rr = math.min(r.right, hi);
      if (rr - l < target) {
        final c = (l + rr) / 2;
        l = c - target / 2;
        rr = c + target / 2;
        if (l < lo) {
          rr += lo - l;
          l = lo;
        }
        if (rr > hi) {
          l -= rr - hi;
          rr = hi;
        }
        if (l < lo - 0.5) return null;
      }
      ls.add(l);
      rs.add(rr);
    }
    for (var k = 1; k < order.length; k++) {
      if (rs[k - 1] <= ls[k]) continue;
      final a = rects[order[k - 1]];
      final b = rects[order[k]];
      final low = ls[k - 1] + target;
      final high = rs[k] - target;
      if (low > high) return null;
      final edge = ((a.right + b.left) / 2).clamp(low, high);
      rs[k - 1] = edge;
      ls[k] = edge;
    }
    final out = List<Rect>.filled(rects.length, Rect.zero);
    for (final (k, i) in order.indexed) {
      out[i] = Rect.fromLTRB(ls[k], rects[i].top, rs[k], rects[i].bottom);
    }
    return out;
  }
}
