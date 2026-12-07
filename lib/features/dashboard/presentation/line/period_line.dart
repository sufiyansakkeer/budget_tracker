import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import 'line_stop.dart';
import 'not_running_copy.dart';

/// A budget's period as a line, for a budget that isn't running today (one
/// that hasn't started, or the period after one that ended): today as a
/// dot, the days before the start as smaller dots, then the period's days
/// at one width each with its stops (a bill set aside is a square, a tab a
/// ring, a bill not set aside a dashed branch) and the end. The labels sit
/// under it in a row that wraps at large text, so they never collide.
class PeriodLine extends StatelessWidget {
  final DateTime today;
  final DateTime start;
  final DateTime end;
  final List<LineStop> stops;

  /// The whole line, said once.
  final String semanticsLabel;

  const PeriodLine({
    super.key,
    required this.today,
    required this.start,
    required this.end,
    required this.stops,
    required this.semanticsLabel,
  });

  /// Where the period starts on a [width]-wide line: after today's dot and
  /// the days before the start, or at today's dot when it starts today.
  static double startX(DateTime today, DateTime start, double width) =>
      start.dateOnly.isAfter(today.dateOnly) ? math.min(56, width / 4) : 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = theme.colorScheme.onSurface;
    final ahead = calendarDaysBetween(today.dateOnly, start.dateOnly);
    final meta = LineType.meta.copyWith(color: muted);
    final bold = meta.copyWith(fontWeight: FontWeight.w700, color: ink);
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _PeriodPainter.height,
              child: CustomPaint(
                painter: _PeriodPainter(
                  today: today.dateOnly,
                  start: start.dateOnly,
                  end: end.dateOnly,
                  stops: stops,
                  line: context.line,
                  ink: ink,
                  muted: muted,
                  ground: theme.scaffoldBackgroundColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 2,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Today', style: bold),
                      if (ahead > 0) ...[
                        const TextSpan(text: '   '),
                        TextSpan(
                          text: AppDates.weekdayMonth(start),
                          style: bold,
                        ),
                        TextSpan(text: ', ${NotRunningCopy.whenIn(ahead)}'),
                      ],
                    ],
                  ),
                  style: meta,
                ),
                Text(AppDates.dayMonth(end), style: meta),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodPainter extends CustomPainter {
  final DateTime today;
  final DateTime start;
  final DateTime end;
  final List<LineStop> stops;
  final LineTokens line;
  final Color ink;
  final Color muted;
  final Color ground;

  _PeriodPainter({
    required this.today,
    required this.start,
    required this.end,
    required this.stops,
    required this.line,
    required this.ink,
    required this.muted,
    required this.ground,
  });

  static const double height = 40;

  /// The day line's centre.
  static const double _y = 26;

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final x0 = PeriodLine.startX(today, start, w);
    final x1 = w - 4;
    final days = math.max(1, calendarDaysBetween(start, end));
    double x(DateTime d) =>
        x0 + (x1 - x0) * calendarDaysBetween(start, d).clamp(0, days) / days;

    // Today, and the days before the start (up to three dots).
    final ahead = calendarDaysBetween(today, start);
    canvas.drawCircle(const Offset(6, _y), 5, _fill(ink));
    if (ahead > 1) {
      final gaps = math.min(ahead - 1, 3);
      for (var i = 1; i <= gaps; i++) {
        canvas.drawCircle(
          Offset(6 + (x0 - 6) * i / (gaps + 1), _y),
          2,
          _fill(muted),
        );
      }
    }
    if (ahead > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x0 - 1, _y - 9, 2, 18),
          const Radius.circular(1),
        ),
        _fill(ink),
      );
    }

    // The days: the line, then a tick each week.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(x0, _y - 3, x1, _y + 3),
        topRight: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      ),
      _fill(line.brand),
    );
    final shaped = {
      for (final s in stops)
        if (s.kind == LineStopKind.bill || s.kind == LineStopKind.tab)
          calendarDaysBetween(start, s.day),
    };
    for (var d = 7; d < days; d += 7) {
      if (shaped.contains(d)) continue;
      final tx = x0 + (x1 - x0) * d / days;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(tx - 1, _y - 5, 2, 10),
          const Radius.circular(1),
        ),
        _fill(line.onBrand),
      );
    }

    // The stops.
    final halo = ground;
    for (final s in stops) {
      final sx = x(s.day);
      switch (s.kind) {
        case LineStopKind.bill:
          final r = Rect.fromCenter(
            center: Offset(sx, _y),
            width: 14,
            height: 14,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(6)),
            _fill(halo),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(3)),
            _fill(line.bills),
          );
        case LineStopKind.tab:
          canvas.drawCircle(Offset(sx, _y), 10, _fill(halo));
          canvas.drawCircle(
            Offset(sx, _y),
            5.5,
            Paint()
              ..color = muted
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..isAntiAlias = true,
          );
        case LineStopKind.notLinked:
          final sq = Rect.fromCenter(
            center: Offset(sx, 6),
            width: 12,
            height: 12,
          );
          _dashed(
            canvas,
            Path()
              ..addRRect(RRect.fromRectAndRadius(sq, const Radius.circular(3))),
          );
          _dashed(
            canvas,
            Path()
              ..moveTo(sx, 12)
              ..lineTo(sx, _y - 3),
          );
        case LineStopKind.end:
          break;
      }
    }

    // The end.
    final e = Rect.fromLTWH(x1 - 3, _y - 11, 6, 22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(e.inflate(3), const Radius.circular(6)),
      _fill(halo),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(e, const Radius.circular(3)),
      _fill(ink),
    );
  }

  /// [path] stroked in 3 px dashes, muted.
  void _dashed(Canvas canvas, Path path) {
    final paint = Paint()
      ..color = muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..isAntiAlias = true;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 6) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 3, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PeriodPainter old) =>
      old.today != today ||
      old.start != start ||
      old.end != end ||
      old.stops != stops ||
      old.line != line ||
      old.ink != ink ||
      old.muted != muted ||
      old.ground != ground;
}
