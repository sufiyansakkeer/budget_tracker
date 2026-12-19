/// One opening of Monivo's outside window, and the channel it arrives on.
///
/// Native code (`OutsideActivity.kt`) starts the window from a shortcut, the
/// tile, the widget's + or a lock path, and hands Dart an [OutsideLaunch]:
/// what to show ([OutsideWindowMode]), the purchase to record for the card,
/// the key made at the tap, and the rect the launcher tapped, which the card
/// grows from.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import '../domain/outside_request.dart';

/// What the window shows.
enum OutsideWindowMode {
  /// Records [OutsideLaunch.request] at once and shows the result card
  /// (shortcuts A).
  card,

  /// Opens Quick add (the tile, the widget's +, New expense, lock paths).
  quickAdd,
}

class OutsideLaunch {
  /// Native's number for this opening; a number seen before is not played
  /// again.
  final int id;
  final OutsideWindowMode mode;

  /// The purchase the card records; null for Quick add. Its key was made
  /// at the tap, so a launch delivered twice records once.
  final OutsideRequest? request;

  /// The tapped row or pinned icon, in logical pixels; null when the
  /// launcher gave none (the card then grows from the bottom centre).
  final Rect? origin;

  /// The tile's opt-in "Add from the lock screen".
  final bool lockScreen;

  /// The card's Undo time: 4 s, stretched by Android's "Time to take
  /// action".
  final Duration undoTime;

  const OutsideLaunch({
    required this.id,
    required this.mode,
    this.request,
    this.origin,
    this.lockScreen = false,
    this.undoTime = defaultUndoTime,
  });

  static const Duration defaultUndoTime = Duration(seconds: 4);

  /// Reads native's map. [devicePixelRatio] turns the launcher's pixels
  /// into logical ones. A card launch whose purchase can't be read becomes
  /// Quick add, so the tap still leads somewhere.
  static OutsideLaunch fromMap(
    Map<Object?, Object?> map,
    double devicePixelRatio,
  ) {
    final source = OutsideSource.parse(map['src'] as String?);
    final key = map['key'] as String?;
    final template = map['request'] as String?;
    OutsideRequest? request;
    if (template != null && key != null && key.isNotEmpty) {
      final uri = Uri.tryParse(template);
      if (uri != null) {
        request = OutsideRequest.fromUri(
          uri.replace(
            queryParameters: {
              ...uri.queryParameters,
              'key': key,
              'src': source.name,
              // outside: P4 — a shortcut records your usual for the day it
              // is tapped: the menu is republished only when Monivo or its
              // widget runs, and a pinned one may wait days for that.
              if (source == OutsideSource.shortcut)
                'day': outsideDay(DateTime.now()),
            },
          ),
        );
      }
    }
    final wantsCard = map['mode'] == 'card';
    final origin = map['origin'];
    final ratio = devicePixelRatio <= 0 ? 1.0 : devicePixelRatio;
    Rect? rect;
    if (origin is Map) {
      final l = origin['left'], t = origin['top'];
      final r = origin['right'], b = origin['bottom'];
      if (l is num && t is num && r is num && b is num) {
        rect = Rect.fromLTRB(l / ratio, t / ratio, r / ratio, b / ratio);
      }
    }
    final undoMs = map['undoMs'];
    return OutsideLaunch(
      id: (map['id'] as num?)?.toInt() ?? 0,
      mode: wantsCard && request != null
          ? OutsideWindowMode.card
          : OutsideWindowMode.quickAdd,
      request: wantsCard ? request : null,
      origin: rect,
      lockScreen: map['lockScreen'] == true,
      undoTime: undoMs is num && undoMs > 0
          ? Duration(milliseconds: undoMs.toInt())
          : defaultUndoTime,
    );
  }
}

/// What the window asks of its activity.
abstract interface class OutsideWindowHost {
  /// Launches as they arrive: the first one, then each later tap (the
  /// engine stays warm between openings). Listened to once.
  Stream<OutsideLaunch> get launches;

  /// Starts listening; call once.
  void start();

  /// The window has drawn its first card: native's placeholder goes.
  void shown();

  /// Closes the window, at once (the motion has already played).
  void close();

  /// Opens Monivo itself at [route] ("/app/home"), then closes the window.
  void openApp(String route);
}

/// [OutsideWindowHost] over `monivo/outside_window`.
class OutsideWindowChannel implements OutsideWindowHost {
  static const MethodChannel channel = MethodChannel('monivo/outside_window');

  final double Function() _ratio;
  // Not broadcast: a launch that arrives before the stage listens waits.
  final StreamController<OutsideLaunch> _launches =
      StreamController<OutsideLaunch>();
  int _lastId = -1;

  OutsideWindowChannel({required double Function() devicePixelRatio})
    : _ratio = devicePixelRatio;

  @override
  Stream<OutsideLaunch> get launches => _launches.stream;

  @override
  void start() {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'launch' && call.arguments is Map) {
        _add(call.arguments as Map);
      }
      return null;
    });
    unawaited(_ready());
  }

  /// Asks for the launch waiting for Dart. A cold engine can start before
  /// the window has registered the channel, so it asks again for a while.
  Future<void> _ready() async {
    for (var attempt = 0; attempt < 40; attempt++) {
      try {
        final waiting = await channel.invokeMethod<Object?>('ready');
        if (waiting is Map) _add(waiting);
        return;
      } on MissingPluginException {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      } catch (e) {
        developer.log('[Outside] Window not ready: $e', name: 'Outside');
        return;
      }
    }
  }

  void _add(Map<Object?, Object?> map) {
    final launch = OutsideLaunch.fromMap(map, _ratio());
    if (launch.id <= _lastId) return;
    _lastId = launch.id;
    _launches.add(launch);
  }

  @override
  void shown() => unawaited(_call('shown'));

  @override
  void close() => unawaited(_call('close'));

  @override
  void openApp(String route) => unawaited(_call('openApp', {'route': route}));

  Future<void> _call(String method, [Object? arguments]) async {
    try {
      await channel.invokeMethod<Object?>(method, arguments);
    } catch (e) {
      developer.log('[Outside] Window $method failed: $e', name: 'Outside');
    }
  }
}
