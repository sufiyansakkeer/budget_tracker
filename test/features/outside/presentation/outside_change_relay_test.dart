import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/outside/data/outside_port.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/outside_host.dart';
import 'package:monivo/features/outside/presentation/outside_change_relay.dart';

/// What the outside window writes alone reaches the running app: the
/// window's buses go over the port as `changed`, and the app's buses of
/// the same names reload.
void main() {
  late RefreshBus expenses;
  late RefreshBus payLater;
  late List<(String, Map<String, Object?>)> sent;
  late int refreshedHere;

  setUp(() {
    expenses = RefreshBus('expenses');
    payLater = RefreshBus('payLater');
    sent = [];
    refreshedHere = 0;
  });

  OutsideChangeRelay relay({required bool appRunning}) => OutsideChangeRelay(
    send: (op, request) async {
      sent.add((op, request));
      return appRunning ? {'status': 'saved'} : null;
    },
    refreshHere: () async => refreshedHere++,
    buses: [expenses, payLater],
  )..start();

  test('a burst goes to the app as one changed message', () async {
    final r = relay(appRunning: true);
    addTearDown(r.stop);
    // An expense on a tab notifies both buses back to back.
    expenses.notifyChanged();
    payLater.notifyChanged();
    await r.idle;

    expect(sent, hasLength(1));
    expect(sent.single.$1, OutsidePort.changed);
    expect(sent.single.$2['kinds'], unorderedEquals(['expenses', 'payLater']));
    expect(refreshedHere, 0);
  });

  test('no app running: the surfaces are refreshed from the window', () async {
    final r = relay(appRunning: false);
    addTearDown(r.stop);
    expenses.notifyChanged();
    await r.idle;

    expect(sent, hasLength(1));
    expect(refreshedHere, 1);
  });

  test('stopped: nothing is passed on', () async {
    final r = relay(appRunning: true)..stop();
    expenses.notifyChanged();
    await r.idle;
    expect(sent, isEmpty);
  });

  test("the app's host answers changed by notifying those buses", () async {
    var budgets = 0;
    var bills = 0;
    final subs = [
      RefreshBuses.budgets.changes.listen((_) => budgets++),
      RefreshBuses.bills.changes.listen((_) => bills++),
    ];
    addTearDown(() {
      for (final s in subs) {
        s.cancel();
      }
    });

    var refreshes = 0;
    final host = OutsideHost(
      useCase: _NoUseCase(),
      refresh: () async => refreshes++,
      server: (handler) => OutsidePortServer(
        handler,
        register: (_, _) => true,
        remove: (_) => true,
        lookup: (_) => null,
      ),
    );
    final reply = await host.handle(OutsidePort.changed, const {
      'kinds': ['budgets', 'nonsense'],
    });
    await Future<void>.delayed(Duration.zero);
    expect(reply['status'], 'saved');
    // The buses refresh the surfaces; the host doesn't again.
    expect(refreshes, 0);
    expect(budgets, 1);
    expect(bills, 0);
  });
}

class _NoUseCase implements RecordFromOutsideUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
