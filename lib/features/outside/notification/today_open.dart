/// Opens the app where a today post's foreground action points.
library;

import '../../../core/router/app_router.dart';
import '../../../core/router/open_route_from_notification.dart';
import 'today_post.dart';

/// The app's side of [TodayOpen], once it is on screen. Quick add opens
/// empty for now (its route takes no amount; the outside window, P3, fills
/// it); the converter is under Settings → Tools.
void openFromTodayNotification(TodayOpen where) => switch (where) {
  TodayOpen.today => openTodayFromNotification(),
  TodayOpen.quickAdd => runWhenAppShows(
    'Quick add',
    () => AppRouter.router.go(widgetAddExpensePath),
  ),
  TodayOpen.converter => runWhenAppShows(
    'the converter',
    () => AppRouter.router.go(AppRouter.settingsPath),
  ),
};
