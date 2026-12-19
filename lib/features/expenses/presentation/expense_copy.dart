import '../../../l10n/l10n.dart';

/// The expense messages shared by the bloc, the details screen and the
/// Spending tab, in the app's language (lib/l10n/).
abstract final class ExpenseCopy {
  static AppLocalizations get _t => L10n.current;

  static String get openFailed => _t.expenseOpenFailed;
  static String get chooseBudgetFirst => _t.expenseChooseBudgetFirst;
  static String get added => _t.expenseAdded;
  static String get saveFailed => _t.expenseSaveFailed;
  static String get updated => _t.expenseUpdated;
  static String get changesFailed => _t.expenseChangesFailed;
  static String get deleteFailed => _t.expenseDeleteFailed;
  static String get deleted => _t.expenseDeleted;
  static String get back => _t.expenseBack;
  static String get restoreFailed => _t.expenseRestoreFailed;
}
