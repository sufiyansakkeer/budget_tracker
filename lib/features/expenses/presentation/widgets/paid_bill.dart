import 'package:flutter/foundation.dart';

import '../../../../core/di/injection.dart';
import '../../../bills/domain/entities/bill_failure.dart';
import '../../../bills/domain/usecases/get_bill_by_id_usecase.dart';
import '../../domain/entities/expense_entity.dart';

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

  static String moveHint(String title) =>
      'Paid bill: $title. Moving it unlinks it from the bill.';

  /// Under Move on its details: a move can't be put back on the bill.
  static const String moveRowHint = 'Unlinks the bill. Can’t be undone.';

  /// What deleting or moving a bill payment does, said once, under the
  /// bill it is about: "If you delete or move this expense, Gas cylinder
  /// stays paid. ₹950 goes back to Free to spend and today’s amount
  /// becomes ₹911.36." [amount] is the payment, formatted; [today] the
  /// engine's change to today ("Today’s amount becomes ", "₹911.36"), null
  /// when today doesn't change (the payment is outside a running period),
  /// and then the money sentence is left out too.
  static String effectHint(
    String title, {
    required String amount,
    ({String lead, String figure})? today,
  }) {
    final paid = 'If you delete or move this expense, $title stays paid.';
    if (today == null) return paid;
    final lead = today.lead;
    final change = '${lead[0].toLowerCase()}${lead.substring(1)}';
    return '$paid $amount goes back to Free to spend and $change'
        '${today.figure}.';
  }

  /// The long-press sheet's Delete hint, worded as on the details:
  /// "Gas cylinder stays paid." (The sheet doesn't read today's figures.)
  static String deleteHint(String title) => '$title stays paid.';
}
