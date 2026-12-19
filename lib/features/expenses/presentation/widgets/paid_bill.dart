import 'package:flutter/foundation.dart';

import '../../../../core/di/injection.dart';
import '../../../bills/domain/entities/bill_failure.dart';
import '../../../bills/domain/usecases/get_bill_by_id_usecase.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/expense_entity.dart';
import 'delete_expense_dialog.dart';

/// The bill an expense paid, for "Paid bill: Rent" on its details and in
/// its move and delete hints.
///
/// Deleting the expense leaves the bill paid; moving it to another budget
/// unlinks it from the bill (it becomes plain spending there).
abstract final class PaidBill {
  /// The title of the bill [expense] paid; null when it paid none, or the
  /// bill is gone or can't be read.
  static Future<String?> titleOf(ExpenseEntity expense) async {
    final id = expense.billId;
    if (id == null) return null;
    try {
      final result = await getIt<GetBillByIdUseCase>()(id);
      return switch (result) {
        BillSuccess(:final data) => data.title,
        _ => null,
      };
    } catch (e) {
      debugPrint('[error] Reading the bill an expense paid: $e');
      return null;
    }
  }

  static AppLocalizations get _t => L10n.current;

  static String moveHint(String title) => _t.expensePaidBillMoveHint(title);

  /// Under Move on its details: a move can't be put back on the bill.
  static String get moveRowHint => _t.expensePaidBillMoveRowHint;

  /// What deleting or moving a bill payment does, said once, under the
  /// bill it is about: "If you delete or move this expense, Gas cylinder
  /// stays paid. ₹950 goes back to Free to spend and today’s amount
  /// becomes ₹911.36." [amount] is the payment, formatted; [today] the
  /// engine's change to today (todaysAmount, "₹911.36"), null
  /// when today doesn't change (the payment is outside a running period),
  /// and then the money sentence is left out too.
  static String effectHint(
    String title, {
    required String amount,
    ({DeleteEffectKind kind, String figure})? today,
  }) {
    final paid = _t.expenseBillStaysPaidIf(title);
    if (today == null) return paid;
    final back = switch (today.kind) {
      DeleteEffectKind.todaysAmount => _t.expenseBillBackTodaysAmount(
        amount,
        today.figure,
      ),
      DeleteEffectKind.overToday => _t.expenseBillBackOverToday(
        amount,
        today.figure,
      ),
      DeleteEffectKind.leftToday => _t.expenseBillBackLeftToday(
        amount,
        today.figure,
      ),
    };
    return '$paid $back';
  }

  /// The long-press sheet's Delete hint, worded as on the details:
  /// "Gas cylinder stays paid." (The sheet doesn't read today's figures.)
  static String deleteHint(String title) => _t.expenseBillStaysPaid(title);
}
