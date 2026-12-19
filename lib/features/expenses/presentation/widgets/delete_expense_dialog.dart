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
import '../../../../l10n/l10n.dart';
import '../../domain/entities/expense_entity.dart';
import '../history/activity_copy.dart';

/// Which of today's figures a delete changes.
enum DeleteEffectKind { todaysAmount, overToday, leftToday }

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
  static AppLocalizations get _t => L10n.current;

  static String get keep => _t.commonKeep;
  static String get delete => _t.commonDelete;

  /// "Delete Lunch?", or "Delete this expense?" when it has no name.
  static String title(String name) =>
      name.isEmpty ? _t.expenseDeleteTitleUnnamed : _t.expenseDeleteTitle(name);

  /// "Left today becomes [figure].", the sentence for [kind].
  static String effectSentence(DeleteEffectKind kind, String figure) =>
      switch (kind) {
        DeleteEffectKind.todaysAmount => _t.expenseEffectTodaysAmount(figure),
        DeleteEffectKind.overToday => _t.expenseEffectOverToday(figure),
        DeleteEffectKind.leftToday => _t.expenseEffectLeftToday(figure),
      };

  /// What a delete does to today, from the engine's figures [before] and
  /// [after] the delete: an expense dated today changes what is left today
  /// (leftToday, "₹688.18"); one from another day of the period (or a bill
  /// payment) changes today's amount (todaysAmount, "₹911.36"). Null when
  /// today doesn't change.
  static ({DeleteEffectKind kind, String figure})? effect(
    SafeToSpendEntity before,
    SafeToSpendEntity after,
  ) {
    final code = after.currency;
    final money = MoneyMath.forCurrency(code);
    bool same(double a, double b) => money.toUnits(a) == money.toUnits(b);
    if (!same(before.dailySafeToSpend, after.dailySafeToSpend)) {
      return (
        kind: DeleteEffectKind.todaysAmount,
        figure: LineCopy.safeFull(after.dailySafeToSpend, code),
      );
    }
    if (after.overToday > 0) {
      if (same(before.overToday, after.overToday)) return null;
      return (
        kind: DeleteEffectKind.overToday,
        figure: LineCopy.amount(after.overToday, code),
      );
    }
    if (before.overToday <= 0 &&
        same(before.remainingToday, after.remainingToday)) {
      return null;
    }
    return (
      kind: DeleteEffectKind.leftToday,
      figure: LineCopy.safeFull(after.remainingToday, code),
    );
  }

  /// "₹120 for Food, today at 1:10 PM.", with [ActivityCopy.slot] 0 where
  /// the amount goes. The category is left out when it is already the
  /// name; the time when none was set.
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
        ? _t.addSpokenToday
        : day == today.subtract(const Duration(days: 1))
        ? _t.addSpokenYesterday
        : AppDates.weekday(expense.date, now: today);
    final category = categoryName == null || categoryName == name
        ? null
        : categoryName;
    final time = expense.hasTime ? AppDates.time(context, expense.time) : null;
    final amount = ActivityCopy.slot(0);
    return switch ((category, time)) {
      (null, null) => _t.expenseFacts(amount, when),
      (null, final time?) => _t.expenseFactsTime(amount, when, time),
      (final category?, null) => _t.expenseFactsCategory(
        amount,
        category,
        when,
      ),
      (final category?, final time?) => _t.expenseFactsCategoryTime(
        amount,
        category,
        when,
        time,
      ),
    };
  }

  /// [sentence]'s spans, with [value] (slot 0) drawn in [style].
  static List<InlineSpan> _spans(
    String sentence,
    String value,
    TextStyle style,
  ) => [
    for (final piece in ActivityCopy.pieces(sentence))
      piece.slot == null
          ? TextSpan(text: piece.text)
          : TextSpan(text: value, style: style),
  ];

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
    final changeSentence = change == null
        ? null
        : effectSentence(change.kind, ActivityCopy.slot(0));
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
                TextSpan(children: _spans(facts, amount, figure)),
                style: body,
                semanticsLabel: CurrencyFormatter.speechLabel(
                  facts.replaceFirst(ActivityCopy.slot(0), amount),
                ),
              ),
              if (change != null && changeSentence != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text.rich(
                  key: const Key('deleteExpenseEffect'),
                  TextSpan(
                    children: _spans(changeSentence, change.figure, figure),
                  ),
                  style: body.copyWith(color: muted),
                  semanticsLabel: CurrencyFormatter.speechLabel(
                    effectSentence(change.kind, change.figure),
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
              child: Text(keep),
            ),
            FilledButton(
              key: const Key('deleteExpenseConfirm'),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: theme.scaffoldBackgroundColor,
              ),
              onPressed: () => Navigator.of(dc).pop(true),
              child: Text(delete),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}
