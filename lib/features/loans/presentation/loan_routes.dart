import 'package:flutter/widgets.dart';

import '../../../core/navigation/push_unique.dart';
import '../../plan/presentation/plan_tab.dart';
import '../domain/entities/loan.dart';

/// Where the loan pages live.
abstract final class LoanRoutes {
  static const String path = '/app/loans';

  static String loan(String id) => '$path/$id';

  /// The Loans tab, on [side].
  static String tab(LoanDirection side) =>
      '${PlanTab.loans.location}&side=${side.key}';

  static Future<void> open(BuildContext context, String id) =>
      context.pushUnique(loan(id));

  static Future<void> search(BuildContext context) =>
      context.pushUnique('$path/search');

  static Future<void> edit(BuildContext context, String id) =>
      context.pushUnique('$path/$id/edit');

  /// The form, on [side]. Comes back with the side saved, or null.
  static Future<LoanDirection?> add(BuildContext context, LoanDirection side) =>
      context.pushUnique<LoanDirection>('$path/new?side=${side.key}');
}
