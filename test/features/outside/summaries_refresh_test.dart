import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_spending_targets_usecase.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/notification/android_today.dart';
import 'package:monivo/features/outside/notification/summaries_refresh.dart';
import 'package:monivo/features/outside/notification/today_notification.dart';
import 'package:monivo/features/outside/outside_surfaces.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/domain/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'outside_world.dart';

/// The plugin, as far as the scheduled summaries use it.
class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  final Map<int, String?> bodies = {};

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
    bodies[id] = body;
  }

  @override
  Future<List<ActiveNotification>> getActiveNotifications() async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Wed 9 Dec 2026, 14:05 in the pinned zone: the evening is today's.
  late tz.TZDateTime now;
  setUpAll(() async {
    tz_data.initializeTimeZones();
    // Marks the zone set (no plugin here), then pins it.
    await NotificationService.configureLocalTimeZone();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    now = tz.TZDateTime(tz.local, 2026, 12, 9, 14, 5);
  });

  late OutsideWorld world;
  late _Plugin plugin;

  setUp(() async {
    world = await OutsideWorld.create();
    plugin = _Plugin();
  });
  tearDown(() => world.dispose());

  NotificationService service({TodayNotification? today}) =>
      NotificationService(
        plugin: plugin,
        spendingTargetsUseCase: world.getIt<GetSpendingTargetsUseCase>(),
        rescheduleTabReminders: () async {},
        onPayLaterTap: (_) {},
        today: today == null ? null : () => today,
        clock: () => now,
      );

  SummariesRefresh summaries(NotificationService s) =>
      SummariesRefresh(service: s, settings: () async => const AppSettings());

  /// Records today's first usual from outside (another engine, the app
  /// not running), the way a widget button or a notification row does.
  Future<void> recordFromOutside() async {
    final s = await world.getIt<GetOutsideSnapshotUseCase>()(now: now);
    final item = s.items.first;
    final outcome =
        await RecordFromOutsideUseCase(
          budgetRepository: world.getIt<BudgetRepository>(),
          expenseRepository: world.getIt<ExpenseRepository>(),
          safeToSpend: world.getIt<GetSafeToSpendUseCase>(),
          writer: world.getIt<RecordFromOutsideUseCase>().writer,
          clock: () => now,
        ).record(
          OutsideRequest(
            source: OutsideSource.widget,
            key: 'k1',
            title: item.purchase.title,
            amount: item.purchase.amount,
            categoryId: item.purchase.categoryId,
            day: s.day,
          ),
        );
    expect(outcome.status, OutsideStatus.saved);
  }

  test('an engine that is not the app refreshes the summaries on every '
      'refresh', () {
    // OutsideWorld builds the slim graph a background engine builds.
    expect(world.getIt.isRegistered<SummariesRefresh>(), isTrue);
    expect(outsideSinks().whereType<SummariesRefreshSink>(), hasLength(1));
  });

  test('iOS: a save from outside reaches the evening summary', () async {
    final sink = SummariesRefreshSink(summaries(service()));
    final s = await world.getIt<GetOutsideSnapshotUseCase>()(now: now);
    await sink.publish(s);
    final before = plugin.bodies[NotificationService.eveningSummaryId];
    expect(before, contains('300'));

    await recordFromOutside();
    await sink.publish(
      await world.getIt<GetOutsideSnapshotUseCase>()(now: now),
    );
    final after = plugin.bodies[NotificationService.eveningSummaryId];
    expect(after, isNot(before));
    expect(after, contains('420'));
  });

  test(
    'Android: a save from outside reaches the evening Kotlin draws',
    () async {
      final saved = <String, String>{};
      final prefs = world.getIt<SharedPreferences>();
      final today = TodayNotification(
        plugin: plugin,
        prefs: prefs,
        snapshot: () => world.getIt<GetOutsideSnapshotUseCase>()(now: now),
        ready: () async {},
        permitted: () async => true,
        ios: false,
        clock: () => now,
        android: AndroidTodayBridge(
          save: (key, json) async => saved[key] = json,
          poke: () async {},
          clock: () => now,
        ),
      );
      final sink = SummariesRefreshSink(summaries(service(today: today)));

      String evening() {
        final command =
            jsonDecode(saved[AndroidTodayBridge.scheduleKey]!) as Map;
        final entries = (command['entries'] as List).cast<Map>();
        return jsonEncode(
          entries.firstWhere(
            (e) => e['kind'] == AndroidTodaySpec.evening,
          )['spec'],
        );
      }

      await sink.publish(
        await world.getIt<GetOutsideSnapshotUseCase>()(now: now),
      );
      final before = evening();
      expect(before, contains('300'));

      await recordFromOutside();
      await sink.publish(
        await world.getIt<GetOutsideSnapshotUseCase>()(now: now),
      );
      final after = evening();
      expect(after, isNot(before));
      expect(after, contains('420'));
      // Nothing went through the plugin: Kotlin arms them.
      expect(plugin.bodies, isEmpty);
    },
  );
}
