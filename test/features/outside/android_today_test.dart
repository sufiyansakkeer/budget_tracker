import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/notification/android_today.dart';
import 'package:monivo/features/outside/notification/today_notification.dart';
import 'package:monivo/features/outside/notification/today_post.dart';
import 'package:monivo/features/outside/outside_copy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'outside_world.dart';

/// Notification B's Android rows (outside: P7): what Dart hands Kotlin,
/// on the contract's world (Wed 9 Dec, ₹568.18 left; Record again Auto to
/// office ₹120, Lunch ₹120 on Ravi’s canteen tab, Chai and samosa ₹60).
class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  List<ActiveNotification> active = [];
  int shown = 0;

  @override
  Future<List<ActiveNotification>> getActiveNotifications() async => active;

  @override
  Future<void> show(
    int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails, {
    String? payload,
  }) async => shown++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OutsideWorld world;
  setUp(() async => world = await OutsideWorld.create());
  tearDown(() => world.dispose());

  Future<OutsideSnapshot> snapshot() =>
      world.getIt<GetOutsideSnapshotUseCase>()(now: OutsideWorld.now);

  OutsideSnapshot locked(OutsideSnapshot s) => OutsideSnapshot(
    now: s.now,
    day: s.day,
    state: s.state,
    today: s.today,
    budgetName: s.budgetName,
    items: s.items,
    locked: true,
  );

  String sys(String s) => OutsideCopy.system(s);
  var nonces = 0;
  String nonce() => 'n${++nonces}';
  setUp(() => nonces = 0);

  TodayPost post(OutsideSnapshot s, [TodayResult? r]) =>
      TodayPostBuilder.build(s, result: r, nonce: 'base', ios: false);

  Map<String, Object?> spec(OutsideSnapshot s, [TodayResult? r]) =>
      AndroidTodaySpec.build(
        post(s, r),
        now: OutsideWorld.now,
        result: r,
        snapshot: s,
        nonce: nonce,
      );

  List<Map> rows(Map spec) => (spec['rows'] as List).cast<Map>();
  List<String> ids(Object? actions) => [
    for (final a in (actions as List).cast<Map>()) a['id'] as String,
  ];
  List<String> titles(Object? actions) => [
    for (final a in (actions as List).cast<Map>()) a['title'] as String,
  ];

  group('the rows (expanded)', () {
    test('three rows in pick’s order, name left, amount right, read aloud '
        'as Record again', () async {
      final s = spec(await snapshot());
      expect(rows(s).map((r) => r['name']), [
        'Auto to office',
        'Lunch',
        'Chai and samosa',
      ]);
      expect(rows(s).map((r) => r['amount']), [
        sys('₹120'),
        sys('₹120'),
        sys('₹60'),
      ]);
      expect(rows(s).map((r) => r['action']), ['ra0', 'ra1', 'ra2']);
      expect(rows(s)[1]['spoken'], contains('Record again, Lunch'));
      expect(rows(s)[1]['spoken'], contains('Ravi’s canteen'));
    });

    test('under the rows: only New; the plain template keeps “₹120 Auto to '
        'office” and New', () async {
      final s = spec(await snapshot());
      expect(ids(s['actions']), ['new']);
      expect(titles(s['actions']), ['New']);
      expect((s['actions'] as List).single['hint'], sys('Amount, then what'));
      expect(ids(s['plain']), ['ra0', 'new']);
      expect(titles(s['plain']), [sys('₹120 Auto to office'), 'New']);
    });

    test(
      'the words, the day, gone at midnight; the payload is the post’s',
      () async {
        final s = spec(await snapshot());
        expect(s['title'], sys('₹568.18 left today'));
        expect(s['day'], '2026-12-09');
        expect(s['until'], DateTime(2026, 12, 10).millisecondsSinceEpoch);
        expect(TodayPayload.decode(s['payload'] as String)!.nonce, 'base');
        expect(s['tap'], s['payload']);
        expect(s['alert'], isFalse);
      },
    );

    test('the lock screen’s public version is the figure only', () async {
      final s = spec(await snapshot());
      expect(s['publicTitle'], sys('₹568.18 left today'));
      expect(s.containsKey('publicBody'), isFalse);
    });

    test('a failed save says so over today’s figures', () async {
      final s = spec(await snapshot());
      expect(s['failed'], startsWith(sys(OutsideCopy.failed)));
      expect(s['failed'], contains('December'));
    });

    test('the heights fit: never more than three rows', () async {
      expect(AndroidTodaySpec.mostRows, 3);
      expect(rows(spec(await snapshot())).length, lessThanOrEqualTo(3));
    });
  });

  group('a row’s after spec (the re-post at the tap)', () {
    test(
      'Lunch: the figure after, the row reads “Lunch again”, Undo first',
      () async {
        final after = rows(spec(await snapshot()))[1]['after'] as Map;
        expect(after['title'], sys('₹448.18 left today'));
        // Lunch is already in today once (₹300 spent), so the tap is the
        // second: design B's “added again (2 today)”.
        expect(after['body'], sys('Lunch ₹120 added again (2 today).'));
        expect(rows(after).map((r) => r['name']), [
          'Auto to office',
          'Lunch again',
          'Chai and samosa',
        ]);
        expect(ids(after['actions']), ['undo', 'new']);
        expect(ids(after['plain']), ['undo', 'new']);
        expect(after['publicTitle'], sys('₹448.18 left today'));
        expect(after['undoFor'], const Duration(minutes: 10).inMilliseconds);
        expect(after.containsKey('undoEnd'), isFalse);
      },
    );

    test('its Undo names the id the save will use (the tapped post’s '
        '“<nonce>:ra1”)', () async {
      final base = spec(await snapshot());
      final before = TodayPayload.decode(base['payload'] as String)!;
      final after = rows(base)[1]['after'] as Map;
      final payload = TodayPayload.decode(after['payload'] as String)!;
      expect(
        payload.undo!.id,
        RecordFromOutsideUseCase.expenseIdFor('base:ra1'),
      );
      // A fresh nonce, so a tap on “Lunch again” is a new save.
      expect(payload.nonce, isNot('base'));
      // Counted once more, so a second tap says “added again (2 today)”.
      expect(payload.items[1].today, before.items[1].today + 1);
    });

    test('after specs don’t nest, and a failed save names it', () async {
      final after = rows(spec(await snapshot()))[1]['after'] as Map;
      expect(rows(after).every((r) => !r.containsKey('after')), isTrue);
      expect(after['failed'], contains('Lunch'));
      // Over the figures before the tap.
      expect(after['failed'], contains(sys('₹300')));
    });

    test('a post for another day gets no after specs', () async {
      final s = await snapshot();
      final tomorrow = TodayPostBuilder.morning(
        title: 'Today you can spend ₹895.23',
        body: 'December',
        day: DateTime(2026, 12, 10),
        currency: 'INR',
        items: s.items,
        locked: false,
        running: true,
        nonce: 'm',
        ios: false,
      );
      final m = AndroidTodaySpec.build(
        tomorrow,
        now: OutsideWorld.now,
        snapshot: s,
        nonce: nonce,
        kind: AndroidTodaySpec.morning,
        alert: true,
        publicTitle: tomorrow.title,
      );
      expect(rows(m), hasLength(3));
      expect(rows(m).every((r) => !r.containsKey('after')), isTrue);
      expect(m['kind'], 'morning');
      expect(m['alert'], isTrue);
      expect(m['publicTitle'], sys('Today you can spend ₹895.23'));
      expect(m['day'], '2026-12-10');
    });
  });

  group('states', () {
    test('recorded: the tapped row reads “again”, Undo then New, Undo ends '
        'when the result does', () async {
      final r = TodayRecorded(
        at: OutsideWorld.now,
        expenseId: 'e1',
        title: 'Lunch',
        amount: 120,
        tab: "Ravi's canteen",
        slot: 1,
      );
      final end = OutsideWorld.now.add(TodayResult.window);
      final s = AndroidTodaySpec.build(
        post(await snapshot(), r),
        now: OutsideWorld.now,
        result: r,
        snapshot: await snapshot(),
        undoEnd: end,
      );
      expect(rows(s)[1]['name'], 'Lunch again');
      expect(ids(s['actions']), ['undo', 'new']);
      expect(s['undoEnd'], end.millisecondsSinceEpoch);
    });

    test('app lock on: no rows, Add expense behind the phone’s unlock, no '
        'names anywhere the lock screen sees', () async {
      final s = spec(locked(await snapshot()));
      expect(rows(s), isEmpty);
      expect(ids(s['actions']), ['lockadd']);
      expect((s['actions'] as List).single['auth'], isTrue);
      expect((s['actions'] as List).single['kind'], 'foreground');
      expect(s['publicTitle'], isNot(contains('Lunch')));
      expect(jsonEncode(s), isNot(contains('Lunch')));
    });

    test('no budget running: no rows, no actions, a tap opens Today', () async {
      final s = await snapshot();
      final none = OutsideSnapshot(
        now: s.now,
        day: s.day,
        state: OutsideState.noBudget,
      );
      final out = spec(none);
      expect(rows(out), isEmpty);
      expect(out['actions'], isEmpty);
      expect(out['plain'], isEmpty);
    });

    test('the evening summary: the typed reply when a budget runs; locked, '
        'Add expense opens Monivo; none without a budget', () {
      Map<String, Object?> evening({String? currency, bool locked = false}) =>
          AndroidTodaySpec.eveningSummary(
            title: 'Evening',
            body: 'Today ₹300.',
            day: DateTime(2026, 12, 9),
            tap: 'evening_summary',
            nonce: 'e',
            currency: currency,
            locked: locked,
          );
      final open = evening(currency: 'INR');
      expect(open['kind'], 'evening');
      expect(open['alert'], isTrue);
      expect(open['tap'], 'evening_summary');
      expect(ids(open['actions']), ['new']);
      expect((open['actions'] as List).single['kind'], 'input');
      expect(TodayPayload.decode(open['payload'] as String)!.currency, 'INR');
      expect(ids(evening(currency: 'INR', locked: true)['actions']), [
        'lockadd',
      ]);
      expect(evening()['actions'], isEmpty);
    });
  });

  group('monivo://today', () {
    test('an action reads as the plugin would have handed it over', () {
      final uri = Uri.parse('monivo://today').replace(
        queryParameters: {
          'action': 'new',
          'payload': '{"k":"monivo.today"}',
          'input': '90 chai and samosa',
        },
      );
      expect(AndroidTodayUris.handles(uri), isTrue);
      final r = AndroidTodayUris.responseOf(uri)!;
      expect(r.actionId, 'new');
      expect(r.input, '90 chai and samosa');
      expect(r.payload, '{"k":"monivo.today"}');
      expect(r.id, 1300);
      expect(
        r.notificationResponseType,
        NotificationResponseType.selectedNotificationAction,
      );
    });

    test('a refresh, and the widget’s own URIs are left alone', () {
      final refresh = Uri.parse('monivo://today?op=refresh');
      expect(AndroidTodayUris.handles(refresh), isTrue);
      expect(AndroidTodayUris.isRefresh(refresh), isTrue);
      expect(AndroidTodayUris.responseOf(refresh), isNull);
      expect(
        AndroidTodayUris.handles(Uri.parse('monivo://record?k=1')),
        isFalse,
      );
      expect(AndroidTodayUris.handles(null), isFalse);
    });
  });

  group('the bridge', () {
    test(
      'stores the command, then asks Kotlin to read it; newer wins',
      () async {
        final calls = <String>[];
        final saved = <String, Map>{};
        var t = 0;
        final bridge = AndroidTodayBridge(
          save: (key, json) async {
            calls.add('save $key');
            saved[key] = jsonDecode(json) as Map;
          },
          poke: () async => calls.add('poke'),
          clock: () => DateTime.fromMicrosecondsSinceEpoch(++t),
        );
        await bridge.post({'title': 'x'}, force: true);
        await bridge.schedule([
          AndroidTodayEntry.morning(DateTime(2026, 12, 10, 8), {'title': 'm'}),
        ]);
        expect(calls, [
          'save ${AndroidTodayBridge.postKey}',
          'poke',
          'save ${AndroidTodayBridge.scheduleKey}',
          'poke',
        ]);
        expect(saved[AndroidTodayBridge.postKey]!['force'], isTrue);
        expect(saved[AndroidTodayBridge.postKey]!['spec'], {'title': 'x'});
        final entry =
            (saved[AndroidTodayBridge.scheduleKey]!['entries'] as List).single
                as Map;
        expect(entry['kind'], 'morning');
        expect(entry['at'], DateTime(2026, 12, 10, 8).millisecondsSinceEpoch);
        expect(
          saved[AndroidTodayBridge.scheduleKey]!['seq'] as int,
          greaterThan(saved[AndroidTodayBridge.postKey]!['seq'] as int),
        );
      },
    );

    test('never throws (no native side)', () async {
      final bridge = AndroidTodayBridge(
        save: (_, _) async => throw StateError('no plugin'),
        poke: () async {},
      );
      await bridge.post({}, force: false);
      await bridge.schedule(const []);
    });
  });

  group('TodayNotification on Android with the native side', () {
    late _Plugin plugin;
    late List<Map> posts;

    TodayNotification today() => TodayNotification(
      plugin: plugin,
      prefs: world.getIt<SharedPreferences>(),
      snapshot: snapshot,
      ready: () async {},
      permitted: () async => true,
      ios: false,
      clock: () => OutsideWorld.now,
      nonce: nonce,
      android: AndroidTodayBridge(
        save: (_, json) async => posts.add(jsonDecode(json) as Map),
        poke: () async {},
      ),
    );

    setUp(() {
      plugin = _Plugin();
      posts = [];
    });

    test('a refresh re-posts natively only while the post shows; the plugin '
        'draws nothing', () async {
      final t = today();
      expect(t.drawsNatively, isTrue);
      expect(await t.repost(await snapshot()), isFalse);
      expect(posts, isEmpty);
      plugin.active = [const ActiveNotification(id: 1300)];
      expect(await t.repost(await snapshot()), isTrue);
      expect(posts.single['force'], isFalse);
      expect((posts.single['spec'] as Map)['rows'], hasLength(3));
      expect(plugin.shown, 0);
    });

    test(
      'after an action: forced, with the result and when Undo ends',
      () async {
        final r = TodayRecorded(
          at: OutsideWorld.now,
          expenseId: 'e1',
          title: 'Lunch',
          amount: 120,
          slot: 1,
        );
        await today().repost(await snapshot(), result: r, force: true);
        final command = posts.single;
        expect(command['force'], isTrue);
        final spec = command['spec'] as Map;
        expect(
          spec['undoEnd'],
          OutsideWorld.now.add(TodayResult.window).millisecondsSinceEpoch,
        );
        expect(ids(spec['actions']), ['undo', 'new']);
      },
    );

    test('a morning spec sounds and carries its own title to the lock '
        'screen', () async {
      final t = today();
      final s = await snapshot();
      final m = t.morning(
        title: 'Today you can spend ₹868.18',
        body: 'December',
        day: s.day,
        snapshot: s,
        currency: 'INR',
        running: true,
      );
      final spec = t.nativeMorning(m, s);
      expect(spec['alert'], isTrue);
      expect(spec['kind'], 'morning');
      expect(spec['publicTitle'], sys('Today you can spend ₹868.18'));
      // Today's morning: each row re-posts at once.
      expect(rows(spec).every((r) => r.containsKey('after')), isTrue);
    });
  });
}
