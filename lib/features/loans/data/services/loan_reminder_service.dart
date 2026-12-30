import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/dates/date_range_format.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../l10n/l10n.dart';
import '../../../settings/domain/services/notification_service.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loan_reminders.dart';
import '../../domain/usecases/get_loans_usecase.dart';

/// Schedules each loan's reminders ([LoanReminders]): the day before it is
/// due, on the day, and once the day after. No amounts: they would be stale
/// by then.
///
/// Reads only, so a reminder can never record a repayment.
///
/// Every loan write notifies [RefreshBuses.loans], and a new day notifies
/// [RefreshBuses.day]; once [start]ed the service listens to both and
/// schedules every loan again (bursts collapse into one run). Runs never
/// overlap. A failure is logged and never thrown to the caller.
///
/// The plugin is never initialized here: it keeps only the tap handler of
/// its latest `initialize` call, which [NotificationService] makes.
class LoanReminderService {
  static const String channelId = 'loan_reminders';

  /// Ids are this + three per loan, below 10,000,000 from it: clear of the
  /// daily notifications (1001–1999), bills (80,000,000–89,999,999) and Pay
  /// later (90,000,000–99,999,999).
  static const int notificationIdBase = 100000000;

  /// How long a burst of changes is collected before one run.
  static const Duration defaultDebounce = Duration(milliseconds: 500);

  final FlutterLocalNotificationsPlugin _plugin;
  final GetLoansUseCase _getLoans;
  final DateTime Function() _clock;
  final Duration _debounce;

  final List<StreamSubscription<void>> _subscriptions = [];
  Timer? _debounceTimer;
  bool _ready = false;

  /// The end of the last queued run; every run waits for it.
  Future<void> _tail = Future<void>.value();

  /// A run queued but not started yet; later calls share it.
  Future<void>? _queued;

  LoanReminderService({
    FlutterLocalNotificationsPlugin? plugin,
    required GetLoansUseCase getLoans,
    DateTime Function()? clock,
    Duration debounce = defaultDebounce,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _getLoans = getLoans,
       _clock = clock ?? DateTime.now,
       _debounce = debounce;

  /// The id of [loanId]'s [kind] reminder.
  static int notificationIdFor(String loanId, LoanReminderKind kind) {
    var hash = 0;
    for (var i = 0; i < loanId.length; i++) {
      hash = (hash * 31 + loanId.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return notificationIdBase +
        hash % (10000000 ~/ LoanReminders.max) * LoanReminders.max +
        kind.index;
  }

  /// "Due back tomorrow: Rahul Menon".
  static String titleFor(LoanLedger l, LoanReminderKind kind) {
    final t = L10n.current;
    final name = l.loan.person.name;
    final lent = l.loan.isLent;
    final due = AppDates.weekday(l.loan.dueDate!, now: l.today);
    return switch (kind) {
      LoanReminderKind.before when l.loan.reminderOffsetDays == 1 =>
        lent ? t.loanRemindBackTomorrow(name) : t.loanRemindPayTomorrow(name),
      // A backup can hold another offset than the form offers.
      LoanReminderKind.before =>
        '${lent ? t.loanDueBack(due) : t.loanPayBackBy(due)}: $name',
      LoanReminderKind.onTheDay =>
        lent ? t.loanRemindBackToday(name) : t.loanRemindPayToday(name),
      LoanReminderKind.late => t.loanRemindLate(name),
    };
  }

  /// Listens for loan and day changes, and queues a run now. Calling it
  /// again does nothing.
  void start() {
    if (_subscriptions.isNotEmpty) return;
    for (final bus in [RefreshBuses.loans, RefreshBuses.day]) {
      _subscriptions.add(bus.changes.listen((_) => _queueRun()));
    }
    _queueRun();
  }

  /// Stops listening. Queued work still finishes.
  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  void _queueRun() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () {
      _debounceTimer = null;
      unawaited(rescheduleAll());
    });
  }

  /// Schedules every reminder still ahead and cancels the ones no loan has
  /// any more. Calls made while one is waiting to start share it.
  Future<void> rescheduleAll() {
    final queued = _queued;
    if (queued != null) return queued;
    late final Future<void> run;
    run = _tail
        .then((_) {
          if (identical(_queued, run)) _queued = null;
          return _run();
        })
        .catchError((Object e, StackTrace s) {
          _log('Failed to schedule loan reminders: $e', error: e, stack: s);
        });
    _queued = _tail = run;
    return run;
  }

  Future<void> _run() async {
    await _ensureReady();
    final now = _clock();
    // Throws when they can't be read: what is scheduled stays, and the next
    // change tries again.
    final loans = await _getLoans(referenceDate: now);
    final pending = await _pending();
    final wanted = <int>{};
    for (final l in loans) {
      for (final r in LoanReminders.of(l)) {
        if (!r.at.isAfter(now)) continue;
        final id = notificationIdFor(l.loan.id, r.kind);
        wanted.add(id);
        await _schedule(l, id, r.at, r.kind);
      }
    }
    // Only ones still waiting: cancelling by id also takes one already
    // shown out of the notification shade.
    for (final id in pending) {
      if (!wanted.contains(id)) await _cancel(id);
    }
  }

  Future<void> _schedule(
    LoanLedger l,
    int id,
    DateTime at,
    LoanReminderKind kind,
  ) async {
    final t = L10n.current;
    try {
      // Same id: replaces the earlier one.
      await _plugin.zonedSchedule(
        id,
        titleFor(l, kind),
        l.loan.isLent ? t.loanRemindBodyLent : t.loanRemindBodyBorrowed,
        tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour),
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            t.loanReminderChannelName,
            channelDescription: t.loanReminderChannelDescription,
            icon: NotificationService.notificationIcon,
            color: NotificationService.notificationColor,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: NotificationService.loanPayload(l.loan.id),
      );
    } catch (e) {
      _log('Could not schedule a reminder for loan ${l.loan.id}: $e');
    }
  }

  /// Ids of the loan reminders still waiting to fire; none when the
  /// platform can't say.
  Future<List<int>> _pending() async {
    try {
      return [
        for (final r in await _plugin.pendingNotificationRequests())
          if (NotificationService.loanIdFrom(r.payload) != null) r.id,
      ];
    } catch (e) {
      _log('Could not read pending reminders: $e');
      return const [];
    }
  }

  Future<void> _cancel(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      _log('Could not cancel reminder $id: $e');
    }
  }

  /// The time zone and the Android channel. Never the plugin itself (see
  /// the class comment).
  Future<void> _ensureReady() async {
    if (_ready) return;
    await NotificationService.configureLocalTimeZone();
    try {
      final t = L10n.current;
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            AndroidNotificationChannel(
              channelId,
              t.loanReminderChannelName,
              description: t.loanReminderChannelDescription,
              importance: Importance.high,
            ),
          );
    } catch (e) {
      _log('Could not create the reminder channel: $e');
    }
    _ready = true;
  }

  static void _log(String message, {Object? error, StackTrace? stack}) =>
      developer.log(
        message,
        name: 'LoanReminders',
        error: error,
        stackTrace: stack,
      );
}
