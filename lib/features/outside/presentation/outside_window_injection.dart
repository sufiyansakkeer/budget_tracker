/// The outside window's graph: the slim outside graph
/// ([initOutsideDependencies]) plus what a window draws with: the theme,
/// the lock and Quick add's `ExpenseBloc`, whose writes go down the outside
/// path ([OutsideQuickAddPath]).
library;

import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/biometric/biometric_initializer.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../budget/domain/repository/budget_repository.dart';
import '../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../expenses/domain/repository/expense_repository.dart';
import '../../expenses/domain/usecases/get_categories_usecase.dart';
import '../../expenses/domain/usecases/get_expense_by_id_usecase.dart';
import '../../expenses/domain/usecases/get_expenses_usecase.dart';
import '../../expenses/domain/usecases/update_expense_usecase.dart';
import '../../expenses/presentation/bloc/expense_bloc.dart';
import '../../pay_later/domain/repository/pay_later_repository.dart';
import '../../pay_later/domain/usecases/reconcile_tab_usecase.dart';
import '../../settings/domain/repository/settings_repository.dart';
import '../../settings/domain/repository/theme_repository.dart';
import '../../settings/domain/services/biometric_service.dart';
import '../../settings/domain/usecases/load_settings_usecase.dart';
import '../../settings/presentation/bloc/theme/theme_bloc.dart';
import '../data/outside_port.dart';
import '../outside_background.dart';
import '../outside_surfaces.dart';
import 'outside_change_relay.dart';
import 'outside_quick_add_writes.dart';
import 'outside_window_source.dart';

/// Builds the window's graph once per engine (after
/// [ensureOutsideReady]). Does nothing new when it is already there.
void registerOutsideWindowServices(GetIt getIt) {
  void lazy<T extends Object>(T Function() make) {
    if (!getIt.isRegistered<T>()) getIt.registerLazySingleton<T>(make);
  }

  AppHaptics.load(getIt<SharedPreferences>());

  lazy<LoadSettingsUseCase>(
    () => LoadSettingsUseCase(repository: getIt<SettingsRepository>()),
  );
  lazy<BiometricService>(BiometricService.new);
  lazy<BiometricInitializer>(
    () => BiometricInitializer(
      biometricService: getIt<BiometricService>(),
      loadSettingsUseCase: getIt<LoadSettingsUseCase>(),
    ),
  );
  lazy<ThemeRepository>(
    () => ThemeRepository(settingsRepository: getIt<SettingsRepository>()),
  );
  lazy<ThemeBloc>(() => ThemeBloc(themeRepository: getIt<ThemeRepository>()));

  lazy<UpdateExpenseUseCase>(
    () => UpdateExpenseUseCase(repository: getIt<ExpenseRepository>()),
  );
  lazy<GetExpenseByIdUseCase>(
    () => GetExpenseByIdUseCase(repository: getIt<ExpenseRepository>()),
  );
  lazy<GetExpensesUseCase>(
    () => GetExpensesUseCase(repository: getIt<ExpenseRepository>()),
  );
  lazy<GetCategoriesUseCase>(
    () => GetCategoriesUseCase(repository: getIt<ExpenseRepository>()),
  );

  lazy<OutsideQuickAddPath>(
    () => OutsideQuickAddPath(
      record: recordFromOutside,
      undo: undoFromOutside,
      activeBudgetId: () => getIt<BudgetRepository>().getActiveBudgetId(),
    ),
  );
  lazy<OutsideWindowSource>(AppOutsideWindowSource.new);

  // Quick add's "Start today" (HomeBudgetActions.startToday) writes the
  // budget here; the relay tells the app.
  lazy<ManageBudgetUseCase>(
    () => ManageBudgetUseCase(
      repository: getIt<BudgetRepository>(),
      reconcileTabs: getIt<ReconcileTabUseCase>(),
    ),
  );

  // What this engine writes alone reaches the running app.
  lazy<OutsideChangeRelay>(
    () => OutsideChangeRelay(
      send: OutsidePortClient().send,
      refreshHere: () =>
          getIt<OutsideSurfaces>().refresh(reason: 'outside window'),
    )..start(),
  );
  getIt<OutsideChangeRelay>();

  // Quick add's bloc (and the notice's Undo, through ExpenseUndo): a new
  // one each time, as in the app.
  if (!getIt.isRegistered<ExpenseBloc>()) {
    getIt.registerFactory<ExpenseBloc>(() {
      final path = getIt<OutsideQuickAddPath>();
      final expenses = getIt<ExpenseRepository>();
      return ExpenseBloc(
        createExpenseUseCase: HandOffCreateExpenseUseCase(
          repository: expenses,
          path: path,
        ),
        updateExpenseUseCase: getIt<UpdateExpenseUseCase>(),
        deleteExpenseUseCase: HandOffDeleteExpenseUseCase(
          repository: expenses,
          path: path,
        ),
        getExpenseByIdUseCase: getIt<GetExpenseByIdUseCase>(),
        getExpensesUseCase: getIt<GetExpensesUseCase>(),
        getCategoriesUseCase: getIt<GetCategoriesUseCase>(),
        budgetRepository: getIt<BudgetRepository>(),
        tabPurchases: HandOffTabPurchaseUseCase(
          expenseRepository: expenses,
          budgetRepository: getIt<BudgetRepository>(),
          payLaterRepository: getIt<PayLaterRepository>(),
          reconcileTab: getIt<ReconcileTabUseCase>(),
          path: path,
        ),
        safeToSpend: getIt<GetSafeToSpendUseCase>(),
      );
    });
  }
}

/// Everything the window needs, once per engine.
Future<void> initOutsideWindowDependencies() async {
  await ensureOutsideReady();
  registerOutsideWindowServices(GetIt.instance);
}
