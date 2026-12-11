import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/domain/entities/budget_entity.dart';
import '../../../core/navigation/push_unique.dart';
import '../domain/services/next_period_dates.dart';

/// "Start new budget period": a new budget that carries on from one that ended,
/// with the same amount, currency and set-asides, starting the day after it
/// ends. The one entry point for every screen that offers it.
abstract final class StartNextPeriod {
  /// The budget form, prefilled from [budgetId]'s budget.
  static String location(String budgetId) =>
      '/app/budgets/create?next=${Uri.encodeQueryComponent(budgetId)}';

  /// Opens the budget form prefilled with the period after [budgetId]'s,
  /// then, once it is created, the new budget's details. Completes with the
  /// new budget's id, or null when the form was left without creating one.
  /// [context] must be under the app's router and outlive the form (a
  /// screen, not a sheet that closes).
  static Future<String?> open(BuildContext context, String budgetId) async {
    final created = await context.pushUnique<Object?>(location(budgetId));
    if (created is! String || !context.mounted) return null;
    unawaited(context.pushUnique('/app/budgets/$created'));
    return created;
  }

  /// The period after [budget]'s ([NextPeriodDates.after]).
  static ({DateTime start, DateTime end}) datesAfter(BudgetEntity budget) =>
      NextPeriodDates.after(budget);

  /// The period [budget]'s next one runs if it starts on [today] instead
  /// ([NextPeriodDates.from]).
  static ({DateTime start, DateTime end}) datesFrom(
    BudgetEntity budget,
    DateTime today,
  ) => NextPeriodDates.from(budget, today);
}
