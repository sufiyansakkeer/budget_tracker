import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_router.dart';

/// How many frames a cold-start tap waits for the router before giving up.
const int _maxFramesToWait = 600;

/// Runs [open] once the app is on screen, for a notification tap.
///
/// A tap that launched the app is read before the app is on screen, so
/// this waits until the router has built its navigator (its first location,
/// after the start-up redirect, is resolved). [what] names the tap in the
/// log.
void runWhenAppShows(
  String what,
  void Function() open, {
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final key = navigatorKey ?? AppRouter.rootNavigatorKey;
  Future<void> run() async {
    for (var frame = 0; key.currentState == null; frame++) {
      if (frame >= _maxFramesToWait) {
        debugPrint('[error] Opening $what: the app never showed');
        return;
      }
      await SchedulerBinding.instance.endOfFrame;
    }
    try {
      open();
    } catch (e) {
      debugPrint('[error] Opening $what from a notification: $e');
    }
  }

  unawaited(run());
}

/// Opens [route] over the current screen, for a notification tap, once the
/// app is on screen ([runWhenAppShows]). With the app lock on, the screen
/// opens under the lock and shows once unlocked.
void openRouteFromNotification(
  String route, {
  GoRouter? router,
  GlobalKey<NavigatorState>? navigatorKey,
}) => runWhenAppShows(
  route,
  () => (router ?? AppRouter.router).push(route),
  navigatorKey: navigatorKey,
);

/// The evening summary's tap: the evening review.
void openEveningReviewFromNotification() =>
    openRouteFromNotification(AppRouter.eveningReviewPath);

/// The morning notification's tap: Today, unless something is open over
/// the dock, which then comes back as it was
/// ([AppRouter.openTodayUnlessSomethingIsOpen]).
void openTodayFromNotification({GoRouter? router}) => runWhenAppShows(
  'Today',
  () => AppRouter.openTodayUnlessSomethingIsOpen(router: router),
);
