import '../entities/expense_category.dart';
import '../entities/expense_entity.dart';
import '../entities/expense_tag.dart';

/// Searches expenses by note, category name, tags and amount.
///
/// Matching is case-insensitive. Returns a new list containing only
/// expenses that match the query. An empty/blank query returns all expenses.
///
/// A query starting with "#" searches tags only, the way tags are shown
/// ("#work" finds "work", "#Work" and "Work"). A number also matches whole
/// amounts, its currency sign and commas ignored ("120" finds ₹120 and
/// ₹120.50, not ₹1,200), and still finds names that contain it.
class SearchExpensesUseCase {
  const SearchExpensesUseCase();

  List<ExpenseEntity> call({
    required List<ExpenseEntity> expenses,
    required List<ExpenseCategory> categories,
    required String query,
  }) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return List.of(expenses);
    }
    if (tagQuery(query) != null) {
      return expenses.where((e) => matchedTag(e, query) != null).toList();
    }
    final amount = amountQuery(query);

    final categoryNameById = <String, String>{
      for (final category in categories)
        category.id: category.name.toLowerCase(),
    };

    bool matches(ExpenseEntity expense) {
      final note = expense.note?.toLowerCase() ?? '';
      if (note.contains(trimmed)) return true;

      final categoryName = categoryNameById[expense.categoryId] ?? '';
      if (categoryName.contains(trimmed)) return true;

      for (final tag in expense.tags) {
        if (tag.toLowerCase().contains(trimmed)) return true;
      }
      return amount != null && matchesAmount(expense, amount);
    }

    return expenses.where(matches).toList();
  }

  /// The tag a "#" search looks for, compared as [ExpenseTag.key] ("#Work"
  /// → "work"), or null when [query] doesn't start with "#".
  static String? tagQuery(String query) {
    final trimmed = query.trim();
    return trimmed.startsWith('#') ? ExpenseTag.key(trimmed) : null;
  }

  /// The expense's tag a "#" search for [query] matches, as shown
  /// ("Work"), or null. Tags starting with the typed words match, so the
  /// list follows the typing; a tag typed in full comes first.
  static String? matchedTag(ExpenseEntity expense, String query) {
    final key = tagQuery(query);
    if (key == null) return null;
    String? starts;
    for (final tag in expense.tags) {
      final k = ExpenseTag.key(tag);
      if (k == key) return ExpenseTag.shown(tag);
      if (starts == null && k.startsWith(key)) starts = ExpenseTag.shown(tag);
    }
    return starts;
  }

  /// The amount a number search looks for, its currency sign, "Rs",
  /// commas and spaces ignored ("₹1,200" → 1200), or null when [query] is
  /// not a number.
  static double? amountQuery(String query) {
    final bare = query
        .trim()
        .replaceFirst(RegExp(r'^rs\.?', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\p{Sc}₠-⃏,\s]', unicode: true), '');
    if (!RegExp(r'^\d+(\.\d*)?$').hasMatch(bare)) return null;
    return double.parse(bare.endsWith('.') ? '${bare}0' : bare);
  }

  /// Whether [expense] is an amount search's match: the whole amount for a
  /// whole number (120 matches 120 and 120.50, not 1,200), the amount
  /// itself for a number with decimals.
  static bool matchesAmount(ExpenseEntity expense, double value) {
    if (value == value.truncateToDouble()) {
      return expense.amount.floorToDouble() == value;
    }
    return (expense.amount * 1000).round() == (value * 1000).round();
  }
}
