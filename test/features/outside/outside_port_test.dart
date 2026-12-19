import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/outside/data/outside_port.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/record_from_outside_usecase.dart';
import 'package:monivo/features/outside/outside_background.dart';
import 'package:monivo/features/outside/outside_host.dart';

import 'outside_world.dart';

/// IsolateNameServer's three calls, over a map.
class _Names {
  final Map<String, SendPort> ports = {};

  bool register(SendPort port, String name) {
    if (ports.containsKey(name)) return false;
    ports[name] = port;
    return true;
  }

  bool remove(String name) => ports.remove(name) != null;

  SendPort? lookup(String name) => ports[name];
}

OutsideRequest _request(String key) => OutsideRequest(
  source: OutsideSource.widget,
  key: key,
  title: 'Lunch',
  note: 'Lunch',
  amount: 120,
  categoryId: 'food',
  day: OutsideWorld.today,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OutsidePortServer and OutsidePortClient', () {
    test('a caller gets the app\'s reply', () async {
      final names = _Names();
      final seen = <(String, Map<Object?, Object?>)>[];
      final server = OutsidePortServer(
        (op, request) async {
          seen.add((op, request));
          return const {'status': 'saved', 'id': 'e1'};
        },
        register: names.register,
        remove: names.remove,
        lookup: names.lookup,
      );
      expect(server.start(), isTrue);
      addTearDown(server.stop);

      final reply = await OutsidePortClient(
        lookup: names.lookup,
      ).send(OutsidePort.record, _request('k1').toMap());

      expect(OutsideOutcome.fromMap(reply).status, OutsideStatus.saved);
      expect(seen.single.$1, OutsidePort.record);
      expect(OutsideRequest.fromMap(seen.single.$2)!.key, 'k1');
    });

    test('a start replaces a port an ended engine left behind', () async {
      final names = _Names();
      final stale = ReceivePort()..close();
      names.ports[OutsidePort.name] = stale.sendPort;
      final server = OutsidePortServer(
        (op, request) async => const {'status': 'saved'},
        register: names.register,
        remove: names.remove,
        lookup: names.lookup,
      );

      expect(server.start(), isTrue);
      expect(names.ports[OutsidePort.name], isNot(stale.sendPort));

      server.stop();
      expect(names.ports, isEmpty);
    });

    test('stop leaves a newer engine\'s port alone', () {
      final names = _Names();
      final server = OutsidePortServer(
        (op, request) async => const {'status': 'saved'},
        register: names.register,
        remove: names.remove,
        lookup: names.lookup,
      )..start();
      final newer = ReceivePort();
      addTearDown(newer.close);
      names.ports[OutsidePort.name] = newer.sendPort;

      server.stop();

      expect(names.ports[OutsidePort.name], newer.sendPort);
    });

    test('no app: null at once', () async {
      final reply = await OutsidePortClient(
        lookup: (_) => null,
      ).send(OutsidePort.record, _request('k1').toMap());
      expect(reply, isNull);
    });

    test('a dead port: null after the timeout', () async {
      final dead = ReceivePort()..close();
      final watch = Stopwatch()..start();

      final reply = await OutsidePortClient(
        lookup: (_) => dead.sendPort,
        timeout: const Duration(milliseconds: 100),
      ).send(OutsidePort.record, _request('k1').toMap());

      expect(reply, isNull);
      expect(
        watch.elapsed,
        greaterThanOrEqualTo(const Duration(milliseconds: 100)),
      );
    });

    test('the default wait is 2 s', () {
      expect(OutsidePort.timeout, const Duration(seconds: 2));
      expect(OutsidePortClient().timeout, OutsidePort.timeout);
    });
  });

  group('OutsideRecorder', () {
    test('hands off to the app when it answers', () async {
      final names = _Names();
      final server = OutsidePortServer(
        (op, request) async =>
            const OutsideOutcome(OutsideStatus.saved, expenseId: 'e1').toMap(),
        register: names.register,
        remove: names.remove,
        lookup: names.lookup,
      )..start();
      addTearDown(server.stop);
      var alone = 0;
      final recorder = OutsideRecorder(
        client: OutsidePortClient(lookup: names.lookup),
        writeAlone: (op, map) async {
          alone++;
          return const OutsideOutcome(OutsideStatus.saved);
        },
      );

      final outcome = await recorder.record(_request('k1'));

      expect(outcome.status, OutsideStatus.saved);
      expect(outcome.expenseId, 'e1');
      expect(alone, 0);
    });

    test('a timeout falls back to writing alone', () async {
      // An app port that never answers.
      final silent = ReceivePort();
      addTearDown(silent.close);
      final alone = <(String, Map<String, Object?>)>[];
      final recorder = OutsideRecorder(
        client: OutsidePortClient(
          lookup: (_) => silent.sendPort,
          timeout: const Duration(milliseconds: 50),
        ),
        writeAlone: (op, map) async {
          alone.add((op, map));
          return const OutsideOutcome(OutsideStatus.saved, expenseId: 'e2');
        },
      );

      final outcome = await recorder.undo(
        const OutsideUndo(source: OutsideSource.widget, expenseId: 'e2'),
      );

      expect(outcome.expenseId, 'e2');
      expect(alone.single.$1, OutsidePort.undo);
      expect(OutsideUndo.fromMap(alone.single.$2)!.expenseId, 'e2');
    });

    test(
      'no app: this engine writes alone, then refreshes the surfaces',
      () async {
        final world = await OutsideWorld.create();
        addTearDown(world.dispose);
        final saved = <String, Object?>{};
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('home_widget'), (
              call,
            ) async {
              calls.add(call.method);
              if (call.method == 'saveWidgetData') {
                final args = call.arguments as Map;
                saved[args['id'] as String] = args['data'];
              }
              return true;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(
                const MethodChannel('home_widget'),
                null,
              ),
        );
        final key = 'alone-${DateTime.now().microsecondsSinceEpoch}';
        final today = DateTime.now();

        final outcome =
            await OutsideRecorder(
              client: OutsidePortClient(lookup: (_) => null),
            ).record(
              OutsideRequest(
                source: OutsideSource.widget,
                key: key,
                title: 'Lunch',
                note: 'Lunch',
                amount: 120,
                categoryId: 'food',
                day: today,
              ),
            );

        // The world's budget runs in December 2026 only.
        final running =
            !DateTime(
              today.year,
              today.month,
              today.day,
            ).isBefore(DateTime(2026, 12, 1)) &&
            !DateTime(
              today.year,
              today.month,
              today.day,
            ).isAfter(DateTime(2026, 12, 30));
        expect(
          outcome.status,
          running ? OutsideStatus.saved : OutsideStatus.notRunning,
        );
        expect(calls, contains('setAppGroupId'));
        expect(
          saved.keys,
          containsAll(['monivo_outside', 'home_widget_payload']),
        );
        expect(calls.last, 'updateWidget');
      },
    );

    test('a write that throws is a failure, never an exception', () async {
      final recorder = OutsideRecorder(
        client: OutsidePortClient(lookup: (_) => null),
        writeAlone: (op, map) => throw StateError('no database'),
      );

      final outcome = await recorder.record(_request('k1'));

      expect(outcome.status, OutsideStatus.failed);
    });
  });

  group('OutsideHost (the app\'s end)', () {
    late OutsideWorld world;

    setUp(() async => world = await OutsideWorld.create());
    tearDown(() => world.dispose());

    OutsideHost host(void Function() onRefresh) => OutsideHost(
      useCase: RecordFromOutsideUseCase(
        budgetRepository: world.getIt<BudgetRepository>(),
        expenseRepository: world.getIt<ExpenseRepository>(),
        safeToSpend: world.getIt<GetSafeToSpendUseCase>(),
        writer: world.getIt<RecordFromOutsideUseCase>().writer,
        clock: () => OutsideWorld.now,
      ),
      refresh: () async => onRefresh(),
      server: (handler) => OutsidePortServer(
        handler,
        register: _Names().register,
        remove: (_) => true,
        lookup: (_) => null,
      ),
    );

    test('saves once per key; a repeat asks the surfaces to refresh', () async {
      var refreshes = 0;
      final h = host(() => refreshes++);
      final request = _request('k9').toMap();

      final first = OutsideOutcome.fromMap(
        await h.handle(OutsidePort.record, request),
      );
      // A save refreshes through the buses, not here.
      expect(first.status, OutsideStatus.saved);
      expect(refreshes, 0);

      final again = OutsideOutcome.fromMap(
        await h.handle(OutsidePort.record, request),
      );
      expect(again.status, OutsideStatus.alreadySaved);
      expect(again.expenseId, first.expenseId);
      expect(refreshes, 1);
    });

    test('an unreadable request fails without throwing', () async {
      var refreshes = 0;
      final h = host(() => refreshes++);

      final outcome = OutsideOutcome.fromMap(
        await h.handle(OutsidePort.record, const {'key': 'x'}),
      );

      expect(outcome.status, OutsideStatus.failed);
      expect(refreshes, 1);
    });
  });
}
