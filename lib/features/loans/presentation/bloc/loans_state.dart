import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/budget_entity.dart';
import '../../domain/entities/loan.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loans_overview.dart';

enum LoansStatus { loading, loaded, error }

class LoansState extends Equatable {
  final LoansStatus status;

  /// Every loan, cancelled ones included, worked out for [today].
  final List<LoanLedger> loans;

  /// Every budget, to name the ones money left or reached.
  final List<BudgetEntity> budgets;
  final DateTime? today;

  /// The side the overview shows; null until one is chosen, which shows
  /// the side that has loans.
  final LoanDirection? chosenSide;
  final LoanFilter filter;

  const LoansState({
    this.status = LoansStatus.loading,
    this.loans = const [],
    this.budgets = const [],
    this.today,
    this.chosenSide,
    this.filter = LoanFilter.all,
  });

  LoanDirection get side =>
      chosenSide ??
      (loans.isNotEmpty && loans.every((l) => !l.loan.isLent)
          ? LoanDirection.borrowed
          : LoanDirection.lent);

  LoanLedger? byId(String id) {
    for (final l in loans) {
      if (l.loan.id == id) return l;
    }
    return null;
  }

  String? budgetName(String? id) {
    for (final b in budgets) {
      if (b.id == id) return b.name;
    }
    return null;
  }

  LoansState copyWith({
    LoansStatus? status,
    List<LoanLedger>? loans,
    List<BudgetEntity>? budgets,
    DateTime? today,
    LoanDirection? chosenSide,
    LoanFilter? filter,
  }) => LoansState(
    status: status ?? this.status,
    loans: loans ?? this.loans,
    budgets: budgets ?? this.budgets,
    today: today ?? this.today,
    chosenSide: chosenSide ?? this.chosenSide,
    filter: filter ?? this.filter,
  );

  @override
  List<Object?> get props => [
    status,
    loans,
    budgets,
    today,
    chosenSide,
    filter,
  ];
}
