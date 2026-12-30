import 'package:equatable/equatable.dart';

/// What a loan entry records.
enum LoanEntryKind {
  /// The original amount. Exactly one per loan.
  principal('principal'),

  /// Money paid back, either way.
  repayment('repayment'),

  /// The part that won't be paid back. No money moves.
  writtenOff('written_off');

  /// Stored value.
  final String key;

  const LoanEntryKind(this.key);

  static LoanEntryKind? fromKey(Object? key) {
    for (final kind in values) {
      if (kind.key == key) return kind;
    }
    return null;
  }
}

/// One movement of a loan. Never an expense and never income.
class LoanEntry extends Equatable {
  final String id;
  final String loanId;
  final LoanEntryKind kind;

  /// Above zero, in the loan's currency.
  final double amount;
  final DateTime date;

  /// The budget the money left or reached; null = not from a budget.
  final String? budgetId;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LoanEntry({
    required this.id,
    required this.loanId,
    required this.kind,
    required this.amount,
    required this.date,
    this.budgetId,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  LoanEntry copyWith({
    double? amount,
    DateTime? date,
    String? budgetId,
    bool clearBudget = false,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => LoanEntry(
    id: id,
    loanId: loanId,
    kind: kind,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    budgetId: clearBudget ? null : budgetId ?? this.budgetId,
    note: clearNote ? null : note ?? this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    loanId,
    kind,
    amount,
    date,
    budgetId,
    note,
    createdAt,
    updatedAt,
  ];
}
