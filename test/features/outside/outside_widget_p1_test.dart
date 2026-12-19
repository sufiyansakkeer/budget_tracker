// outside: P1 — what the Android widget's Record again reads from the
// payload, and its second redraw once a tap's reply is stored.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/presentation/widgets/category_visuals.dart';
import 'package:monivo/features/outside/data/outside_payload.dart';
import 'package:monivo/features/outside/data/outside_widget_redraw.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/outside_background.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/repository/settings_repository.dart';

import 'outside_world.dart';

class _Recorder extends OutsideRecorder {
  _Recorder()
    : super(writeAlone: (op, map) async => throw UnimplementedError());

  @override
  Future<OutsideOutcome> record(OutsideRequest request) async =>
      const OutsideOutcome(OutsideStatus.saved);

  @override
  Future<OutsideOutcome> undo(OutsideUndo undo) async =>
      const OutsideOutcome(OutsideStatus.undone);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the payload the widget reads', () {
    late OutsideWorld world;

    setUp(() async => world = await OutsideWorld.create());
    tearDown(() => world.dispose());

    Future<Map<String, Object?>> payload() async => OutsidePayload.build(
      await world.getIt<GetOutsideSnapshotUseCase>()(now: OutsideWorld.now),
      palette: ColorPalette.defaultPalette,
    );

    test('now: today as it stands, in the after-figures’ words', () async {
      final p = await payload();
      expect(p['now'], {
        'over': false,
        'figure': '₹568.18',
        'words': 'left today',
        'rest': '₹568.18 left today',
        'progress': closeTo(300 / 868.1818, 1e-4),
      });
      expect((p['recordAgain']! as Map).containsKey('namesHidden'), isFalse);
    });

    test('each item carries its icon glyph and its Undo label', () async {
      final items = ((await payload())['recordAgain']! as Map)['items'] as List;
      final lunch = items[1] as Map;
      expect(lunch['icon'], 'restaurant');
      expect(lunch['glyph'], Icons.restaurant_rounded.codePoint);
      expect(lunch['undoSpoken'], 'Undo Lunch ₹120');
      // An unknown icon name still draws the fallback glyph.
      expect(
        CategoryVisuals.iconFor('nope').codePoint,
        Icons.category_rounded.codePoint,
      );
    });

    test('App lock: names hidden, Undo says the category', () async {
      await world.getIt<SettingsRepository>().setBiometricEnabled(true);
      final ra = (await payload())['recordAgain']! as Map;
      expect(ra['namesHidden'], 'names hidden');
      final lunch = (ra['items'] as List)[1] as Map;
      expect(lunch['undoSpoken'], 'Undo ₹120 Food');
      expect(lunch['undoSpoken'], isNot(contains('Lunch')));
    });

    test('no budget: no now block', () async {
      final p = OutsidePayload.unavailable(
        now: OutsideWorld.now,
        palette: ColorPalette.defaultPalette,
      );
      expect(p.containsKey('now'), isFalse);
    });
  });

  group('the redraw after a reply', () {
    late int redraws;
    late Future<void> Function() previousRedraw;
    late bool Function() previousWaits;
    late OutsideRecorder previousRecorder;
    late Future<void> Function(String, String) previousSave;

    setUp(() {
      redraws = 0;
      previousRedraw = OutsideWidgetRedraw.redraw;
      previousWaits = OutsideWidgetRedraw.waitsForReply;
      previousRecorder = OutsideRecorder.instance;
      previousSave = OutsideReplies.save;
      OutsideWidgetRedraw.redraw = () async => redraws++;
      OutsideWidgetRedraw.waitsForReply = () => true;
      OutsideRecorder.instance = _Recorder();
      OutsideReplies.save = (key, json) async {};
    });
    tearDown(() {
      OutsideWidgetRedraw.redraw = previousRedraw;
      OutsideWidgetRedraw.waitsForReply = previousWaits;
      OutsideRecorder.instance = previousRecorder;
      OutsideReplies.save = previousSave;
    });

    const record =
        'monivo://record?title=Lunch&amount=120.0&cat=food&day=2026-12-09'
        '&key=k1&src=widget';

    test('a widget record or undo that asked for a reply redraws', () async {
      await homeWidgetCallbackDispatcher(Uri.parse('$record&reply=k1'));
      expect(redraws, 1);
      await homeWidgetCallbackDispatcher(
        Uri.parse('monivo://undo?id=e1&src=widget&reply=undo-e1'),
      );
      expect(redraws, 2);
    });

    test('no reply asked, another source, or another host: none', () async {
      await homeWidgetCallbackDispatcher(Uri.parse(record));
      await homeWidgetCallbackDispatcher(
        Uri.parse(
          '${record.replaceFirst('src=widget', 'src=notification')}'
          '&reply=k1',
        ),
      );
      await homeWidgetCallbackDispatcher(
        Uri.parse('monivo://typed?text=90&reply=k1&src=widget'),
      );
      await OutsideWidgetRedraw.afterReply(null);
      expect(redraws, 0);
    });

    test('not on a platform whose widget reads the reply itself', () async {
      OutsideWidgetRedraw.waitsForReply = () => false;
      await homeWidgetCallbackDispatcher(Uri.parse('$record&reply=k1'));
      expect(redraws, 0);
    });

    test('a redraw that fails is swallowed', () async {
      OutsideWidgetRedraw.redraw = () async => throw StateError('no widget');
      await OutsideWidgetRedraw.afterReply(Uri.parse('$record&reply=k1'));
    });
  });

  test('the outside expense id for a key (Kotlin mirrors it)', () {
    // RecordAgainReceiver.expenseIdFor makes the same uuid v5 natively, so
    // the widget's Undo can carry the id before the save. The same three
    // vectors are checked against the Kotlin function.
    const vectors = {
      '0b5c5a0e-7f43-4b8e-9a3c-1d2e3f405162':
          '3b795d8a-b2f9-59e7-97ae-90cd7296d6b9',
      'k1': '2843fade-e069-5af7-b5d0-9c11706fd46b',
      'Lunch ₹120': '83b67582-77b2-50ea-812f-17a417a6c5b8',
    };
    vectors.forEach(
      (key, id) => expect(RecordFromOutsideUseCase.expenseIdFor(key), id),
    );
  });
}
