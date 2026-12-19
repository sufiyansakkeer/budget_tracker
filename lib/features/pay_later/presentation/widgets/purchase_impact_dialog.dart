import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../domain/entities/purchase_change_impact.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// Asked before an edit or delete takes payment money off a purchase on a
/// tab (spec §5, "Never silent"): it says where that money goes.
abstract final class PurchaseImpactDialog {
  /// Shown when an edit of a purchase known to be on a tab can't check its
  /// payments; the change is not made.
  static String get checkFailed => _t.payLaterImpactCheckFailed;

  /// Shown when a delete can't read whether the expense is on a tab. The
  /// delete is not made, and the copy assumes no tab: most expenses are
  /// on none.
  static String get deleteCheckFailed => _t.payLaterImpactDeleteFailed;

  /// Shown when saving an edit can't read whether the expense is on a tab;
  /// nothing is saved. Neutral for the same reason.
  static String get saveCheckFailed => _t.payLaterImpactSaveFailed;

  static AppLocalizations get _t => L10n.current;

  /// True when the user goes ahead.
  static Future<bool> show(
    BuildContext context, {
    required PurchaseChangeImpact impact,
    required bool deleting,
  }) {
    return ConfirmationDialog.show(
      context: context,
      title: deleting
          ? _t.payLaterImpactDeleteTitle
          : _t.payLaterImpactSaveTitle,
      message: message(impact, deleting: deleting),
      confirmLabel: deleting ? _t.commonDelete : _t.commonSave,
      cancelLabel: _t.commonCancel,
      isDestructive: deleting,
    );
  }

  /// E.g. "OMR 2.000 already paid on this purchase will go towards "Lunch"
  /// on 3 Nov." or "… will stay on the tab as credit." When a lower amount
  /// keeps part of it paid: "OMR 2.000 already paid on this purchase: OMR
  /// 1.000 stays paid, and OMR 1.000 will go towards …".
  @visibleForTesting
  static String message(PurchaseChangeImpact impact, {required bool deleting}) {
    final math = MoneyMath.forCurrency(impact.currency);
    String money(double amount) =>
        CurrencyFormatter.format(amount, code: impact.currency);
    final freedUnits = math.toUnits(impact.paidOnIt);
    final staysUnits = math.toUnits(impact.paidBefore) - freedUnits;
    final keepsPart = staysUnits > 0;
    final paid = _t.payLaterImpactPaid(
      money(keepsPart ? impact.paidBefore : impact.paidOnIt),
    );
    final moves = impact.movesTo;
    final keepsCredit = impact.becomesCredit > 0;
    final moved = math.toAmount(math.sumUnits([for (final m in moves) m.$2]));
    final towards = moves.isEmpty ? '' : _targets(moves);

    final String outcome;
    if (keepsPart) {
      // Each part is named: what stays, what moves, what becomes credit.
      final stays = _t.payLaterImpactStays(money(math.toAmount(staysUnits)));
      if (moves.isEmpty) {
        outcome = _t.payLaterImpactKeepCredit(
          paid,
          stays,
          money(impact.paidOnIt),
        );
      } else if (!keepsCredit) {
        outcome = _t.payLaterImpactKeepMove(
          paid,
          stays,
          money(impact.paidOnIt),
          towards,
        );
      } else {
        outcome = _t.payLaterImpactKeepMoveCredit(
          paid,
          stays,
          money(moved),
          towards,
          money(impact.becomesCredit),
        );
      }
    } else if (moves.isEmpty) {
      outcome = _t.payLaterImpactCreditOnly(paid);
    } else if (!keepsCredit) {
      outcome = _t.payLaterImpactMoveOnly(paid, towards);
    } else {
      outcome = _t.payLaterImpactMoveCredit(
        paid,
        money(moved),
        towards,
        money(impact.becomesCredit),
      );
    }
    return deleting ? _t.payLaterImpactNoUndo(outcome) : outcome;
  }

  /// The purchases money goes towards. Purchases that would read the same
  /// (same day, same note) share one label ("your 2 Nov purchases"), so a
  /// label never repeats.
  static String _targets(List<(ExpenseEntity, double)> moves) {
    final groups = <String, List<ExpenseEntity>>{};
    for (final (purchase, _) in moves) {
      final day = AppDates.day(purchase.date);
      final note = purchase.note?.trim() ?? '';
      groups.putIfAbsent('$day\u0000$note', () => []).add(purchase);
    }
    final labels = [for (final group in groups.values) _describe(group)];
    final firstCount = groups.values.first.length;
    return switch (labels.length) {
      1 => labels.first,
      2 => _t.payLaterNamesTwo(labels.first, labels[1]),
      _ => _t.payLaterTargetsMore(labels.first, moves.length - firstCount),
    };
  }

  /// One label for purchases with the same day and note.
  static String _describe(List<ExpenseEntity> same) {
    final purchase = same.first;
    final day = AppDates.day(purchase.date);
    final note = purchase.note?.trim();
    final several = same.length > 1;
    if (note == null || note.isEmpty) {
      return several
          ? _t.payLaterYourDayPurchases(day)
          : _t.payLaterYourDayPurchase(day);
    }
    return several
        ? _t.payLaterYourNotePurchases(note, day)
        : _t.payLaterNoteOn(note, day);
  }
}
