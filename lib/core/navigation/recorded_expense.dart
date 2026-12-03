import 'package:flutter/foundation.dart';

/// The expense just added, for the one note Plan → Budget or Reports says
/// when its figures land (C4 spec §5 demos 4 and 5): "Dinner ₹250
/// recorded. …". Only adding sets it (quick add and the full form's create
/// path, beside [AddSuccessSignal]); edits, deletes and imports never do.
@immutable
class RecordedExpense {
  final String expenseId;
  final String budgetId;

  /// What it was: its note, or its category's name; may be empty.
  final String title;
  final double amount;

  /// The budget's currency; null when unknown.
  final String? currency;

  /// When it was added: a note is only said for a fresh one.
  final DateTime at;

  const RecordedExpense({
    required this.expenseId,
    required this.budgetId,
    required this.title,
    required this.amount,
    required this.currency,
    required this.at,
  });
}

/// A one-shot slot for [RecordedExpense]: set when an expense is added,
/// read and cleared by the screen that says the note.
abstract final class RecordedExpenseSlot {
  /// The app's one slot.
  static final ValueNotifier<RecordedExpense?> instance = ValueNotifier(null);

  /// How long an added expense waits to be said; older ones are ignored.
  static const Duration fresh = Duration(seconds: 10);

  /// The clock the freshness is read from (tests replace it).
  static DateTime Function() clock = DateTime.now;

  /// Records [expense] as just added.
  static void record(RecordedExpense expense) => instance.value = expense;
}
