import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/notification/today_actions.dart';
import 'package:monivo/features/outside/notification/today_notification.dart';
import 'package:monivo/features/outside/notification/today_post.dart';
import 'package:monivo/features/settings/domain/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'outside_world.dart';

class _Shown {
  final int id;
  final String? title;
  final String? body;
  final NotificationDetails? details;
  final String? payload;
  final tz.TZDateTime? at;
  _Shown(this.id, this.title, this.body, this.details, this.payload, [this.at]);
}

/// The plugin, as far as the today post uses it.
class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  List<ActiveNotification> active = [];
  final List<_Shown> shown = [];
  final List<_Shown> scheduled = [];

  @override
  Future<List<ActiveNotification>> getActiveNotifications() async => active;

  @override
  Future<void> show(
    int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails, {
    String? payload,
  }) async {
    shown.add(_Shown(id, title, body, notificationDetails, payload));
    // What is shown is what is active (Android keeps it after an action).
    active = [
      for (final a in active)
        if (a.id != id) a,
      ActiveNotification(id: id, title: title, body: body, payload: payload),
    ];
  }

  @override
  Future<void> zonedSchedule(
    int id,
    String? title,
    String? body,
    tz.TZDateTime scheduledDate,
    NotificationDetails notificationDetails, {
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduled.add(
      _Shown(id, title, body, notificationDetails, payload, scheduledDate),
    );
  }

  final List<int> cancelled = [];

  @override
  Future<void> cancel(int id, {String? tag}) async {
    // Like the plugin: the delivered one and the pending one both go.
    cancelled.add(id);
    active = [
      for (final a in active)
        if (a.id != id) a,
    ];
    scheduled.removeWhere((s) => s.id == id);
  }
}

class _Categories extends NotificationCategoriesChannel {
  final List<List<TodayCategory>> sets = [];
  final List<List<int>> removed = [];

  @override
  Future<void> setCategories(List<TodayCategory> categories) async =>
      sets.add(categories);

  @override
  Future<void> removeDelivered(List<int> ids) async => removed.add(ids);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
  });

  late OutsideWorld world;
  late _Plugin plugin;
  late _Categories categories;
  late DateTime now;
  var permitted = true;
  var nonces = 0;

  setUp(() async {
    world = await OutsideWorld.create();
    plugin = _Plugin();
    categories = _Categories();
    now = OutsideWorld.now;
    permitted = true;
    nonces = 0;
  });
  tearDown(() => world.dispose());

  Future<OutsideSnapshot> snapshot() =>
      world.getIt<GetOutsideSnapshotUseCase>()(now: now);

  TodayNotification today({required bool ios}) => TodayNotification(
    plugin: plugin,
    prefs: world.getIt<SharedPreferences>(),
    snapshot: snapshot,
    ready: () async {},
    permitted: () async => permitted,
    categories: categories,
    ios: ios,
    clock: () => now,
    nonce: () => 'n${++nonces}',
  );

  /// A morning shown today, as the plugin reports it.
  ActiveNotification morning(int id, {DateTime? day}) => ActiveNotification(
    id: id,
    payload: TodayPayload(
      nonce: 'm',
      day: day ?? OutsideWorld.today,
      currency: 'INR',
      morning: true,
    ).encode(),
  );

  group('when it re-posts', () {
    test(
      'permission denied: nothing is posted, even after an action',
      () async {
        permitted = false;
        plugin.active = [morning(1001)];
        final t = today(ios: false);
        expect(await t.repost(await snapshot()), isFalse);
        expect(await t.repost(await snapshot(), force: true), isFalse);
        expect(plugin.shown, isEmpty);
      },
    );

    test('a swiped-away post stays away until the next morning', () async {
      final t = today(ios: false);
      expect(await t.repost(await snapshot()), isFalse);
      expect(plugin.shown, isEmpty);
    });

    test(
      'no budget running: a showing post isn’t rewritten by a refresh',
      () async {
        plugin.active = [morning(1001)];
        final s = await snapshot();
        final none = OutsideSnapshot(
          now: s.now,
          day: s.day,
          state: OutsideState.noBudget,
        );
        expect(await today(ios: false).repost(none), isFalse);
        expect(await today(ios: false).repost(none, force: true), isTrue);
        expect(plugin.shown.single.title, 'Today’s Safe Spending');
      },
    );

    test('Android: in place, under the morning that shows, quietly, gone '
        'at midnight', () async {
      plugin.active = [morning(1101)];
      expect(await today(ios: false).repost(await snapshot()), isTrue);
      final post = plugin.shown.single;
      expect(post.id, 1101);
      expect(post.title, '₹568.18 left today');
      final android = post.details!.android!;
      expect(android.onlyAlertOnce, isTrue);
      // 14:05 → midnight.
      expect(
        android.timeoutAfter,
        const Duration(hours: 9, minutes: 55).inMilliseconds,
      );
      expect(android.channelId, NotificationService.channelId);
      final actions = android.actions!;
      expect(actions.map((a) => a.id), ['ra0', 'new']);
      expect(actions.map((a) => a.title), ['₹120 Auto to office', 'New']);
      expect(actions.every((a) => !a.cancelNotification), isTrue);
      expect(actions.last.inputs.single.label, 'Amount, then what');
      expect(actions.first.inputs, isEmpty);
      expect(TodayPayload.decode(post.payload)!.items, hasLength(3));
    });

    test('iOS: under 1300, passive, the morning removed, its category '
        'registered with the rest', () async {
      plugin.active = [morning(1001)];
      final t = today(ios: true);
      await world.getIt<SharedPreferences>().setString(
        TodayNotification.morningCategoriesKey,
        '[{"id":"monivo.m.20261210","actions":[]}]',
      );
      expect(await t.repost(await snapshot()), isTrue);
      final post = plugin.shown.single;
      expect(post.id, NotificationService.todayNotificationId);
      final ios = post.details!.iOS!;
      expect(ios.interruptionLevel, InterruptionLevel.passive);
      expect(ios.categoryIdentifier, 'monivo.p.n1');
      expect(categories.removed.single, [
        1001,
        1101,
        1102,
        1103,
        1104,
        1105,
        1106,
      ]);
      final set = categories.sets.single.map((c) => c.id);
      expect(
        set,
        containsAll([
          'monivo.m.20261210',
          TodayLockCategories.plain,
          TodayLockCategories.withUndo,
          'monivo.p.n1',
        ]),
      );
    });

    test(
      'iOS: yesterday’s post in Notification Center doesn’t count',
      () async {
        plugin.active = [morning(1001, day: DateTime(2026, 12, 8))];
        expect(await today(ios: true).repost(await snapshot()), isFalse);
      },
    );

    test('a 1300 already showing is replaced', () async {
      plugin.active = [morning(NotificationService.todayNotificationId)];
      expect(await today(ios: true).repost(await snapshot()), isTrue);
      expect(plugin.shown.single.id, NotificationService.todayNotificationId);
    });
  });

  group('the result and its Undo window', () {
    final lunch = TodayRecorded(
      at: OutsideWorld.now,
      expenseId: 'e1',
      title: 'Lunch',
      amount: 120,
      category: 'Food',
      slot: 1,
      today: 2,
    );

    test('a newer save from anywhere replaces "removed" at once; until then '
        'it stays', () async {
      plugin.active = [morning(1001)];
      now = DateTime(2026, 12, 9, 13, 58);
      final removed = TodayUndone(
        at: now,
        title: 'Auto to office',
        amount: 120,
      );
      await today(
        ios: false,
      ).repost(await snapshot(), result: removed, force: true);
      // Nothing newer: a refresh keeps it.
      now = DateTime(2026, 12, 9, 13, 59);
      await today(ios: false).repost(await snapshot());
      expect(
        plugin.shown.last.body,
        startsWith('Auto to office ₹120 removed.'),
      );

      // A save from the app (or the widget, a shortcut, the tile) at 14:00.
      await world.spend('t-coffee', 40, 'food', 'Coffee', day: 9, hour: 14);
      now = DateTime(2026, 12, 9, 14, 1);
      await today(ios: false).repost(await snapshot());
      expect(plugin.shown.last.body, startsWith('Coffee ₹40 added'));
      expect(
        TodayPayload.decode(plugin.shown.last.payload)!.undo!.id,
        't-coffee',
      );
      expect(plugin.shown.last.details!.android!.actions!.map((a) => a.id), [
        'undo',
        'new',
      ]);
      // Every engine says the same from then on.
      now = DateTime(2026, 12, 9, 14, 3);
      await today(ios: false).repost(await snapshot());
      expect(plugin.shown.last.body, startsWith('Coffee ₹40 added'));
    });

    test(
      'a result made from the post isn’t replaced by its own save',
      () async {
        plugin.active = [morning(1001)];
        await world.spend('t-coffee', 40, 'food', 'Coffee', day: 9, hour: 14);
        final coffee = TodayRecorded(
          at: now,
          expenseId: 't-coffee',
          title: 'Coffee',
          amount: 40,
          category: 'Food',
          today: 1,
        );
        await today(
          ios: false,
        ).repost(await snapshot(), result: coffee, force: true);
        await today(ios: false).repost(await snapshot());
        expect(plugin.shown.last.body, startsWith('Coffee ₹40 added'));
        expect(
          (await today(ios: false).results.read(now) as TodayRecorded).at,
          now,
        );
      },
    );

    test('kept for every engine’s re-post, then plain again', () async {
      plugin.active = [morning(1001)];
      await today(
        ios: false,
      ).repost(await snapshot(), result: lunch, force: true);
      // Another engine (the app's refresh) re-posts.
      await today(ios: false).repost(await snapshot());
      expect(plugin.shown.last.body, 'Lunch ₹120 added again (2 today).');
      expect(plugin.shown.last.details!.android!.actions!.map((a) => a.id), [
        'undo',
        'new',
      ]);
      now = now.add(const Duration(minutes: 11));
      await today(ios: false).repost(await snapshot());
      expect(plugin.shown.last.body, startsWith('December ·'));
      expect(plugin.shown.last.details!.android!.actions!.map((a) => a.id), [
        'ra0',
        'new',
      ]);
    });

    test('iOS: a quiet re-post without Undo is scheduled at the window’s '
        'end, and put back after a reschedule', () async {
      plugin.active = [morning(1001)];
      final t = today(ios: true);
      await t.repost(await snapshot(), result: lunch, force: true);
      final end = plugin.scheduled.single;
      expect(end.id, NotificationService.todayNotificationId);
      expect(
        end.at,
        tz.TZDateTime.from(lunch.at.add(TodayResult.window), tz.local),
      );
      expect(end.details!.iOS!.interruptionLevel, InterruptionLevel.passive);
      expect(TodayPayload.decode(end.payload)!.undo, isNull);
      await t.afterReschedule();
      expect(plugin.scheduled, hasLength(2));
    });

    test('iOS: a swipe is respected: the Undo end is dropped, and no refresh '
        'or reschedule brings the post back until the next day', () async {
      plugin.active = [morning(1001)];
      final t = today(ios: true);
      await t.repost(await snapshot(), result: lunch, force: true);
      expect(plugin.scheduled, hasLength(1));
      final actions = TodayActions(
        record: (_) => throw StateError('a swipe records nothing'),
        undo: (_) => throw StateError('a swipe undoes nothing'),
        snapshot: snapshot,
        notification: t,
        typed: () => throw StateError('no typing'),
        clock: () => now,
      );
      // What the plugin's background engine sends for a custom dismiss.
      final swipe = NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        id: NotificationService.todayNotificationId,
        payload: plugin.shown.last.payload,
      );
      expect(TodayActions.isDismissal(swipe), isTrue);
      final shows = plugin.shown.length;
      expect(await actions.handle(swipe), isNull);
      expect(plugin.cancelled, [NotificationService.todayNotificationId]);
      expect(plugin.scheduled, isEmpty);
      // Even if iOS still lists it for a moment, a refresh stays away.
      plugin.active = [morning(NotificationService.todayNotificationId)];
      expect(await t.repost(await snapshot()), isFalse);
      await t.afterReschedule();
      expect(plugin.scheduled, isEmpty);
      expect(plugin.shown, hasLength(shows));
      // The next day's morning is a new post.
      now = now.add(const Duration(days: 1));
      plugin.active = [
        morning(1001, day: OutsideWorld.today.add(const Duration(days: 1))),
      ];
      expect(await t.repost(await snapshot()), isTrue);
    });

    test('iOS: a swipe the plugin never reported: no Undo end is put back '
        'once the post is no longer delivered', () async {
      plugin.active = [morning(1001)];
      final t = today(ios: true);
      await t.repost(await snapshot(), result: lunch, force: true);
      plugin.active = [];
      await t.afterReschedule();
      expect(plugin.scheduled, hasLength(1)); // only the first, nothing new
    });

    test('a tap is not a swipe', () {
      expect(
        TodayActions.isDismissal(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
          ),
        ),
        isFalse,
      );
    });

    test('iOS: yesterday’s re-post is removed after a reschedule', () async {
      plugin.active = [
        morning(
          NotificationService.todayNotificationId,
          day: DateTime(2026, 12, 8),
        ),
      ];
      await today(ios: true).afterReschedule();
      expect(categories.removed.single, [
        NotificationService.todayNotificationId,
      ]);
    });

    test('the sink re-posts on every refresh', () async {
      plugin.active = [morning(1001)];
      await TodayNotificationSink(today(ios: false)).publish(await snapshot());
      expect(plugin.shown, hasLength(1));
    });
  });

  group('actions (the background handler’s work)', () {
    late TodayNotification notification;
    late TodayActions actions;

    setUp(() {
      plugin.active = [morning(1001)];
      notification = today(ios: false);
      RecordFromOutsideUseCase useCase() => RecordFromOutsideUseCase(
        budgetRepository: world.getIt<BudgetRepository>(),
        expenseRepository: world.getIt<ExpenseRepository>(),
        safeToSpend: world.getIt<GetSafeToSpendUseCase>(),
        writer: world.getIt<RecordFromOutsideUseCase>().writer,
        clock: () => now,
      );
      actions = TodayActions(
        record: (r) => useCase().record(r),
        undo: (u) => useCase().undo(u),
        snapshot: snapshot,
        notification: notification,
        typed: () =>
            readTypedContext(world.getIt<ExpenseRepository>(), now: now),
        clock: () => now,
      );
    });

    Future<String> post() async {
      await notification.repost(await snapshot(), force: true);
      return plugin.shown.last.payload!;
    }

    NotificationResponse tap(String payload, String? action, {String? input}) =>
        NotificationResponse(
          notificationResponseType: action == null
              ? NotificationResponseType.selectedNotification
              : NotificationResponseType.selectedNotificationAction,
          id: 1001,
          actionId: action,
          input: input,
          payload: payload,
        );

    Future<int> count() async =>
        (await world.getIt<ExpenseRepository>().getExpenses()).length;

    test(
      'Lunch again: saved on its tab, once per tap, re-posted with Undo',
      () async {
        final payload = await post();
        final before = await count();
        final r = await actions.handle(tap(payload, 'ra1')) as TodayRecorded;
        expect(r.title, 'Lunch');
        expect(r.tab, "Ravi's canteen");
        expect(r.today, 2);
        expect(await count(), before + 1);
        final saved = await world.getIt<ExpenseRepository>().getExpenseById(
          r.expenseId,
        );
        expect(saved!.note, 'Lunch');
        expect(plugin.shown.last.title, '₹448.18 left today');
        expect(plugin.shown.last.body, 'Lunch ₹120 added again (2 today).');

        // The same tap delivered again records nothing new.
        await actions.handle(tap(payload, 'ra1'));
        expect(await count(), before + 1);
      },
    );

    test('Undo takes it back', () async {
      final r = await actions.handle(tap(await post(), 'ra0')) as TodayRecorded;
      final undo = await actions.handle(
        tap(plugin.shown.last.payload!, 'undo'),
      );
      expect(undo, isA<TodayUndone>());
      expect(
        await world.getIt<ExpenseRepository>().getExpenseById(r.expenseId),
        isNull,
      );
      expect(
        plugin.shown.last.body,
        'Auto to office ₹120 removed. December · ₹300 spent of ₹868.18.',
      );
      expect(plugin.shown.last.title, '₹568.18 left today');
    });

    test(
      'typed New: a usual at today’s price saves as its stored wording',
      () async {
        final r =
            await actions.handle(
                  tap(await post(), 'new', input: '90 chai and samosa'),
                )
                as TodayRecorded;
        expect(r.title, 'Chai and samosa');
        expect(r.category, 'Food');
        expect(plugin.shown.last.title, '₹478.18 left today');
        expect(plugin.shown.last.body, 'Chai and samosa ₹90 added, in Food.');
      },
    );

    test('a new word asks its category once, then saves', () async {
      final ask =
          await actions.handle(tap(await post(), 'new', input: '60 parking'))
              as TodayAsking;
      expect(ask.choices.map((c) => c.name), ['Food', 'Travel']);
      expect(
        plugin.shown.last.body,
        'Parking ₹60 isn’t saved yet: which category?',
      );
      final before = await count();
      final r =
          await actions.handle(tap(plugin.shown.last.payload!, 'cat1'))
              as TodayRecorded;
      expect(r.title, 'Parking');
      expect(r.category, 'Travel');
      expect(await count(), before + 1);
      expect(plugin.shown.last.body, 'Parking ₹60 added, in Travel.');
    });

    test('refusals save nothing and say why', () async {
      final before = await count();
      for (final (text, body) in [
        ('lunch', 'Nothing added: “lunch” has no amount.'),
        (r'$5 coffee', r'Nothing added: December is in rupees and “$5”'),
        ('2 chai 40', 'Nothing added: “2 chai 40” has two numbers.'),
      ]) {
        final r = await actions.handle(tap(await post(), 'new', input: text));
        expect(r, isA<TodayRefused>(), reason: text);
        expect(plugin.shown.last.body, startsWith(body));
      }
      expect(await count(), before);
    });

    test('yesterday’s post records nothing into today', () async {
      final stale = TodayPayload.decode(await post())!;
      final old = TodayPayload(
        nonce: 'old',
        day: DateTime(2026, 12, 8),
        currency: 'INR',
        items: stale.items,
      ).encode();
      final before = await count();
      expect(await actions.handle(tap(old, 'ra1')), isNull);
      expect(await count(), before);
      expect(plugin.shown.last.body, 'December · ₹300 spent of ₹868.18.');
    });

    test(
      'a tap, or an action that opens the app, isn’t the background’s',
      () async {
        final payload = await post();
        final shows = plugin.shown.length;
        expect(await actions.handle(tap(payload, null)), isNull);
        expect(await actions.handle(tap(payload, 'lockadd')), isNull);
        expect(await actions.handle(tap('morning', 'ra0')), isNull);
        expect(plugin.shown, hasLength(shows));
      },
    );

    test('the request carries the post’s nonce as its key', () async {
      final requests = <OutsideRequest>[];
      final spy = TodayActions(
        record: (r) async {
          requests.add(r);
          return const OutsideOutcome(OutsideStatus.failed);
        },
        undo: (_) async => const OutsideOutcome(OutsideStatus.failed),
        snapshot: snapshot,
        notification: notification,
        typed: () =>
            readTypedContext(world.getIt<ExpenseRepository>(), now: now),
        clock: () => now,
      );
      final payload = await post();
      final r = await spy.handle(tap(payload, 'ra2'));
      expect(requests.single.key, '${TodayPayload.decode(payload)!.nonce}:ra2');
      expect(requests.single.source, OutsideSource.notification);
      expect(r, isA<TodayFailed>());
      expect(
        plugin.shown.last.body,
        startsWith('Couldn’t record Chai and samosa. Try again.'),
      );
    });
  });
}
