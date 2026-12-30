import 'package:equatable/equatable.dart';

/// Which way the money went first.
enum LoanDirection {
  /// The user gave money and is owed it.
  lent('lent'),

  /// The user received money and owes it.
  borrowed('borrowed');

  /// Stored value.
  final String key;

  const LoanDirection(this.key);

  static LoanDirection? fromKey(Object? key) {
    for (final direction in values) {
      if (direction.key == key) return direction;
    }
    return null;
  }
}

/// Someone money was lent to or borrowed from.
class LoanPerson extends Equatable {
  /// The longest [name] kept.
  static const int maxName = 100;

  final String id;
  final String name;

  /// Free text: a phone number, an email.
  final String? contact;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LoanPerson({
    required this.id,
    required this.name,
    this.contact,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Whether [typed] names this person: case and outer spaces don't matter.
  bool isNamed(String typed) =>
      name.trim().toLowerCase() == typed.trim().toLowerCase();

  @override
  List<Object?> get props => [id, name, contact, createdAt, updatedAt];
}

/// Money lent to, or borrowed from, one person. The amount and every
/// movement live in the loan's entries; `LoanLedger` works out the rest.
class Loan extends Equatable {
  final String id;
  final LoanPerson person;
  final LoanDirection direction;

  /// ISO code; fixed once something was repaid or let go.
  final String currency;
  final DateTime? dueDate;
  final String? note;

  /// The budget keeping money aside to pay this back. Borrowed only.
  final String? setAsideBudgetId;

  /// Set aside whenever a budget can ([LoanSetAside]); false once the
  /// person turned it off for this loan.
  final bool wantsSetAside;
  final bool reminderEnabled;

  /// Days before the due date for the first reminder; 0 = only on the day.
  final int reminderOffsetDays;

  /// When it was cancelled: it left every figure but keeps its history.
  final DateTime? cancelledAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Loan({
    required this.id,
    required this.person,
    required this.direction,
    required this.currency,
    this.dueDate,
    this.note,
    this.setAsideBudgetId,
    this.wantsSetAside = true,
    this.reminderEnabled = false,
    this.reminderOffsetDays = 1,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isLent => direction == LoanDirection.lent;
  bool get isCancelled => cancelledAt != null;

  Loan copyWith({
    LoanPerson? person,
    LoanDirection? direction,
    String? currency,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? note,
    bool clearNote = false,
    String? setAsideBudgetId,
    bool clearSetAside = false,
    bool? wantsSetAside,
    bool? reminderEnabled,
    int? reminderOffsetDays,
    DateTime? cancelledAt,
    bool clearCancelled = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Loan(
    id: id,
    person: person ?? this.person,
    direction: direction ?? this.direction,
    currency: currency ?? this.currency,
    dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
    note: clearNote ? null : note ?? this.note,
    setAsideBudgetId: clearSetAside
        ? null
        : setAsideBudgetId ?? this.setAsideBudgetId,
    wantsSetAside: wantsSetAside ?? this.wantsSetAside,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderOffsetDays: reminderOffsetDays ?? this.reminderOffsetDays,
    cancelledAt: clearCancelled ? null : cancelledAt ?? this.cancelledAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    person,
    direction,
    currency,
    dueDate,
    note,
    setAsideBudgetId,
    wantsSetAside,
    reminderEnabled,
    reminderOffsetDays,
    cancelledAt,
    createdAt,
    updatedAt,
  ];
}
