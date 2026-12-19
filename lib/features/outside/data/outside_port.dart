/// The hand-off between an outside engine and the running app.
///
/// The app's main isolate starts an [OutsidePortServer] at launch: it
/// registers a `ReceivePort` under [OutsidePort.name] with
/// `IsolateNameServer`. A caller in another engine (the home_widget
/// worker, the notification isolate, the outside window) uses an
/// [OutsidePortClient]: it looks the name up, sends
/// `{op, request, reply}` and waits up to [OutsidePort.timeout] for the
/// answer. No port, no answer in time, or a dead port (one an ended engine
/// left behind) all give null, and the caller writes alone.
///
/// Engines are separate isolate groups, so every message is plain data
/// (maps, lists, strings, numbers, booleans) plus the reply `SendPort`.
library;

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

abstract final class OutsidePort {
  /// The name the app's port is registered under.
  static const String name = 'monivo.outside';

  /// How long a caller waits for the app before writing alone.
  static const Duration timeout = Duration(seconds: 2);

  /// The operations a caller can ask for.
  static const String record = 'record';
  static const String undo = 'undo';

  // outside: P3 ── another engine wrote alone (the outside window's Quick
  // add: another day, another budget, Start today): `{kinds: [bus names]}`,
  // and the app's refresh buses of those names reload.
  static const String changed = 'changed';
}

/// Answers one operation with a plain-data reply.
typedef OutsidePortHandler =
    Future<Map<String, Object?>> Function(
      String op,
      Map<Object?, Object?> request,
    );

/// The app's end: registered while the app's main isolate is alive.
class OutsidePortServer {
  final OutsidePortHandler _handle;
  final bool Function(SendPort port, String name) _register;
  final bool Function(String name) _remove;
  final SendPort? Function(String name) _lookup;

  ReceivePort? _port;

  OutsidePortServer(
    this._handle, {
    bool Function(SendPort port, String name)? register,
    bool Function(String name)? remove,
    SendPort? Function(String name)? lookup,
  }) : _register = register ?? IsolateNameServer.registerPortWithName,
       _remove = remove ?? IsolateNameServer.removePortNameMapping,
       _lookup = lookup ?? IsolateNameServer.lookupPortByName;

  bool get isRunning => _port != null;

  /// Registers the port, replacing one a previous engine left behind.
  /// True when it is registered.
  bool start() {
    stop();
    final port = ReceivePort('outside');
    // A port from an engine that has gone can outlive it under the name.
    _remove(OutsidePort.name);
    if (!_register(port.sendPort, OutsidePort.name)) {
      port.close();
      developer.log(
        '[Outside] Could not register the app port',
        name: 'Outside',
      );
      return false;
    }
    port.listen(_onMessage);
    _port = port;
    return true;
  }

  /// Removes the name (only while it is still ours) and closes the port.
  void stop() {
    final port = _port;
    if (port == null) return;
    _port = null;
    if (_lookup(OutsidePort.name) == port.sendPort) _remove(OutsidePort.name);
    port.close();
  }

  Future<void> _onMessage(Object? message) async {
    if (message is! Map) return;
    final reply = message['reply'];
    final op = message['op'];
    final request = message['request'];
    if (reply is! SendPort) return;
    Map<String, Object?> answer;
    try {
      answer = op is String && request is Map
          ? await _handle(op, request)
          : const {'status': 'failed'};
    } catch (error, stackTrace) {
      developer.log(
        '[Outside] The app could not answer $op',
        name: 'Outside',
        error: error,
        stackTrace: stackTrace,
      );
      answer = const {'status': 'failed'};
    }
    reply.send(answer);
  }
}

/// A caller's end, in any engine.
class OutsidePortClient {
  final SendPort? Function(String name) _lookup;
  final Duration timeout;

  OutsidePortClient({
    SendPort? Function(String name)? lookup,
    this.timeout = OutsidePort.timeout,
  }) : _lookup = lookup ?? IsolateNameServer.lookupPortByName;

  /// Asks the app to do [op] with [request]: its reply, or null when there
  /// is no app to ask or it didn't answer within [timeout].
  Future<Map<Object?, Object?>?> send(
    String op,
    Map<String, Object?> request,
  ) async {
    final app = _lookup(OutsidePort.name);
    if (app == null) return null;
    final reply = ReceivePort('outside-reply');
    try {
      app.send({'op': op, 'request': request, 'reply': reply.sendPort});
      final answer = await reply.first.timeout(timeout);
      return answer is Map ? answer : null;
    } on TimeoutException {
      developer.log(
        '[Outside] The app did not answer $op in time; writing alone',
        name: 'Outside',
      );
      return null;
    } catch (error) {
      developer.log(
        '[Outside] Could not reach the app: $error; writing alone',
        name: 'Outside',
      );
      return null;
    } finally {
      reply.close();
    }
  }
}
