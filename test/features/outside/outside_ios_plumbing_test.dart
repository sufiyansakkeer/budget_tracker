import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/outside/data/outside_channel.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/outside_background.dart';
import 'package:monivo/features/outside/outside_surfaces.dart';

/// Answers every request, and remembers them.
class _Recorder extends OutsideRecorder {
  final List<Object> calls = [];
  final OutsideStatus answer;

  _Recorder({this.answer = OutsideStatus.saved})
    : super(writeAlone: (op, map) async => throw UnimplementedError());

  @override
  Future<OutsideOutcome> record(OutsideRequest request) async {
    calls.add(request);
    return OutsideOutcome(answer, expenseId: 'expense-1');
  }

  @override
  Future<OutsideOutcome> undo(OutsideUndo undo) async {
    calls.add(undo);
    return OutsideOutcome(OutsideStatus.undone, expenseId: undo.expenseId);
  }
}

const _lunch =
    'monivo://record?key=k1&title=Lunch&amount=120&cat=food'
    '&day=2026-12-09&src=widget';

final _now = DateTime(2026, 12, 9, 13);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OutsideReplies (the iOS intent waits for these)', () {
    late OutsideRecorder previousRecorder;
    late Future<void> Function(String, String) previousSave;
    late DateTime Function() previousClock;
    late _Recorder recorder;
    late Map<String, String> stored;

    setUp(() {
      previousRecorder = OutsideRecorder.instance;
      previousSave = OutsideReplies.save;
      previousClock = OutsideReplies.clock;
      recorder = _Recorder();
      OutsideRecorder.instance = recorder;
      stored = {};
      OutsideReplies.save = (key, json) async => stored[key] = json;
      OutsideReplies.clock = () => _now;
    });
    tearDown(() {
      OutsideRecorder.instance = previousRecorder;
      OutsideReplies.save = previousSave;
      OutsideReplies.clock = previousClock;
    });

    Map<String, Object?> reply(String token) =>
        jsonDecode(stored['monivo_outside_reply.$token']!)
            as Map<String, Object?>;

    test('a record that asks for a reply gets its outcome', () async {
      final until = _now.add(const Duration(seconds: 20));
      await homeWidgetCallbackDispatcher(
        Uri.parse(
          '$_lunch&reply=t1&until=${until.millisecondsSinceEpoch}',
        ),
      );

      expect(recorder.calls, hasLength(1));
      expect(reply('t1'), {
        'status': 'saved',
        'id': 'expense-1',
        'after': null,
        'ok': true,
      });
    });

    test('a repeat of a saved tap still answers ok', () async {
      recorder = _Recorder(answer: OutsideStatus.alreadySaved);
      OutsideRecorder.instance = recorder;
      await homeWidgetCallbackDispatcher(Uri.parse('$_lunch&reply=t2'));
      expect(reply('t2')['ok'], isTrue);
      expect(reply('t2')['status'], 'alreadySaved');
    });

    test('a refusal answers not ok', () async {
      recorder = _Recorder(answer: OutsideStatus.staleDay);
      OutsideRecorder.instance = recorder;
      await homeWidgetCallbackDispatcher(Uri.parse('$_lunch&reply=t3'));
      expect(reply('t3')['ok'], isFalse);
    });

    test('a tap that arrives after its caller gave up is refused', () async {
      final until = _now.subtract(const Duration(milliseconds: 1));
      await homeWidgetCallbackDispatcher(
        Uri.parse(
          '$_lunch&reply=t4&until=${until.millisecondsSinceEpoch}',
        ),
      );

      expect(recorder.calls, isEmpty, reason: 'nothing recorded late');
      expect(reply('t4')['status'], 'failed');
      expect(reply('t4')['ok'], isFalse);
    });

    test('an unreadable record still answers, so the caller stops', () async {
      await homeWidgetCallbackDispatcher(
        Uri.parse('monivo://record?key=k&reply=t5'),
      );
      expect(recorder.calls, isEmpty);
      expect(reply('t5')['status'], 'failed');
    });

    test('undo answers with the expense it took back', () async {
      await homeWidgetCallbackDispatcher(
        Uri.parse('monivo://undo?id=expense-1&src=widget&reply=t6'),
      );
      expect((recorder.calls.single as OutsideUndo).expenseId, 'expense-1');
      expect(reply('t6')['status'], 'undone');
      expect(reply('t6')['ok'], isTrue);
    });

    test('no reply is stored when none is asked for (Android)', () async {
      await homeWidgetCallbackDispatcher(Uri.parse(_lunch));
      expect(recorder.calls, hasLength(1));
      expect(stored, isEmpty);
    });

    test('a store that fails never fails the save', () async {
      OutsideReplies.save = (key, json) async => throw StateError('no group');
      await homeWidgetCallbackDispatcher(Uri.parse('$_lunch&reply=t7'));
      expect(recorder.calls, hasLength(1));
    });

    test('isExpired reads only a well-formed until', () {
      expect(OutsideReplies.isExpired(Uri.parse(_lunch)), isFalse);
      expect(
        OutsideReplies.isExpired(Uri.parse('$_lunch&until=soon')),
        isFalse,
      );
      expect(OutsideReplies.isExpired(null), isFalse);
    });
  });

  group('OutsideChannel (monivo/outside)', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;

    setUp(() => calls = []);
    tearDown(
      () => messenger.setMockMethodCallHandler(OutsideChannel.channel, null),
    );

    void answer(Object? Function(MethodCall call) handler) {
      messenger.setMockMethodCallHandler(OutsideChannel.channel, (call) async {
        calls.add(call);
        return handler(call);
      });
    }

    test('passes each call through with its arguments', () async {
      answer(
        (call) => switch (call.method) {
          'isBackgroundLaunch' => true,
          'beginBackgroundTask' => 7,
          'takeLaunchAction' => 'quickAdd',
          _ => null,
        },
      );

      expect(await OutsideChannel.isBackgroundLaunch(), isTrue);
      await OutsideChannel.reloadControls();
      expect(await OutsideChannel.beginBackgroundTask('save'), 7);
      await OutsideChannel.endBackgroundTask(7);
      await OutsideChannel.endBackgroundTask(null);
      expect(await OutsideChannel.takeLaunchAction(), 'quickAdd');
      await OutsideChannel.setShortcuts([
        {'type': 'usual:lunch', 'title': 'Lunch ₹120', 'uri': 'monivo://x'},
      ]);

      expect(calls.map((c) => c.method), [
        'isBackgroundLaunch',
        'reloadControls',
        'beginBackgroundTask',
        'endBackgroundTask',
        'takeLaunchAction',
        'setShortcuts',
      ]);
      expect(calls[2].arguments, {'name': 'save'});
      expect(calls[3].arguments, {'id': 7});
      expect(
        (calls[5].arguments as Map)['items'],
        hasLength(1),
      );
    });

    test('with no native side (Android, tests) every call is a no-op', () async {
      expect(await OutsideChannel.isBackgroundLaunch(), isFalse);
      expect(await OutsideChannel.beginBackgroundTask(), isNull);
      expect(await OutsideChannel.takeLaunchAction(), isNull);
      await OutsideChannel.reloadControls();
      await OutsideChannel.setShortcuts(const []);
    });

    test('a native error is logged, not thrown', () async {
      answer((call) => throw PlatformException(code: 'boom'));
      expect(await OutsideChannel.takeLaunchAction(), isNull);
      expect(await OutsideChannel.isBackgroundLaunch(), isFalse);
    });
  });

  group('ControlsReloadSink', () {
    final snapshot = OutsideSnapshot(
      now: _now,
      day: DateTime(2026, 12, 9),
      state: OutsideState.ready,
      locked: false,
    );

    test('reloads the controls on iOS only', () async {
      var reloads = 0;
      Future<void> reload() async => reloads++;

      await ControlsReloadSink(
        platform: () => TargetPlatform.iOS,
        reload: reload,
      ).publish(snapshot);
      await ControlsReloadSink(
        platform: () => TargetPlatform.android,
        reload: reload,
      ).publish(snapshot);

      expect(reloads, 1);
    });

    test('is one of every engine\'s sinks', () {
      expect(outsideSinks().whereType<ControlsReloadSink>(), hasLength(1));
    });
  });
}
