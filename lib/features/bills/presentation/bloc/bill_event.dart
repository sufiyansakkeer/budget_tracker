import 'package:equatable/equatable.dart';

import '../../domain/entities/bill_entity.dart';
import '../../domain/entities/bill_enums.dart';
import 'bill_state.dart';

abstract class BillEvent extends Equatable {
  const BillEvent();

  @override
  List<Object?> get props => [];
}

/// Loads all bills from the database.
class BillLoadAll extends BillEvent {
  const BillLoadAll();
}

/// Loads a single bill by id (for details/edit).
class BillLoadById extends BillEvent {
  final String id;

  const BillLoadById(this.id);

  @override
  List<Object?> get props => [id];
}

/// Creates a new bill.
class BillCreate extends BillEvent {
  final BillEntity bill;

  const BillCreate(this.bill);

  @override
  List<Object?> get props => [bill];
}

/// Updates an existing bill.
class BillUpdate extends BillEvent {
  final BillEntity bill;

  const BillUpdate(this.bill);

  @override
  List<Object?> get props => [bill];
}

/// Deletes a bill by id.
class BillDelete extends BillEvent {
  final String id;

  const BillDelete(this.id);

  @override
  List<Object?> get props => [id];
}

/// Marks a bill as paid (or advances if recurring).
class BillMarkPaid extends BillEvent {
  final String billId;

  const BillMarkPaid(this.billId);

  @override
  List<Object?> get props => [billId];
}

/// Pays a bill and records the payment as an expense in one step (the
/// bill advances or is marked paid, and the expense is written atomically).
///
/// The pay sheet passes what was settled there: the [amount] paid, the
/// [date] it was paid, the [budgetId] it comes from and the expense's
/// [categoryId] (each null for the default), and the [notice] the Undo
/// notice ends with (what today looks like after it). With [asExpense] the
/// amount is recorded as a plain expense and the bill stays as it is.
class BillPayWithExpense extends BillEvent {
  final String billId;
  final double? amount;
  final DateTime? date;
  final String? budgetId;
  final String? categoryId;
  final BillPaidNotice? notice;
  final bool asExpense;

  const BillPayWithExpense(
    this.billId, {
    this.amount,
    this.date,
    this.budgetId,
    this.categoryId,
    this.notice,
    this.asExpense = false,
  });

  @override
  List<Object?> get props => [
    billId,
    amount,
    date,
    budgetId,
    categoryId,
    notice,
    asExpense,
  ];
}


/// Marks a paid bill as unpaid.
class BillMarkUnpaid extends BillEvent {
  final String billId;

  const BillMarkUnpaid(this.billId);

  @override
  List<Object?> get props => [billId];
}

/// Undoes the last mark paid, pay & record or delete: puts the bill and its
/// payment history back as they were and deletes the expense it recorded.
class BillUndoRequested extends BillEvent {
  final BillUndo undo;

  const BillUndoRequested(this.undo);

  @override
  List<Object?> get props => [undo];
}

/// Changes the active filter.
class BillFilterChanged extends BillEvent {
  final BillFilter filter;

  const BillFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

/// Changes the search query.
class BillSearchChanged extends BillEvent {
  final String query;

  const BillSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

/// Refreshes the bills list.
class BillRefresh extends BillEvent {
  const BillRefresh();
}

/// Clears transient messages.
class BillClearMessage extends BillEvent {
  const BillClearMessage();
}
