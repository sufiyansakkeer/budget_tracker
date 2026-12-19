import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/dates/calendar_dates.dart';
import '../../../core/domain/entities/budget_entity.dart';
import '../../../core/navigation/push_unique.dart';
import '../domain/services/budget_names.dart';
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
  ///
  /// [toHome] (opened from Home's ending): a period that starts today goes
  /// back to Home, which hands the ended period over to it (the spec's
  /// "one line, handed over"), instead of opening its details.
  static Future<String?> open(
    BuildContext context,
    String budgetId, {
    bool toHome = false,
  }) async {
    _toHome = toHome ? budgetId : null;
    final Object? created;
    try {
      created = await context.pushUnique<Object?>(location(budgetId));
    } finally {
      if (_toHome == budgetId) _toHome = null;
    }
    final handed = _handedOver;
    _handedOver = null;
    if (created is! String || !context.mounted) return null;
    if (handed != created) {
      unawaited(context.pushUnique('/app/budgets/$created'));
    }
    return created;
  }

  static String? _toHome;
  static String? _handedOver;

  /// Whether the form for the period after [endedId] was opened from Home
  /// ([open]'s `toHome`).
  static bool returnsHome(String? endedId) =>
      endedId != null && _toHome == endedId;

  /// The form handed [id] over to Home: [open] doesn't open its details.
  static void handedOver(String id) => _handedOver = id;

  /// The period after [budget]'s ([NextPeriodDates.after]).
  static ({DateTime start, DateTime end}) datesAfter(BudgetEntity budget) =>
      NextPeriodDates.after(budget);

  /// The period [budget]'s next one runs if it starts on [today] instead
  /// ([NextPeriodDates.from]).
  static ({DateTime start, DateTime end}) datesFrom(
    BudgetEntity budget,
    DateTime today,
  ) => NextPeriodDates.from(budget, today);

  /// The dates the form opens on for [budget]'s next period: [datesAfter],
  /// unless that period is already over on [today], when it starts today
  /// on the same length ([datesFrom]) so it never opens on past dates. A
  /// next period under way keeps its dates, so spending since its first day
  /// still counts. [passed] is the period that was skipped, if any.
  static ({
    DateTime start,
    DateTime end,
    ({DateTime start, DateTime end})? passed,
  })
  datesFor(BudgetEntity budget, DateTime today) {
    final after = datesAfter(budget);
    if (!after.end.isBefore(today.dateOnly)) {
      return (start: after.start, end: after.end, passed: null);
    }
    final from = datesFrom(budget, today);
    return (start: from.start, end: from.end, passed: after);
  }

  /// The budget that already carries on from [ended], if any, so Start
  /// isn't offered twice. Nothing records where a budget came from, so a
  /// budget carries on when it isn't archived, has the same currency,
  /// starts after [ended] ends, and has the name Start would give it for
  /// its own dates ([BudgetNames.next]: November is followed by December,
  /// "Household" stays "Household"), whether it took the next dates or
  /// started later from that day. A budget with its own name ("Personal")
  /// over the same days never counts. The earliest one wins.
  static BudgetEntity? carriedOnBy(
    BudgetEntity ended,
    Iterable<BudgetEntity> budgets,
  ) {
    final end = ended.endDate.dateOnly;
    BudgetEntity? found;
    for (final b in budgets) {
      if (b.id == ended.id || b.isArchived) continue;
      if (b.currency != ended.currency) continue;
      final start = b.startDate.dateOnly;
      if (!start.isAfter(end)) continue;
      final name = BudgetNames.next(ended, b.startDate, b.endDate).trim();
      if (b.name.trim() != name) continue;
      if (found == null || start.isBefore(found.startDate.dateOnly)) found = b;
    }
    return found;
  }
}
