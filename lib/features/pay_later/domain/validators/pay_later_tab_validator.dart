import '../../../../core/dates/calendar_dates.dart';
import '../entities/pay_later_tab.dart';
import '../entities/settle_rhythm.dart';
import '../../../../l10n/l10n.dart';

/// Checks a [PayLaterTab] before it is saved (spec §3).
abstract final class PayLaterTabValidator {
  /// The user-facing message for the first problem, or null when valid.
  ///
  /// A manual settle date in the past is only refused on [isCreate]. An
  /// edit accepts any date, past ones included, so a tab whose date has
  /// passed still saves when only its name or reminder changes (it then
  /// asks for its next settle-up date, spec §4).
  static String? validate(
    PayLaterTab tab, {
    required DateTime today,
    required bool isCreate,
  }) {
    final name = tab.name.trim();
    if (name.isEmpty || name.length > 100) {
      return L10n.current.payLaterNameError;
    }
    if (tab.currency.trim().isEmpty) return L10n.current.payLaterChooseCurrency;
    switch (tab.rhythm) {
      case OnDemand():
        break;
      case EveryDays(:final days):
        if (days < 1 || days > 365) {
          return L10n.current.payLaterDaysError;
        }
      case MonthlyDay(:final day):
        if (day < 1 || day > 31) {
          return L10n.current.payLaterMonthDayError;
        }
      case ManualDate(:final nextSettleDate):
        if (isCreate &&
            nextSettleDate != null &&
            nextSettleDate.dateOnly.isBefore(today.dateOnly)) {
          return L10n.current.payLaterSettleDateNotPast;
        }
    }
    if (tab.reminderOffsetDays < 0 || tab.reminderOffsetDays > 7) {
      return L10n.current.payLaterReminderRange;
    }
    return null;
  }
}
