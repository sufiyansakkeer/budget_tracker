import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../features/budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../entities/app_settings.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../budget/domain/services/budget_names.dart';
import '../../../budget/domain/services/next_period_dates.dart';
import '../../../dashboard/domain/entities/budget_daily_limit_entity.dart';
import '../../../dashboard/domain/services/period_ending.dart';
import '../../../dashboard/domain/usecases/get_spending_targets_usecase.dart';
import '../usecases/get_today_safe_spending_usecase.dart';
// outside: P6
import '../../../outside/domain/outside_snapshot.dart';
import '../../../outside/notification/today_actions.dart';
import '../../../outside/notification/today_notification.dart';
import '../../../outside/notification/today_post.dart';
// outside: P7
import '../../../outside/notification/android_today.dart';
// l10n
import '../../../../l10n/l10n.dart';
import '../../../outside/outside_strings.dart';

/// Manages local notification scheduling for reminders, summaries and alerts.
///
/// Uses [flutter_local_notifications] with timezone-aware daily scheduling.
/// Notification bodies are budget-aware and use the centralized currency formatter.
class NotificationService {
  /// The strings in the app's language (lib/l10n/). Where no screen keeps
  /// it (a background engine, the app before its first frame) the
  /// schedule reads the stored language first ([OutsideStrings.prepare]).
  static AppLocalizations get _t => L10n.current;

  static const MethodChannel _recoveryChannel = MethodChannel(
    'monivo/notifications',
  );
  static const int morningReminderId = 1001;
  static const int eveningSummaryId = 1002;

  /// How many mornings ahead the Today's Safe Spending reminder is
  /// scheduled. Each one is a separate notification carrying the figure for
  /// its own day; a repeating notification would repeat one day's figure
  /// every morning. Every expense, budget or bill change (and every app
  /// start) reschedules them, so they always reflect what has been recorded.
  /// If the app is not used for this long, the reminders stop instead of
  /// showing a stale amount.
  static const int morningReminderDays = 7;

  /// Notification id of the morning reminder [dayOffset] mornings after the
  /// next one (0 = the next one, which keeps [morningReminderId]).
  static int morningReminderIdFor(int dayOffset) =>
      dayOffset == 0 ? morningReminderId : 1100 + dayOffset;

  /// The today post's fixed id on iOS (outside: P6): once an action is
  /// used, the morning is removed and every re-post comes under this id.
  /// Free: mornings use 1001 and 1101–1106, evenings 1002 and 1201–1206,
  /// the test 1999, bills 80,000,000+, Pay later 90,000,000+.
  static const int todayNotificationId = 1300;
  static const int testNotificationId = 1999;

  static const String channelId = 'budget_reminders';
  static String get channelName => _t.notifyChannelName;

  /// Android small-icon resource (android/app/src/main/res/drawable/).
  /// Must be a monochrome, transparent-background drawable.
  static const String notificationIcon = '@drawable/ic_notification';

  /// Brand accent used by Android to tint the small icon in the shade.
  static const Color notificationColor = Color(0xFF0D2477);

  static String get channelDescription => _t.notifyChannelDescription;

  /// Payload of a Pay later reminder: this prefix, then the tab id.
  static const String payLaterPayloadPrefix = 'pay_later:';

  /// Payload of a loan reminder: this prefix, then the loan id.
  static const String loanPayloadPrefix = 'loan:';

  /// A loan reminder's payload: a tap opens that loan.
  static String loanPayload(String loanId) => '$loanPayloadPrefix$loanId';

  /// The loan a reminder [payload] is for; null for any other notification.
  static String? loanIdFrom(String? payload) {
    if (payload == null || !payload.startsWith(loanPayloadPrefix)) return null;
    final loanId = payload.substring(loanPayloadPrefix.length);
    return loanId.isEmpty ? null : loanId;
  }

  /// Payload of the morning notification: a tap opens Today.
  static const String morningPayload = 'morning';

  /// Payload of a bill reminder: this prefix, then the bill id.
  static const String billPayloadPrefix = 'bill:';

  /// A bill reminder's payload: a tap opens that bill.
  static String billPayload(String billId) => '$billPayloadPrefix$billId';

  /// The bill a reminder [payload] is for; null for any other notification.
  static String? billIdFrom(String? payload) {
    if (payload == null || !payload.startsWith(billPayloadPrefix)) return null;
    final billId = payload.substring(billPayloadPrefix.length);
    return billId.isEmpty ? null : billId;
  }

  /// The id of a bill reminder's Mark paid action (Android), which opens
  /// the bill with its pay sheet.
  static const String markPaidActionId = 'mark_paid';

  /// Whether a notification [id] is one of the morning notifications
  /// ([morningReminderIdFor]).
  static bool isMorningId(int id) =>
      id == morningReminderId || (id > 1100 && id < 1100 + morningReminderDays);

  /// The tab a Pay later reminder [payload] is for; null for any other
  /// notification.
  static String? payLaterTabIdFrom(String? payload) {
    if (payload == null || !payload.startsWith(payLaterPayloadPrefix)) {
      return null;
    }
    final tabId = payload.substring(payLaterPayloadPrefix.length);
    return tabId.isEmpty ? null : tabId;
  }

  // Status-bar icons are alpha-masked by Android, so the launcher PNG would
  // render as a solid square. Use the dedicated monochrome vector instead.
  static const InitializationSettings _initializationSettings =
      InitializationSettings(
        android: AndroidInitializationSettings(notificationIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

  final FlutterLocalNotificationsPlugin _plugin;
  final GetSpendingTargetsUseCase spendingTargetsUseCase;

  /// Puts back the bill reminders [scheduleAll] clears. The plugin can only
  /// clear every pending notification at once (per-id cancel also removes
  /// one already shown), and bill reminders share it, so without this every
  /// re-schedule (after any expense, budget or bill change) silently drops
  /// them.
  final Future<void> Function()? rescheduleBillReminders;

  /// Puts back the Pay later reminders [scheduleAll] clears, for the same
  /// reason as [rescheduleBillReminders].
  final Future<void> Function() rescheduleTabReminders;

  /// Opens a tab's screen when its reminder is tapped, also when the tap
  /// launched the app.
  final void Function(String tabId) onPayLaterTap;

  /// Puts back the loan reminders [scheduleAll] clears, for the same reason
  /// as [rescheduleBillReminders].
  final Future<void> Function()? rescheduleLoanReminders;

  /// Opens a loan's page when its reminder is tapped.
  final void Function(String loanId)? onLoanTap;

  /// Opens the evening review when the evening summary is tapped.
  final VoidCallback? onEveningReviewTap;

  /// Opens the bill a reminder is about when it (or its Mark paid) is
  /// tapped.
  final void Function(BillReminderTap tap)? onBillTap;

  /// Opens Today when the morning notification is tapped, unless something
  /// is open.
  final VoidCallback? onMorningTap;

  /// The today post (outside: P6): the mornings' Record again and typed
  /// reply, and the re-post after a save. Resolved on use; null leaves the
  /// mornings plain.
  final TodayNotification? Function()? today;

  /// Opens the app where a today post's action points (Quick add, the
  /// converter); Today when null.
  final void Function(TodayOpen open)? onTodayOpen;

  /// Source of "now" for scheduling. Tests inject a fixed clock.
  final DateTime Function() _clock;
  bool _initialized = false;
  bool _launchTapChecked = false;
  static bool _timeZonesConfigured = false;

  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    required this.spendingTargetsUseCase,
    this.rescheduleBillReminders,
    required this.rescheduleTabReminders,
    required this.onPayLaterTap,
    this.rescheduleLoanReminders,
    this.onLoanTap,
    this.onEveningReviewTap,
    this.onBillTap,
    this.onMorningTap,
    this.today,
    this.onTodayOpen,
    DateTime Function()? clock,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _clock = clock ?? DateTime.now;

  /// Initializes the plugin, timezone database, and Android notification channel.
  Future<bool> initialize() async {
    if (_initialized) return true;

    debugPrint('[Notifications] Initializing');

    await configureLocalTimeZone();

    debugPrint('[Notifications] Timezone initialized');
    final ok = await _plugin.initialize(
      _initializationSettings,
      onDidReceiveNotificationResponse: handleNotificationResponse,
      // A today post's actions (Record again, Undo, the typed reply) run
      // with the app in the background or closed.
      onDidReceiveBackgroundNotificationResponse: notificationBackgroundHandler,
    );
    // Whatever initialize answered: iOS answers false when no permission is
    // requested (never, here), and the launch tap is there all the same.
    if (!_launchTapChecked) {
      _launchTapChecked = true;
      await _routeLaunchTap();
    }
    if (ok != true) {
      return false;
    }

    await _createAndroidNotificationChannel();
    _initialized = true;
    debugPrint('[Notifications] Plugin initialized');
    return true;
  }

  /// A tap on a notification while the app was not running launches it
  /// without calling the tap handler; the plugin keeps it as launch details.
  /// Read once, right after the first initialize call.
  Future<void> _routeLaunchTap() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return;
      final response = details.notificationResponse;
      if (response != null) handleNotificationResponse(response);
    } catch (e) {
      // The app opens on its usual screen.
      debugPrint('[Notification] Could not read the launch notification: $e');
    }
  }

  /// Requests native notification permission on Android 13+ and iOS.
  Future<bool> requestPermission() async {
    try {
      await initialize();

      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? false;
      }

      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      return true;
    } catch (e, st) {
      debugPrint('[NotificationService] Error requesting permission: $e\n$st');
      return false;
    }
  }

  /// Whether the system lets Monivo post notifications, without asking.
  /// False also when permission was never asked for (Android 13+, iOS).
  Future<bool> areNotificationsEnabled() async {
    await initialize();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final settings = await ios.checkPermissions();
      return settings?.isEnabled ?? false;
    }

    return true;
  }

  /// Schedules all daily notifications based on [settings].
  ///
  /// The morning notification is scheduled once per day for the next
  /// [morningReminderDays] mornings, each body calculated for the day it
  /// fires using [GetTodaySafeSpendingUseCase].
  ///
  /// Clearing the pending schedule also clears bill, Pay later and loan
  /// reminders, which are opted into one by one (not by these settings), so
  /// they are put back through [rescheduleBillReminders],
  /// [rescheduleTabReminders] and [rescheduleLoanReminders] straight away.
  Future<void> scheduleAll(AppSettings settings) async {
    await initialize();
    await cancelAllPending();
    await _restoreBillReminders();
    await _restoreTabReminders();
    await _restoreLoanReminders();
    await _afterTodayReschedule();
    await _scheduleSummaries(settings);
  }

  /// Rebuilds the scheduled mornings and evening summaries with the
  /// figures as they are now, clearing nothing else (bill and Pay later
  /// reminders stay). For an engine that saved alone (a widget button, a
  /// notification row, a shortcut, a tile): the app's re-schedule never
  /// sees that save. Each one replaces the pending one under its id; on
  /// Android Kotlin replaces the whole set. No plugin initialize: that is
  /// the app's (its tap handler, the launch tap).
  Future<void> refreshSummaries(AppSettings settings) async {
    await configureLocalTimeZone();
    await _scheduleSummaries(settings);
  }

  /// The mornings and evening summaries of [settings].
  Future<void> _scheduleSummaries(AppSettings settings) async {
    // outside: P7 – on Android the mornings and evenings are collected and
    // handed to Kotlin as one set, which replaces the last one (empty when
    // they're off). cancelAllPending never touches those alarms.
    final native = _nativeToday();
    _nativeEntries = native == null ? null : <AndroidTodayEntry>[];
    try {
      // end outside: P7
      // l10n: the words in the app's language, also with no screen.
      await OutsideStrings.prepare();
      final notifSettings = settings.notifications;
      if (!notifSettings.notificationsEnabled) return;

      if (notifSettings.morningReminderEnabled) {
        await _scheduleMorningReminders(
          hour: notifSettings.morningReminderTime.hour,
          minute: notifSettings.morningReminderTime.minute,
        );
      }

      if (notifSettings.eveningSummaryEnabled) {
        await _scheduleEveningSummaries(
          hour: notifSettings.eveningSummaryTime.hour,
          minute: notifSettings.eveningSummaryTime.minute,
        );
      }
      // outside: P7
    } finally {
      final entries = _nativeEntries;
      _nativeEntries = null;
      if (native != null && entries != null) {
        await native.scheduleNative(entries);
      }
    }
    // end outside: P7
  }

  // outside: P7
  /// The mornings and evenings of the reschedule running now, when Kotlin
  /// draws them (Android); null: the plugin schedules them.
  List<AndroidTodayEntry>? _nativeEntries;

  /// The today post when it draws natively (Android with the outside
  /// graph); null otherwise.
  TodayNotification? _nativeToday() {
    final t = today?.call();
    return t != null && t.drawsNatively ? t : null;
  }
  // end outside: P7

  /// Payload of the evening summary: a tap opens the evening review.
  static const String eveningPayload = 'evening_summary';

  /// Notification id of the evening summary [dayOffset] evenings after the
  /// next one (0 = the next one, which keeps [eveningSummaryId]).
  static int eveningSummaryIdFor(int dayOffset) =>
      dayOffset == 0 ? eveningSummaryId : 1200 + dayOffset;

  /// The evening title when there is no single result to lead with.
  static String get eveningDefaultTitle => _t.notifyEveningTitle;

  /// The evening text when the amounts could not be worked out.
  static String get eveningUnavailableBody => _t.notifyEveningUnavailable;

  /// Said after an amount worked out without bills (they couldn't be
  /// read), as Home says it: the amount may be higher than is safe.
  static String get billsUnavailableNote => _t.notifyBillsUnavailable;

  /// The evening summary's title: the day's result itself for one budget
  /// ("₹568.18 left today", "₹131.82 over today"), the general title
  /// otherwise.
  static String eveningTitle(List<BudgetDailyLimitEntity> limits) {
    if (limits.length != 1) return eveningDefaultTitle;
    final bl = limits.single;
    if (bl.exceededToday > 0) {
      return _t.outsideOverToday(
        CurrencyFormatter.format(bl.exceededToday, code: bl.currency),
      );
    }
    if (_nothingFree(bl)) return eveningDefaultTitle;
    return _t.outsideLeftToday(
      CurrencyFormatter.formatFloored(bl.remainingToday, code: bl.currency),
    );
  }

  /// The evening summary's text: the day's result for each budget running
  /// that day (never combined), as recorded when it was scheduled. Every
  /// expense, budget or bill change reschedules it, so it carries what was
  /// recorded by then.
  ///
  /// One budget: what was spent of today's amount and tomorrow's amount if
  /// nothing more is spent. Several: one line per budget.
  static String eveningBody(List<BudgetDailyLimitEntity> limits) {
    if (limits.isEmpty) return _t.notifyNoBudgetToday;
    if (limits.length == 1) {
      final bl = limits.single;
      if (bl.exceededToday <= 0 && _nothingFree(bl)) {
        return _nothingFreeSentence(bl);
      }
      final out = StringBuffer(
        bl.spentToday > 0
            ? _t.notifyEveningSpent(
                bl.budgetName,
                CurrencyFormatter.format(bl.spentToday, code: bl.currency),
                CurrencyFormatter.formatFloored(
                  bl.dailyLimit,
                  code: bl.currency,
                ),
              )
            : _t.notifyEveningNothing(bl.budgetName),
      );
      final tomorrow = bl.safeToSpend?.tomorrowIfNoMoreSpending;
      if (tomorrow != null) {
        out.write(
          ' ${_t.notifyTomorrowAbout(CurrencyFormatter.formatFloored(tomorrow, code: bl.currency))}',
        );
      }
      // The period's last day: when it ends (the spec's period end).
      final e = bl.safeToSpend;
      if (e != null && e.remainingDays == 1) {
        out.write(' ${_t.notifyEndsAtMidnight(bl.budgetName)}');
      }
      if (_billsUnavailable(bl)) out.write(' $billsUnavailableNote');
      return out.toString();
    }
    return limits
        .map((bl) {
          final result = bl.exceededToday > 0
              ? _t.outsideOverToday(
                  CurrencyFormatter.format(bl.exceededToday, code: bl.currency),
                )
              : _nothingFree(bl)
              ? _nothingFreeShort(bl)
              : _t.outsideLeftToday(
                  CurrencyFormatter.formatFloored(
                    bl.remainingToday,
                    code: bl.currency,
                  ),
                );
          return _budgetLine(
            bl.budgetName,
            result,
            high: _billsUnavailable(bl),
          );
        })
        .join('\n');
  }

  /// Whether [bl]'s amount was worked out without its bills.
  static bool _billsUnavailable(BudgetDailyLimitEntity bl) =>
      bl.safeToSpend?.commitmentsAvailable == false;

  /// The morning text when the amounts could not be worked out: the same
  /// neutral line the home-screen widget shows, not "no budget".
  static String get morningUnavailableBody => _t.outsideOpenToSee;

  /// "December: ₹867" — one budget's line; "(may be high)" after it when
  /// [high].
  static String _budgetLine(String name, String value, {bool high = false}) =>
      high
      ? _t.notifyBudgetLineMayBeHigh(name, value)
      : _t.notifyBudgetLine(name, value);

  /// The morning notification text for the budgets running today, one line
  /// per budget (never combined).
  ///
  /// The amount is Today's Safe Spending floored to the shown digits, so it
  /// never reads higher than what is safe. When nothing is free to spend,
  /// the text says why (over budget, or bills and money set aside exceed
  /// what's left) instead of "you can safely spend ₹0".
  ///
  /// With one budget and money free, the amount is the title
  /// ([morningTitle]) and the body names the budget and how its target moved
  /// since [yesterday] (blueprint).
  static String morningBody(
    List<BudgetDailyLimitEntity> limits, {
    List<BudgetDailyLimitEntity>? yesterday,
  }) {
    if (limits.isEmpty) return _t.notifyNoBudgetBody;
    if (limits.length == 1) {
      final bl = limits.first;
      if (_nothingFree(bl)) return _nothingFreeSentence(bl);
      BudgetDailyLimitEntity? before;
      for (final y in yesterday ?? const <BudgetDailyLimitEntity>[]) {
        if (y.budgetId == bl.budgetId) before = y;
      }
      final note = _billsUnavailable(bl) ? ' $billsUnavailableNote' : '';
      if (before == null) return '${_t.outsideSentenceEnd(bl.budgetName)}$note';
      double shown(double v) =>
          CurrencyFormatter.floorForDisplay(v, code: bl.currency).amount;
      final now = shown(bl.dailyLimit);
      final then = shown(before.dailyLimit);
      if (now == then) return '${_t.notifyMorningSame(bl.budgetName)}$note';
      final was = CurrencyFormatter.formatFloored(
        before.dailyLimit,
        code: bl.currency,
      );
      return '${now < then ? _t.notifyMorningDown(bl.budgetName, was) : _t.notifyMorningUp(bl.budgetName, was)}'
          '$note';
    }
    // Multiple budgets — one line per budget, never combined.
    final lines = limits
        .map(
          (bl) => _budgetLine(
            bl.budgetName,
            _nothingFree(bl)
                ? _nothingFreeShort(bl)
                : CurrencyFormatter.formatFloored(
                    bl.dailyLimit,
                    code: bl.currency,
                  ),
            high: !_nothingFree(bl) && _billsUnavailable(bl),
          ),
        )
        .join('\n');
    return '${_t.notifyPerBudget}\n\n$lines';
  }

  /// The budgets in [yesterday] (the limits of the day before [day]) whose
  /// period ended that day, so [day] is the morning after: their ended
  /// notice replaces the morning reminder (the spec's period end). Not one
  /// whose own next period already runs [today]: a budget in its currency
  /// that started on [day] with the next period's name or, failing that,
  /// its end date. Each budget that started stands for one ended budget at
  /// most, so another budget starting that day hides nothing.
  static List<BudgetDailyLimitEntity> endedBefore(
    DateTime day,
    List<BudgetDailyLimitEntity>? yesterday,
    List<BudgetDailyLimitEntity>? today,
  ) {
    final d = day.dateOnly;
    final ended = [
      for (final bl in yesterday ?? const <BudgetDailyLimitEntity>[])
        if (bl.safeToSpend case final e?
            when e.endDate.dateOnly.addDays(1) == d)
          (bl, e, NextPeriodDates.afterPeriod(e.startDate, e.endDate)),
    ];
    final started = [
      for (final bl in today ?? const <BudgetDailyLimitEntity>[])
        if (bl.safeToSpend case final e? when e.startDate.dateOnly == d) e,
    ];
    final running = <BudgetDailyLimitEntity>{};
    void claim(
      bool Function(
        SafeToSpendEntity next,
        SafeToSpendEntity ended,
        ({DateTime start, DateTime end}) dates,
      )
      matches,
    ) {
      for (final (bl, e, dates) in ended) {
        if (running.contains(bl)) continue;
        final i = started.indexWhere(
          (n) => n.currency == e.currency && matches(n, e, dates),
        );
        if (i < 0) continue;
        started.removeAt(i);
        running.add(bl);
      }
    }

    // Its next name first ("November" → "December"), then its dates.
    claim(
      (n, e, dates) =>
          n.budgetName ==
          BudgetNames.nextName(
            e.budgetName,
            e.startDate,
            e.endDate,
            dates.start,
            dates.end,
          ),
    );
    claim((n, _, dates) => n.endDate.dateOnly == dates.end);
    return [
      for (final (bl, _, _) in ended)
        if (!running.contains(bl)) bl,
    ];
  }

  /// The ended notice's title: "November ended: savings goal met",
  /// "November ended ₹640 over", "November ended ₹3,240 under"; several
  /// ended: their names.
  static String endedTitle(List<BudgetDailyLimitEntity> ended) {
    if (ended.length != 1) {
      return _t.notifyEndedSeveral(
        ended.map((b) => b.budgetName).join(_t.notifyAnd),
      );
    }
    final bl = ended.single;
    final r = PeriodEnding(bl.safeToSpend!);
    final amount = CurrencyFormatter.format(r.verdictAmount, code: bl.currency);
    final name = bl.budgetName;
    return switch (r.verdict) {
      EndingVerdict.savingsMet => _t.notifyEndedSavingsMet(name),
      EndingVerdict.savingsShort => _t.notifyEndedSavingsShort(name, amount),
      EndingVerdict.under => _t.notifyEndedUnder(name, amount),
      EndingVerdict.left => _t.notifyEndedLeft(name, amount),
      EndingVerdict.short => _t.notifyEndedShort(name, amount),
      EndingVerdict.over => _t.notifyEndedOver(name, amount),
    };
  }

  /// The ended notice's text: the next period is ready ("December is ready
  /// to start. One tap on Today."), then the line of each budget still
  /// running [today], as the morning reminder says them.
  static String endedBody(
    List<BudgetDailyLimitEntity> ended,
    List<BudgetDailyLimitEntity>? today,
  ) {
    final out = StringBuffer();
    for (final bl in ended) {
      final e = bl.safeToSpend!;
      final dates = NextPeriodDates.afterPeriod(e.startDate, e.endDate);
      final next = BudgetNames.nextName(
        e.budgetName,
        e.startDate,
        e.endDate,
        dates.start,
        dates.end,
      );
      if (out.isNotEmpty) out.write(' ');
      out.write(_t.notifyReadyToStart(next));
    }
    out.write(' ${_t.notifyOneTapOnToday}');
    final running = today ?? const <BudgetDailyLimitEntity>[];
    if (running.isNotEmpty) {
      out.write('\n\n');
      out.write(
        running
            .map(
              (bl) => _budgetLine(
                bl.budgetName,
                _nothingFree(bl)
                    ? _nothingFreeShort(bl)
                    : CurrencyFormatter.formatFloored(
                        bl.dailyLimit,
                        code: bl.currency,
                      ),
              ),
            )
            .join('\n'),
      );
    }
    return out.toString();
  }

  /// The morning notification's title: the amount itself for one budget
  /// with money free ("Today you can spend ₹867.62", blueprint), so the
  /// number arrives before the app is opened; the general title otherwise.
  static String morningTitle(List<BudgetDailyLimitEntity> limits) {
    if (limits.length != 1 || _nothingFree(limits.single)) {
      return _t.outsideSafeSpendingTitle;
    }
    final bl = limits.single;
    return _t.notifyMorningTitle(
      CurrencyFormatter.formatFloored(bl.dailyLimit, code: bl.currency),
    );
  }

  /// Whether the daily amount shows as zero.
  static bool _nothingFree(BudgetDailyLimitEntity bl) =>
      CurrencyFormatter.floorForDisplay(
        bl.dailyLimit,
        code: bl.currency,
      ).amount <=
      0;

  static String _nothingFreeSentence(BudgetDailyLimitEntity bl) {
    final entity = bl.safeToSpend;
    String amount(double value) =>
        CurrencyFormatter.format(value, code: bl.currency);
    switch (entity?.status) {
      case SafeToSpendStatus.overBudget:
        return _t.notifyOverBudget(
          bl.budgetName,
          amount(entity!.balanceAmount),
        );
      case SafeToSpendStatus.overcommitted
          when entity!.balanceReading == BalanceReading.short:
        return _t.notifyLoansShort(bl.budgetName, amount(entity.shortfall));
      case SafeToSpendStatus.overcommitted:
        return _t.notifyOvercommitted(bl.budgetName, amount(entity!.shortfall));
      default:
        if (entity != null && entity.totalDeductions > 0) {
          return _t.notifyNothingFreeAfter(bl.budgetName);
        }
        return _t.notifyNothingFree(bl.budgetName);
    }
  }

  static String _nothingFreeShort(BudgetDailyLimitEntity bl) {
    final entity = bl.safeToSpend;
    String amount(double value) =>
        CurrencyFormatter.format(value, code: bl.currency);
    return switch (entity?.status) {
      SafeToSpendStatus.overBudget => _t.notifyOverBudgetShort(
        amount(entity!.balanceAmount),
      ),
      SafeToSpendStatus.overcommitted => _t.notifyShortBy(
        amount(entity!.shortfall),
      ),
      _ => _t.notifyNothingFreeShort,
    };
  }

  /// Schedules a one-off test notification one minute from now.
  ///
  /// Intended for development verification of permission, channel, and delivery.
  /// Uses the same per-budget calculation as the morning notification.
  Future<void> scheduleTestNotification() async {
    await initialize();

    final perBudget = await _getPerBudgetSafeSpending();

    final body = perBudget == null
        ? morningUnavailableBody
        : morningBody(perBudget.budgetLimits);

    debugPrint('[Notification] Test notification body: $body');

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      icon: notificationIcon,
      color: notificationColor,
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final scheduledDate = tz.TZDateTime.now(
      tz.local,
    ).add(const Duration(minutes: 1));

    await _plugin.zonedSchedule(
      testNotificationId,
      _t.outsideSafeSpendingTitle,
      CurrencyFormatter.forSystemText(body),
      scheduledDate,
      platformDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> _restoreBillReminders() async {
    final reschedule = rescheduleBillReminders;
    if (reschedule == null) return;
    try {
      await reschedule();
    } catch (e) {
      // The daily notifications still get scheduled.
      debugPrint('[Notification] Could not restore bill reminders: $e');
    }
  }

  /// Puts back the today post's pending end of its Undo window (iOS),
  /// which [cancelAllPending] clears, and removes yesterday's.
  Future<void> _afterTodayReschedule() async {
    try {
      await today?.call()?.afterReschedule();
    } catch (e) {
      debugPrint('[Notification] Could not restore the today post: $e');
    }
  }

  /// Re-posts the today notification for [snapshot] when one is showing
  /// (outside: P6); with [result], always, saying it first.
  Future<bool> repostToday(OutsideSnapshot snapshot, {TodayResult? result}) =>
      today?.call()?.repost(snapshot, result: result, force: result != null) ??
      Future<bool>.value(false);

  Future<void> _restoreTabReminders() async {
    try {
      await rescheduleTabReminders();
    } catch (e) {
      // The daily notifications still get scheduled.
      debugPrint('[Notification] Could not restore pay later reminders: $e');
    }
  }

  Future<void> _restoreLoanReminders() async {
    try {
      await rescheduleLoanReminders?.call();
    } catch (e) {
      debugPrint('[Notification] Could not restore loan reminders: $e');
    }
  }

  /// Cancels scheduled notifications without touching already displayed ones.
  Future<void> cancelAllPending() async {
    await _cancelWithRecovery(() => _plugin.cancelAllPendingNotifications());
  }

  /// Whether the plugin is ready for scheduling.
  bool get isInitialized => _initialized;

  /// Schedules the Today's Safe Spending reminder for each of the next
  /// [morningReminderDays] mornings at [hour]:[minute], each body calculated
  /// for the day it fires. A reminder scheduled in the evening is for
  /// tomorrow, so it carries tomorrow's amount (today's spending already
  /// counted, one day fewer to spread it over), not today's.
  Future<void> _scheduleMorningReminders({
    required int hour,
    required int minute,
  }) async {
    final first = _nextInstanceOf(hour, minute);
    // The morning before the first, for "down from ₹1,016 yesterday".
    var previous = (await _getPerBudgetSafeSpending(
      referenceDate: DateTime(first.year, first.month, first.day - 1),
    ))?.budgetLimits;
    // outside: P6 – each morning leads with Record again and the typed
    // reply.
    final todayPost = today?.call();
    final OutsideSnapshot? snapshot = todayPost == null
        ? null
        : await _readSnapshot(todayPost);
    for (var i = 0; i < morningReminderDays; i++) {
      // Calendar arithmetic, so a daylight-saving change keeps the time.
      final day = DateTime(first.year, first.month, first.day + i);
      final perBudget = await _getPerBudgetSafeSpending(referenceDate: day);
      final limits = perBudget?.budgetLimits;
      // The morning after a period's last day: its ended notice takes the
      // morning reminder's place, with the lines of what still runs.
      final ended = endedBefore(day, previous, limits);
      final body = ended.isNotEmpty
          ? endedBody(ended, limits)
          : limits == null
          ? morningUnavailableBody
          : morningBody(limits, yesterday: previous);
      final title = ended.isNotEmpty
          ? endedTitle(ended)
          : limits == null
          ? _t.outsideSafeSpendingTitle
          : morningTitle(limits);
      previous = limits;

      debugPrint('[Notification] Morning notification for $day: $body');

      final at = tz.TZDateTime(
        tz.local,
        day.year,
        day.month,
        day.day,
        hour,
        minute,
      );
      final post = todayPost == null || snapshot == null
          ? null
          : todayPost.morning(
              title: title,
              body: body,
              day: day,
              snapshot: snapshot,
              currency:
                  snapshot.today?.currency ??
                  limits?.firstOrNull?.currency ??
                  '',
              // An expense needs a running budget; the ended notice and
              // "no budget" offer nothing.
              running: ended.isEmpty && (limits?.isNotEmpty ?? false),
            );
      // outside: P7 – Android: Kotlin draws it (rows, public version) and
      // arms its alarm.
      final nativeEntries = _nativeEntries;
      if (nativeEntries != null) {
        nativeEntries.add(
          AndroidTodayEntry.morning(
            at,
            post != null && snapshot != null && todayPost != null
                ? todayPost.nativeMorning(post, snapshot)
                : AndroidTodaySpec.plain(
                    title: title,
                    body: body,
                    day: day,
                    tap: morningPayload,
                  ),
          ),
        );
        continue;
      }
      // end outside: P7
      await _schedule(
        id: morningReminderIdFor(i),
        title: title,
        body: body,
        at: at,
        payload: post?.payload.encode() ?? morningPayload,
        today: post,
      );
    }
    if (todayPost != null) {
      try {
        await todayPost.commitMornings();
      } catch (e) {
        debugPrint('[Notification] Could not register the mornings: $e');
      }
    }
  }

  /// The outside snapshot for the mornings' Record again; null when it
  /// can't be read (the mornings then go plain).
  Future<OutsideSnapshot?> _readSnapshot(TodayNotification todayPost) async {
    try {
      return await todayPost.snapshot();
    } catch (e) {
      debugPrint('[Notification] Could not read Record again: $e');
      return null;
    }
  }

  /// Schedules the evening summary for each of the next
  /// [morningReminderDays] evenings at [hour]:[minute], each carrying its
  /// own day's result: what has been recorded for that day so far (nothing
  /// yet for a day still ahead, which is what it will say unless something
  /// is recorded, and recording anything reschedules it).
  Future<void> _scheduleEveningSummaries({
    required int hour,
    required int minute,
  }) async {
    final first = _nextInstanceOf(hour, minute);
    // outside: P7 – Android: whether App lock is on, for the typed reply
    // (unknown counts as on: Add expense then opens Monivo's lock).
    final nativeToday = _nativeEntries == null ? null : _nativeToday();
    final eveningLocked = nativeToday == null
        ? true
        : (await _readSnapshot(nativeToday))?.locked ?? true;
    // end outside: P7
    for (var i = 0; i < morningReminderDays; i++) {
      // Calendar arithmetic, so a daylight-saving change keeps the time.
      final day = DateTime(first.year, first.month, first.day + i);
      final limits = (await _getPerBudgetSafeSpending(
        referenceDate: day,
      ))?.budgetLimits;
      final title = limits == null ? eveningDefaultTitle : eveningTitle(limits);
      final body = limits == null
          ? eveningUnavailableBody
          : eveningBody(limits);

      debugPrint('[Notification] Evening summary for $day: $body');

      // outside: P7 – Android: it replaces the today post under 1300 and
      // carries the same typed reply.
      final nativeEntries = _nativeEntries;
      if (nativeToday != null && nativeEntries != null) {
        nativeEntries.add(
          AndroidTodayEntry.evening(
            tz.TZDateTime(tz.local, day.year, day.month, day.day, hour, minute),
            nativeToday.nativeEvening(
              title: title,
              body: body,
              day: day,
              tap: eveningPayload,
              currency: (limits?.isNotEmpty ?? false)
                  ? limits!.first.currency
                  : null,
              locked: eveningLocked,
            ),
          ),
        );
        continue;
      }
      // end outside: P7
      await _schedule(
        id: eveningSummaryIdFor(i),
        title: title,
        body: body,
        at: tz.TZDateTime(tz.local, day.year, day.month, day.day, hour, minute),
        payload: eveningPayload,
      );
    }
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    String? payload,
    TodayPost? today,
  }) async {
    final todayPost = this.today?.call();
    if (today != null && todayPost != null) {
      // outside: P6 – a morning with actions.
      await _plugin.zonedSchedule(
        id,
        CurrencyFormatter.forSystemText(title),
        CurrencyFormatter.forSystemText(body),
        at,
        todayPost.details(today, passive: false, now: at),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
      return;
    }
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      icon: notificationIcon,
      color: notificationColor,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const iosDetails = DarwinNotificationDetails();
    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // The system draws notifications with its own fonts.
    await _plugin.zonedSchedule(
      id,
      CurrencyFormatter.forSystemText(title),
      CurrencyFormatter.forSystemText(body),
      at,
      platformDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  /// The next [hour]:[minute] from now: today if it is still ahead,
  /// otherwise tomorrow.
  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.from(_clock(), tz.local);
    final today = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!today.isBefore(now)) return today;
    return tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
  }

  /// Fetches per-budget safe spending using the same business logic as the
  /// Dashboard's "Today's Spending Limits" section, for [referenceDate]
  /// (today when omitted).
  Future<PerBudgetSafeSpendingResult?> _getPerBudgetSafeSpending({
    DateTime? referenceDate,
  }) async {
    try {
      final useCase = GetTodaySafeSpendingUseCase(
        spendingTargetsUseCase: spendingTargetsUseCase,
      );
      return await useCase.callPerBudget(referenceDate: referenceDate);
    } catch (e, st) {
      debugPrint('[Notification] Error calculating safe spending: $e\n$st');
      return null;
    }
  }

  /// Sets `tz.local` to the phone's time zone, once per isolate (a
  /// background engine schedules too).
  static Future<void> configureLocalTimeZone() async {
    if (_timeZonesConfigured) return;

    try {
      tz_data.initializeTimeZones();
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      debugPrint(
        '[Notifications] Resolved timezone: ${timezoneInfo.identifier}',
      );
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));
    } catch (e, st) {
      debugPrint('[Notifications] Failed to resolve local timezone: $e\n$st');
      debugPrint('[Notifications] Falling back to UTC');
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    _timeZonesConfigured = true;
  }

  Future<void> _cancelWithRecovery(Future<void> Function() cancel) async {
    try {
      await cancel();
    } catch (e, st) {
      if (!_isScheduledNotificationDeserializationError(e)) rethrow;

      debugPrint(
        '[Notifications] Recovery triggered for persisted schedules: $e\n$st',
      );
      await _recoveryChannel.invokeMethod<void>(
        'clearScheduledNotificationsStore',
      );
      debugPrint('[Notifications] Notification recovery completed');
      await cancel();
    }
  }

  bool _isScheduledNotificationDeserializationError(Object error) {
    return error.toString().contains('Missing type parameter');
  }

  /// The app's one notification tap handler. The plugin keeps only the
  /// handler of its latest initialize call, so every initialize in the app
  /// (this service's and the bill reminders') passes this one. A Pay later
  /// reminder opens its tab, a bill reminder its bill (with the pay sheet
  /// for its Mark paid), the evening summary the evening review and the
  /// morning notification Today; everything else is only logged. A morning
  /// notification or bill reminder shown before they carried a payload is
  /// told apart by its id.
  void handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    // outside: P6 – a today post: a tap opens Today, Other / Check /
    // Add expense Quick add, Convert the converter. A background action
    // that reaches here runs as the background handler would.
    if (TodayPayload.decode(payload) != null) {
      final open = todayOpenFor(response.actionId);
      if (open == null) {
        unawaited(notificationBackgroundHandler(response));
      } else if (open == TodayOpen.today || onTodayOpen == null) {
        _open('Today', onMorningTap);
      } else {
        _open('the app', () => onTodayOpen?.call(open));
      }
      return;
    }
    if (payload == null || payload.isEmpty) {
      final id = response.id;
      if (id == null) return;
      if (isMorningId(id)) {
        _open('Today', onMorningTap);
      } else if (BillEntity.isReminderId(id)) {
        _open(
          'the bill',
          () => onBillTap?.call(BillReminderTap(notificationId: id)),
        );
      }
      return;
    }

    final tabId = payLaterTabIdFrom(payload);
    if (tabId != null) {
      _open('the tab', () => onPayLaterTap(tabId));
      return;
    }

    final loanId = loanIdFrom(payload);
    if (loanId != null) {
      _open('the loan', () => onLoanTap?.call(loanId));
      return;
    }

    final billId = billIdFrom(payload);
    if (billId != null) {
      final pay = response.actionId == markPaidActionId;
      _open(
        'the bill',
        () => onBillTap?.call(BillReminderTap(billId: billId, pay: pay)),
      );
      return;
    }

    switch (payload) {
      case eveningPayload:
        _open('the evening review', onEveningReviewTap);
      case morningPayload:
        _open('Today', onMorningTap);
      case 'daily_spending_limit':
        debugPrint('[Notifications] Received notification: $payload');
      default:
        debugPrint('[Notifications] Ignoring unknown notification payload');
    }
  }

  void _open(String what, VoidCallback? open) {
    try {
      open?.call();
    } catch (e) {
      debugPrint('[Notification] Could not open $what: $e');
    }
  }

  Future<void> _createAndroidNotificationChannel() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;

    // The channel's name and description show in the phone's settings, in
    // the app's language.
    await OutsideStrings.prepare();
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
      ),
    );
  }
}

/// A tap on a bill reminder: the bill its payload names, or, for a reminder
/// shown before reminders carried one, only its notification id
/// ([BillEntity.notificationId]).
class BillReminderTap {
  final String? billId;
  final int? notificationId;

  /// The reminder's Mark paid action: the pay sheet opens too.
  final bool pay;

  const BillReminderTap({this.billId, this.notificationId, this.pay = false});
}
