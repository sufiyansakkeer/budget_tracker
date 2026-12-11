import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../domain/entities/expense_entity.dart';

/// The question before an expense is deleted, from a swipe, its long-press
/// actions, its details or a screen reader's Delete action:
///
///   Delete Lunch?
///   ₹120 for Food, today at 1:10 PM.
///   Left today becomes ₹688.18.
///
/// Keep holds the focus; Delete is the ink button (crimson is kept for
/// over). With an [origin] the dialog grows out of the row it is about.
/// The delete itself still offers Undo after.
abstract final class DeleteExpenseDialog {
  static const String keep = 'Keep';
  static const String delete = 'Delete';

  /// "Delete Lunch?", or "Delete this expense?" when it has no name.
  static String title(String name) =>
      name.isEmpty ? 'Delete this expense?' : 'Delete $name?';

  /// What a delete does to today, from the engine's figures [before] and
  /// [after] the delete: an expense dated today changes what is left today
  /// ("Left today becomes ", "₹688.18"); one from another day of the
  /// period (or a bill payment) changes today's amount ("Today’s amount
  /// becomes ", "₹911.36"). Null when today doesn't change.
  static ({String lead, String figure})? effect(
    SafeToSpendEntity before,
    SafeToSpendEntity after,
  ) {
    final code = after.currency;
    final money = MoneyMath.forCurrency(code);
    bool same(double a, double b) => money.toUnits(a) == money.toUnits(b);
    if (!same(before.dailySafeToSpend, after.dailySafeToSpend)) {
      return (
        lead: 'Today’s amount becomes ',
        figure: LineCopy.safeFull(after.dailySafeToSpend, code),
      );
    }
    if (after.overToday > 0) {
      if (same(before.overToday, after.overToday)) return null;
      return (
        lead: 'Over today becomes ',
        figure: LineCopy.amount(after.overToday, code),
      );
    }
    if (before.overToday <= 0 &&
        same(before.remainingToday, after.remainingToday)) {
      return null;
    }
    return (
      lead: 'Left today becomes ',
      figure: LineCopy.safeFull(after.remainingToday, code),
    );
  }

  /// " for Food, today at 1:10 PM.": what follows the amount. The category
  /// is left out when it is already the name; the time when none was set.
  static String facts(
    BuildContext context,
    ExpenseEntity expense, {
    required String name,
    required String? categoryName,
    DateTime? now,
  }) {
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    final day = DateUtils.dateOnly(expense.date);
    final when = day == today
        ? 'today'
        : day == today.subtract(const Duration(days: 1))
        ? 'yesterday'
        : AppDates.weekday(expense.date, now: today);
    final category = categoryName == null || categoryName == name
        ? ''
        : ' for $categoryName';
    final time = expense.hasTime
        ? ' at ${AppDates.time(context, expense.time)}'
        : '';
    return '$category, $when$time.';
  }

  /// Asks; true when the user chose Delete. [name] is the expense's note
  /// or its category's name; [before]/[after] the engine's figures for the
  /// line about today (left out when null or unchanged).
  static Future<bool> show(
    BuildContext context, {
    required ExpenseEntity expense,
    required String name,
    required String? categoryName,
    required String? currency,
    ({SafeToSpendEntity before, SafeToSpendEntity after})? today,
    Offset? origin,
  }) async {
    final amount = AppMoney.format(expense.amount, currency: currency);
    final facts = DeleteExpenseDialog.facts(
      context,
      expense,
      name: name,
      categoryName: categoryName,
    );
    final change = today == null ? null : effect(today.before, today.after);
    final result = await AppDialog.show<bool>(
      context: context,
      origin: origin,
      builder: (dc) {
        final theme = Theme.of(dc);
        final ink = theme.colorScheme.onSurface;
        final muted = theme.colorScheme.onSurfaceVariant;
        final figure = AppTypography.figureAt(
          dc.appTypography.moneyBody,
          size: 15,
          weight: FontWeight.w700,
        ).copyWith(color: ink);
        final body = TextStyle(fontSize: 15, height: 1.45, color: ink);
        return AlertDialog(
          key: const Key('deleteExpenseDialog'),
          title: Text(title(name)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: amount, style: figure),
                    TextSpan(text: facts),
                  ],
                ),
                style: body,
                semanticsLabel: CurrencyFormatter.speechLabel('$amount$facts'),
              ),
              if (change != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text.rich(
                  key: const Key('deleteExpenseEffect'),
                  TextSpan(
                    children: [
                      TextSpan(text: change.lead),
                      TextSpan(text: change.figure, style: figure),
                      const TextSpan(text: '.'),
                    ],
                  ),
                  style: body.copyWith(color: muted),
                  semanticsLabel: CurrencyFormatter.speechLabel(
                    '${change.lead}${change.figure}.',
                  ),
                ),
              ],
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          actions: [
            TextButton(
              key: const Key('deleteExpenseKeep'),
              autofocus: true,
              onPressed: () => Navigator.of(dc).pop(false),
              child: const Text(keep),
            ),
            FilledButton(
              key: const Key('deleteExpenseConfirm'),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: theme.scaffoldBackgroundColor,
              ),
              onPressed: () => Navigator.of(dc).pop(true),
              child: const Text(delete),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}
