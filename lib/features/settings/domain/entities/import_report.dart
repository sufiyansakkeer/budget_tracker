import 'package:equatable/equatable.dart';

/// What an import did, counted honestly: what was added or updated, and
/// what was skipped and why. Settings words its message from this, so a
/// re-import that adds nothing is never reported as a success.
class ImportReport extends Equatable {
  /// Expenses added.
  final int imported;

  /// Expenses already on this device that a data file (JSON) updated.
  final int updated;

  /// Rows skipped because the same expense is already on this device (its
  /// id matched), or appeared earlier in the same file.
  final int duplicates;

  /// Rows skipped because their amount or date could not be read, or is one
  /// the app's forms refuse (too large, finer than the currency, a future
  /// date).
  final int unreadable;

  /// Rows skipped because their currency differs from the budget they
  /// belong to, or no budget uses it. Amounts are never moved into another
  /// currency.
  final int otherCurrency;

  /// Of the rows [imported], those dated outside every budget's period in
  /// their currency: they are kept, but no budget's totals count them.
  final int outsidePeriod;

  /// The ids of the expenses added, so Undo takes exactly those back out.
  final List<String> addedExpenseIds;

  /// The added expenses, by the budget they went into.
  final List<ImportedGroup> groups;

  /// What a data file (JSON) did to each other kind of record.
  final ImportedKind budgets;
  final ImportedKind bills;
  final ImportedKind payLaterTabs;
  final ImportedKind categories;

  /// Loans, named by the person.
  final ImportedKind loans;

  /// People whose loan stayed as this device has it: with the file's
  /// repayments added, more would be repaid than was lent.
  final List<String> loansKept;

  /// Bills the file added or updated that are set aside from a budget.
  final List<ImportedSetAside> setAside;

  /// Whether the import only added expenses, so taking them back out puts
  /// everything as it was. A file that updated or added anything else
  /// can't be undone honestly.
  final bool undoable;

  const ImportReport({
    this.imported = 0,
    this.updated = 0,
    this.duplicates = 0,
    this.unreadable = 0,
    this.otherCurrency = 0,
    this.outsidePeriod = 0,
    this.addedExpenseIds = const [],
    this.groups = const [],
    this.budgets = const ImportedKind(),
    this.bills = const ImportedKind(),
    this.payLaterTabs = const ImportedKind(),
    this.categories = const ImportedKind(),
    this.loans = const ImportedKind(),
    this.loansKept = const [],
    this.setAside = const [],
    this.undoable = false,
  });

  /// Rows that were not written.
  int get skipped => duplicates + unreadable + otherCurrency;

  /// Whether anything but expenses was added or updated.
  bool get changedOtherKinds =>
      !budgets.isEmpty ||
      !bills.isEmpty ||
      !payLaterTabs.isEmpty ||
      !categories.isEmpty ||
      !loans.isEmpty;

  @override
  List<Object?> get props => [
    imported,
    updated,
    duplicates,
    unreadable,
    otherCurrency,
    outsidePeriod,
    addedExpenseIds,
    groups,
    budgets,
    bills,
    payLaterTabs,
    categories,
    loans,
    loansKept,
    setAside,
    undoable,
  ];
}

/// The expenses an import added to one budget.
class ImportedGroup extends Equatable {
  final String budgetId;
  final String budgetName;
  final String currency;

  /// Each added expense's date.
  final List<DateTime> dates;
  final double total;

  const ImportedGroup({
    required this.budgetId,
    required this.budgetName,
    required this.currency,
    required this.dates,
    required this.total,
  });

  int get count => dates.length;

  @override
  List<Object?> get props => [budgetId, budgetName, currency, dates, total];
}

/// The records of one kind an import added, and those it replaced with a
/// newer copy, by name.
class ImportedKind extends Equatable {
  final List<String> added;
  final List<String> updated;

  const ImportedKind({this.added = const [], this.updated = const []});

  bool get isEmpty => added.isEmpty && updated.isEmpty;

  @override
  List<Object?> get props => [added, updated];
}

/// A bill an import brought in that is set aside from a budget.
class ImportedSetAside extends Equatable {
  final String bill;
  final double amount;
  final String currency;
  final String budget;

  const ImportedSetAside({
    required this.bill,
    required this.amount,
    required this.currency,
    required this.budget,
  });

  @override
  List<Object?> get props => [bill, amount, currency, budget];
}
