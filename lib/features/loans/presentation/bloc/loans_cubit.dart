import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../domain/entities/loan.dart';
import '../../domain/services/loans_overview.dart';
import '../../domain/usecases/get_loans_usecase.dart';
import 'loans_state.dart';

/// Every loan, for the Loans tab, the search, one loan's page and Home.
///
/// Reloads whenever a loan changes ([RefreshBuses.loans]), a budget does
/// ([RefreshBuses.budgets], whose names it shows) or the day turns
/// ([RefreshBuses.day]: due dates move with it). A reload that fails keeps
/// what is on screen.
class LoansCubit extends Cubit<LoansState> {
  final GetLoansUseCase _getLoans;
  final ManageBudgetUseCase _budgets;
  final DateTime Function() clock;
  final List<StreamSubscription<void>> _subscriptions = [];

  /// Bumped by every load; an older, slower read never overwrites a newer
  /// one.
  int _generation = 0;

  LoansCubit({
    required GetLoansUseCase getLoans,
    required ManageBudgetUseCase budgets,
    DateTime Function()? clock,
  }) : _getLoans = getLoans,
       _budgets = budgets,
       clock = clock ?? DateTime.now,
       super(const LoansState()) {
    for (final bus in [
      RefreshBuses.loans,
      RefreshBuses.budgets,
      RefreshBuses.day,
    ]) {
      _subscriptions.add(
        bus.changes.listen((_) {
          if (!isClosed) load();
        }),
      );
    }
  }

  /// Reads the loans. [retry] shows the loading state again after a
  /// failure.
  Future<void> load({bool retry = false}) async {
    final generation = ++_generation;
    if (retry) emit(state.copyWith(status: LoansStatus.loading));
    try {
      final now = clock();
      final loans = await _getLoans(referenceDate: now);
      final budgets = await _budgets.getAll();
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(
          status: LoansStatus.loaded,
          loans: loans,
          budgets: budgets,
          today: now.dateOnly,
        ),
      );
    } catch (e) {
      debugPrint('[error] Loading loans: $e');
      if (isClosed || generation != _generation) return;
      if (state.today == null || retry) {
        emit(state.copyWith(status: LoansStatus.error));
      }
    }
  }

  void showSide(LoanDirection side) => emit(state.copyWith(chosenSide: side));

  void showFilter(LoanFilter filter) => emit(state.copyWith(filter: filter));

  /// Shows the side a loan was just added to, with every filter off, so it
  /// is in view.
  void showAdded(LoanDirection side) =>
      emit(state.copyWith(chosenSide: side, filter: LoanFilter.all));

  @override
  Future<void> close() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    return super.close();
  }
}
