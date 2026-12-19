/// Bill status, category, and recurrence type enumerations.
library;

import '../../../../l10n/l10n.dart';

/// Display status of a bill — calculated from isPaid + dueDate, never persisted.
enum BillStatus { upcoming, dueToday, overdue, paid }

/// Category of a bill.
enum BillCategory {
  rent,
  utilities,
  electricity,
  water,
  internet,
  phone,
  emi,
  insurance,
  subscription,
  education,
  healthcare,
  government,
  creditCard,
  other,
}

/// Recurrence type for recurring bills.
enum RecurrenceType { none, weekly, monthly, yearly }

/// Human-readable labels for bill categories.
extension BillCategoryLabel on BillCategory {
  String get label {
    final t = L10n.current;
    return switch (this) {
      BillCategory.rent => t.billCategoryRent,
      BillCategory.utilities => t.billCategoryUtilities,
      BillCategory.electricity => t.billCategoryElectricity,
      BillCategory.water => t.billCategoryWater,
      BillCategory.internet => t.billCategoryInternet,
      BillCategory.phone => t.billCategoryPhone,
      BillCategory.emi => t.billCategoryEmi,
      BillCategory.insurance => t.billCategoryInsurance,
      BillCategory.subscription => t.billCategorySubscription,
      BillCategory.education => t.billCategoryEducation,
      BillCategory.healthcare => t.billCategoryHealthcare,
      BillCategory.government => t.billCategoryGovernment,
      BillCategory.creditCard => t.billCategoryCreditCard,
      BillCategory.other => t.billCategoryOther,
    };
  }
}

/// Human-readable labels for recurrence types.
extension RecurrenceTypeLabel on RecurrenceType {
  String get label {
    final t = L10n.current;
    return switch (this) {
      RecurrenceType.none => t.repeatOneTime,
      RecurrenceType.weekly => t.repeatWeekly,
      RecurrenceType.monthly => t.repeatMonthly,
      RecurrenceType.yearly => t.repeatYearly,
    };
  }
}

/// Filter options for the bills list, one per section of the list (in the
/// same order and with the same names) plus two cross-cutting ones.
///
/// [dueSoon]: unpaid, not overdue and due today or within the next six days;
/// [later]: unpaid and due after that.
/// [notLinked]: bills without a budget, so nothing is set aside for them.
enum BillFilter { all, overdue, dueSoon, later, paid, recurring, notLinked }

extension BillFilterLabel on BillFilter {
  /// Sentence case, and the same words as the list's section titles.
  String get label {
    final t = L10n.current;
    return switch (this) {
      BillFilter.all => t.billsFilterAll,
      BillFilter.overdue => t.billsFilterOverdue,
      BillFilter.dueSoon => t.billsFilterDueSoon,
      BillFilter.later => t.billsFilterLater,
      BillFilter.paid => t.billsFilterPaid,
      BillFilter.recurring => t.billsFilterRecurring,
      BillFilter.notLinked => t.billsFilterNotLinked,
    };
  }
}
