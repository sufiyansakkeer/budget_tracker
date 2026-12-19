import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_spending_targets_usecase.dart';
import 'package:monivo/features/outside/data/outside_payload.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/outside_background.dart';
import 'package:monivo/features/outside/outside_surfaces.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/widgets/home_widget_payload.dart';
import 'package:monivo/features/widgets/home_widget_service.dart';

import 'outside_world.dart';

/// Records what the surfaces were given instead of writing to the
/// platform's widget store.
class _RecordingWidget extends HomeWidgetService {
  _RecordingWidget(OutsideWorld world)
    : super(
        budgetRepository: world.getIt<BudgetRepository>(),
        getSpendingTargetsUseCase: world.getIt<GetSpendingTargetsUseCase>(),
      );

  final List<String> calls = [];
  String? outside;

  @override
  Future<void> saveOutsidePayload(String json) async {
    calls.add('outside');
    outside = json;
  }

  @override
  Future<void> updateWidgetData({DateTime? referenceDate}) async =>
      calls.add('widget');

  @override
  Future<ColorPalette> currentPalette() async => ColorPalette.defaultPalette;
}

class _Sink implements OutsideSurfaceSink {
  final List<OutsideSnapshot> seen = [];
  final bool fails;

  _Sink({this.fails = false});

  @override
  String get name => 'test';

  @override
  Future<void> publish(OutsideSnapshot snapshot) async {
    seen.add(snapshot);
    if (fails) throw StateError('surface down');
  }
}

class _Recorder extends OutsideRecorder {
  final List<Object> calls = [];

  _Recorder()
    : super(writeAlone: (op, map) async => throw UnimplementedError());

  @override
  Future<OutsideOutcome> record(OutsideRequest request) async {
    calls.add(request);
    return const OutsideOutcome(OutsideStatus.saved);
  }

  @override
  Future<OutsideOutcome> undo(OutsideUndo undo) async {
    calls.add(undo);
    return const OutsideOutcome(OutsideStatus.undone);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the monivo_outside payload', () {
    late OutsideWorld world;
    late OutsideSnapshot snapshot;

    setUp(() async {
      world = await OutsideWorld.create();
      snapshot = await world.getIt<GetOutsideSnapshotUseCase>()(
        now: OutsideWorld.now,
      );
    });
    tearDown(() => world.dispose());

    Map<String, Object?> payload() =>
        jsonDecode(
              OutsidePayload.encode(
                OutsidePayload.build(
                  snapshot,
                  palette: ColorPalette.defaultPalette,
                ),
              ),
            )
            as Map<String, Object?>;

    test('has its own key and version; the widget payload stays v3', () {
      expect(OutsidePayload.key, 'monivo_outside');
      expect(WidgetDataKeys.outside, OutsidePayload.key);
      expect(OutsidePayload.version, 1);
      expect(WidgetDataKeys.payload, 'home_widget_payload');
      expect(HomeWidgetPayload.version, 3);
    });

    test('v1 shape, top level', () {
      final p = payload();
      expect(p['v'], 1);
      expect(p['state'], 'ready');
      expect(p['asOf'], '2026-12-09');
      expect(p['locked'], isFalse);
      expect(p['layout'], 'normal');
      expect(p.containsKey('toBudget'), isFalse);
      expect(
        p.keys,
        containsAll([
          'recordAgain',
          'tile',
          'control',
          'shortcuts',
          'lineColors',
        ]),
      );
    });

    test('Record again items, in pick’s order, with their words', () {
      final ra = payload()['recordAgain']! as Map;
      expect(ra['title'], 'Record again');
      expect(ra['failed'], 'Couldn’t record it. Try again.');
      expect(ra.containsKey('empty'), isFalse);
      final items = (ra['items']! as List).cast<Map>();
      expect(
        [for (final i in items) i['name']],
        ['Auto to office', 'Lunch', 'Chai and samosa'],
      );
      final lunch = items[1];
      expect(lunch['slot'], 1);
      expect(lunch['id'], 'usual:lunch');
      expect(lunch['amount'], '₹120');
      expect(lunch['icon'], 'restaurant');
      expect(lunch['onTab'], isTrue);
      expect(lunch['today'], '1 today');
      expect(
        lunch['spoken'],
        'Record again, Lunch, ₹120, on the Ravi’s canteen tab. '
        'Already recorded 1 today',
      );
      expect(lunch['added'], 'Lunch ₹120 added, on Ravi’s canteen tab');
      expect(items[0]['added'], 'Auto to office ₹120 added, in Travel');
      expect(lunch['again'], 'Lunch again');
      expect(lunch['removed'], 'Lunch ₹120 removed');
      expect(lunch['after'], {
        'over': false,
        'figure': '₹448.18',
        'words': 'left today',
        'rest': '₹448.18 left today',
        'progress': closeTo(420 / 868.1818, 1e-4),
      });
    });

    test(
      'an item’s URI records what the widget showed, once a key is added',
      () {
        final items = ((payload()['recordAgain']! as Map)['items']! as List)
            .cast<Map>();
        final template = Uri.parse(items[1]['uri'] as String);
        expect(template.queryParameters.containsKey('key'), isFalse);
        // Native code appends the key (and its source) at the tap.
        final tapped = Uri.parse('$template&key=abc&src=widget');

        final request = OutsideRequest.fromUri(tapped)!;
        expect(request.key, 'abc');
        expect(request.title, 'Lunch');
        expect(request.note, 'Lunch');
        expect(request.amount, 120);
        expect(request.categoryId, 'food');
        expect(request.tabId, OutsideWorld.tabId);
        expect(request.day, OutsideWorld.today);
        expect(request.source, OutsideSource.widget);
      },
    );

    test('tile, control and shortcuts', () {
      final p = payload();
      final tile = p['tile']! as Map;
      expect(tile['label'], '₹568.18 left');
      expect(tile['subtitle'], 'Tap to add');
      expect(tile['bigLabel'], '₹568.18');
      expect(tile['bigSubtitle'], 'left today');
      expect((tile['locked']! as Map)['label'], 'Add expense');
      expect(tile['stale'], 'Tap to update');
      expect(p['control'], containsPair('title', '₹568.18'));
      expect(p['control'], containsPair('value', 'left today'));

      final shortcuts = p['shortcuts']! as Map;
      final items = (shortcuts['items']! as List).cast<Map>();
      expect(
        [for (final i in items) i['long']],
        [
          'Add Auto to office ₹120',
          'Add Lunch ₹120 · 1 today',
          'Add Chai and samosa ₹60',
        ],
      );
      expect(
        [for (final i in items) i['short']],
        ['Auto ₹120', 'Lunch ₹120', 'Chai ₹60'],
      );
      expect(items[1]['subtitle'], '1 today · Ravi’s canteen');
      expect([for (final i in items) i['rank']], [0, 1, 2]);
      final tomorrow = (shortcuts['tomorrow']! as List).cast<Map>();
      expect(tomorrow, hasLength(3));
      expect(
        Uri.parse(tomorrow.first['uri'] as String).queryParameters['day'],
        '2026-12-10',
      );
      expect(shortcuts['newExpense'], 'New expense');
    });

    test('line colours for both modes', () {
      final colors = payload()['lineColors']! as Map;
      for (final mode in ['light', 'dark']) {
        final c = colors[mode]! as Map;
        expect(c.keys, ['spent', 'rest', 'over', 'track']);
        for (final hex in c.values) {
          expect(hex, matches(RegExp(r'^#[0-9A-F]{8}$')));
        }
      }
    });

    test('unavailable: nothing to record, a tap opens the app', () {
      final p = OutsidePayload.unavailable(
        now: OutsideWorld.now,
        palette: ColorPalette.defaultPalette,
      );
      expect(p['state'], 'error');
      expect((p['recordAgain']! as Map)['items'], isEmpty);
      expect((p['shortcuts']! as Map)['items'], isEmpty);
      expect((p['tile']! as Map)['label'], 'Couldn’t load');
    });

    test(
      'OutsideSurfaces stores the payload, then redraws, then the sinks',
      () async {
        final widget = _RecordingWidget(world);
        final good = _Sink();
        final bad = _Sink(fails: true);
        final after = _Sink();
        final surfaces = OutsideSurfaces(
          snapshot: world.getIt<GetOutsideSnapshotUseCase>(),
          widget: widget,
          textScale: () => 1.5,
          sinks: () => [good, bad, after],
          clock: () => OutsideWorld.now,
        );

        await surfaces.refresh(reason: 'test');

        expect(widget.calls, ['outside', 'widget']);
        final stored = jsonDecode(widget.outside!) as Map;
        expect(stored['v'], 1);
        expect(stored['layout'], 'large');
        // A sink that fails doesn't stop the others.
        expect(good.seen.single.items, hasLength(3));
        expect(after.seen, hasLength(1));
      },
    );
  });

  group('requests', () {
    test('a request round-trips through its map and its URI', () {
      final request = OutsideRequest(
        source: OutsideSource.notification,
        key: 'k',
        title: 'Chai and samosa',
        note: 'Chai and samosa',
        amount: 0.1 + 0.2,
        categoryId: 'food',
        tabId: 't',
        day: DateTime(2026, 12, 9, 18),
      );
      for (final back in [
        OutsideRequest.fromMap(request.toMap())!,
        OutsideRequest.fromUri(request.toUri())!,
      ]) {
        expect(back.source, OutsideSource.notification);
        expect(back.key, 'k');
        expect(back.title, 'Chai and samosa');
        expect(back.amount, 0.1 + 0.2);
        expect(back.tabId, 't');
        expect(back.day, DateTime(2026, 12, 9));
      }
    });

    test('unreadable requests are refused', () {
      Uri uri(String q) => Uri.parse('monivo://record?$q');
      const ok = 'key=k&title=Lunch&amount=120&cat=food&day=2026-12-09';
      expect(OutsideRequest.fromUri(uri(ok)), isNotNull);
      for (final bad in [
        'title=Lunch&amount=120&cat=food&day=2026-12-09',
        'key=k&title=Lunch&amount=0&cat=food&day=2026-12-09',
        'key=k&title=Lunch&amount=abc&cat=food&day=2026-12-09',
        'key=k&title=Lunch&amount=120&day=2026-12-09',
        'key=k&title=Lunch&amount=120&cat=food&day=2026-02-31',
        'key=k&title=Lunch&amount=120&cat=food',
      ]) {
        expect(OutsideRequest.fromUri(uri(bad)), isNull, reason: bad);
      }
      expect(OutsideRequest.fromUri(Uri.parse('https://record?$ok')), isNull);
      expect(
        OutsideUndo.fromUri(Uri.parse('monivo://undo?id=e1'))!.expenseId,
        'e1',
      );
      expect(OutsideUndo.fromUri(Uri.parse('monivo://undo')), isNull);
    });

    test('an outcome round-trips', () {
      const outcome = OutsideOutcome(
        OutsideStatus.alreadySaved,
        expenseId: 'e1',
        after: OutsideAfter(
          budgetName: 'December',
          currency: 'INR',
          daily: 868.18,
          leftToday: 448.18,
          overToday: 0,
        ),
      );
      final back = OutsideOutcome.fromMap(outcome.toMap());
      expect(back.status, OutsideStatus.alreadySaved);
      expect(back.ok, isTrue);
      expect(back.after!.leftToday, 448.18);
      expect(OutsideOutcome.fromMap('junk').status, OutsideStatus.failed);
    });
  });

  group('homeWidgetCallbackDispatcher', () {
    late OutsideRecorder previous;
    late _Recorder recorder;

    setUp(() {
      previous = OutsideRecorder.instance;
      recorder = _Recorder();
      OutsideRecorder.instance = recorder;
    });
    tearDown(() => OutsideRecorder.instance = previous);

    test('routes record and undo; ignores the rest', () async {
      await homeWidgetCallbackDispatcher(
        Uri.parse(
          'monivo://record?key=k&title=Lunch&amount=120&cat=food'
          '&day=2026-12-09&src=widget',
        ),
      );
      await homeWidgetCallbackDispatcher(Uri.parse('monivo://undo?id=e1'));
      await homeWidgetCallbackDispatcher(Uri.parse('monivo://typed?text=90'));
      await homeWidgetCallbackDispatcher(Uri.parse('monivo://record?key=k'));
      await homeWidgetCallbackDispatcher(
        Uri.parse('homeWidgetExample://titleClicked'),
      );
      await homeWidgetCallbackDispatcher(null);

      expect(recorder.calls, hasLength(2));
      expect((recorder.calls[0] as OutsideRequest).title, 'Lunch');
      expect((recorder.calls[1] as OutsideUndo).expenseId, 'e1');
    });
  });
}
