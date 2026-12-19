// outside: P5 — the words the Android tile and the iOS 18 control draw,
// in every state they meet: normal, over, ended, no budget, not started,
// App lock on, the locked phone (default and the opt-in) and after
// midnight. Native code only chooses among these sets
// (MonivoTileService.kt `TileState.wordsFor`, MonivoControl.swift
// `MonivoControlValue.from`); every word is Dart's.
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/outside/data/outside_payload.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';

import 'outside_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OutsideWorld world;

  setUp(() async => world = await OutsideWorld.create());
  tearDown(() => world.dispose());

  Future<OutsideSnapshot> snapshot([DateTime? now]) =>
      world.getIt<GetOutsideSnapshotUseCase>()(now: now ?? OutsideWorld.now);

  Map<String, Object?> build(OutsideSnapshot s) =>
      OutsidePayload.build(s, palette: ColorPalette.defaultPalette);

  Map<Object?, Object?> tileOf(OutsideSnapshot s) =>
      build(s)['tile']! as Map<Object?, Object?>;
  Map<Object?, Object?> controlOf(OutsideSnapshot s) =>
      build(s)['control']! as Map<Object?, Object?>;

  OutsideSnapshot plain(
    OutsideState state, {
    bool locked = false,
    String? name,
    DateTime? start,
  }) => OutsideSnapshot(
    now: OutsideWorld.now,
    day: OutsideWorld.today,
    state: state,
    budgetName: name,
    budgetStart: start,
    locked: locked,
  );

  group('tile', () {
    test('normal: the figure, and a tap opens Quick add', () async {
      final tile = tileOf(await snapshot());
      expect(tile['label'], '₹568.18 left');
      expect(tile['subtitle'], 'Tap to add');
      expect(tile['bigLabel'], '₹568.18');
      expect(tile['bigSubtitle'], 'left today');
      expect(tile['spoken'], contains('568.18'));
      expect(tile['spoken'], endsWith('Add an expense'));
      expect(tile['opens'], 'quickAdd');
    });

    test('over today: how far over, and a tap still adds', () async {
      // ₹300 + ₹1,000 against ₹868.18 a day.
      await world.spend('dinner', 1000, 'food', 'Dinner out', day: 9, hour: 14);
      final tile = tileOf(await snapshot());
      expect(tile['label'], '₹431.82 over');
      expect(tile['bigLabel'], '₹431.82');
      expect(tile['bigSubtitle'], 'over today');
      expect(tile['opens'], 'quickAdd');
    });

    test('ended: says so, and a tap opens Today', () async {
      final tile = tileOf(await snapshot(DateTime(2027, 1, 2, 9)));
      expect(tile['label'], 'Budget ended');
      expect(tile['subtitle'], 'Tap to start');
      expect(tile['bigLabel'], 'Ended');
      expect(tile['opens'], 'today');
    });

    test('no budget: says so, and a tap opens Today', () {
      final tile = tileOf(plain(OutsideState.noBudget));
      expect(tile['label'], 'No budget');
      expect(tile['subtitle'], 'Tap to set up');
      expect(tile['opens'], 'today');
    });

    test('not started: the start date, and a tap opens Today', () {
      final tile = tileOf(
        plain(
          OutsideState.notStarted,
          name: 'January',
          start: DateTime(2027, 1, 1),
        ),
      );
      expect(tile['label'], 'Starts 1 Jan');
      expect(tile['subtitle'], 'January');
      expect(tile['opens'], 'today');
    });

    test('App lock on: the figure only, and the payload says locked, so the '
        'tile takes no lock-screen opt-in', () async {
      final s = await snapshot();
      final locked = OutsideSnapshot(
        now: s.now,
        day: s.day,
        state: s.state,
        today: s.today,
        budgetName: s.budgetName,
        items: s.items,
        locked: true,
      );
      final p = build(locked);
      expect(p['locked'], isTrue);
      final tile = p['tile']! as Map;
      expect(tile['label'], '₹568.18 left');
      expect(tile['opens'], 'quickAdd');
    });

    test('locked phone: no figure, only the way in', () async {
      final tile = tileOf(await snapshot());
      final locked = tile['locked']! as Map;
      expect(locked['label'], 'Add expense');
      expect(locked['subtitle'], 'Unlock to add');
      expect(locked['bigLabel'], 'Add');
      expect(locked['bigSubtitle'], 'Locked');
      expect(locked['spoken'], 'Monivo: add an expense. Unlocks first');
      for (final words in locked.values) {
        expect(words, isNot(contains('₹')));
      }
    });

    test('locked phone with "Add from the lock screen": no figure, a tap '
        'adds', () async {
      final open = tileOf(await snapshot())['lockedOpen']! as Map;
      expect(open['label'], 'Add expense');
      expect(open['subtitle'], 'Tap to add');
      expect(open['bigLabel'], 'Add');
      expect(open['spoken'], 'Monivo: add an expense');
      for (final words in open.values) {
        expect(words, isNot(contains('₹')));
      }
    });

    test('after midnight: never yesterday’s figure', () async {
      final stale = tileOf(await snapshot())['staleWords']! as Map;
      expect(stale['label'], 'Add expense');
      expect(stale['subtitle'], 'Tap to add');
      for (final words in stale.values) {
        expect(words, isNot(contains('₹')));
      }
    });

    test('every state carries the locked, opt-in and stale words', () async {
      for (final s in [
        await snapshot(),
        plain(OutsideState.noBudget),
        plain(OutsideState.ended, name: 'November'),
        plain(OutsideState.error),
      ]) {
        final tile = tileOf(s);
        expect(tile['locked'], isA<Map>());
        expect(tile['lockedOpen'], isA<Map>());
        expect(tile['staleWords'], isA<Map>());
      }
    });
  });

  group('control (iOS 18)', () {
    test('normal: the figure as the title, "left today" under it', () async {
      final control = controlOf(await snapshot());
      expect(control['title'], '₹568.18');
      expect(control['value'], 'left today');
      expect(control['spoken'], contains('568.18'));
      expect(control['opens'], 'quickAdd');
    });

    test('over today', () async {
      await world.spend('dinner', 1000, 'food', 'Dinner out', day: 9, hour: 14);
      final control = controlOf(await snapshot());
      expect(control['title'], '₹431.82');
      expect(control['value'], 'over today');
    });

    test('ended and no budget: the tile’s words, a tap opens Today', () async {
      final ended = controlOf(await snapshot(DateTime(2027, 1, 2, 9)));
      expect(ended['title'], 'Budget ended');
      expect(ended['value'], 'Tap to start');
      expect(ended['opens'], 'today');

      final none = controlOf(plain(OutsideState.noBudget));
      expect(none['title'], 'No budget');
      expect(none['opens'], 'today');
    });

    test('App lock on: the figure only (opening asks for the lock)', () async {
      final s = await snapshot();
      final control = controlOf(
        OutsideSnapshot(
          now: s.now,
          day: s.day,
          state: s.state,
          today: s.today,
          locked: true,
        ),
      );
      expect(control['title'], '₹568.18');
      expect(control['opens'], 'quickAdd');
    });

    test('after midnight: no figure', () async {
      final stale = controlOf(await snapshot())['stale']! as Map;
      expect(stale['title'], 'Add expense');
      expect(stale['value'], 'Tap to add');
      expect(stale['title'], isNot(contains('₹')));
    });
  });
}
