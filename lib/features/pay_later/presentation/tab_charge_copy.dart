import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../dashboard/presentation/line/line_copy.dart';

/// Every string of the "Check the total" sheet, its notices and the payment
/// sheet's bridge to it. A tab can be with anyone (a shop, a friend, a
/// colleague), so the other side is "they" and never named by kind.
/// Figures come formatted.
abstract final class TabChargeCopy {
  /// The tab screen's link that opens the sheet.
  static const link = 'Total is different?';

  static const title = 'Check the total';
  static String subtitle(String tab, String owed) => '$tab · You owe $owed';

  static const fieldLabel = 'What they say you owe';

  /// The compare row under the field: "This tab ⃄7.000", "Difference +⃄0.600".
  static String thisTab(String owed) => 'This tab $owed';
  static const difference = 'Difference';

  // ── Nothing typed ───────────────────────────────────────────────────────
  static const emptyHint = 'Type the total they gave you.';
  static const addTheDifference = 'Add the difference';

  // ── More than the tab ───────────────────────────────────────────────────
  /// "Counted as Food spending today." / "… on Mon 14 Dec."
  static String counted(String category, String day) =>
      'Counted as $category spending $day.';
  static const today = 'today';
  static String onDay(String day) => 'on $day';
  static const changeDate = 'Change the date';
  static const chargeDateHelp = 'Charged on';

  /// What the charge does to today's amount.
  static String leftToday(SafeToSpendEntity before, SafeToSpendEntity after) {
    String safe(double v) => LineCopy.safeFull(v, after.currency);
    String over(double v) => LineCopy.amount(v, after.currency);
    if (before.overToday > 0) {
      return "You're already over today: ${over(before.overToday)} becomes "
          '${over(after.overToday)}.';
    }
    if (after.overToday > 0) {
      return "Left today goes to ${safe(0)}, and you're "
          '${over(after.overToday)} over today.';
    }
    return 'Left today goes from ${safe(before.remainingToday)} to '
        '${safe(after.remainingToday)}.';
  }

  static const noBudget =
      'This charge needs a budget in the same currency as the tab.';

  static const reasonLabel = "What's it for? (optional)";
  static const delivery = 'Delivery';
  static const serviceCharge = 'Service charge';
  static const other = 'Other';

  /// The charge's description when no reason, or Other, is chosen.
  static const extraCharge = 'Extra charge';

  static String addCharge(String amount) => 'Add $amount charge';
  static String addAndSettle(String total) => 'Add and settle up $total';

  // ── Much more than the tab ──────────────────────────────────────────────
  static const bigWarning = "That's more than double the tab. Check the total.";
  static const totalIsRight = 'The total is right';
  static const checkTheAmount = 'Check the amount';
  static const bigChecked = "More than double the tab. You've checked it.";

  // ── Less than the tab ───────────────────────────────────────────────────
  static String less(String amount) =>
      "$amount less than the tab. A purchase may be wrong, or a payment "
      "wasn't recorded. Tap the wrong one to fix it.";
  static const showPurchases = 'Show the purchases';
  static String recordPayment(String amount) => 'Record a $amount payment';
  static const keepAsIs = 'Keep the tab as it is';

  // ── The same ────────────────────────────────────────────────────────────
  static const same = 'Same as the tab. Nothing to change.';
  static const done = 'Done';

  // ── Saving ──────────────────────────────────────────────────────────────
  static const adding = 'Adding…';
  static const saveFailed =
      "Couldn't add the charge. The tab hasn't changed. Try again.";

  /// "Delivery added. Book club now owes ⃄7.600."
  static String added(String note, String tab, String owed) =>
      '$note added. $tab now owes $owed.';

  /// "Delivery added and Book club settled: ⃄7.600. Undo takes back both."
  static String addedAndSettled(String note, String tab, String paid) =>
      '$note added and $tab settled: $paid. Undo takes back both.';

  /// The charge is in, the payment isn't.
  static String settleFailed(String note) =>
      "$note added, but settling up didn't work. Try Settle up again.";

  static const undoFailed = "Couldn't undo. Try again.";

  // ── The payment sheet's bridge ──────────────────────────────────────────
  /// A payment above what the tab owes.
  static String bridge(String extra) =>
      '$extra more than this tab. If something was added, add it as a '
      'charge first.';
  static String payOnly(String owed) => 'Pay $owed only';
}
