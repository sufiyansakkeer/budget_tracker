/// iOS Home Screen quick actions, in the app (Shortcuts A, IMPLEMENT.md
/// §3.4): a quick action always opens Monivo, which lands on Today with the
/// usual recorded and the usual Undo notice, or opens Quick add for New
/// expense.
///
/// ```dart
/// final launch = ShortcutLaunch.forApp();
/// await launch.takeAtStart(); // before runApp: the cold launch's action
/// launch.listen();            // warm ones
/// ```
///
/// `QuickActions.swift` stores the chosen action once in the App Group;
/// [ShortcutLaunch] takes it (`monivo/outside.takeLaunchAction`, one-shot)
/// at start, when iOS nudges (`monivo/quick_actions`) and on each resume, so
/// it is handled once whichever comes first. The record waits for the lock
/// gate, the launch animation and Home's first frame, so Today plays the
/// spec's demo (the piece grows, left today rolls) as for a tap on Home's
/// Record again; the save is keyed by the activation, through the app's own
/// path (`AppExpenseWriter`).
///
/// The iOS 18 control keeps its own slot (`ControlLaunch`), so neither
/// takes the other's request.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/material.dart' show ScaffoldMessenger;

import '../../core/biometric/app_lock_bloc.dart';
import '../../core/biometric/app_lock_state.dart';
import '../../core/di/injection.dart';
import '../../core/feedback/app_haptics.dart';
import '../../core/router/app_router.dart';
import '../../core/splash/splash_host.dart';
import '../../core/widgets/app_snack.dart';
import '../budget/domain/entities/budget_error.dart';
import '../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../dashboard/presentation/line/home_copy.dart';
import '../expenses/domain/repository/expense_repository.dart';
import '../expenses/presentation/widgets/expense_undo.dart';
import '../widgets/home_widget_service.dart';
import 'data/outside_channel.dart';
import 'domain/outside_request.dart';
import 'domain/record_from_outside_usecase.dart';
import 'outside_host.dart';
import 'presentation/outside_window_copy.dart';
import '../../l10n/l10n.dart';

/// What a quick action asked for.
sealed class ShortcutAction {
  const ShortcutAction();

  /// Reads the stored action: `quickAdd`, or a usual's record URI (its
  /// day becomes [now]'s: a shortcut records for the day it is tapped).
  /// Null for anything else.
  static ShortcutAction? parse(String? raw, DateTime now) {
    if (raw == null || raw.isEmpty) return null;
    if (raw == ShortcutQuickAdd.value) return const ShortcutQuickAdd();
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    final request = OutsideRequest.fromUri(
      uri.replace(
        queryParameters: {
          ...uri.queryParameters,
          'day': outsideDay(DateTime(now.year, now.month, now.day)),
        },
      ),
    );
    return request == null ? null : ShortcutRecord(request);
  }
}

/// New expense: Quick add over Today.
class ShortcutQuickAdd extends ShortcutAction {
  static const String value = 'quickAdd';

  const ShortcutQuickAdd();
}

/// A usual: record it on Today.
class ShortcutRecord extends ShortcutAction {
  final OutsideRequest request;

  const ShortcutRecord(this.request);
}

/// Where the app lands for an action (the screens, the notice).
abstract interface class ShortcutLanding {
  /// Opens Quick add ([cold]: before the first frame, through the
  /// router's pending route).
  void quickAdd({required bool cold});

  /// Shows Today ([cold]: it is the first route anyway).
  void today({required bool cold});

  /// Completes when a record can play on Today: unlocked, the launch
  /// animation gone, a frame drawn.
  Future<void> ready();

  /// Says what came of recording [request].
  Future<void> recorded(OutsideRequest request, OutsideOutcome outcome);
}

class ShortcutLaunch {
  final Future<String?> Function() _take;
  final Future<OutsideOutcome> Function(OutsideRequest request) _record;
  final ShortcutLanding _landing;
  final DateTime Function() _clock;

  ShortcutLaunch({
    Future<String?> Function()? take,
    required Future<OutsideOutcome> Function(OutsideRequest request) record,
    required ShortcutLanding landing,
    DateTime Function()? clock,
  }) : _take = take ?? OutsideChannel.takeLaunchAction,
       _record = record,
       _landing = landing,
       _clock = clock ?? DateTime.now;

  /// The app's: records through the app's own save, lands on its router.
  factory ShortcutLaunch.forApp() => ShortcutLaunch(
    record: (r) => getIt<RecordFromOutsideUseCase>()
        .withWriter(const AppExpenseWriter())
        .record(r),
    landing: const AppShortcutLanding(),
  );

  static const MethodChannel nudges = MethodChannel('monivo/quick_actions');

  AppLifecycleListener? _lifecycle;
  Future<void> _queue = Future<void>.value();

  /// The cold launch's action, taken before the first frame. iOS only.
  Future<void> takeAtStart() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    await handleNext(cold: true);
  }

  /// Warm actions: iOS's nudge and every resume. iOS only.
  void listen() {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    nudges.setMethodCallHandler((call) async {
      if (call.method == 'launchAction') unawaited(handleNext(cold: false));
      return null;
    });
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(handleNext(cold: false)),
    );
  }

  void dispose() {
    nudges.setMethodCallHandler(null);
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  /// Takes the waiting action, if any, and lands it. One at a time.
  @visibleForTesting
  Future<void> handleNext({required bool cold}) {
    final next = _queue.then((_) => _handle(cold));
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _handle(bool cold) async {
    final action = ShortcutAction.parse(await _take(), _clock());
    switch (action) {
      case null:
        return;
      case ShortcutQuickAdd():
        _landing.quickAdd(cold: cold);
      case ShortcutRecord(:final request):
        _landing.today(cold: cold);
        // The record must not hold the first frame: it lands after it.
        unawaited(_land(request));
    }
  }

  Future<void> _land(OutsideRequest request) async {
    try {
      await _landing.ready();
      final outcome = await _record(request);
      await _landing.recorded(request, outcome);
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] Quick action failed',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// [ShortcutLanding] on the app's router, lock gate and notices.
class AppShortcutLanding implements ShortcutLanding {
  const AppShortcutLanding();

  bool get _unlocked =>
      getIt<AppLockBloc>().state.status == AppLockStatus.unlocked;

  @override
  void quickAdd({required bool cold}) {
    // The router (cold) or the lock gate (after Unlock) opens it.
    if (cold || !_unlocked) {
      setPendingWidgetRoute(widgetAddExpensePath);
      return;
    }
    AppRouter.openFromWidget(widgetAddExpensePath);
  }

  @override
  void today({required bool cold}) {
    if (!cold && _unlocked) AppRouter.openTodayUnlessSomethingIsOpen();
  }

  @override
  Future<void> ready() async {
    // A cold action is taken before runApp: wait for the app to be drawn
    // (the launch animation exists from then on).
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    final lock = getIt<AppLockBloc>();
    if (lock.state.status != AppLockStatus.unlocked) {
      await lock.stream.firstWhere((s) => s.status == AppLockStatus.unlocked);
    }
    await SplashHost.finished;
    await SchedulerBinding.instance.endOfFrame;
  }

  @override
  Future<void> recorded(OutsideRequest request, OutsideOutcome outcome) async {
    final context = AppRouter.rootNavigatorKey.currentContext;
    final messenger = context == null
        ? null
        : ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    switch (outcome.status) {
      case OutsideStatus.saved || OutsideStatus.alreadySaved:
        final id = outcome.expenseId;
        final expense = id == null
            ? null
            : await getIt<ExpenseRepository>().getExpenseById(id);
        if (expense == null || !messenger.mounted) return;
        final figures = await getIt<GetSafeToSpendUseCase>()(
          budgetId: expense.budgetId,
          referenceDate: expense.date,
        );
        final after = switch (figures) {
          BudgetSuccess(:final data) => data,
          _ => null,
        };
        if (!messenger.mounted) return;
        // The crossing's tap when this record took today over.
        final over = after?.overToday ?? 0;
        if (over > 0 && over <= request.amount) {
          AppHaptics.threshold();
        } else {
          AppHaptics.confirm();
        }
        ExpenseUndo.offerAdded(
          messenger,
          expense,
          title: request.title,
          currency: after?.currency,
          after: after,
        );
      case OutsideStatus.noBudget:
        AppSnack.showOn(
          messenger,
          _notAdded(request, OutsideWindowCopy.noBudget),
        );
      case OutsideStatus.notRunning:
        AppSnack.showOn(
          messenger,
          _notAdded(request, L10n.current.shortcutNotRunning),
        );
      default:
        AppSnack.showOn(
          messenger,
          HomeCopy.recordAgainFailedFor(request.title),
        );
    }
  }

  static String _notAdded(OutsideRequest r, String why) =>
      '${L10n.current.shortcutNotAdded(r.title)} $why';
}
