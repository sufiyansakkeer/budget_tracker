import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/open_route_from_notification.dart';
import 'loan_routes.dart';

/// Opens [loanId]'s page over the current screen, for a tap on its
/// reminder; see [openRouteFromNotification] for a tap that launched the
/// app.
void openLoanFromNotification(
  String loanId, {
  GoRouter? router,
  GlobalKey<NavigatorState>? navigatorKey,
}) => openRouteFromNotification(
  LoanRoutes.loan(loanId),
  router: router,
  navigatorKey: navigatorKey,
);
