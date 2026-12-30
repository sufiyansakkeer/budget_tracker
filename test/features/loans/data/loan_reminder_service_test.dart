import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/loans/data/services/loan_reminder_service.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/services/loan_reminders.dart';
import 'package:monivo/features/settings/domain/services/notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

import '../loans_harness.dart';

typedef _Sent = ({
  String? title,
  String? body,
  tz.TZDateTime at,
  String? payload,
});

/// The plugin as the platform behaves: one pending set, replaced by id.
class _FakePlugin extends Fake implements FlutterLocalNotificationsPlugin {
  final Map<int, _Sent> pending = {};
  final List<int> cancelled = [];

  @override
  T? resolvePlatformSpecificImplementation<
    T extends FlutterLocalNotificationsPlatform
  >() => null;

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
    pending[id] = (
      title: title,
      body: body,
      at: scheduledDate,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id, {String? tag}) async {
    cancelled.add(id);
    pending.remove(id);
  }

  @override
  Future<List<PendingNotificationRequest>>
  pendingNotificationRequests() async => [
    for (final MapEntry(key: id, value: s) in pending.entries)
      PendingNotificationRequest(id, s.title, s.body, s.payload),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LoansHarness h;
  late _FakePlugin plugin;
  late LoanReminderService service;

  setUp(() async {
    h = await LoansHarness.open();
    plugin = _FakePlugin();
    service = LoanReminderService(
      plugin: plugin,
      getLoans: h.getLoans,
      clock: () => h.now,
      debounce: Duration.zero,
    );
  });
  tearDown(() async {
    service.dispose();
    await h.close();
  });

  Future<void> make(
    String id, {
    LoanDirection direction = LoanDirection.lent,
    required DateTime due,
    bool reminder = true,
  }) => h.ok(
    h.manage.create(
      h.draft(
        id: id,
        direction: direction,
        date: DateTime(2026, 8, 1),
        due: due,
        reminder: reminder,
      ),
    ),
  );

  List<(String?, int, int)> sent() => [
    for (final s in [
      ...plugin.pending.values,
    ]..sort((a, b) => a.at.compareTo(b.at)))
      (s.title, s.at.day, s.at.hour),
  ];

  test('three for money lent, at nine, opening the loan', () async {
    await make('a', due: DateTime(2026, 8, 20));
    await service.rescheduleAll();
    expect(sent(), [
      ('Due back tomorrow: Rahul', 19, 9),
      ('Due back today: Rahul', 20, 9),
      ('One day late: Rahul', 21, 9),
    ]);
    expect({for (final s in plugin.pending.values) s.payload}, {'loan:a'});
    for (final s in plugin.pending.values) {
      expect('${s.title}${s.body}', isNot(contains('10,000')));
    }
  });

  test('money borrowed says pay back', () async {
    await make(
      'a',
      direction: LoanDirection.borrowed,
      due: DateTime(2026, 8, 20),
    );
    await service.rescheduleAll();
    expect(sent().first.$1, 'Pay back tomorrow: Rahul');
  });

  test('never one whose moment has passed', () async {
    // It is 15:00 on the 10th: the 9 o’clock ones of the 9th and 10th went.
    await make('a', due: DateTime(2026, 8, 10));
    await service.rescheduleAll();
    expect(sent(), [('One day late: Rahul', 11, 9)]);
  });

  test('repaid, cancelled, moved or switched off: they go', () async {
    await make('paid', due: DateTime(2026, 8, 20));
    await make('gone', due: DateTime(2026, 8, 20));
    await make('moved', due: DateTime(2026, 8, 20));
    await make('off', due: DateTime(2026, 8, 20), reminder: false);
    await service.rescheduleAll();
    expect(plugin.pending, hasLength(9));

    await h.pay(10000, loan: 'paid');
    await h.ok(h.manage.cancel('gone'));
    await h.ok(h.manage.changeDueDate('moved', DateTime(2026, 8, 25)));
    await service.rescheduleAll();
    expect([for (final s in sent()) s.$2], [24, 25, 26]);
  });

  test('leaves other notifications alone', () async {
    plugin.pending[80000001] = (
      title: 'Rent',
      body: null,
      at: tz.TZDateTime.utc(2026, 9),
      payload: 'bill:rent',
    );
    await service.rescheduleAll();
    expect(plugin.pending.keys, [80000001]);
    expect(plugin.cancelled, isEmpty);
  });

  test('follows a change to a loan', () async {
    service.start();
    await pumpEventQueue();
    await make('a', due: DateTime(2026, 8, 20));
    RefreshBuses.loans.notifyChanged();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await service.rescheduleAll();
    expect(plugin.pending, hasLength(3));
  });

  test('its ids are its own', () {
    final ids = {
      for (var i = 0; i < 500; i++)
        for (final kind in LoanReminderKind.values)
          LoanReminderService.notificationIdFor('loan-$i', kind),
    };
    expect(ids, hasLength(1500));
    expect(ids.every((id) => id >= 100000000 && id < 110000000), isTrue);
  });

  test('its payload names the loan', () {
    expect(NotificationService.loanIdFrom('loan:a'), 'a');
    expect(NotificationService.loanIdFrom('loan:'), isNull);
    expect(NotificationService.loanIdFrom('bill:a'), isNull);
    expect(NotificationService.loanIdFrom(null), isNull);
  });
}
