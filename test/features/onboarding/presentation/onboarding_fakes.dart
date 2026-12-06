import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/currency_provider.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart' as onboarding;
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/onboarding/domain/repository/onboarding_repository.dart';
import 'package:monivo/features/onboarding/domain/usecases/create_budget_usecase.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/domain/repository/settings_repository.dart';
import 'package:monivo/features/settings/domain/usecases/load_settings_usecase.dart';
import 'package:monivo/features/settings/domain/usecases/update_currency_usecase.dart';

/// Fakes shared by the onboarding tests (bloc, screen and step widgets).

class FakeOnboardingRepository implements OnboardingRepository {
  bool isFirstLaunch = true;
  onboarding.BudgetEntity? createdBudget;
  final createdIds = <String>{};

  @override
  Future<bool> checkIsFirstLaunch() async => isFirstLaunch;

  @override
  Future<void> setFirstLaunchCompleted() async {
    isFirstLaunch = false;
  }

  @override
  Future<void> createInitialBudget(onboarding.BudgetEntity budget) async {
    createdBudget = budget;
    createdIds.add(budget.id);
  }
}

class FakeBudgetRepository implements BudgetRepository {
  /// How many of the next setActiveBudgetId calls fail.
  int failActivations = 0;
  String? activeId;

  @override
  Future<T> transaction<T>(Future<T> Function() action) => action();

  @override
  Future<BudgetEntity?> getActiveBudget() async => null;

  @override
  Future<String?> getActiveBudgetId() async => null;

  @override
  Future<void> setActiveBudgetId(String budgetId) async {
    if (failActivations > 0) {
      failActivations--;
      throw StateError('preferences unavailable');
    }
    activeId = budgetId;
  }

  @override
  Future<BudgetEntity?> getBudgetById(String id) async => null;

  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => [];

  @override
  Future<BudgetEntity> createBudget(BudgetEntity budget) async => budget;

  @override
  Future<BudgetEntity> updateBudget(BudgetEntity budget) async => budget;

  @override
  Future<void> deleteBudget(String id) async {}

  @override
  Future<BudgetEntity> setBudgetArchived(
    String id, {
    required bool archived,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<BudgetEntity> duplicateBudget(
    String id, {
    required String newName,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<MonthlyStatisticsEntity> getBudgetStatistics(
    String budgetId, {
    DateTime? referenceDate,
  }) async => MonthlyStatisticsEntity.empty;

  @override
  Future<double> getTodaySpending(
    String budgetId, {
    DateTime? referenceDate,
  }) async => 0;

  @override
  Future<BudgetResult<BudgetCalculationContext>> getCalculationContext(
    String budgetId, {
    DateTime? referenceDate,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> updateBudgetRemainingAmount(String budgetId) async {}

  @override
  Future<double> getExpensesTotalInRange(
    String budgetId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async => 0.0;
}

class FakeSettingsRepository extends Fake implements SettingsRepository {
  String? savedCode;
  String? savedSymbol;

  @override
  Future<AppSettings> loadSettings() async => const AppSettings();

  @override
  Future<void> setCurrency(String code, String symbol) async {
    savedCode = code;
    savedSymbol = symbol;
  }
}

/// An [OnboardingBloc] on fakes. Pass [clock] to fix "today".
OnboardingBloc buildOnboardingBloc({
  OnboardingRepository? onboardingRepository,
  FakeBudgetRepository? budgetRepository,
  FakeSettingsRepository? settingsRepository,
  CurrencyProvider? currencyProvider,
  DateTime Function()? clock,
}) {
  final settings = settingsRepository ?? FakeSettingsRepository();
  return OnboardingBloc(
    createBudgetUseCase: CreateBudgetUseCase(
      onboardingRepository ?? FakeOnboardingRepository(),
    ),
    budgetRepository: budgetRepository ?? FakeBudgetRepository(),
    updateCurrencyUseCase: UpdateCurrencyUseCase(repository: settings),
    currencyProvider:
        currencyProvider ??
        CurrencyProvider(
          loadSettingsUseCase: LoadSettingsUseCase(repository: settings),
        ),
    clock: clock ?? DateTime.now,
  );
}
