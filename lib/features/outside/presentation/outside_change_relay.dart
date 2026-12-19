/// Passes on to the running app what the outside window's engine wrote on
/// its own, so the app's screens never stay stale.
///
/// Quick add in the window hands today's saves to the app (the outside
/// path), but some writes stay in the window's engine: an expense for
/// another day or another budget, and "Start today". They notify this
/// engine's refresh buses, which nothing in the app hears. The relay
/// listens to them and sends the app `OutsidePort.changed` with the bus
/// names, and the app's buses of those names reload its screens and every
/// surface. With no app running it refreshes the surfaces itself.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../../core/events/refresh_bus.dart';
import '../data/outside_port.dart';
import '../outside_host.dart' show outsideRelayedBuses;

class OutsideChangeRelay {
  /// Asks the app (`OutsidePortClient.send`); null when no app answered.
  final Future<Map<Object?, Object?>?> Function(
    String op,
    Map<String, Object?> request,
  )
  send;

  /// Refreshes every surface from this engine (no app running).
  final Future<void> Function() refreshHere;

  final List<RefreshBus> buses;

  final Set<String> _pending = {};
  final List<StreamSubscription<void>> _subscriptions = [];
  Future<void> _queue = Future<void>.value();

  OutsideChangeRelay({
    required this.send,
    required this.refreshHere,
    List<RefreshBus>? buses,
  }) : buses = buses ?? outsideRelayedBuses;

  void start() {
    if (_subscriptions.isNotEmpty) return;
    for (final bus in buses) {
      _subscriptions.add(bus.changes.listen((_) => _note(bus.name)));
    }
  }

  void stop() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
  }

  /// Done when every change noted so far has been passed on.
  @visibleForTesting
  Future<void> get idle async {
    // The buses deliver, then the burst is flushed, in microtasks.
    await Future<void>.delayed(Duration.zero);
    await _queue;
  }

  // A burst (an expense on a tab notifies two buses) goes as one message.
  void _note(String kind) {
    final first = _pending.isEmpty;
    _pending.add(kind);
    if (first) scheduleMicrotask(_flush);
  }

  void _flush() {
    final kinds = _pending.toList();
    _pending.clear();
    _queue = _queue.then((_) => _tell(kinds));
  }

  Future<void> _tell(List<String> kinds) async {
    try {
      final reply = await send(OutsidePort.changed, {'kinds': kinds});
      if (reply != null) return;
      await refreshHere();
    } catch (e) {
      developer.log('[Outside] Passing on $kinds: $e', name: 'Outside');
    }
  }
}
