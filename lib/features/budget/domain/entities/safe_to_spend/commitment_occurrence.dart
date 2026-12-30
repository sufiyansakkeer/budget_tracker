import 'package:equatable/equatable.dart';

/// One unpaid bill occurrence, or one borrowed loan still to be paid back,
/// set aside from a budget.
///
/// Primitives only, so the budget domain never depends on the bills or loans
/// feature; the dashboard's occurrence enumerator builds these from bills.
class CommitmentOccurrence extends Equatable {
  /// The bill, or for a loan a key no bill has.
  final String billId;

  /// The borrowed loan this pays back; `null` for a bill.
  final String? loanId;

  /// The bill's name, or who the money goes back to.
  final String title;

  /// Amount in the budget's currency.
  final double amount;
  final DateTime dueDate;

  /// Due before today (for a running budget: possibly before the period
  /// started). Still owed, and paid from this budget.
  final bool isOverdue;

  const CommitmentOccurrence({
    required this.billId,
    required this.title,
    required this.amount,
    required this.dueDate,
    this.isOverdue = false,
  }) : loanId = null;

  /// Borrowed money set aside until it is paid back.
  const CommitmentOccurrence.loan({
    required String this.loanId,
    required this.title,
    required this.amount,
    required this.dueDate,
    this.isOverdue = false,
  }) : billId = 'loan:$loanId';

  bool get isLoan => loanId != null;

  @override
  List<Object?> get props => [
    billId,
    loanId,
    title,
    amount,
    dueDate,
    isOverdue,
  ];
}
