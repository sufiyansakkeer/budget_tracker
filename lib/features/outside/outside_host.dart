/// The app's side of the outside hand-off, in its main isolate.
///
/// ```dart
/// final host = OutsideHost.fromDI(refresh: surfaces.refresh)..start();
/// host.stop(); // when the app goes away
/// ```
///
/// While the app is alive, an outside engine hands its save to the app
/// (see `data/outside_port.dart`), and the app saves through its own path,
/// the same call Home's Record again makes:
/// `ExpenseUndo.run(ExpenseCreate(expense, tabId: …))`. So the recorded
/// expense slot, the refresh buses, Home's streams and the outside refresh
/// all react as they do to an in-app save.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/injection.dart';
import '../expenses/domain/entities/expense_entity.dart';
import '../expenses/presentation/bloc/expense_event.dart';
import '../expenses/presentation/bloc/expense_state.dart';
import '../expenses/presentation/widgets/expense_undo.dart';
import 'data/outside_port.dart';
import 'domain/outside_request.dart';
import 'domain/record_from_outside_usecase.dart';
// outside: P3
import '../../core/events/refresh_bus.dart';

/// Writes through the app's own `ExpenseBloc` (a short-lived one, as Undo
/// does), so an outside save is an in-app save.
class AppExpenseWriter implements OutsideExpenseWriter {
  const AppExpenseWriter();

  @override
  Future<bool> create(ExpenseEntity expense, {String? tabId}) async {
    final outcome = await ExpenseUndo.run(ExpenseCreate(expense, tabId: tabId));
    return outcome?.status == ExpenseBlocStatus.success;
  }

  @override
  Future<bool> delete(String id) async {
    final outcome = await ExpenseUndo.run(ExpenseDelete(id, undoable: false));
    return outcome?.status == ExpenseBlocStatus.success;
  }
}

class OutsideHost {
  final RecordFromOutsideUseCase _useCase;

  /// Refreshes the outside surfaces. A save already refreshes them through
  /// the buses; anything else (an undo of one already gone, a repeat, a
  /// refusal, a failure) asks here, so a surface that redrew at the tap
  /// goes back.
  final Future<void> Function() _refresh;
  late final OutsidePortServer _server;

  OutsideHost({
    required RecordFromOutsideUseCase useCase,
    required Future<void> Function() refresh,
    OutsidePortServer Function(OutsidePortHandler handler)? server,
  }) : _useCase = useCase,
       _refresh = refresh {
    _server = (server ?? OutsidePortServer.new)(handle);
  }

  /// The app's host: the registered use case, writing through the app's
  /// own bloc.
  factory OutsideHost.fromDI({required Future<void> Function() refresh}) =>
      OutsideHost(
        useCase: getIt<RecordFromOutsideUseCase>().withWriter(
          const AppExpenseWriter(),
        ),
        refresh: refresh,
      );

  /// Registers the app's port; true when outside engines can hand off.
  bool start() => _server.start();

  /// Removes the app's port.
  void stop() => _server.stop();

  /// Answers one hand-off.
  @visibleForTesting
  Future<Map<String, Object?>> handle(
    String op,
    Map<Object?, Object?> request,
  ) async {
    final OutsideOutcome outcome;
    switch (op) {
      case OutsidePort.record:
        final r = OutsideRequest.fromMap(request);
        outcome = r == null
            ? const OutsideOutcome(OutsideStatus.failed)
            : await _useCase.record(r);
      case OutsidePort.undo:
        final u = OutsideUndo.fromMap(request);
        outcome = u == null
            ? const OutsideOutcome(OutsideStatus.failed)
            : await _useCase.undo(u);
      // outside: P3 ── another engine wrote alone: the buses reload the
      // app's screens, and through them every surface.
      case OutsidePort.changed:
        notifyOutsideChanges(request['kinds']);
        return const OutsideOutcome(OutsideStatus.saved).toMap();
      default:
        outcome = const OutsideOutcome(OutsideStatus.failed);
    }
    // Not awaited: the caller is waiting for the reply.
    if (outcome.status != OutsideStatus.saved) unawaited(_refresh());
    return outcome.toMap();
  }
}

// outside: P3 ──────────────────────────────────────────────────────────
/// The buses another engine may name in [OutsidePort.changed].
final List<RefreshBus> outsideRelayedBuses = [
  RefreshBuses.expenses,
  RefreshBuses.budgets,
  RefreshBuses.bills,
  RefreshBuses.payLater,
];

/// Notifies the app's buses named in [kinds] (a list of bus names).
void notifyOutsideChanges(Object? kinds) {
  if (kinds is! List) return;
  for (final bus in outsideRelayedBuses) {
    if (kinds.contains(bus.name)) bus.notifyChanged();
  }
}

// ── end outside: P3 ────────────────────────────────────────────────────
