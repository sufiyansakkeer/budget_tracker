import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/day_share_motion.dart';

import '../../../dashboard/presentation/widgets/safe_to_spend_fixtures.dart';

/// What a changed budget shares out over its days left, and where the row's
/// blocks and slices are on the way.
void main() {
  // ₹21,300 for 22 days: ₹968.18 a day.
  SafeToSpendEntity december(
    double amount, {
    String id = 'december',
    DateTime? today,
    DateTime? end,
    double spent = 6000,
    double kept = 1000,
    double savings = 2000,
  }) => safeToSpend(
    budgetId: id,
    amount: amount,
    start: DateTime(2026, 12, 1),
    end: end ?? DateTime(2026, 12, 30),
    today: today ?? DateTime(2026, 12, 9),
    periodSpent: spent,
    todaySpent: 300,
    reserved: kept,
    savings: savings,
  );

  group('what is shared out', () {
    test('a bigger amount: all of it, the same for every day', () {
      final share = DayShare.between(december(30000), december(33000))!;
      expect(share.total, 3000);
      expect(share.each, 136.36);
      expect(share.isMore, isTrue);
    });

    test('a smaller amount is the same, taken away', () {
      final share = DayShare.between(december(33000), december(30000))!;
      expect(share.total, -3000);
      expect(share.each, -136.36);
      expect(share.isMore, isFalse);
    });

    test('less kept aside or a smaller goal gives the days more', () {
      expect(
        DayShare.between(december(30000), december(30000, kept: 0))!.total,
        1000,
      );
      expect(
        DayShare.between(
          december(30000),
          december(30000, savings: 2500),
        )!.total,
        -500,
      );
    });

    test('only what is left after a shortfall reaches the days', () {
      // ₹1,000 short before; ₹3,000 more leaves ₹2,000 to share.
      final short = december(30000, spent: 28300);
      expect(short.dailySafeToSpend, 0);
      final after = december(33000, spent: 28300);
      final share = DayShare.between(short, after)!;
      expect(share.total, 2000);
      expect(share.each, closeTo(after.dailySafeToSpend, 0.005));
    });

    test('nothing when the budget stays short, or nothing was changed', () {
      expect(
        DayShare.between(
          december(30000, spent: 40000),
          december(33000, spent: 40000),
        ),
        isNull,
      );
      expect(
        DayShare.between(december(30000), december(30000, spent: 7000)),
        isNull,
      );
    });

    test('nothing when it is another budget, another day or another end', () {
      expect(
        DayShare.between(december(30000), december(33000, id: 'other')),
        isNull,
      );
      expect(
        DayShare.between(
          december(30000),
          december(33000, today: DateTime(2026, 12, 10)),
        ),
        isNull,
      );
      expect(
        DayShare.between(
          december(30000),
          december(33000, end: DateTime(2026, 12, 31)),
        ),
        isNull,
      );
    });

    test('nothing for a budget that is not running', () {
      final later = DateTime(2027, 1, 9);
      expect(
        DayShare.between(
          december(30000, today: later),
          december(33000, today: later),
        ),
        isNull,
      );
    });
  });

  group('the row on the way', () {
    DayShareFrame plain([int days = 22]) => DayShareFrame(days);
    DayShareFrame raised() {
      final move = DayShareMove(DayShareKind.more, plain());
      return move.at(move.length);
    }

    void expectSameRow(DayShareFrame a, DayShareFrame b, {String? reason}) {
      expect(a.shows, b.shows, reason: reason);
      for (var i = 0; i < a.count; i++) {
        expect(a.blocks[i], closeTo(b.blocks[i], 0.01), reason: reason);
        if (!a.shows[i]) continue;
        expect(a.top[i], closeTo(b.top[i], 0.01), reason: reason);
        expect(a.width[i], closeTo(b.width[i], 0.01), reason: reason);
        expect(a.squash[i], closeTo(b.squash[i], 0.01), reason: reason);
        expect(a.join[i], closeTo(b.join[i], 0.01), reason: reason);
      }
      expect(a.barOpacity, closeTo(b.barOpacity, 0.01), reason: reason);
    }

    test('more: one bar, then a slice a day, today first, all at rest', () {
      final move = DayShareMove(DayShareKind.more, plain());
      final bar = move.at(100);
      expect(bar.barOpacity, greaterThan(0.9));
      expect(bar.hasSlices, isFalse);

      // Cut: the slices stand where the bar was, touching.
      final cut = move.at(131);
      expect(cut.barOpacity, 0);
      expect(cut.shows, everyElement(isTrue));
      expect(cut.top, everyElement(0));
      expect(cut.join.first, greaterThan(0.9));

      final falling = move.at(330);
      expect(falling.top.first, greaterThan(falling.top[1]));
      expect(falling.top[1], greaterThan(falling.top.last));

      final end = move.at(move.length);
      expect(
        end.top,
        everyElement(closeTo(DayShareFrame.restTop(DayShareFrame.block), 0.01)),
      );
      expect(end.squash, everyElement(closeTo(1, 0.01)));
      expect(end.swell, closeTo(1, 0.001));
      expect(end.blocks, everyElement(DayShareFrame.block));
    });

    test('the block today\'s slice lands on is there when its amount is', () {
      final move = DayShareMove(DayShareKind.more, plain());
      final f = move.at(move.todayAt + 40);
      expect(
        f.top.first,
        closeTo(DayShareFrame.restTop(DayShareFrame.block), 1),
      );
    });

    test('less after more: the same slices leave, the last day first', () {
      final move = DayShareMove(DayShareKind.less, raised());
      expectSameRow(move.at(0), raised());
      final rising = move.at(110);
      expect(rising.top.last, lessThan(rising.top.first));

      final end = move.at(move.length);
      expect(end.isPlain, isTrue);
    });

    test('less when never raised cuts a slice from the top of every block, '
        'which stay shorter', () {
      final move = DayShareMove(DayShareKind.less, plain());
      final start = move.at(0);
      // Still the whole block, in its own colour.
      expect(start.tint, 0);
      expect(start.top.first, DayShareFrame.height - DayShareFrame.block);
      expect(
        start.blocks.first + DayShareFrame.slice,
        closeTo(DayShareFrame.block, 0.01),
      );
      final end = move.at(move.length);
      expect(end.hasSlices, isFalse);
      expect(end.barOpacity, 0);
      expect(end.blocks, everyElement(DayShareFrame.cutBlock));
    });

    test('more after a cut gives the blocks back', () {
      final less = DayShareMove(DayShareKind.less, plain());
      final more = DayShareMove(DayShareKind.more, less.at(less.length));
      final end = more.at(more.length);
      expect(end.shows, everyElement(isTrue));
      expect(
        end.top.first,
        closeTo(DayShareFrame.restTop(end.blocks.first), 0.01),
      );
    });

    test('a second change starts from exactly what is on screen', () {
      for (final first in [DayShareKind.more, DayShareKind.less]) {
        for (final then in DayShareKind.values) {
          final move = DayShareMove(first, plain());
          for (var ms = 1.0; ms <= move.length; ms += 23) {
            final seen = move.at(ms);
            // A cut is instant: the bar and its slices are the same picture.
            final next = DayShareMove(then, seen);
            final now = next.at(0);
            if (!seen.isPlain || then == DayShareKind.settle) {
              expectSameRow(now, seen, reason: '$first at $ms, then $then');
            }
            final end = next.at(next.length);
            expect(end.barOpacity, closeTo(0, 0.001), reason: '$first $then');
            expect(end.hasSlices, then == DayShareKind.more);
          }
        }
      }
    });

    test('no part of it takes longer than 300 ms, however many days', () {
      for (final days in [1, 2, 22, 31, 60]) {
        for (final kind in DayShareKind.values) {
          final move = DayShareMove(kind, plain(days));
          for (var i = 0; i < days; i++) {
            double? from;
            var to = 0.0;
            var last = move.at(0);
            for (var ms = 1.0; ms <= move.length; ms++) {
              final f = move.at(ms);
              final moved =
                  f.shows[i] &&
                  last.shows[i] &&
                  (f.top[i] - last.top[i]).abs() > 0.001;
              if (moved) {
                from ??= ms - 1;
                to = ms;
              }
              last = f;
            }
            expect(
              from == null ? 0 : to - from,
              lessThanOrEqualTo(300),
              reason: '$kind, day $i of $days',
            );
          }
          expect(move.length, lessThanOrEqualTo(560));
        }
      }
    });

    test('one day left: its slice is the whole bar', () {
      final move = DayShareMove(DayShareKind.more, plain(1));
      final end = move.at(move.length);
      expect(end.shows, [true]);
      expect(end.top.single, DayShareFrame.restTop(DayShareFrame.block));
      final less = DayShareMove(DayShareKind.less, end);
      expect(less.at(less.length).isPlain, isTrue);
    });
  });
}
