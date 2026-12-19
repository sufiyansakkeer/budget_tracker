/// Dependency wiring for the outside surfaces.
///
/// - [registerOutsideServices]: the outside services on top of a graph that
///   already has the repositories and use cases. The app calls it at the
///   end of `initDependencyInjection` (`inApp: true`).
/// - [initOutsideDependencies]: a slim graph for an engine that is not the
///   app (the home_widget worker, the notification isolate, the outside
///   window): the database ([AppDatabase.forBackground]), data sources,
///   repositories and the use cases a save and a refresh need. No blocs, no
///   theme wait, no router. Idempotent per isolate, and does nothing where
///   the app's own graph is already registered.
library;

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';
import '../budget/data/datasource/budget_local_datasource.dart';
import '../budget/data/datasource/budget_local_datasource_impl.dart';
import '../budget/data/repository/budget_repository_impl.dart';
import '../budget/domain/repository/budget_repository.dart';
import '../budget/domain/services/budget_calculation_service.dart';
import '../budget/domain/services/safe_to_spend_calculator.dart';
import '../bills/data/datasource/bill_local_datasource.dart';
import '../bills/data/datasource/bill_local_datasource_impl.dart';
import '../bills/data/repository/bill_repository_impl.dart';
import '../bills/domain/repository/bill_repository.dart';
import '../dashboard/data/datasource/dashboard_local_datasource.dart';
import '../dashboard/data/datasource/dashboard_local_datasource_impl.dart';
import '../dashboard/data/repository/dashboard_repository_impl.dart';
import '../dashboard/domain/repository/dashboard_repository.dart';
import '../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../dashboard/domain/usecases/get_repeat_purchases_usecase.dart';
import '../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../dashboard/domain/usecases/get_spending_targets_usecase.dart';
import '../dashboard/domain/usecases/get_today_expenses_usecase.dart';
import '../expenses/data/datasource/expense_local_datasource.dart';
import '../expenses/data/datasource/expense_local_datasource_impl.dart';
import '../expenses/data/repository/expense_repository_impl.dart';
import '../expenses/domain/repository/expense_repository.dart';
import '../expenses/domain/usecases/create_expense_usecase.dart';
import '../expenses/domain/usecases/delete_expense_usecase.dart';
import '../pay_later/data/datasource/pay_later_local_datasource.dart';
import '../pay_later/data/datasource/pay_later_local_datasource_impl.dart';
import '../pay_later/data/repository/pay_later_repository_impl.dart';
import '../pay_later/domain/repository/pay_later_repository.dart';
import '../pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import '../pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import '../pay_later/domain/usecases/get_tabs_usecase.dart';
import '../pay_later/domain/usecases/reconcile_tab_usecase.dart';
import '../pay_later/domain/usecases/tab_purchase_usecase.dart';
import '../settings/data/datasource/settings_local_datasource.dart';
import '../settings/data/datasource/settings_local_datasource_impl.dart';
import '../settings/data/repository/settings_repository_impl.dart';
import '../settings/domain/repository/settings_repository.dart';
import '../widgets/home_widget_service.dart';
import 'domain/get_outside_snapshot_usecase.dart';
import 'domain/record_from_outside_usecase.dart';
import 'outside_surfaces.dart';
// outside: P6
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../settings/domain/services/notification_service.dart';
import 'notification/summaries_refresh.dart';
import 'notification/today_actions.dart';
import 'notification/today_notification.dart';
import 'notification/android_today.dart'; // outside: P7
import 'outside_background.dart';

/// Registers [RecordFromOutsideUseCase], [GetOutsideSnapshotUseCase] and
/// [OutsideSurfaces] on [getIt], whose repositories and use cases are
/// already registered.
///
/// [inApp]: the app's main isolate. Its [OutsideSurfaces] uses the app's
/// widget service (`HomeWidgetService.fromDI`, the palette from the theme)
/// and the platform's text scale, which it remembers for background
/// engines. Elsewhere the palette is the stored setting and the text scale
/// the remembered one.
void registerOutsideServices(GetIt getIt, {required bool inApp}) {
  getIt.registerLazySingleton<RecordFromOutsideUseCase>(
    () => RecordFromOutsideUseCase(
      budgetRepository: getIt<BudgetRepository>(),
      expenseRepository: getIt<ExpenseRepository>(),
      safeToSpend: getIt<GetSafeToSpendUseCase>(),
      writer: UseCaseExpenseWriter(
        create: getIt<CreateExpenseUseCase>(),
        delete: getIt<DeleteExpenseUseCase>(),
        tabPurchases: getIt<TabPurchaseUseCase>(),
      ),
    ),
  );
  getIt.registerLazySingleton<GetOutsideSnapshotUseCase>(
    () => GetOutsideSnapshotUseCase(
      budgetRepository: getIt<BudgetRepository>(),
      safeToSpend: getIt<GetSafeToSpendUseCase>(),
      calculator: getIt<SafeToSpendCalculator>(),
      repeatPurchases: getIt<GetRepeatPurchasesUseCase>(),
      todayExpenses: getIt<GetTodayExpensesUseCase>(),
      payLaterOverview: getIt<GetPayLaterOverviewUseCase>(),
      expenseRepository: getIt<ExpenseRepository>(),
      settingsRepository: getIt<SettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<OutsideSurfaces>(() {
    final prefs = getIt<SharedPreferences>();
    return OutsideSurfaces(
      snapshot: getIt<GetOutsideSnapshotUseCase>(),
      widget: inApp
          ? HomeWidgetService.fromDI()
          : HomeWidgetService(
              budgetRepository: getIt<BudgetRepository>(),
              getSpendingTargetsUseCase: getIt<GetSpendingTargetsUseCase>(),
              getSafeToSpendUseCase: getIt<GetSafeToSpendUseCase>(),
              palette: () async =>
                  (await getIt<SettingsRepository>().loadSettings())
                      .colorPalette,
            ),
      textScale: inApp
          ? () => OutsideTextScale.current(prefs)
          : () => OutsideTextScale.read(prefs),
    );
  });

  // outside: P6 – the today notification: its re-post (a sink of every
  // refresh) and its actions. In the app the plugin is ready through
  // NotificationService (whose initialize keeps the app's tap handler);
  // elsewhere only the time zone is set (iOS schedules the end of Undo).
  getIt.registerLazySingleton<TodayNotification>(() {
    final prefs = getIt<SharedPreferences>();
    return TodayNotification(
      plugin: FlutterLocalNotificationsPlugin(),
      prefs: prefs,
      snapshot: () => getIt<GetOutsideSnapshotUseCase>()(
        textScale: OutsideTextScale.read(prefs),
      ),
      ready: inApp
          ? () async => getIt<NotificationService>().initialize()
          : NotificationService.configureLocalTimeZone,
      // outside: P7 – Android draws the today post and its rows natively.
      android: defaultTargetPlatform == TargetPlatform.android
          ? AndroidTodayBridge()
          : null,
    );
  });
  getIt.registerLazySingleton<TodayActions>(
    () => TodayActions(
      record: recordFromOutside,
      undo: undoFromOutside,
      snapshot: () => getIt<TodayNotification>().snapshot(),
      notification: getIt<TodayNotification>(),
      typed: () => readTypedContext(getIt<ExpenseRepository>()),
    ),
  );
  // Not the app: nothing else re-schedules the mornings and evenings after
  // a save written here. A NotificationService of its own, for its
  // schedule only (no taps land in this engine; nothing here clears the
  // pending bill and Pay later reminders it would have to put back).
  if (!inApp) {
    getIt.registerLazySingleton<SummariesRefresh>(
      () => SummariesRefresh(
        service: NotificationService(
          plugin: FlutterLocalNotificationsPlugin(),
          spendingTargetsUseCase: getIt<GetSpendingTargetsUseCase>(),
          rescheduleTabReminders: () async {},
          onPayLaterTap: (_) {},
          today: () => getIt<TodayNotification>(),
        ),
        settings: () => getIt<SettingsRepository>().loadSettings(),
      ),
    );
  }
  // end outside: P6
}

Future<void>? _outsideReady;

/// Builds this engine's slim graph once ([database]: a test's in-memory
/// one). Returns at once where the graph (the app's or this one) is
/// already registered.
Future<void> initOutsideDependencies({AppDatabase? database}) {
  if (GetIt.instance.isRegistered<RecordFromOutsideUseCase>()) {
    return Future<void>.value();
  }
  return _outsideReady ??= _init(GetIt.instance, database).catchError((
    Object error,
  ) {
    _outsideReady = null;
    throw error;
  });
}

Future<void> _init(GetIt getIt, AppDatabase? database) async {
  final prefs = await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(prefs);
  getIt.registerSingleton<AppDatabase>(database ?? AppDatabase.forBackground());

  getIt.registerLazySingleton<BudgetCalculationService>(
    () => BudgetCalculationService(),
  );
  getIt.registerLazySingleton<SafeToSpendCalculator>(
    () => SafeToSpendCalculator(getIt<BudgetCalculationService>()),
  );

  getIt.registerLazySingleton<BudgetLocalDataSource>(
    () => BudgetLocalDataSourceImpl(
      database: getIt<AppDatabase>(),
      sharedPreferences: getIt<SharedPreferences>(),
    ),
  );
  getIt.registerLazySingleton<BudgetRepository>(
    () => BudgetRepositoryImpl(
      localDataSource: getIt<BudgetLocalDataSource>(),
      calculationService: getIt<BudgetCalculationService>(),
    ),
  );

  getIt.registerLazySingleton<DashboardLocalDataSource>(
    () => DashboardLocalDataSourceImpl(database: getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(
      localDataSource: getIt<DashboardLocalDataSource>(),
    ),
  );

  getIt.registerLazySingleton<BillLocalDataSource>(
    () => BillLocalDataSourceImpl(database: getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<BillRepository>(
    () => BillRepositoryImpl(localDataSource: getIt<BillLocalDataSource>()),
  );

  getIt.registerLazySingleton<ExpenseLocalDataSource>(
    () => ExpenseLocalDataSourceImpl(database: getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ExpenseRepository>(
    () => ExpenseRepositoryImpl(
      localDataSource: getIt<ExpenseLocalDataSource>(),
      budgetRepository: getIt<BudgetRepository>(),
    ),
  );
  getIt.registerLazySingleton<CreateExpenseUseCase>(
    () => CreateExpenseUseCase(repository: getIt<ExpenseRepository>()),
  );
  getIt.registerLazySingleton<DeleteExpenseUseCase>(
    () => DeleteExpenseUseCase(repository: getIt<ExpenseRepository>()),
  );

  getIt.registerLazySingleton<PayLaterLocalDataSource>(
    () => PayLaterLocalDataSourceImpl(database: getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<PayLaterRepository>(
    () => PayLaterRepositoryImpl(
      localDataSource: getIt<PayLaterLocalDataSource>(),
    ),
  );
  getIt.registerLazySingleton<ReconcileTabUseCase>(
    () => ReconcileTabUseCase(repository: getIt<PayLaterRepository>()),
  );
  getIt.registerLazySingleton<GetTabsUseCase>(
    () => GetTabsUseCase(repository: getIt<PayLaterRepository>()),
  );
  getIt.registerLazySingleton<GetTabLedgerUseCase>(
    () => GetTabLedgerUseCase(repository: getIt<PayLaterRepository>()),
  );
  getIt.registerLazySingleton<GetPayLaterOverviewUseCase>(
    () => GetPayLaterOverviewUseCase(
      getTabs: getIt<GetTabsUseCase>(),
      getLedger: getIt<GetTabLedgerUseCase>(),
    ),
  );
  getIt.registerLazySingleton<TabPurchaseUseCase>(
    () => TabPurchaseUseCase(
      expenseRepository: getIt<ExpenseRepository>(),
      budgetRepository: getIt<BudgetRepository>(),
      payLaterRepository: getIt<PayLaterRepository>(),
      reconcileTab: getIt<ReconcileTabUseCase>(),
    ),
  );

  getIt.registerLazySingleton<BillOccurrenceEnumerator>(
    () => const BillOccurrenceEnumerator(),
  );
  getIt.registerLazySingleton<GetSafeToSpendUseCase>(
    () => GetSafeToSpendUseCase(
      budgetRepository: getIt<BudgetRepository>(),
      billRepository: getIt<BillRepository>(),
      dashboardRepository: getIt<DashboardRepository>(),
      calculator: getIt<SafeToSpendCalculator>(),
      enumerator: getIt<BillOccurrenceEnumerator>(),
    ),
  );
  getIt.registerLazySingleton<GetSpendingTargetsUseCase>(
    () => GetSpendingTargetsUseCase(
      repository: getIt<BudgetRepository>(),
      calculationService: getIt<BudgetCalculationService>(),
      safeToSpend: getIt<GetSafeToSpendUseCase>(),
    ),
  );
  getIt.registerLazySingleton<GetRepeatPurchasesUseCase>(
    () => GetRepeatPurchasesUseCase(repository: getIt<DashboardRepository>()),
  );
  getIt.registerLazySingleton<GetTodayExpensesUseCase>(
    () => GetTodayExpensesUseCase(repository: getIt<DashboardRepository>()),
  );

  getIt.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSourceImpl(
      database: getIt<AppDatabase>(),
      sharedPreferences: getIt<SharedPreferences>(),
    ),
  );
  getIt.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(
      localDataSource: getIt<SettingsLocalDataSource>(),
    ),
  );

  registerOutsideServices(getIt, inApp: false);
}

/// Forgets this isolate's slim graph state (tests reset get_it between
/// cases).
@visibleForTesting
void resetOutsideDependenciesForTest() => _outsideReady = null;
