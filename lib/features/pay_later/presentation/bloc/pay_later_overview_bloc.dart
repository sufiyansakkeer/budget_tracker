import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/events/refresh_bus.dart';
import '../../domain/entities/pay_later_failure.dart';
import '../../domain/usecases/get_pay_later_overview_usecase.dart';
import '../pay_later_failure_copy.dart';
import 'pay_later_overview_event.dart';
import 'pay_later_overview_state.dart';
import '../../../../l10n/l10n.dart';

/// The Pay later overview: totals, tabs and recent activity.
///
/// Reloads whenever a tab, purchase or payment changes
/// ([RefreshBuses.payLater]), an expense changes ([RefreshBuses.expenses],
/// since a purchase is an expense) or the day turns ([RefreshBuses.day]:
/// overdue, settle-up days and "this month" move with it).
class PayLaterOverviewBloc
    extends Bloc<PayLaterOverviewEvent, PayLaterOverviewState> {
  /// Shown when the first load fails for a reason not written for people.
  static String get loadFailedMessage => L10n.current.payLaterTabsStillHere;

  final GetPayLaterOverviewUseCase getOverview;

  final List<StreamSubscription<void>> _subscriptions = [];

  /// Bumped by every load; a load that finds it moved on drops its result,
  /// so an older, slower read never overwrites a newer one.
  int _loadGeneration = 0;

  PayLaterOverviewBloc({required this.getOverview})
    : super(const PayLaterOverviewState()) {
    on<PayLaterOverviewStarted>(
      (event, emit) => _load(emit, showLoading: true),
    );
    on<PayLaterOverviewRefreshed>(
      (event, emit) => _load(emit, showLoading: false),
    );

    for (final bus in [
      RefreshBuses.payLater,
      RefreshBuses.expenses,
      RefreshBuses.day,
    ]) {
      _subscriptions.add(
        bus.changes.listen((_) {
          if (!isClosed) add(const PayLaterOverviewRefreshed());
        }),
      );
    }
  }

  @override
  Future<void> close() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    return super.close();
  }

  Future<void> _load(
    Emitter<PayLaterOverviewState> emit, {
    required bool showLoading,
  }) async {
    final generation = ++_loadGeneration;
    if (showLoading) {
      emit(
        state.copyWith(
          status: PayLaterOverviewStatus.loading,
          clearErrorMessage: true,
        ),
      );
    }
    final result = await getOverview();
    if (generation != _loadGeneration) return;
    switch (result) {
      case PayLaterError(:final failure):
        debugPrint('[error] Loading Pay later: ${failure.message}');
        // A refresh that fails keeps what is on screen; only a screen with
        // nothing to show turns into the error.
        if (showLoading || state.overview == null) {
          emit(
            state.copyWith(
              status: PayLaterOverviewStatus.error,
              errorMessage: failure.shown(loadFailedMessage),
            ),
          );
        }
      case PayLaterSuccess(:final data):
        emit(
          state.copyWith(
            status: PayLaterOverviewStatus.loaded,
            overview: data,
            clearErrorMessage: true,
          ),
        );
    }
  }
}
