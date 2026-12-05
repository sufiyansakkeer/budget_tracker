import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/presentation/line/line_geometry.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';

/// Every number here is spec §2 / §8 at a 320 px row: safe ₹868.18,
/// today 9 Dec, period end 30 Dec (21 days after today).
const _w = 320.0;
const _safe = 868.18;
final _today = DateTime(2026, 12, 9);

const _default = [('chai', 60.0), ('auto', 120.0), ('lunch', 120.0)];
const _over = [...(_default), ('dinner', 700.0)];
const _busy = [
  ('e1', 30.0),
  ('e2', 50.0),
  ('e3', 50.0),
  ('e4', 60.0),
  ('e5', 60.0),
  ('e6', 60.0),
  ('e7', 70.0),
  ('e8', 70.0),
  ('e9', 80.0),
  ('e10', 80.0),
  ('e11', 70.0),
  ('e12', 80.0),
];

final _stops = [
  LineStop(
    day: DateTime(2026, 12, 15),
    kind: LineStopKind.bill,
    title: 'Electricity',
    amount: 2200,
    id: 'electricity',
  ),
  LineStop(
    day: DateTime(2026, 12, 15),
    kind: LineStopKind.tab,
    title: 'Ravi’s canteen',
    id: 'ravi',
  ),
  LineStop(
    day: DateTime(2026, 12, 21),
    kind: LineStopKind.notLinked,
    title: 'Netflix',
    amount: 649,
    id: 'netflix',
  ),
  LineStop(day: DateTime(2026, 12, 30), kind: LineStopKind.end, title: ''),
];

LineGeometry _g({
  double rowWidth = _w,
  double safe = _safe,
  List<(String, double)> spent = _default,
  double draft = 0,
  int daysAfterToday = 21,
  List<LineStop>? stops,
  bool shareOverspend = true,
}) => LineGeometry(
  rowWidth: rowWidth,
  safe: safe,
  spentInOrder: spent,
  draft: draft,
  daysAfterToday: daysAfterToday,
  stops: stops ?? _stops,
  today: _today,
  shareOverspend: shareOverspend,
);

void main() {
  test('default_platform_is_to_scale', () {
    final g = _g();

    expect(g.platformWidth, 152);
    expect(g.stopX, 152);
    expect(g.pxPerRupee, closeTo(0.175079, 1e-6));
    expect(g.pieces.map((p) => p.width), [
      closeTo(10.50, 0.01),
      closeTo(21.01, 0.01),
      closeTo(21.01, 0.01),
    ]);
    expect(g.pieces.map((p) => p.x), [
      0,
      closeTo(10.50, 0.01),
      closeTo(31.51, 0.01),
    ]);
    expect(g.pieces.map((p) => p.expenseId), ['chai', 'auto', 'lunch']);
    expect(g.pieces.any((p) => p.isDraft), isFalse);
    expect(g.restStart, closeTo(52.52, 0.01));
    expect(g.ringX, closeTo(52.52, 0.01));
    expect(g.notches, hasLength(2));
    expect(g.notchWidth, 2);
    expect(g.overrun, isNull);
    expect(g.strip, isNull);
  });

  test('day_axis_matches_spec', () {
    final g = _g();

    expect(g.dayStart, 194);
    expect(g.pxPerDay, 6);
    expect(g.xOfDay(0), 194);
    expect(g.xOfDay(1), 200);
    expect(g.xOfDay(6), 230);
    expect(g.xOfDay(12), 266);
    expect(g.xOfDay(21), 320);
    expect(g.breakStart, 180);
    expect(g.breakEnd, 192);
    expect(g.weeklyMarks, isFalse);
  });

  test('over_overrun_and_strip', () {
    final g = _g(spent: _over);

    expect(g.ringX, isNull);
    expect(g.restStart, 152);
    expect(g.notches, hasLength(3));
    // Dinner out fills the last 99.48 px, clipped at the buffer stop.
    expect(g.pieces.last.width, closeTo(99.48, 0.01));
    expect(g.pieces.last.x + g.pieces.last.width, closeTo(152, 1e-9));

    final overrun = g.overrun!;
    expect(overrun.start, 155);
    expect(overrun.width, closeTo(23.08, 0.01));
    expect(overrun.compressed, isFalse);

    final strip = g.strip!;
    expect(strip.pieces, 21);
    expect(strip.magnify, 10);
    expect(strip.pieceWidth, closeTo(10.99, 0.01));
    expect(strip.compressed, isFalse);
    expect(strip.pieces * strip.pieceWidth, closeTo(overrun.width * 10, 0.05));
  });

  test('busy_day_dense_notches', () {
    final g = _g(spent: _busy);

    final total = g.pieces.fold<double>(0, (t, p) => t + p.width);
    expect(g.pieces, hasLength(12));
    expect(total, closeTo(133.06, 0.01));
    expect(g.pieces.first.width, closeTo(5.25, 0.01));
    expect(g.notches, hasLength(11));
    expect(g.notchWidth, 1);
    expect(g.platformWidth - g.restStart, closeTo(18.94, 0.01));
  });

  test('error_scale', () {
    final g = _g(safe: 968.18);

    expect(g.pxPerRupee, closeTo(0.15699, 1e-5));
    expect(g.restStart, closeTo(47.10, 0.01));
  });

  test('morning_has_no_pieces_and_ring_at_start', () {
    final g = _g(spent: const []);

    expect(g.pieces, isEmpty);
    expect(g.notches, isEmpty);
    expect(g.restStart, 0);
    expect(g.ringX, 0);
  });

  test('draft_piece_is_last_and_marked', () {
    final g = _g(draft: 250);

    expect(g.pieces, hasLength(4));
    expect(g.pieces.last.isDraft, isTrue);
    expect(g.pieces.last.expenseId, isNull);
    expect(g.pieces.last.width, closeTo(250 * 152 / _safe, 1e-9));
    expect(g.notches, hasLength(3));
    expect(g.ringX, closeTo(550 * 152 / _safe, 1e-9));
  });

  test('overrun_is_shortened_not_moved_onto_days', () {
    final g = _g(spent: [('big', _safe + 500)]);

    final overrun = g.overrun!;
    expect(overrun.compressed, isTrue);
    expect(overrun.start, 155);
    expect(overrun.start + overrun.width, lessThan(g.breakStart));
    expect(overrun.width, closeTo(24, 1e-9));
  });

  test('strip_steps_down_magnification', () {
    final g400 = _g(spent: [('big', _safe + 400)]);
    final s400 = g400.strip!;
    expect(s400.magnify, 2);
    expect(s400.pieces * s400.pieceWidth, lessThanOrEqualTo(296));
    expect(s400.compressed, isFalse);

    final g2000 = _g(spent: [('big', _safe + 2000)]);
    final s2000 = g2000.strip!;
    expect(s2000.compressed, isTrue);
    expect(s2000.magnify, 1);
    expect(s2000.pieces * s2000.pieceWidth, closeTo(296, 1e-9));
  });

  test('day_scale_fits_any_period', () {
    final g30 = _g(daysAfterToday: 30);
    expect(g30.xOfDay(30), 320);
    expect(g30.pxPerDay, closeTo(4.2, 1e-12));

    // Last day of the period, over: no day line and no strip; the overrun
    // is still drawn on the platform's scale.
    final last = _g(daysAfterToday: 0, spent: _over, stops: const []);
    expect(last.pxPerDay, 0);
    expect(last.strip, isNull);
    expect(last.overrun, isNotNull);
    expect(last.stopMarks, isEmpty);
  });

  test('weekly_marks_when_dense', () {
    expect(_g(daysAfterToday: 89).weeklyMarks, isTrue);
    expect(_g(daysAfterToday: 42).weeklyMarks, isFalse); // exactly 3 px
    expect(_g(daysAfterToday: 43).weeklyMarks, isTrue);
    // Last day: no day line, so no marks of either kind.
    expect(_g(daysAfterToday: 0).weeklyMarks, isFalse);
  });

  test('geometry_scales_with_row_width', () {
    const k = 371 / 320;
    final a = _g();
    final b = _g(rowWidth: 371);

    expect(b.platformWidth, closeTo(176.2, 0.05));
    expect(b.stopX, closeTo(a.stopX * k, 1e-9));
    expect(b.dayStart, closeTo(a.dayStart * k, 1e-9));
    expect(b.pxPerDay, closeTo(a.pxPerDay * k, 1e-9));
    expect(b.pxPerRupee, closeTo(a.pxPerRupee * k, 1e-12));
    expect(b.restStart, closeTo(a.restStart * k, 1e-9));
    expect(b.ringX, closeTo(a.ringX! * k, 1e-9));
    for (var d = 0; d <= 21; d++) {
      expect(b.xOfDay(d), closeTo(a.xOfDay(d) * k, 1e-9));
    }
    for (var i = 0; i < a.pieces.length; i++) {
      expect(b.pieces[i].x, closeTo(a.pieces[i].x * k, 1e-9));
      expect(b.pieces[i].width, closeTo(a.pieces[i].width * k, 1e-9));
    }
    for (var i = 0; i < a.stopMarks.length; i++) {
      expect(b.stopMarks[i].x, closeTo(a.stopMarks[i].x * k, 1e-9));
    }
  });

  test('stop_marks_group_same_day', () {
    final marks = _g().stopMarks;

    expect(marks.map((m) => (m.dayIndex, m.x, m.stops.length)), [
      (6, 230.0, 2),
      (12, 266.0, 1),
      (21, 320.0, 1),
    ]);
    expect(marks.first.stops.map((s) => s.kind), [
      LineStopKind.bill,
      LineStopKind.tab,
    ]);
  });

  test('tiny_overspend_is_over', () {
    // The engine reports ₹0.003 over as over; the line agrees.
    final g = _g(spent: [('a', _safe + 0.003)]);

    expect(g.ringX, isNull);
    expect(g.overrun, isNotNull);
    expect(g.overrun!.width, closeTo(0.003 * g.pxPerRupee, 1e-9));
    expect(g.strip, isNotNull);

    // Float noise on an exact spend is not over.
    final exact = _g(spent: [('a', 868.17), ('b', 0.01)]);
    expect(exact.overrun, isNull);
    expect(exact.ringX, closeTo(152, 1e-6));
  });

  test('no_strip_when_engine_does_not_share', () {
    final g = _g(spent: _over, shareOverspend: false);

    expect(g.overrun, isNotNull);
    expect(g.overrun!.width, closeTo(23.08, 0.01));
    expect(g.strip, isNull);
  });

  test('non_positive_amounts_skipped', () {
    final g = _g(
      spent: [('chai', 60), ('refund', -20), ('zero', 0), ('auto', 120)],
    );

    expect(g.pieces.map((p) => p.expenseId), ['chai', 'auto']);
    expect(g.pieces.last.x, closeTo(60 * g.pxPerRupee, 1e-9));
    expect(g.notches, hasLength(1));
    expect(g.restStart, closeTo(180 * g.pxPerRupee, 1e-9));
  });

  test('safe_zero', () {
    final idle = _g(safe: 0, spent: const []);
    expect(idle.pxPerRupee, 0);
    expect(idle.pieces, isEmpty);
    expect(idle.overrun, isNull);
    expect(idle.ringX, 152);

    final spent = _g(safe: 0, spent: [('chai', 60)]);
    expect(spent.pieces, isEmpty);
    expect(spent.ringX, isNull);
    expect(spent.overrun!.compressed, isTrue);
    expect(spent.overrun!.width, 24);
    expect(spent.strip!.compressed, isTrue);
    expect(spent.strip!.magnify, 1);
    expect(spent.strip!.pieceWidth * spent.strip!.pieces, closeTo(296, 1e-9));
  });

  test('draft_causing_over', () {
    // 300 spent + 650 draft against 868.18: 81.82 over, all from the draft.
    final g = _g(draft: 650);

    expect(g.pieces, hasLength(4));
    final draft = g.pieces.last;
    expect(draft.isDraft, isTrue);
    expect(draft.x, closeTo(300 * g.pxPerRupee, 1e-9));
    expect(draft.x + draft.width, closeTo(152, 1e-9));
    expect(g.ringX, isNull);
    expect(g.overrun!.width, closeTo(81.82 * g.pxPerRupee, 1e-6));
    expect(g.overrun!.compressed, isFalse);
  });

  group('Add preview (spec §2.11)', () {
    LineGeometry preview({
      double rowWidth = _w,
      List<(String, double)> spent = _default,
      double draft = 250,
    }) => LineGeometry.preview(
      rowWidth: rowWidth,
      safe: _safe,
      spentInOrder: spent,
      draft: draft,
      today: _today,
    );

    test('preview_draft_is_28_8_percent', () {
      final g = preview();

      // The platform is 78 % of the row: ≈ 250 px at 320.
      expect(g.isPreview, isTrue);
      expect(g.platformWidth, closeTo(0.78 * _w, 1e-9));
      final draft = g.pieces.last;
      expect(draft.isDraft, isTrue);
      expect(draft.width / g.platformWidth, closeTo(0.2880, 5e-5));
      // ₹318.18 left = 36.65 % of the platform, the ring at its start.
      final left = (g.platformWidth - g.restStart) / g.platformWidth;
      expect(left, closeTo(0.3665, 5e-5));
      expect(g.ringX, closeTo(g.restStart, 1e-9));
      expect(g.overrun, isNull);
      // A thin stub runs on to the row's right edge; no days, stops or
      // strip; the slashes sit 3 px in from the right.
      expect(g.dayStart, _w);
      expect(g.daysAfterToday, 0);
      expect(g.stopMarks, isEmpty);
      expect(g.strip, isNull);
      expect(g.breakEnd, _w - 3);
      expect(g.breakStart, _w - 15);
    });

    test('preview_overrun_is_to_scale_until_the_clamp', () {
      // Over scenario + a ₹250 draft: ₹381.82 over, to scale 106.7 px,
      // clamped to 22 % − 26 px = 44.4 px.
      final g = preview(spent: _over);
      expect(g.ringX, isNull);
      expect(g.overrun!.start, closeTo(0.78 * _w + 3, 1e-9));
      expect(g.overrun!.width, closeTo(0.22 * _w - 26, 1e-9));
      expect(g.overrun!.compressed, isTrue);

      // A small overspend stays to scale: 300 + 600 = 31.82 over.
      final small = preview(draft: 600);
      expect(small.overrun!.width, closeTo(31.82 * small.pxPerRupee, 1e-6));
      expect(small.overrun!.compressed, isFalse);
      // The overrun ends before the slashes.
      expect(g.overrun!.start + g.overrun!.width, lessThan(g.breakStart));
    });

    test('preview_scales_with_row_width', () {
      final g = preview(rowWidth: 280);
      expect(g.platformWidth, closeTo(0.78 * 280, 1e-9));
      expect(g.pieces.last.width / g.platformWidth, closeTo(250 / _safe, 1e-9));
    });
  });

  group('Home\'s map (spec §3.1)', () {
    LineGeometry map(List<(String, double)> spent, {int days = 21}) =>
        LineGeometry.map(
          rowWidth: _w,
          safe: _safe,
          spentInOrder: spent,
          daysAfterToday: days,
          today: _today,
        );

    test('on track, today\'s amount runs to the row\'s end', () {
      final g = map(_default);
      expect(g.isMap, isTrue);
      expect(g.platformWidth, _w - LineGeometry.mapStopInset);
      expect(g.stopX, 317);
      expect(g.restStart, closeTo(300 * 317 / _safe, 1e-9));
      expect(g.overrun, isNull);
      expect(g.strip, isNull);
    });

    test(
      'over, the stop comes in to 78 % and the overspend takes the room',
      () {
        final g = map(_over);
        expect(g.platformWidth, closeTo(_w * 0.78, 1e-9));
        final over = g.overrun!;
        expect(over.start, closeTo(_w * 0.78 + 3, 1e-9));
        expect(over.start + over.width, lessThanOrEqualTo(_w - 14 + 1e-9));
        expect(g.ringX, isNull);
        expect(g.strip, isNull);
      },
    );

    test('no days are drawn: no stop marks, no day step', () {
      final g = map(_default);
      expect(g.daysAfterToday, 21);
      expect(g.pxPerDay, 0);
      expect(g.stopMarks, isEmpty);
    });
  });
}
