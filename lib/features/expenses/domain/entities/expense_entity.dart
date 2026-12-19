import 'package:equatable/equatable.dart';

/// Immutable expense entity used across the app.
class ExpenseEntity extends Equatable {
  final String id;
  final String budgetId;
  final double amount;
  final String categoryId;
  final String? note;
  final DateTime date;

  /// The clock time; when [hasTime] is false, [date]'s midnight, kept only
  /// so the expense sorts.
  final DateTime time;

  /// False when no clock time was given (an expense added for an earlier
  /// day): screens then show the day alone, never an invented time.
  final bool hasTime;
  final String? receiptImagePath;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The bill whose occurrence this expense settled when that occurrence was
  /// set aside in this expense's budget (committed spending); null for plain
  /// spending. Written only when the expense is created by paying a bill and
  /// cleared when the expense moves to another budget — never copied by a
  /// duplicate and never written by an edit.
  final String? billId;

  /// Added from the tile's Quick add over the lock screen (outside: P5):
  /// Activity marks it "Added while locked". Kept by an edit and a move;
  /// never copied by a duplicate.
  final bool addedWhileLocked;

  const ExpenseEntity({
    required this.id,
    required this.budgetId,
    required this.amount,
    required this.categoryId,
    this.note,
    required this.date,
    required this.time,
    this.hasTime = true,
    this.receiptImagePath,
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
    this.billId,
    this.addedWhileLocked = false,
  });

  ExpenseEntity copyWith({
    String? id,
    String? budgetId,
    double? amount,
    String? categoryId,
    String? note,
    bool clearNote = false,
    DateTime? date,
    DateTime? time,
    bool? hasTime,
    String? receiptImagePath,
    bool clearReceiptImagePath = false,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? billId,
    bool clearBillId = false,
    bool? addedWhileLocked,
  }) {
    return ExpenseEntity(
      id: id ?? this.id,
      budgetId: budgetId ?? this.budgetId,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      note: clearNote ? null : (note ?? this.note),
      date: date ?? this.date,
      time: time ?? this.time,
      hasTime: hasTime ?? this.hasTime,
      receiptImagePath: clearReceiptImagePath
          ? null
          : (receiptImagePath ?? this.receiptImagePath),
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      billId: clearBillId ? null : (billId ?? this.billId),
      addedWhileLocked: addedWhileLocked ?? this.addedWhileLocked,
    );
  }

  @override
  List<Object?> get props => [
    id,
    budgetId,
    amount,
    categoryId,
    note,
    date,
    time,
    hasTime,
    receiptImagePath,
    tags,
    createdAt,
    updatedAt,
    billId,
    addedWhileLocked,
  ];
}
