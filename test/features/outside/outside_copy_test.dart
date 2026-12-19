import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/outside_copy.dart';

import 'outside_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Record again', () {
    test('words shared with Home', () {
      expect(OutsideCopy.recordAgainTitle, 'Record again');
      expect(OutsideCopy.undo, 'Undo');
      expect(OutsideCopy.failed, 'Couldn’t record it. Try again.');
      expect(
        OutsideCopy.failedFor('Lunch'),
        'Couldn’t record Lunch. Try again.',
      );
      expect(OutsideCopy.recordedToday(2), '2 today');
      expect(
        OutsideCopy.widgetEmpty,
        'What you buy on two days or more shows here.',
      );
    });

    test('a button for a screen reader starts with “Record again”', () {
      expect(
        OutsideCopy.recordAgainSpoken(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          tab: "Ravi's canteen",
        ),
        'Record again, Lunch, ₹120, on the Ravi’s canteen tab',
      );
      expect(
        OutsideCopy.recordAgainSpoken(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          today: 1,
        ),
        'Record again, Lunch, ₹120. Already recorded 1 today',
      );
      expect(
        OutsideCopy.recordAgainSpoken(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          locked: true,
          category: 'Food',
        ),
        'Record again, ₹120 Food',
      );
    });

    test('locked items are their category and amount', () {
      expect(OutsideCopy.lockedItem(120, 'INR', 'Travel'), '₹120 Travel');
    });
  });

  group('results', () {
    test('one wording for a tab purchase on every surface', () {
      expect(
        OutsideCopy.added(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          tab: "Ravi's canteen",
          category: 'Food',
        ),
        'Lunch ₹120 added, on Ravi’s canteen tab',
      );
      expect(
        OutsideCopy.added(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          category: 'Food',
        ),
        'Lunch ₹120 added, in Food',
      );
      expect(
        OutsideCopy.added(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          tab: "Ravi's canteen",
          locked: true,
        ),
        '₹120 added.',
      );
    });

    test('again, undone, the budget it went to', () {
      expect(OutsideCopy.again('Lunch'), 'Lunch again');
      expect(
        OutsideCopy.addedAgain(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          today: 2,
        ),
        'Lunch ₹120 added again (2 today)',
      );
      expect(
        OutsideCopy.removed(title: 'Lunch', value: 120, currency: 'INR'),
        'Lunch ₹120 removed',
      );
      expect(OutsideCopy.toBudget('December'), 'To December');
    });

    test('a three-decimal currency keeps its fils', () {
      expect(OutsideCopy.amount(1.5, 'KWD'), contains('1.500'));
    });
  });

  group('figures, tile and control', () {
    late OutsideWorld world;
    late SafeToSpendEntity today;
    late SafeToSpendEntity lunch;

    setUp(() async {
      world = await OutsideWorld.create();
      final s = await world.getIt<GetOutsideSnapshotUseCase>()(
        now: OutsideWorld.now,
      );
      today = s.today!;
      lunch = s.items[1].after!;
    });
    tearDown(() => world.dispose());

    test('left today, was, and the tile', () {
      expect(OutsideCopy.leftToday(lunch), '₹448.18 left today');
      expect(OutsideCopy.rest(lunch), '₹448.18 left today');
      expect(
        OutsideCopy.leftWas(lunch, today),
        '₹448.18 left today, was ₹568.18',
      );
      expect(OutsideCopy.tileLeft(today), '₹568.18 left');
      expect(OutsideCopy.tileFigure(today), '₹568.18');
      expect(OutsideCopy.tileRestWords(today), 'left today');
      expect(
        OutsideCopy.tileSpoken(today),
        'Monivo: ₹568.18 left today. Add an expense',
      );
    });

    test('over today: the overrun, and today’s amount stays', () async {
      await world.spend('dinner', 500, 'food', 'Dinner out', day: 9, hour: 14);
      final s = await world.getIt<GetOutsideSnapshotUseCase>()(
        now: OutsideWorld.now,
      );
      final over = s.items[1].after!;

      expect(OutsideCopy.overToday(over), '₹51.82 over today');
      expect(OutsideCopy.rest(over), '₹51.82 over today');
      expect(OutsideCopy.tileLeft(over), '₹51.82 over');
      expect(OutsideCopy.tileRestWords(over), 'over today');
      expect(OutsideCopy.overTitle, 'Over today’s amount');
      expect(OutsideCopy.staysToday(over), 'Today’s amount stays ₹868.18');
    });
  });

  group('tile words', () {
    test('locked phone, states, stale', () {
      expect(OutsideCopy.tileTapToAdd, 'Tap to add');
      expect(OutsideCopy.tileLockedTitle, 'Add expense');
      expect(OutsideCopy.tileUnlockToAdd, 'Unlock to add');
      expect(OutsideCopy.tileStarts(DateTime(2027, 1, 1)), 'Starts 1 Jan');
      expect(OutsideCopy.tileEnded, 'Budget ended');
      expect(OutsideCopy.tileNoBudget, 'No budget');
      expect(OutsideCopy.tileStale, 'Tap to update');
    });
  });

  group('shortcuts', () {
    String long(String title, double v, {int today = 0}) =>
        OutsideCopy.shortcutLong(
          title: title,
          value: v,
          currency: 'INR',
          today: today,
        );
    String short(String title, double v) =>
        OutsideCopy.shortcutShort(title: title, value: v, currency: 'INR');

    test('long labels: at most 25 characters, the count goes first', () {
      expect(long('Lunch', 120, today: 1), 'Add Lunch ₹120 · 1 today');
      expect(long('Chai and samosa', 60, today: 1), 'Add Chai and samosa ₹60');
      expect(long('Auto to office', 120), 'Add Auto to office ₹120');
      for (final l in [
        long('Lunch', 120, today: 1),
        long('Chai and samosa', 60, today: 1),
        long('Auto to office', 120, today: 3),
      ]) {
        expect(l.runes.length, lessThanOrEqualTo(25), reason: l);
      }
    });

    test('short labels: at most 10 characters', () {
      expect(short('Lunch', 120), 'Lunch ₹120');
      expect(short('Chai and samosa', 60), 'Chai ₹60');
      expect(short('Auto to office', 120), 'Auto ₹120');
      expect(short('Groceries', 1240), '₹1,240');
      for (final s in [
        short('Lunch', 120),
        short('Chai and samosa', 60),
        short('Supercalifragilistic', 120000.5),
      ]) {
        expect(s.runes.length, lessThanOrEqualTo(10), reason: s);
      }
    });

    test('iOS subtitle: the count and the tab, at most', () {
      expect(
        OutsideCopy.shortcutSubtitle(today: 1, tab: "Ravi's canteen"),
        '1 today · Ravi’s canteen',
      );
      expect(OutsideCopy.shortcutSubtitle(), isNull);
    });

    test('pinned and locked', () {
      expect(OutsideCopy.newExpense, 'New expense');
      expect(OutsideCopy.pinnedGone, 'Not in Monivo any more');
      expect(OutsideCopy.lockedPin, 'Locked');
      expect(
        OutsideCopy.lockedPinMessage,
        'App lock is on. Open Monivo to add.',
      );
    });
  });

  group('text the system draws', () {
    test('the Omani rial sign becomes its code', () {
      final figure = OutsideCopy.amount(1.5, 'OMR');
      expect(figure, contains('⃄'));
      expect(OutsideCopy.system(figure), isNot(contains('⃄')));
      expect(OutsideCopy.system(figure), contains('OMR'));
    });

    test('no straight quotes reach a surface', () {
      for (final text in [
        OutsideCopy.failed,
        OutsideCopy.overTitle,
        OutsideCopy.tileError,
        OutsideCopy.added(
          title: 'Lunch',
          value: 120,
          currency: 'INR',
          tab: "Ravi's canteen",
        ),
      ]) {
        expect(text, isNot(contains("'")), reason: text);
      }
    });
  });
}
