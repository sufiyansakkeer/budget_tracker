import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/loan.dart';
import '../../domain/entities/loan_failure.dart';
import '../../domain/services/loan_budgets.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/usecases/get_loan_budgets_usecase.dart';
import '../../domain/usecases/get_loans_usecase.dart';
import '../../domain/usecases/manage_loan_usecase.dart';

enum LoanFormStatus { loading, ready, notFound, failed }

class LoanFormState extends Equatable {
  final LoanFormStatus status;

  /// The loan being edited, as stored; null for a new one.
  final LoanLedger? original;

  /// Every loan and the budgets it can touch; set once ready.
  final LoanBudgets? budgets;
  final List<LoanPerson> people;

  /// What a new loan starts in.
  final String currency;
  final bool saving;

  /// Why the last save was refused. A new one each time, so the same words
  /// twice are said twice.
  final LoanFailure? failure;
  final LoanLedger? saved;

  const LoanFormState({
    this.status = LoanFormStatus.loading,
    this.original,
    this.budgets,
    this.people = const [],
    this.currency = '',
    this.saving = false,
    this.failure,
    this.saved,
  });

  LoanFormState copyWith({
    bool? saving,
    LoanFailure? Function()? failure,
    LoanLedger? saved,
  }) => LoanFormState(
    status: status,
    original: original,
    budgets: budgets,
    people: people,
    currency: currency,
    saving: saving ?? this.saving,
    failure: failure == null ? this.failure : failure(),
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [
    status,
    original,
    budgets,
    people,
    currency,
    saving,
    failure,
    saved,
  ];
}

/// Loads what the loan form needs and saves the loan.
class LoanFormCubit extends Cubit<LoanFormState> {
  final GetLoansUseCase _loans;
  final GetLoanBudgetsUseCase _budgets;
  final ManageLoanUseCase _manage;

  /// What a new loan starts in without an active budget.
  final String Function() _appCurrency;

  LoanFormCubit({
    required GetLoansUseCase loans,
    required GetLoanBudgetsUseCase budgets,
    required ManageLoanUseCase manage,
    required String Function() appCurrency,
  }) : _loans = loans,
       _budgets = budgets,
       _manage = manage,
       _appCurrency = appCurrency,
       super(const LoanFormState());

  /// [loanId] set edits that loan; otherwise the form starts a new one.
  Future<void> load({String? loanId}) async {
    if (state.status != LoanFormStatus.loading) emit(const LoanFormState());
    try {
      final budgets = await _budgets();
      final people = await _loans.people();
      if (isClosed) return;
      final original = loanId == null
          ? null
          : budgets.loans.where((l) => l.loan.id == loanId).firstOrNull;
      if (loanId != null && original == null) {
        emit(const LoanFormState(status: LoanFormStatus.notFound));
        return;
      }
      final active = budgets.byId(budgets.activeId);
      emit(
        LoanFormState(
          status: LoanFormStatus.ready,
          original: original,
          budgets: budgets,
          people: people,
          currency: active?.currency ?? _appCurrency(),
        ),
      );
    } catch (e) {
      debugPrint('[error] Opening the loan form: $e');
      if (!isClosed) emit(const LoanFormState(status: LoanFormStatus.failed));
    }
  }

  /// Creates or updates the loan. The page says so and tells the buses.
  Future<void> save(LoanDraft draft) async {
    if (state.saving || state.saved != null) return;
    emit(state.copyWith(saving: true, failure: () => null));
    final result = state.original == null
        ? await _manage.create(draft)
        : await _manage.update(draft);
    if (isClosed) return;
    emit(switch (result) {
      LoanSuccess(:final data) => state.copyWith(saving: false, saved: data),
      LoanError(:final failure) => state.copyWith(
        saving: false,
        failure: () => failure,
      ),
    });
  }
}
