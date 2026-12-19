import '../../../l10n/l10n.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../dashboard/presentation/line/line_copy.dart';

/// Every string of the "Check the total" sheet, its notices and the payment
/// sheet's bridge to it. A tab can be with anyone (a shop, a friend, a
/// colleague), so the other side is "they" and never named by kind.
/// Figures come formatted.
abstract final class TabChargeCopy {
  static AppLocalizations get _t => L10n.current;

  /// The tab screen's link that opens the sheet.
  static String get link => _t.payLaterChargeLink;

  static String get title => _t.payLaterChargeTitle;
  static String subtitle(String tab, String owed) =>
      _t.payLaterTabYouOwe(tab, owed);

  static String get fieldLabel => _t.payLaterChargeFieldLabel;

  /// The compare row under the field: "This tab ⃄7.000", "Difference +⃄0.600".
  static String thisTab(String owed) => _t.payLaterChargeThisTab(owed);
  static String get difference => _t.payLaterChargeDifference;

  // ── Nothing typed ───────────────────────────────────────────────────────
  static String get emptyHint => _t.payLaterChargeEmptyHint;
  static String get addTheDifference => _t.payLaterChargeAddDifference;

  // ── More than the tab ───────────────────────────────────────────────────
  /// "Counted as Food spending today." / "… on Mon 14 Dec."
  static String counted(String category, String day) =>
      _t.payLaterChargeCounted(category, day);
  static String get today => _t.payLaterToday;
  static String onDay(String day) => _t.payLaterChargeOnDay(day);
  static String get changeDate => _t.payLaterChargeChangeDate;
  static String get chargeDateHelp => _t.payLaterChargeDateHelp;

  /// What the charge does to today's amount.
  static String leftToday(SafeToSpendEntity before, SafeToSpendEntity after) {
    String safe(double v) => LineCopy.safeFull(v, after.currency);
    String over(double v) => LineCopy.amount(v, after.currency);
    if (before.overToday > 0) {
      return _t.payLaterChargeAlreadyOver(
        over(before.overToday),
        over(after.overToday),
      );
    }
    if (after.overToday > 0) {
      return _t.payLaterChargeGoesOver(safe(0), over(after.overToday));
    }
    return _t.payLaterChargeLeftToday(
      safe(before.remainingToday),
      safe(after.remainingToday),
    );
  }

  static String get noBudget => _t.payLaterChargeNoBudget;

  static String get reasonLabel => _t.payLaterChargeReasonLabel;
  static String get delivery => _t.payLaterChargeDelivery;
  static String get serviceCharge => _t.payLaterChargeService;
  static String get other => _t.payLaterChargeOther;

  /// The charge's description when no reason, or Other, is chosen.
  static String get extraCharge => _t.payLaterChargeExtra;

  static String addCharge(String amount) => _t.payLaterChargeAdd(amount);
  static String addAndSettle(String total) =>
      _t.payLaterChargeAddAndSettle(total);

  // ── Much more than the tab ──────────────────────────────────────────────
  static String get bigWarning => _t.payLaterChargeBigWarning;
  static String get totalIsRight => _t.payLaterChargeTotalIsRight;
  static String get checkTheAmount => _t.payLaterChargeCheckAmount;
  static String get bigChecked => _t.payLaterChargeBigChecked;

  // ── Less than the tab ───────────────────────────────────────────────────
  static String less(String amount) => _t.payLaterChargeLess(amount);
  static String get showPurchases => _t.payLaterChargeShowPurchases;
  static String recordPayment(String amount) =>
      _t.payLaterChargeRecordPayment(amount);
  static String get keepAsIs => _t.payLaterChargeKeepAsIs;

  // ── The same ────────────────────────────────────────────────────────────
  static String get same => _t.payLaterChargeSame;
  static String get done => _t.commonDone;

  // ── Saving ──────────────────────────────────────────────────────────────
  static String get adding => _t.payLaterChargeAdding;
  static String get saveFailed => _t.payLaterChargeSaveFailed;

  /// "Delivery added. Book club now owes ⃄7.600."
  static String added(String note, String tab, String owed) =>
      _t.payLaterChargeAdded(note, tab, owed);

  /// "Delivery added and Book club settled: ⃄7.600. Undo takes back both."
  static String addedAndSettled(String note, String tab, String paid) =>
      _t.payLaterChargeAddedAndSettled(note, tab, paid);

  /// The charge is in, the payment isn't.
  static String settleFailed(String note) =>
      _t.payLaterChargeSettleFailed(note);

  static String get undoFailed => _t.payLaterCouldntUndo;

  // ── The payment sheet's bridge ──────────────────────────────────────────
  /// A payment above what the tab owes.
  static String bridge(String extra) => _t.payLaterChargeBridge(extra);
  static String payOnly(String owed) => _t.payLaterChargePayOnly(owed);
}
