import 'dart:async';
import 'dart:developer' as developer;

import '../../../../core/events/refresh_bus.dart';
import '../../domain/usecases/carry_loans_usecase.dart';

/// Keeps borrowed money set aside in the right budget
/// ([CarryLoansUseCase.settle]) as the days pass and budgets change: a
/// period planned ahead takes over on its first day, and one whose dates
/// moved hands on what it no longer covers.
///
/// Runs at [start], then on every new day and budget change. Runs never
/// overlap; one that changed nothing notifies nothing, so its own
/// notification ends there. A failure is logged, never thrown.
class LoanSetAsideKeeper {
  final CarryLoansUseCase _carry;
  final List<StreamSubscription<void>> _subscriptions = [];
  late final RefreshCoalescer _soon = RefreshCoalescer(() => unawaited(run()));
  Future<void> _tail = Future<void>.value();

  LoanSetAsideKeeper({required CarryLoansUseCase carry}) : _carry = carry;

  void start() {
    if (_subscriptions.isNotEmpty) return;
    for (final bus in [RefreshBuses.day, RefreshBuses.budgets]) {
      _subscriptions.add(bus.changes.listen((_) => _soon()));
    }
    _soon();
  }

  Future<void> run() => _tail = _tail.then((_) async {
    try {
      if (!await _carry.settle()) return;
      RefreshBuses.loans.notifyChanged();
      RefreshBuses.budgets.notifyChanged();
    } catch (error, stackTrace) {
      developer.log(
        '[Loans] Could not hand on money kept aside',
        error: error,
        stackTrace: stackTrace,
      );
    }
  });

  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
  }
}
