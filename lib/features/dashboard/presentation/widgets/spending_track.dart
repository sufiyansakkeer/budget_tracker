import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/app_tone.dart';

/// Today's spending as one straight bar (Home's ledger): one ink block per
/// expense, oldest first, and the part past today's amount in caution.
///
/// When [spent] changes the bar grows or shrinks from where it is to the new
/// value; it never replays from empty. Decorative for screen readers: the
/// hero's label and the ledger under it say the figures.
class SpendingTrack extends StatelessWidget {
  final double spent;
  final double target;

  /// Today's expenses in the order spent, one block each. One block for
  /// [spent] when null or when they don't add up to it.
  final List<double>? segments;

  static const double height = 12;

  const SpendingTrack({
    super.key,
    required this.spent,
    required this.target,
    this.segments,
  });

  /// The blocks to draw: [segments] when they add up to [spent], else one.
  List<double> get blocks {
    final parts = segments;
    if (parts == null || parts.isEmpty) return [spent];
    final sum = parts.fold<double>(0, (a, b) => a + b);
    return (sum - spent).abs() < 0.005 ? parts : [spent];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final duration = AppMotion.respectReducedMotion(
      context,
      AppMotion.standard,
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final parts = blocks;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          // Grows from empty on first build; afterwards from its current
          // value to the new one.
          tween: Tween(begin: 0, end: math.max(0, spent)),
          duration: duration,
          curve: AppMotion.standardCurve,
          builder: (context, value, _) => CustomPaint(
            painter: _TrackPainter(
              value: value,
              target: target,
              blocks: parts,
              rtl: rtl,
              track: colorScheme.surfaceContainerHighest,
              ink: colorScheme.onSurface.withValues(alpha: 0.72),
              overColor: context.tone(AppTone.caution).accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  final double value;
  final double target;
  final List<double> blocks;
  final bool rtl;
  final Color track;
  final Color ink;
  final Color overColor;

  const _TrackPainter({
    required this.value,
    required this.target,
    required this.blocks,
    required this.rtl,
    required this.track,
    required this.ink,
    required this.overColor,
  });

  static const double _gap = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(bounds, radius));
    canvas.drawRect(bounds, Paint()..color = track);
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    // Past today's amount the bar rescales, so the whole day still fits.
    final base = math.max(target, value);
    if (base <= 0) {
      canvas.restore();
      return;
    }
    double x(double v) => v / base * size.width;
    void block(double from, double to, Color color) {
      if (to <= from) return;
      final left = x(from);
      // A gap after each block, except where the bar ends.
      final right = to >= value ? x(to) : x(to) - _gap;
      if (right <= left) return;
      canvas.drawRect(
        Rect.fromLTRB(left, 0, right, size.height),
        Paint()..color = color,
      );
    }

    var start = 0.0;
    for (var i = 0; i < blocks.length; i++) {
      final last = i == blocks.length - 1;
      final end = last ? value : math.min(start + blocks[i], value);
      if (end > start) {
        block(start, math.min(end, target), ink);
        block(math.max(start, target), end, overColor);
      }
      start += blocks[i];
      if (start >= value) break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.value != value ||
      old.target != target ||
      old.rtl != rtl ||
      old.track != track ||
      old.ink != ink ||
      old.overColor != overColor ||
      !_same(old.blocks, blocks);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
