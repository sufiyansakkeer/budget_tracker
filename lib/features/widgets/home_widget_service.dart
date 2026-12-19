import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/dates/calendar_dates.dart';
import '../../core/di/injection.dart';
import '../budget/domain/entities/budget_error.dart';
import '../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../budget/domain/repository/budget_repository.dart';
import '../budget/domain/services/budget_names.dart';
import '../budget/domain/services/next_period_dates.dart';
import '../dashboard/domain/entities/budget_daily_limit_entity.dart';
import '../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../dashboard/domain/usecases/get_spending_targets_usecase.dart';
import '../dashboard/presentation/line/home_not_started.dart';
import '../dashboard/presentation/line/line_copy.dart';
import '../settings/domain/entities/color_palette_entity.dart';
import '../settings/presentation/bloc/theme/theme_bloc.dart';
import 'home_widget_payload.dart';

/// Keys used to store widget data in the shared widget store
/// (SharedPreferences on Android, the App Group's UserDefaults on iOS).
/// Native widgets read these keys directly.
class WidgetDataKeys {
  WidgetDataKeys._();

  /// The whole widget state as one JSON string ([HomeWidgetPayload]).
  static const String payload = 'home_widget_payload';

  /// What the surfaces outside the app read (Record again, the tile, the
  /// shortcuts), as one JSON string (`OutsidePayload`, its own version).
  /// [payload] stays as it is beside it.
  static const String outside = 'monivo_outside';
}

/// Stores the route the user navigated to from a home-screen widget tap.
/// The GoRouter checks this value to handle deep-link routing on cold start.
String? _pendingWidgetRoute;

/// Returns the pending widget route and clears it (consumed once).
String? consumePendingWidgetRoute() {
  final route = _pendingWidgetRoute;
  _pendingWidgetRoute = null;
  return route;
}

/// The pending widget route, without consuming it (the launch animation
/// reads it to choose its short version).
String? peekPendingWidgetRoute() => _pendingWidgetRoute;

/// Sets the pending widget route (called during app startup from widget).
void setPendingWidgetRoute(String? route) {
  _pendingWidgetRoute = route;
}

/// Resolves a widget URI to the exact application route:
/// - Add Expense button: '/app/home?quickAdd=1' (Home with quick add;
///   `widgetAddExpensePath`)
/// - Widget body tap: '/app/home' (Dashboard)
String? resolveWidgetUriToRoute(Uri? uri) {
  if (uri == null) return null;
  final str = uri.toString().toLowerCase();
  final path = uri.path.toLowerCase();
  if (str.contains('expense') ||
      str.contains('add') ||
      path.contains('expense') ||
      path.contains('add')) {
    return '/app/home?quickAdd=1';
  }
  return '/app/home';
}

/// Service that bridges the existing budget/expense architecture with
/// home-screen widgets.
///
/// The widget shows the ACTIVE budget only: its Today's Safe Spending, what
/// was spent and is left today, and the budget behind it. Amounts are never
/// combined across budgets. All figures come from the existing use cases and
/// are worded by [HomeWidgetPayload] with the app's own formatters — no new
/// formulas, and no money formatting in native code.
class HomeWidgetService {
  final BudgetRepository _budgetRepository;
  final GetSpendingTargetsUseCase _getSpendingTargetsUseCase;

  /// Works out a budget's figures in any phase: here, the first day of an
  /// active budget that starts later. Without it the widget names the day
  /// it starts but not its figure.
  final GetSafeToSpendUseCase? _getSafeToSpendUseCase;
  final Future<ColorPalette> Function() _palette;

  /// Updates run one after another, so a slow older update can never
  /// overwrite a newer one.
  Future<void> _queue = Future<void>.value();

  HomeWidgetService({
    required BudgetRepository budgetRepository,
    required GetSpendingTargetsUseCase getSpendingTargetsUseCase,
    GetSafeToSpendUseCase? getSafeToSpendUseCase,
    Future<ColorPalette> Function()? palette,
  }) : _budgetRepository = budgetRepository,
       _getSpendingTargetsUseCase = getSpendingTargetsUseCase,
       _getSafeToSpendUseCase = getSafeToSpendUseCase,
       _palette = palette ?? (() async => ColorPalette.defaultPalette);

  /// Creates an instance using getIt dependencies. The widget follows the
  /// palette the user picked in the app.
  factory HomeWidgetService.fromDI() {
    return HomeWidgetService(
      budgetRepository: getIt<BudgetRepository>(),
      getSpendingTargetsUseCase: getIt<GetSpendingTargetsUseCase>(),
      getSafeToSpendUseCase: getIt<GetSafeToSpendUseCase>(),
      palette: () async {
        // main() stops waiting for the saved theme after a second; the
        // widget must still get the user's palette, not the default.
        final themes = getIt<ThemeBloc>();
        await themes.ready;
        return themes.state.palette;
      },
    );
  }

  /// Works out the widget's state from the existing budget architecture,
  /// stores it and asks the native widgets to redraw.
  ///
  /// Does NOT duplicate any calculation — reuses [GetSpendingTargetsUseCase].
  Future<void> updateWidgetData({DateTime? referenceDate}) {
    final next = _queue.then((_) => _update(referenceDate));
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// Stores the outside surfaces' payload ([WidgetDataKeys.outside]) in
  /// the same queue as [updateWidgetData], so a redraw asked for after it
  /// reads both. Doesn't redraw by itself.
  Future<void> saveOutsidePayload(String json) {
    final next = _queue.then((_) => _saveOutside(json));
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _saveOutside(String json) async {
    try {
      await HomeWidget.saveWidgetData<String>(WidgetDataKeys.outside, json);
    } catch (e) {
      developer.log(
        '[HomeWidgetService] Error saving the outside payload: $e',
        name: 'HomeWidgetService',
      );
    }
  }

  /// The palette the widget is drawn in (the default when it can't be
  /// read).
  Future<ColorPalette> currentPalette() => _safePalette();

  Future<void> _update(DateTime? referenceDate) async {
    final now = referenceDate ?? DateTime.now();
    Map<String, Object?> payload;
    try {
      payload = await buildPayload(now);
    } catch (e) {
      developer.log(
        '[HomeWidgetService] Error updating widget data: $e',
        name: 'HomeWidgetService',
      );
      payload = HomeWidgetPayload.error(
        now: now,
        palette: await _safePalette(),
      );
    }
    try {
      await HomeWidget.saveWidgetData<String>(
        WidgetDataKeys.payload,
        HomeWidgetPayload.encode(payload),
      );
    } catch (e) {
      developer.log(
        '[HomeWidgetService] Error saving widget data: $e',
        name: 'HomeWidgetService',
      );
    }
    await _updateNativeWidgets();
  }

  /// The payload for [now]: the active budget's figures when it runs today;
  /// when it starts later or has ended, Home's words for that, with the
  /// budget that runs today, if one does; otherwise the no-budget or error
  /// state.
  @visibleForTesting
  Future<Map<String, Object?>> buildPayload(DateTime now) async {
    final palette = await _safePalette();
    final today = DateTime(now.year, now.month, now.day);

    final activeId = await _budgetRepository.getActiveBudgetId();
    if (activeId == null) {
      return HomeWidgetPayload.noBudget(now: now, palette: palette);
    }

    final result = await _getSpendingTargetsUseCase.callPerBudget(
      referenceDate: today,
    );
    final List<BudgetDailyLimitEntity> running;
    switch (result) {
      case PerBudgetSpendingTargetNoBudget():
        running = const [];
      case PerBudgetSpendingTargetError():
        return HomeWidgetPayload.error(now: now, palette: palette);
      case PerBudgetSpendingTargetSuccess(:final budgetLimits):
        running = budgetLimits;
    }
    // The ACTIVE budget's limit only (never combined).
    for (final active in running) {
      if (active.budgetId != activeId) continue;
      final engine = active.safeToSpend;
      // Every running budget's limit carries the engine's result; without
      // it there is no figure to show (Home shows its unavailable state).
      if (engine == null) {
        return HomeWidgetPayload.error(now: now, palette: palette);
      }
      return HomeWidgetPayload.ready(
        engine,
        budgetUtilization: active.budgetUtilization,
        now: now,
        palette: palette,
      );
    }

    // The active budget doesn't run today: say why, as Home does.
    final budget = await _budgetRepository.getBudgetById(activeId);
    if (budget == null || budget.isArchived) {
      return HomeWidgetPayload.noBudget(now: now, palette: palette);
    }
    RunningToday? other;
    for (final limit in running) {
      final engine = limit.safeToSpend;
      if (engine == null) continue;
      other = RunningToday(
        name: engine.budgetName,
        daily: engine.dailySafeToSpend,
        currency: engine.currency,
      );
      break;
    }
    if (budget.startDate.dateOnly.isAfter(today)) {
      return HomeWidgetPayload.notStarted(
        name: budget.name,
        start: budget.startDate,
        firstDay: await _firstDay(activeId, today),
        running: other,
        now: now,
        palette: palette,
      );
    }
    if (budget.endDate.dateOnly.isBefore(today)) {
      final next = NextPeriodDates.after(budget);
      return HomeWidgetPayload.ended(
        name: budget.name,
        end: budget.endDate,
        next: BudgetNames.next(budget, next.start, next.end),
        running: other,
        now: now,
        palette: palette,
      );
    }
    return HomeWidgetPayload.noBudget(now: now, palette: palette);
  }

  /// A budget's first day's figure, as Home's not-started screen shows it,
  /// or null when it can't be worked out.
  Future<String?> _firstDay(String budgetId, DateTime today) async {
    final useCase = _getSafeToSpendUseCase;
    if (useCase == null) return null;
    try {
      final result = await useCase(budgetId: budgetId, referenceDate: today);
      if (result is! BudgetSuccess<SafeToSpendEntity>) return null;
      final e = result.data;
      return LineCopy.safeFull(NotStartedFigures.firstDay(e), e.currency);
    } catch (e) {
      developer.log(
        '[HomeWidgetService] Could not work out the first day: $e',
        name: 'HomeWidgetService',
      );
      return null;
    }
  }

  Future<ColorPalette> _safePalette() async {
    try {
      return await _palette();
    } catch (e) {
      developer.log(
        '[HomeWidgetService] Could not read the palette: $e',
        name: 'HomeWidgetService',
      );
      return ColorPalette.defaultPalette;
    }
  }

  Future<void> _updateNativeWidgets() async {
    try {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: 'com.example.monivo.HomeScreenWidgetProvider',
        iOSName: 'MonivoWidget',
      );
    } catch (e) {
      developer.log(
        '[HomeWidgetService] Error updating native widgets: $e',
        name: 'HomeWidgetService',
      );
    }
  }
}
