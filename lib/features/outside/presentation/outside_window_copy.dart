import '../../../core/dates/date_range_format.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../dashboard/presentation/line/line_copy.dart';
import '../../expenses/presentation/quick_add/add_copy.dart';
import '../../../l10n/l10n.dart';
import '../outside_copy.dart';

/// The words Monivo's outside window draws itself (the shortcuts' card and
/// the lock), composed from [OutsideCopy] and the app's own copy.
abstract final class OutsideWindowCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  /// The card's name for a screen reader: the app's name, the same in
  /// every language.
  static const String cardLabel = 'Monivo';

  /// The card's first frame, while the save runs: "Adding Lunch ₹120…".
  static String adding(String title, double value, String currency) =>
      _t.outsideAdding(_item(title, value, currency));

  /// Nothing was recorded: "Lunch ₹120 wasn’t added".
  static String notAdded(String title, double value, String currency) =>
      _t.outsideNotAdded(_item(title, value, currency));

  static String get noBudget => _t.outsideWindowNoBudget;

  /// "December ended on 30 Nov. Start its next period in Monivo."
  static String ended(String name, DateTime end) =>
      _t.outsideWindowEnded(name, AppDates.dayMonth(end));

  /// "January starts on 1 Jan."
  static String notStarted(String name, DateTime start) =>
      _t.outsideWindowNotStarted(name, AppDates.dayMonth(start));

  /// A shortcut made for another day (it updates at midnight).
  static String get staleDay => _t.outsideStaleDay;

  static String get openMonivo => _t.outsideOpenMonivo;
  static String get tryAgain => _t.commonTryAgain;
  static String get change => _t.commonChange;

  /// "Ravi’s canteen now ₹1,300".
  static String tabNow(String name, double owed, String currency) =>
      _t.outsideTabNow(
        OutsideCopy.curly(name),
        OutsideCopy.amount(owed, currency),
      );

  /// Over today, how it is shared: "The overspend is shared by the next 21
  /// days, so tomorrow is about ₹861.90."; null when not over or the
  /// engine states no spread.
  static String? overNote(SafeToSpendEntity after) {
    final share = AddCopy.overShare(after);
    if (share == null) return null;
    final tomorrow = after.tomorrowIfNoMoreSpending;
    if (tomorrow == null) return share;
    final lead = share.endsWith('.') || share.endsWith('।')
        ? share.substring(0, share.length - 1)
        : share;
    return _t.outsideOverNote(
      lead,
      LineCopy.safeFull(tomorrow, after.currency),
    );
  }

  static String get undoFailed => _t.outsideUndoFailed;

  /// The lock in the window: Back or this leaves without adding.
  static String get notNow => _t.commonNotNow;
  static String get unlock => _t.outsideUnlock;

  static String _item(String title, double value, String currency) =>
      '${title.isEmpty ? '' : '$title '}${OutsideCopy.amount(value, currency)}';
}
