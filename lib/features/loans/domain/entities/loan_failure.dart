/// Typed errors returned by loan use cases instead of throwing.
enum LoanErrorType {
  notFound,
  invalidInput,

  /// More than what is still owed.
  tooMuch,

  /// The loan has repayments, so this can't be done to it.
  hasRepayments,

  /// The budget can't take this movement (its dates or currency).
  budgetRefused,
  databaseFailure,
}

class LoanFailure {
  final LoanErrorType type;
  final String message;

  const LoanFailure({required this.type, required this.message});
}

/// Result of a loan use case.
sealed class LoanResult<T> {
  const LoanResult();
}

class LoanSuccess<T> extends LoanResult<T> {
  final T data;

  const LoanSuccess(this.data);
}

class LoanError<T> extends LoanResult<T> {
  final LoanFailure failure;

  const LoanError(this.failure);
}
