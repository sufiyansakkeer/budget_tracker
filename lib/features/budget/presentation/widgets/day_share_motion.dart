import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/money_math.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';

/// Money added to, or taken from, the days left of a running budget when
/// its amount, what it keeps aside or its savings goal is changed.
@immutable
class DayShare {
  /// What reaches the days left, signed. Less than the change itself when
  /// part of it first covers money the budget was short of.
  final double total;

  /// How much today's amount moved, signed; the same for every day left. 0
  /// when it is less than the currency's smallest unit.
  final double each;

  const DayShare({required this.total, required this.each});

  bool get isMore => total > 0;

  /// What going from [from] to [to] shared out over the days left; null
  /// when no such change was made, when the days themselves changed too (no
  /// day then has "its" share), or when nothing reaches the days.
  static DayShare? between(SafeToSpendEntity from, SafeToSpendEntity to) {
    if (from.budgetId != to.budgetId ||
        from.currency != to.currency ||
        !from.isRunning ||
        !to.isRunning ||
        from.today != to.today ||
        from.remainingDays != to.remainingDays) {
      return null;
    }
    if (from.budgetAmount == to.budgetAmount &&
        (from.reservedAmount ?? 0) == (to.reservedAmount ?? 0) &&
        (from.savingsTarget ?? 0) == (to.savingsTarget ?? 0)) {
      return null;
    }
    final money = MoneyMath.forCurrency(to.currency);
    int pool(SafeToSpendEntity e) =>
        money.toUnits(math.max(0, e.spendableAtStartOfToday));
    final total = pool(to) - pool(from);
    if (total == 0) return null;
    return DayShare(
      total: money.toAmount(total),
      each: money.toAmount(
        money.toUnits(to.dailySafeToSpend - from.dailySafeToSpend),
      ),
    );
  }
}

/// The row of day blocks at one moment: a block for each day, the slice of
/// money above it, and the bar the slices make together. In dp down from the
/// row's top, for any width.
class DayShareFrame {
  /// The row's height: the bar at its top, the blocks along its bottom.
  static const double height = 62;

  /// A day's block, and one a slice was cut from.
  static const double block = 34.6;
  static const double cutBlock = block - slice - gap;

  /// The bar's and a slice's height, and the gap under a slice at rest.
  static const double slice = 6;
  static const double gap = 2.4;

  /// The top of a slice resting on a block [blockHeight] tall.
  static double restTop(double blockHeight) =>
      height - blockHeight - gap - slice;

  /// Per day: the slice's top, its width and height (1 = its own size), how
  /// far it reaches over the gap to the next one (1 = they touch) and
  /// whether it shows.
  final Float64List top;
  final Float64List width;
  final Float64List squash;
  final Float64List join;
  final List<bool> shows;

  /// Per day: the block's height.
  final Float64List blocks;

  /// Today's block, stretched up from its foot as its slice lands.
  double swell = 1;

  double barY = 0;
  double barOpacity = 0;

  /// 0: the slices are still the colour of their blocks; 1: their own.
  double tint = 1;

  DayShareFrame(int count)
    : top = Float64List(count),
      width = Float64List(count)..fillRange(0, count, 1),
      squash = Float64List(count)..fillRange(0, count, 1),
      join = Float64List(count),
      shows = List.filled(count, false),
      blocks = Float64List(count)..fillRange(0, count, block) {
    top.fillRange(0, count, restTop(block));
  }

  int get count => blocks.length;

  bool get hasSlices => shows.contains(true);

  /// Whether a slice is on its way: above where it would rest.
  bool get _flying {
    final rest = restTop(_isCut ? cutBlock : block);
    for (var i = 0; i < count; i++) {
      if (shows[i] && top[i] < rest - 0.5) return true;
    }
    return false;
  }

  bool get _isCut => blocks[0] < (block + cutBlock) / 2;

  /// Whether the row is as it is when no change was just made.
  bool get isPlain => !hasSlices && barOpacity == 0 && !_isCut;
}

enum DayShareKind {
  /// The bar arrives, splits into a slice a day, and each drops onto its
  /// day, today first.
  more,

  /// The reverse: every day gives its slice up, the last first, they close
  /// into one bar and it leaves.
  less,

  /// Something else changed the days: the slices sink into their blocks.
  settle,
}

/// One change to the row, from the frame on screen when it began.
class DayShareMove {
  final DayShareKind kind;
  final DayShareFrame from;

  /// The bar comes in or is there first; otherwise the slices already in
  /// the air turn round.
  final bool _viaBar;

  /// Slices are cut from the blocks (none were resting on them).
  final bool _cuts;
  final bool _toCut;

  DayShareMove(this.kind, this.from)
    : _viaBar = kind == DayShareKind.more
          ? !from._flying
          : !from.hasSlices && from.barOpacity > 0,
      _cuts =
          kind == DayShareKind.less && !from.hasSlices && from.barOpacity == 0,
      _toCut = switch (kind) {
        DayShareKind.more => from._isCut && (from._flying || !from.hasSlices),
        DayShareKind.less =>
          from._isCut || (!from.hasSlices && from.barOpacity == 0),
        DayShareKind.settle => false,
      };

  int get _last => from.count - 1;

  // ── Timing, ms from the start ─────────────────────────────────────────

  /// The bar is cut into slices.
  static const double _cutAt = 130;
  static const double _open = 50;
  static const double _fall = 200;
  static const double _rise = 170;
  static const double _barOut = 160;

  /// Slices still the blocks' colour take their own before they go up.
  static const double _colour = 60;

  double _spread(int i) => _last <= 0 ? 0 : math.sqrt(i / _last);

  /// When day [i]'s slice starts to fall, or to rise.
  double _start(int i) => kind == DayShareKind.more
      ? (_viaBar ? _cutAt + _open : 0) + (i == 0 ? 0 : 40) + 90 * _spread(i)
      : (_cuts ? _colour : 10) + 80 * _spread(_last - i);

  /// When the slices have closed into the bar.
  double get _joinAt => _viaBar ? 0 : (_cuts ? _colour : 10) + 80 + _rise + 10;

  /// When the row is still again.
  double get length => switch (kind) {
    DayShareKind.more => math.max(_start(_last) + _fall, _start(0) + 350),
    DayShareKind.less => _joinAt + _barOut,
    DayShareKind.settle => 160,
  };

  /// When today's new amount shows: as its slice reaches it, or has left.
  double get todayAt => switch (kind) {
    DayShareKind.more => _start(0) + 130,
    DayShareKind.less => _viaBar ? 0 : _joinAt - 40,
    DayShareKind.settle => 0,
  };

  /// When the bar's total becomes each day's share in words.
  double get eachAt =>
      kind == DayShareKind.more && _viaBar ? _cutAt + _open : 0;

  // ── Frames ────────────────────────────────────────────────────────────

  static double _mix(double a, double b, double t) => lerpDouble(a, b, t)!;

  static double _part(
    double ms,
    double start,
    double length, [
    Curve curve = Curves.linear,
  ]) => curve.transform(((ms - start) / length).clamp(0.0, 1.0));

  /// The row [ms] after the move began.
  DayShareFrame at(double ms) {
    final f = DayShareFrame(from.count);
    switch (kind) {
      case DayShareKind.more:
        _more(ms, f);
      case DayShareKind.less:
        _less(ms, f);
      case DayShareKind.settle:
        _sink(_part(ms, 0, length, AppMotion.lineInOut), f);
        f.barY = from.barY;
        f.barOpacity = from.barOpacity * (1 - _part(ms, 0, length));
    }
    return f;
  }

  /// Slices go down behind their blocks, which are whole again.
  void _sink(double t, DayShareFrame f) {
    for (var i = 0; i < f.count; i++) {
      f.blocks[i] = _mix(from.blocks[i], DayShareFrame.block, t);
      f.shows[i] = from.shows[i] && t < 1;
      f.top[i] = _mix(
        from.top[i],
        DayShareFrame.height - DayShareFrame.block,
        t,
      );
      f.width[i] = _mix(from.width[i], 1, t);
      f.squash[i] = _mix(from.squash[i], 1, t);
      f.join[i] = _mix(from.join[i], 0, t);
    }
    f.tint = from.tint;
  }

  void _more(double ms, DayShareFrame f) {
    final height = _toCut ? DayShareFrame.cutBlock : DayShareFrame.block;
    if (_viaBar && ms < _cutAt) {
      if (from.hasSlices) {
        // The last change's slices become part of their days first.
        _sink(_part(ms, 0, 120, AppMotion.lineInOut), f);
      } else {
        for (var i = 0; i < f.count; i++) {
          f.blocks[i] = _mix(from.blocks[i], height, _part(ms, 0, 120));
        }
      }
      final t = _part(ms, 10, _cutAt - 10, AppMotion.lineOut);
      f.barY = _mix(from.barOpacity > 0 ? from.barY : -8, 0, t);
      f.barOpacity = _mix(from.barOpacity, 1, t);
      return;
    }
    if (!_viaBar) {
      f.barY = from.barY;
      f.barOpacity = from.barOpacity * (1 - _part(ms, 0, 60));
      f.tint = _mix(from.tint, 1, _part(ms, 0, 60));
    }
    final rest = DayShareFrame.restTop(height);
    final opened = _part(ms, _cutAt, _open, Curves.easeOut);
    for (var i = 0; i < f.count; i++) {
      f.blocks[i] = _viaBar
          ? height
          : _mix(from.blocks[i], height, _part(ms, 0, 120));
      f.shows[i] = true;
      final top = _viaBar ? 0.0 : from.top[i];
      final width = _viaBar ? _mix(1, 0.78, opened) : from.width[i];
      final join = _viaBar ? 1 - opened : from.join[i];
      final t = ((ms - _start(i)) / _fall).clamp(0.0, 1.0);
      final fall = AppMotion.lineIn.transform(math.min(t / 0.78, 1));
      f.top[i] = _mix(top, rest, fall);
      f.width[i] = _mix(width, 1, fall);
      f.join[i] = _mix(join, 0, fall);
      f.squash[i] = t <= 0.78
          ? _mix(_viaBar ? 1 : from.squash[i], 1, fall)
          : t < 0.88
          ? _mix(1, 0.85, (t - 0.78) / 0.10)
          : _mix(0.85, 1, (t - 0.88) / 0.12);
    }
    final s = _part(ms, _start(0) + 150, 200, Curves.easeOut);
    f.swell = s < 0.4 ? _mix(1, 1.04, s / 0.4) : _mix(1.04, 1, (s - 0.4) / 0.6);
  }

  void _less(double ms, DayShareFrame f) {
    final height = _toCut ? DayShareFrame.cutBlock : DayShareFrame.block;
    final joined = ms >= _joinAt;
    for (var i = 0; i < f.count; i++) {
      final t = _part(ms, _start(i), _rise, AppMotion.lineInOut);
      if (_cuts) {
        // The top of the block is the slice; a block already cut gives one
        // up from behind itself, so it never grows as money leaves.
        final cut = from._isCut;
        f.blocks[i] = cut
            ? height
            : _mix(DayShareFrame.block - DayShareFrame.slice, height, t);
        f.top[i] = _mix(
          DayShareFrame.height - (cut ? height : DayShareFrame.block),
          0,
          t,
        );
        f.join[i] = t;
      } else {
        f.blocks[i] = _mix(from.blocks[i], height, _part(ms, 0, 120));
        f.top[i] = _mix(from.top[i], 0, t);
        f.width[i] = _mix(from.width[i], 1, t);
        f.squash[i] = _mix(from.squash[i], 1, t);
        f.join[i] = _mix(from.join[i], 1, t);
      }
      f.shows[i] = !_viaBar && !joined;
    }
    f.tint = _cuts ? (from._isCut ? 1 : _part(ms, 0, _colour)) : 1;
    final out = _part(
      ms,
      _joinAt + 0.12 * _barOut,
      0.88 * _barOut,
      AppMotion.lineIn,
    );
    f.barY = _mix(from.barY, -8, out);
    f.barOpacity = _viaBar || !joined ? from.barOpacity * (1 - out) : 1 - out;
    if (!_viaBar && joined) f.barY = -8 * out;
  }
}
