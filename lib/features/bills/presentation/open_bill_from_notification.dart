import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/open_route_from_notification.dart';
import '../../../core/widgets/app_snack.dart';
import '../../plan/presentation/plan_tab.dart';
import '../../settings/domain/services/notification_service.dart';
import '../domain/entities/bill_entity.dart';
import '../domain/repository/bill_repository.dart';
import 'pages/bill_details_screen.dart';
import '../../../l10n/l10n.dart';

/// Said on Bills when a reminder's bill was deleted since it was set. The
/// reminder carries only the bill's id, and a deleted bill's row is gone,
/// so the notice can't name it.
String get deletedBillNotice => L10n.current.billDeletedSinceReminder;

/// Opens the bill a reminder is about, for a tap on the reminder: its page
/// over whatever is open, so Back returns to where the person was, with
/// Mark paid as the one filled action ([BillDetailsScreen.fromReminder]).
/// The reminder's Mark paid opens the bill's pay sheet too.
///
/// A reminder shown before reminders carried the bill's id names it by its
/// notification id ([BillReminderTap.notificationId]). A bill deleted since
/// the reminder was set opens Bills (unless something is open, which comes
/// back as it was) with [deletedBillNotice].
Future<void> openBillFromNotification(
  BillReminderTap tap, {
  BillRepository? bills,
  GoRouter? router,
  GlobalKey<NavigatorState>? navigatorKey,
}) async {
  final repository = bills ?? getIt<BillRepository>();
  final BillEntity? bill;
  try {
    bill = switch (tap) {
      BillReminderTap(:final billId?) => await repository.getBillById(billId),
      BillReminderTap(:final notificationId?) =>
        (await repository.getBills())
            .where((b) => b.notificationId == notificationId)
            .firstOrNull,
      _ => null,
    };
  } catch (e) {
    debugPrint('[error] Reading the bill of a reminder: $e');
    // The page shows its own "Couldn't open this bill" with Try again.
    final id = tap.billId;
    if (id != null) {
      openRouteFromNotification(
        BillDetailsScreen.reminderLocation(id, pay: tap.pay),
        router: router,
        navigatorKey: navigatorKey,
      );
    }
    return;
  }

  if (bill != null) {
    openRouteFromNotification(
      BillDetailsScreen.reminderLocation(bill.id, pay: tap.pay),
      router: router,
      navigatorKey: navigatorKey,
    );
    return;
  }

  runWhenAppShows('Bills', () {
    AppRouter.openTodayUnlessSomethingIsOpen(
      route: PlanTab.bills.location,
      router: router,
    );
    final context = (navigatorKey ?? AppRouter.rootNavigatorKey).currentContext;
    final messenger = context == null
        ? null
        : ScaffoldMessenger.maybeOf(context);
    if (messenger != null) AppSnack.showOn(messenger, deletedBillNotice);
  }, navigatorKey: navigatorKey);
}
