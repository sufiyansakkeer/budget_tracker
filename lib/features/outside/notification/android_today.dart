/// The Android today post Monivo draws itself (notification B, step 2:
/// IMPLEMENT.md §3.2.2, outside: P7).
///
/// ```dart
/// final spec = AndroidTodaySpec.build(post, snapshot: s, now: now, nonce: n);
/// await AndroidTodayBridge().post(spec, force: false);
/// await bridge.schedule([AndroidTodayEntry.morning(at, spec)]);
/// ```
///
/// Dart works out every word, row and action (native code never formats
/// money or builds sentences); Kotlin (`TodayNotification.kt`) only places
/// them: three 48 dp rows inside the system frame
/// (`DecoratedCustomViewStyle`), the system actions under them, the public
/// version for the lock screen and, from font scale 1.3, the plain template
/// ("₹120 Auto to office", New).
///
/// How a spec reaches Kotlin from any engine (the app, the home_widget
/// worker, the outside window): it is stored in home_widget's preferences,
/// then home_widget's `updateWidget` sends an explicit broadcast to
/// `MorningReceiver`, which reads it. The background engines have no
/// Monivo channel of their own, and home_widget is registered in every one.
///
/// Each row carries its own "after" spec, worked out here from the item's
/// after-figures, so a tap re-posts at once (Doherty) while the save runs;
/// its Undo already names the expense id the save will use (the key is
/// "`<nonce>:ra<slot>`", as [TodayActions] makes it).
library;

import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';

import '../../../core/di/injection.dart' show getIt;
import '../../dashboard/domain/entities/repeat_purchase.dart';
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../domain/record_from_outside_usecase.dart';
import '../outside_background.dart' show ensureOutsideReady;
import '../outside_copy.dart';
import '../outside_surfaces.dart';
import 'today_actions.dart';
import 'today_post.dart';

/// The today post's fixed id (`NotificationService.todayNotificationId`).
const int androidTodayId = 1300;

/// Stores a spec or schedule and tells Kotlin to read it.
class AndroidTodayBridge {
  /// home_widget preference keys `MorningReceiver` reads.
  static const String postKey = 'monivo_today.post';
  static const String scheduleKey = 'monivo_today.schedule';

  /// The receiver home_widget's `updateWidget` broadcasts to.
  static const String receiver = 'com.example.monivo.MorningReceiver';

  final Future<void> Function(String key, String json) _save;
  final Future<void> Function() _poke;
  final DateTime Function() _clock;

  AndroidTodayBridge({
    Future<void> Function(String key, String json)? save,
    Future<void> Function()? poke,
    DateTime Function()? clock,
  }) : _save = save ?? _saveWidgetData,
       _poke = poke ?? _broadcast,
       _clock = clock ?? DateTime.now;

  /// Posts [spec] under 1300 now. Without [force] Kotlin leaves alone a post
  /// it re-posted at a tap and is waiting to confirm, and an evening summary
  /// that shows; with it (after an action) it always posts.
  Future<void> post(Map<String, Object?> spec, {required bool force}) =>
      _send(postKey, {'force': force, 'spec': spec});

  /// Replaces the scheduled mornings and evenings with [entries] (empty:
  /// none), each armed as one inexact alarm.
  Future<void> schedule(List<AndroidTodayEntry> entries) => _send(scheduleKey, {
    'entries': [for (final e in entries) e.toMap()],
  });

  Future<void> _send(String key, Map<String, Object?> command) async {
    try {
      await _save(
        key,
        jsonEncode({
          'v': AndroidTodaySpec.version,
          // Newer wins: Kotlin applies each command once, in order.
          'seq': _clock().microsecondsSinceEpoch,
          ...command,
        }),
      );
      await _poke();
    } catch (error) {
      // Not Android, or an engine without home_widget (tests).
      developer.log('[Today] Native $key failed: $error', name: 'Outside');
    }
  }

  static Future<void> _saveWidgetData(String key, String json) async {
    await HomeWidget.saveWidgetData<String>(key, json);
  }

  static Future<void> _broadcast() async {
    await HomeWidget.updateWidget(qualifiedAndroidName: receiver);
  }
}

/// One scheduled post: a morning or an evening summary at [at].
class AndroidTodayEntry {
  final DateTime at;
  final String kind;
  final Map<String, Object?> spec;

  const AndroidTodayEntry._(this.at, this.kind, this.spec);

  factory AndroidTodayEntry.morning(DateTime at, Map<String, Object?> spec) =>
      AndroidTodayEntry._(at, AndroidTodaySpec.morning, spec);

  factory AndroidTodayEntry.evening(DateTime at, Map<String, Object?> spec) =>
      AndroidTodayEntry._(at, AndroidTodaySpec.evening, spec);

  Map<String, Object?> toMap() => {
    'at': at.millisecondsSinceEpoch,
    'kind': kind,
    'spec': spec,
  };
}

/// What Kotlin draws: words, rows, actions and when it ends. Pure.
abstract final class AndroidTodaySpec {
  static const int version = 1;

  /// Kinds: the today post (a re-post), a scheduled morning, an evening
  /// summary (which replaces the today post and keeps its typed reply).
  static const String today = 'today';
  static const String morning = 'morning';
  static const String evening = 'evening';

  /// At most this many rows: 1 line of title + 2 of text + 3 × 48 dp is
  /// about 200 dp, inside the expanded view's ~252 dp floor.
  static const int mostRows = 3;

  /// The spec for [post]. [result]: what the last action did (the tapped
  /// row reads "Lunch again"). [snapshot]: the figures, for the public
  /// version, the failure words and each row's after spec (only for a post
  /// of the snapshot's own day). [nonce] makes the after posts' nonces; no
  /// after specs without it. [undoEnd]: when the live result (and Undo)
  /// ends, absolute; [undoFor]: the same, counted from when it is posted
  /// (an after spec, posted at a tap).
  static Map<String, Object?> build(
    TodayPost post, {
    required DateTime now,
    TodayResult? result,
    OutsideSnapshot? snapshot,
    String Function()? nonce,
    String kind = today,
    bool alert = false,
    String? tap,
    String? publicTitle,
    String? failed,
    DateTime? undoEnd,
    Duration? undoFor,
  }) {
    final payload = post.payload;
    final s = snapshot != null && _sameDay(snapshot.day, payload.day)
        ? snapshot
        : null;
    final e = s?.state == OutsideState.ready ? s?.today : null;
    final again = result is TodayRecorded ? result.slot : null;
    final rows = <Map<String, Object?>>[
      if (!payload.locked)
        for (final item in payload.items.take(mostRows))
          _row(
            item,
            currency: payload.currency,
            again: item.slot == again,
            after: s == null || e == null || nonce == null
                ? null
                : _after(post, item, s, nonce: nonce, now: now),
          ),
    ];
    final actions = [
      for (final a in post.actions)
        if (rows.isEmpty || TodayIds.slotOf(a.id) == null) _action(a),
    ];
    final status = e == null ? null : OutsideCopy.todayStatus(e);
    return {
      'v': version,
      'kind': kind,
      'day': outsideDay(payload.day),
      // A day-old figure never lingers: it leaves at midnight.
      'until': DateTime(
        payload.day.year,
        payload.day.month,
        payload.day.day + 1,
      ).millisecondsSinceEpoch,
      'alert': alert,
      'title': OutsideCopy.system(post.title),
      'body': OutsideCopy.system(post.body),
      // The lock screen: the figure only, never names or history.
      'publicTitle': OutsideCopy.system(
        publicTitle ?? (e == null ? post.title : OutsideCopy.rest(e)),
      ),
      'payload': payload.encode(),
      'tap': tap ?? payload.encode(),
      'rows': rows,
      // Under the rows: the system actions (Undo, New, a new word's
      // categories, a refusal's Retry…); never a Record again purchase.
      'actions': actions,
      // From font scale 1.3: the plain template, B's two actions.
      'plain': [for (final a in post.actions) _action(a)],
      'failed': OutsideCopy.system(
        failed ??
            (status == null
                ? OutsideCopy.failed
                : '${OutsideCopy.failed} $status'),
      ),
      'undoEnd': ?undoEnd?.millisecondsSinceEpoch,
      'undoFor': ?undoFor?.inMilliseconds,
    };
  }

  /// A post with nothing to act on (the mornings when Record again can't
  /// be read): the words, a tap that opens Today.
  static Map<String, Object?> plain({
    required String title,
    required String body,
    required DateTime day,
    required String tap,
    String kind = morning,
    bool alert = true,
  }) => {
    'v': version,
    'kind': kind,
    'day': outsideDay(day),
    'until': DateTime(day.year, day.month, day.day + 1).millisecondsSinceEpoch,
    'alert': alert,
    'title': OutsideCopy.system(title),
    'body': OutsideCopy.system(body),
    'publicTitle': OutsideCopy.system(title),
    'payload': tap,
    'tap': tap,
    'rows': const <Object?>[],
    'actions': const <Object?>[],
    'plain': const <Object?>[],
    'failed': OutsideCopy.system(OutsideCopy.failed),
  };

  /// The evening summary: it replaces the today post and carries the same
  /// typed reply ("Add expense"; while locked, Add expense opens Monivo
  /// behind its lock). A tap opens the evening review ([tap]). [currency]
  /// null: no budget runs that day, so nothing to add to.
  static Map<String, Object?> eveningSummary({
    required String title,
    required String body,
    required DateTime day,
    required String tap,
    required String nonce,
    required String? currency,
    required bool locked,
  }) {
    final running = currency != null && currency.isNotEmpty;
    final payload = TodayPayload(
      nonce: nonce,
      day: day,
      currency: currency ?? '',
      locked: locked,
    );
    final add = locked
        ? TodayAction(
            TodayIds.lockAdd,
            OutsideCopy.addExpense,
            TodayActionKind.foreground,
          )
        : TodayAction(
            TodayIds.typed,
            OutsideCopy.addExpense,
            TodayActionKind.input,
          );
    final actions = running ? [_action(add)] : const <Object?>[];
    return {
      ...plain(title: title, body: body, day: day, tap: tap, kind: evening),
      'payload': payload.encode(),
      'actions': actions,
      'plain': actions,
    };
  }

  static Map<String, Object?> _row(
    TodayItem item, {
    required String currency,
    required bool again,
    required Map<String, Object?>? after,
  }) => {
    'slot': item.slot,
    'action': TodayIds.item(item.slot),
    'name': OutsideCopy.system(
      again ? OutsideCopy.again(item.title) : item.title,
    ),
    'amount': OutsideCopy.system(OutsideCopy.amount(item.amount, currency)),
    'spoken': OutsideCopy.recordAgainSpoken(
      title: item.title,
      value: item.amount,
      currency: currency,
      tab: item.tabName,
      today: item.today,
    ),
    'after': ?after,
  };

  static Map<String, Object?> _action(TodayAction a) => {
    'id': a.id,
    'title': OutsideCopy.system(a.title),
    'kind': a.kind.name,
    if (a.kind == TodayActionKind.input)
      'hint': OutsideCopy.system(OutsideCopy.typedHint),
    if (a.authenticationRequired) 'auth': true,
  };

  /// What [post] becomes once [item] is recorded: its after-figures, the
  /// row reading "Lunch again", Undo first. Null when the item has none.
  static Map<String, Object?>? _after(
    TodayPost post,
    TodayItem item,
    OutsideSnapshot s, {
    required String Function() nonce,
    required DateTime now,
  }) {
    final source = s.items.where((i) => i.slot == item.slot).firstOrNull;
    final figures = source?.after;
    final base = s.today;
    if (source == null || figures == null || base == null) return null;
    final key = '${post.payload.nonce}:${TodayIds.item(item.slot)}';
    final recorded = TodayRecorded(
      at: now,
      expenseId: RecordFromOutsideUseCase.expenseIdFor(key),
      title: item.title,
      amount: item.amount,
      category: item.categoryName,
      tab: item.tabName,
      slot: item.slot,
      today: item.today + 1,
    );
    final afterSnapshot = OutsideSnapshot(
      now: s.now,
      day: s.day,
      state: s.state,
      today: figures,
      budgetName: s.budgetName,
      budgetStart: s.budgetStart,
      budgetEnd: s.budgetEnd,
      items: [
        for (final i in s.items) i.slot == item.slot ? _countedOnce(i) : i,
      ],
      locked: s.locked,
      textScale: s.textScale,
      severalRunning: s.severalRunning,
    );
    final afterPost = TodayPostBuilder.build(
      afterSnapshot,
      result: recorded,
      nonce: nonce(),
      ios: false,
    );
    return build(
      afterPost,
      now: now,
      result: recorded,
      publicTitle: OutsideCopy.rest(figures),
      // A save that fails before Monivo runs: the figures go back.
      failed:
          '${OutsideCopy.failedFor(item.title)} '
          '${OutsideCopy.todayStatus(base)}',
      undoFor: TodayResult.window,
    );
  }

  static OutsideItem _countedOnce(OutsideItem i) {
    final p = i.purchase;
    return OutsideItem(
      slot: i.slot,
      purchase: RepeatPurchase(
        title: p.title,
        amount: p.amount,
        categoryId: p.categoryId,
        note: p.note,
        tabId: p.tabId,
        tabName: p.tabName,
        today: p.today + 1,
      ),
      categoryName: i.categoryName,
      categoryIcon: i.categoryIcon,
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// `monivo://today?…`: what Kotlin queues for the home_widget worker from
/// an Android today post (a row, Undo, the typed New, a new word's
/// category) or an alarm (`op=refresh`: the end of Undo).
abstract final class AndroidTodayUris {
  static const String host = 'today';

  static bool handles(Uri? uri) =>
      uri != null &&
      uri.scheme.toLowerCase() == OutsideUris.scheme &&
      uri.host.toLowerCase() == host;

  /// The action [uri] carries, as the plugin would have handed it over;
  /// null for a refresh or an unreadable one.
  static NotificationResponse? responseOf(Uri uri) {
    final q = uri.queryParameters;
    final action = q['action'];
    final payload = q['payload'];
    if (action == null || action.isEmpty || payload == null) return null;
    return NotificationResponse(
      notificationResponseType:
          NotificationResponseType.selectedNotificationAction,
      id: androidTodayId,
      actionId: action,
      input: q['input'],
      payload: payload,
    );
  }

  static bool isRefresh(Uri uri) => uri.queryParameters['op'] == 'refresh';

  /// Runs [uri] in this engine: the action through [TodayActions] (which
  /// saves through the one outside path and re-posts with what came of
  /// it), or a refresh of every surface. Never throws.
  static Future<void> run(Uri uri) async {
    try {
      await ensureOutsideReady();
      if (isRefresh(uri)) {
        await getIt<OutsideSurfaces>().refresh(reason: 'today alarm');
        return;
      }
      final response = responseOf(uri);
      if (response == null) {
        developer.log('[Today] Unreadable action: $uri', name: 'Outside');
        return;
      }
      await getIt<TodayActions>().handle(response);
    } catch (error, stackTrace) {
      developer.log(
        '[Today] $uri failed',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
