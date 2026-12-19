/// Posts the today notification and keeps it current (notification B,
/// step 1: IMPLEMENT.md §3.2.1).
///
/// ```dart
/// await today.repost(snapshot);                       // only if one shows
/// await today.repost(snapshot, result: r, force: true); // after an action
/// ```
///
/// - A re-post happens only while a today post is showing (Android
///   `getActiveNotifications`, iOS delivered ones); a swiped-away post stays
///   away until the next morning. After an action it is forced (iOS removes
///   a notification once an action is used).
/// - **iOS** posts under the fixed [NotificationService.todayNotificationId]
///   (1300) with `interruptionLevel: .passive`, after removing the delivered
///   morning (removing only delivered ones keeps the pending schedule). Its
///   actions come from a category registered for this post
///   (`monivo/notification_categories`, the whole set each time, since
///   `setNotificationCategories` replaces everything). Undo leaves after
///   [TodayResult.window] through a one-off quiet re-post.
/// - **Android** re-posts in place, under the id of the morning that is
///   showing (`show` replaces it and leaves that id's pending alarm alone),
///   with `onlyAlertOnce` and `timeoutAfter` midnight. Native rows, the
///   public version and the 1300 id come with step 2 (P7).
/// - Nothing is posted while notifications are off.
///
/// What the last action did ([TodayResult]) is kept in prefs for its
/// window, so a re-post from any engine (the app's refresh, a background
/// save) says the same.
library;

import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../../settings/domain/services/notification_service.dart';
import '../domain/outside_snapshot.dart';
import '../outside_copy.dart';
import '../outside_surfaces.dart';
import 'today_post.dart';
import 'android_today.dart'; // outside: P7

/// The iOS side of the categories (`ios/Runner/NotificationCategories.swift`).
class NotificationCategoriesChannel {
  static const MethodChannel channel = MethodChannel(
    'monivo/notification_categories',
  );

  const NotificationCategoriesChannel();

  /// Registers [categories] as the app's whole set, and which of their
  /// actions open the app (the plugin sends every other one to the
  /// background isolate).
  Future<void> setCategories(List<TodayCategory> categories) =>
      _call('setCategories', {
        'categories': [for (final c in categories) c.toMap()],
        'foreground': TodayIds.foreground.toList(),
      });

  /// Removes delivered notifications [ids] (pending ones stay).
  Future<void> removeDelivered(List<int> ids) =>
      _call('removeDelivered', {'ids': ids.map((i) => '$i').toList()});

  Future<void> _call(String method, Object arguments) async {
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Not iOS, or an engine without Monivo's channels.
    } catch (e) {
      developer.log('[Today] $method failed: $e', name: 'Outside');
    }
  }
}

/// The last action's result, in prefs, shared by every engine.
class TodayResultStore {
  static const String key = 'outside.notification.result';
  final SharedPreferences _prefs;
  const TodayResultStore(this._prefs);

  Future<void> write(TodayResult result) =>
      _prefs.setString(key, jsonEncode(result.toMap()));

  Future<void> clear() => _prefs.remove(key);

  /// The result still live at [now]; null when none or its window passed.
  Future<TodayResult?> read(DateTime now) async {
    try {
      // Another engine may have written it since this one cached prefs.
      await _prefs.reload();
    } catch (_) {}
    final text = _prefs.getString(key);
    if (text == null) return null;
    try {
      final result = TodayResult.fromMap(jsonDecode(text));
      return result != null && result.liveAt(now) ? result : null;
    } catch (_) {
      return null;
    }
  }
}

class TodayNotification {
  /// The scheduled mornings' iOS categories, kept so any engine can send
  /// the whole set.
  static const String morningCategoriesKey = 'outside.notification.mornings';

  /// The day (yyyy-MM-dd) a today post was swiped away (iOS). Quiet
  /// re-posts and the Undo end stay away for the rest of that day.
  static const String dismissedKey = 'outside.notification.dismissed';

  final FlutterLocalNotificationsPlugin _plugin;
  final SharedPreferences _prefs;
  final Future<OutsideSnapshot> Function() _snapshot;
  final Future<void> Function() _ready;
  final Future<bool> Function()? _permittedOverride;
  final NotificationCategoriesChannel _categories;
  final bool ios;
  final DateTime Function() _clock;
  final String Function() _nonce;
  final TodayResultStore results;

  // outside: P7
  /// Android: Monivo draws the today post itself (rows, public version,
  /// 1.3 fallback) and schedules the mornings and evenings natively. Null
  /// keeps step 1's plugin template (iOS, tests, no native side).
  final AndroidTodayBridge? android;
  // end outside: P7

  final List<TodayCategory> _pendingMornings = [];

  TodayNotification({
    required FlutterLocalNotificationsPlugin plugin,
    required SharedPreferences prefs,
    required Future<OutsideSnapshot> Function() snapshot,
    required Future<void> Function() ready,
    Future<bool> Function()? permitted,
    NotificationCategoriesChannel categories =
        const NotificationCategoriesChannel(),
    bool? ios,
    DateTime Function()? clock,
    String Function()? nonce,
    this.android, // outside: P7
  }) : _plugin = plugin,
       _prefs = prefs,
       _snapshot = snapshot,
       _ready = ready,
       _permittedOverride = permitted,
       _categories = categories,
       ios = ios ?? defaultTargetPlatform == TargetPlatform.iOS,
       _clock = clock ?? DateTime.now,
       _nonce = nonce ?? (() => const Uuid().v4()),
       results = TodayResultStore(prefs);

  /// The outside snapshot now (the mornings' Record again).
  Future<OutsideSnapshot> snapshot() => _snapshot();

  /// Brings the today post in line with [s]. With [result], that result is
  /// kept and said first. Without [force] it posts only when a today post
  /// is showing and the budget runs today. True when it posted.
  Future<bool> repost(
    OutsideSnapshot s, {
    TodayResult? result,
    bool force = false,
  }) async {
    try {
      if (result != null) await results.write(result);
      if (!await _permitted()) return false;
      if (force) {
        // An action on a today post: it is in use again.
        await _prefs.remove(dismissedKey);
      } else if (await _dismissedOn(_clock())) {
        return false;
      }
      final shown = await _shownId(s.day);
      if (!force && (shown == null || s.state != OutsideState.ready)) {
        return false;
      }
      final live = result ?? await _current(s);
      final post = TodayPostBuilder.build(
        s,
        result: live,
        nonce: _nonce(),
        ios: ios,
      );
      await _ready();
      // outside: P7 – Android posts under 1300 natively; Kotlin also arms
      // the end of Undo (an inexact alarm that refreshes this post).
      final bridge = ios ? null : android;
      if (bridge != null) {
        await bridge.post(
          AndroidTodaySpec.build(
            post,
            now: _clock(),
            result: live,
            snapshot: s,
            nonce: _nonce,
            undoEnd: live?.at.add(TodayResult.window),
          ),
          force: force,
        );
        return true;
      }
      // end outside: P7
      final int id;
      if (ios) {
        await _registerCategories(post.category);
        await _categories.removeDelivered([
          for (var i = 0; i < NotificationService.morningReminderDays; i++)
            NotificationService.morningReminderIdFor(i),
        ]);
        id = NotificationService.todayNotificationId;
      } else {
        id = shown ?? NotificationService.morningReminderId;
      }
      await _plugin.show(
        id,
        OutsideCopy.system(post.title),
        OutsideCopy.system(post.body),
        details(post, passive: true, now: _clock()),
        payload: post.payload.encode(),
      );
      if (ios && live != null) await _scheduleUndoEnd(s, live);
      return true;
    } catch (error, stackTrace) {
      developer.log(
        '[Today] Could not re-post',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// A scheduled morning's actions and payload. Its category is kept for
  /// [commitMornings].
  TodayPost morning({
    required String title,
    required String body,
    required DateTime day,
    required OutsideSnapshot snapshot,
    required String currency,
    required bool running,
  }) {
    final post = TodayPostBuilder.morning(
      title: title,
      body: body,
      day: day,
      currency: currency,
      items: _itemsFor(day, snapshot),
      locked: snapshot.locked,
      running: running,
      nonce: _nonce(),
      ios: ios,
    );
    final category = post.category;
    if (category != null && !TodayLockCategories.isLock(category.id)) {
      _pendingMornings.add(category);
    }
    return post;
  }

  // outside: P7 – the Android scheduler's specs (NotificationService hands
  // its mornings and evenings to Kotlin instead of the plugin).

  /// Whether the mornings and evenings are drawn and scheduled natively.
  bool get drawsNatively => !ios && android != null;

  /// A scheduled morning as Kotlin draws it: [post] (from [morning]) with
  /// its rows; after specs only for a morning of [snapshot]'s own day.
  Map<String, Object?> nativeMorning(
    TodayPost post,
    OutsideSnapshot snapshot,
  ) => AndroidTodaySpec.build(
    post,
    now: _clock(),
    snapshot: snapshot,
    nonce: _nonce,
    kind: AndroidTodaySpec.morning,
    alert: true,
    // The morning's own figure ("Today you can spend ₹868.18").
    publicTitle: post.title,
  );

  /// An evening summary as Kotlin draws it, with the typed reply when a
  /// budget runs that day ([currency]).
  Map<String, Object?> nativeEvening({
    required String title,
    required String body,
    required DateTime day,
    required String tap,
    required String? currency,
    required bool locked,
  }) => AndroidTodaySpec.eveningSummary(
    title: title,
    body: body,
    day: day,
    tap: tap,
    nonce: _nonce(),
    currency: currency,
    locked: locked,
  );

  /// Replaces the native schedule with [entries].
  Future<void> scheduleNative(List<AndroidTodayEntry> entries) async =>
      android?.schedule(entries);
  // end outside: P7

  /// After the mornings are scheduled: their categories become the stored
  /// set and (iOS) are registered with the live post's.
  Future<void> commitMornings() async {
    final mornings = List<TodayCategory>.of(_pendingMornings);
    _pendingMornings.clear();
    await _prefs.setString(
      morningCategoriesKey,
      jsonEncode([for (final c in mornings) c.toMap()]),
    );
    if (ios) await _registerCategories(null);
  }

  /// After every reschedule (which clears pending notifications): iOS
  /// removes yesterday's re-post and puts back the pending end of the
  /// Undo window.
  Future<void> afterReschedule() async {
    if (!ios) return;
    try {
      final now = _clock();
      final delivered = await _plugin.getActiveNotifications();
      for (final n in delivered) {
        if (n.id != NotificationService.todayNotificationId) continue;
        final day = TodayPayload.decode(n.payload)?.day;
        if (day == null || !_sameDay(day, now)) {
          await _categories.removeDelivered([
            NotificationService.todayNotificationId,
          ]);
        }
      }
      final live = await results.read(now);
      // Only while today's post is still delivered (a swipe the plugin
      // never reported stays respected too).
      if (live != null && await _shownId(now) != null) {
        await _scheduleUndoEnd(await _snapshot(), live);
      }
    } catch (error) {
      developer.log('[Today] After a reschedule: $error', name: 'Outside');
    }
  }

  /// A today post for [day] was swiped away: nothing quiet brings it back
  /// that day, and the pending end of the Undo window is dropped.
  Future<void> dismissed(DateTime day) async {
    if (!_sameDay(day, _clock())) return;
    try {
      await _prefs.setString(dismissedKey, _dayKey(day));
      await _plugin.cancel(NotificationService.todayNotificationId);
    } catch (error) {
      developer.log('[Today] After a dismissal: $error', name: 'Outside');
    }
  }

  Future<bool> _dismissedOn(DateTime now) async {
    try {
      // A background engine may have written it.
      await _prefs.reload();
    } catch (_) {}
    return _prefs.getString(dismissedKey) == _dayKey(now);
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// The platform details of [post]. [passive]: a re-post, which never
  /// sounds again.
  NotificationDetails details(
    TodayPost post, {
    required bool passive,
    required DateTime now,
    DateTime? midnightAfter,
  }) {
    final end = midnightAfter ?? now;
    final midnight = DateTime(end.year, end.month, end.day + 1);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        NotificationService.channelId,
        NotificationService.channelName,
        channelDescription: NotificationService.channelDescription,
        icon: NotificationService.notificationIcon,
        color: NotificationService.notificationColor,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        onlyAlertOnce: passive,
        // A day-old figure never lingers.
        timeoutAfter: midnight.difference(now).inMilliseconds,
        styleInformation: BigTextStyleInformation(
          OutsideCopy.system(post.body),
        ),
        actions: [
          for (final a in post.actions)
            AndroidNotificationAction(
              a.id,
              OutsideCopy.system(a.title),
              showsUserInterface: a.kind == TodayActionKind.foreground,
              cancelNotification: false,
              inputs: a.kind == TodayActionKind.input
                  ? [
                      AndroidNotificationActionInput(
                        label: OutsideCopy.typedHint,
                      ),
                    ]
                  : const [],
            ),
        ],
      ),
      iOS: DarwinNotificationDetails(
        categoryIdentifier: post.category?.id,
        interruptionLevel: passive ? InterruptionLevel.passive : null,
      ),
    );
  }

  /// The morning [day]'s Record again: today's list for today, tomorrow's
  /// for tomorrow; later mornings get only the typed reply (every save and
  /// app start reschedules them, so the next morning is the one that
  /// shows).
  static List<OutsideItem> _itemsFor(DateTime day, OutsideSnapshot s) {
    if (_sameDay(day, s.day)) return s.items;
    final tomorrow = DateTime(s.day.year, s.day.month, s.day.day + 1);
    if (_sameDay(day, tomorrow)) return s.tomorrow;
    return const [];
  }

  /// The id of the today post showing for [day], or null.
  Future<int?> _shownId(DateTime day) async {
    final List<ActiveNotification> active;
    try {
      active = await _plugin.getActiveNotifications();
    } catch (_) {
      return null;
    }
    int? morning;
    for (final n in active) {
      final id = n.id;
      if (id == null) continue;
      final isToday = id == NotificationService.todayNotificationId;
      if (!isToday && !NotificationService.isMorningId(id)) continue;
      if (ios) {
        // iOS keeps old ones in Notification Center: only today's count.
        final payloadDay = TodayPayload.decode(n.payload)?.day;
        if (payloadDay == null || !_sameDay(payloadDay, day)) continue;
      }
      if (isToday) return id;
      // Android: mornings expire at midnight, so a shown one is today's.
      if (morning == null || id == NotificationService.morningReminderId) {
        morning = id;
      }
    }
    return morning;
  }

  /// The quiet re-post that ends [live]'s window (iOS: no alarm of our
  /// own, so a pending one-off under the same id).
  Future<void> _scheduleUndoEnd(OutsideSnapshot s, TodayResult live) async {
    final at = live.at.add(TodayResult.window);
    final now = _clock();
    if (!at.isAfter(now) || !_sameDay(at, now)) return;
    if (await _dismissedOn(now)) return;
    final post = TodayPostBuilder.build(s, nonce: _nonce(), ios: true);
    await _registerCategories(post.category);
    await _plugin.zonedSchedule(
      NotificationService.todayNotificationId,
      OutsideCopy.system(post.title),
      OutsideCopy.system(post.body),
      tz.TZDateTime.from(at, tz.local),
      details(post, passive: true, now: now),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: post.payload.encode(),
    );
  }

  /// Sends the whole set: the stored mornings, [current] and the two lock
  /// categories (iOS only).
  Future<void> _registerCategories(TodayCategory? current) async {
    if (!ios) return;
    final set = <String, TodayCategory>{};
    for (final c in _storedMornings()) {
      set[c.id] = c;
    }
    for (final c in TodayLockCategories.both(ios: true)) {
      set[c.id] = c;
    }
    if (current != null) set[current.id] = current;
    await _categories.setCategories(set.values.toList());
  }

  List<TodayCategory> _storedMornings() {
    final text = _prefs.getString(morningCategoriesKey);
    if (text == null) return const [];
    try {
      return [
        for (final raw in jsonDecode(text) as List) ?TodayCategory.fromMap(raw),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<bool> _permitted() async {
    final override = _permittedOverride;
    if (override != null) return override();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosPlugin != null) {
      return (await iosPlugin.checkPermissions())?.isEnabled ?? false;
    }
    return true;
  }

  /// The result a refresh says first: the stored one while nothing newer
  /// has happened. A save since (from any surface or the app) replaces it
  /// straight away with that save and its Undo, kept for every engine.
  Future<TodayResult?> _current(OutsideSnapshot s) async {
    final stored = await results.read(_clock());
    final save = s.latestSave;
    if (stored == null || save == null) return stored;
    if (!save.createdAt.isAfter(stored.at)) return stored;
    if (stored is TodayRecorded && stored.expenseId == save.expenseId) {
      return stored;
    }
    final newer = TodayRecorded(
      at: save.createdAt,
      expenseId: save.expenseId,
      title: save.title,
      amount: save.amount,
      category: save.category,
      today: save.today,
    );
    await results.write(newer);
    return newer;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// The notification as an outside surface: every refresh re-posts it when
/// it is showing.
class TodayNotificationSink implements OutsideSurfaceSink {
  final TodayNotification today;
  const TodayNotificationSink(this.today);

  @override
  String get name => 'notification';

  @override
  Future<void> publish(OutsideSnapshot snapshot) => today.repost(snapshot);
}
