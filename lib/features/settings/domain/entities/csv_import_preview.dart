import 'package:equatable/equatable.dart';

/// Why a spreadsheet row won't come in.
enum CsvSkip {
  /// The same expense (its id) is already in Monivo, or earlier in the file.
  alreadyHere,

  /// The amount cell is empty.
  noAmount,

  /// The amount or date can't be read, or is one the forms refuse (too
  /// large, finer than the currency, a future date), or the tags are bad.
  unreadable,

  /// In a currency no budget uses, or not the one of the budget it names.
  /// Amounts are never converted.
  otherCurrency,
}

/// A budget a spreadsheet's rows can go into.
class CsvImportBudget extends Equatable {
  final String id;
  final String name;
  final String currency;
  final double amount;
  final DateTime startDate;
  final DateTime endDate;
  final bool isArchived;

  const CsvImportBudget({
    required this.id,
    required this.name,
    required this.currency,
    required this.amount,
    required this.startDate,
    required this.endDate,
    this.isArchived = false,
  });

  /// Whether [date]'s day falls inside this budget's period.
  bool holds(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  @override
  List<Object?> get props => [
    id,
    name,
    currency,
    amount,
    startDate,
    endDate,
    isArchived,
  ];
}

/// One spreadsheet row that passed every check, waiting to be written.
class CsvImportRow extends Equatable {
  /// The row's number in the spreadsheet (the header is a row too).
  final int row;
  final String? id;
  final double amount;
  final String categoryId;

  /// The budget the row names (an export's `budgetId`), if this phone has it.
  final String? budgetId;

  /// The row's `currency` cell, upper case.
  final String? currency;
  final String? note;
  final DateTime date;
  final DateTime time;
  final bool hasTime;
  final String tags;

  /// The export's `addedWhileLocked` cell (outside: P5); false without one.
  final bool addedWhileLocked;

  const CsvImportRow({
    required this.row,
    required this.id,
    required this.amount,
    required this.categoryId,
    required this.budgetId,
    required this.currency,
    required this.note,
    required this.date,
    required this.time,
    required this.hasTime,
    required this.tags,
    this.addedWhileLocked = false,
  });

  /// Free to go into the budget the person picks: it names none.
  bool get isFree => budgetId == null;

  @override
  List<Object?> get props => [
    row,
    id,
    amount,
    categoryId,
    budgetId,
    currency,
    note,
    date,
    time,
    hasTime,
    tags,
    addedWhileLocked,
  ];
}

/// A spreadsheet read and checked, before anything is written: the rows
/// that will come in, the rows that won't (with their numbers), and the
/// budgets the free rows can go into.
class CsvImportPreview extends Equatable {
  /// The budget made for rows when this phone has none.
  static const String newBudget = '';

  final String path;
  final List<CsvImportRow> rows;

  /// Row numbers skipped, by reason, in file order.
  final Map<CsvSkip, List<int>> skipped;

  /// Every budget on this phone.
  final List<CsvImportBudget> budgets;

  const CsvImportPreview({
    required this.path,
    required this.rows,
    this.skipped = const {},
    this.budgets = const [],
  });

  /// The free rows' currency, when every free row that names one names
  /// the same; null when none does or they differ.
  String? get freeCurrency {
    final named = {
      for (final r in rows)
        if (r.isFree && r.currency != null) r.currency!,
    };
    return named.length == 1 ? named.single : null;
  }

  bool get hasFreeRows => rows.any((r) => r.isFree);

  /// The budgets the free rows can go into: those not archived (any, when
  /// all are), in the free rows' currency when they name one.
  List<CsvImportBudget> get targets {
    final open = budgets.where((b) => !b.isArchived).toList();
    final pool = open.isEmpty ? budgets : open;
    final currency = freeCurrency;
    if (currency == null) return pool;
    return pool.where((b) => b.currency.toUpperCase() == currency).toList();
  }

  /// How many free rows [b]'s dates hold.
  int covered(CsvImportBudget b) =>
      rows.where((r) => r.isFree && b.holds(r.date)).length;

  /// Where the free rows go unless the person changes it: the budget whose
  /// dates hold the most of them, the newest on a tie. Null with no target.
  CsvImportBudget? get defaultTarget {
    CsvImportBudget? best;
    var bestCount = -1;
    for (final b in targets) {
      final n = covered(b);
      if (n > bestCount ||
          (n == bestCount && b.startDate.isAfter(best!.startDate))) {
        best = b;
        bestCount = n;
      }
    }
    return best;
  }

  CsvImportBudget? budgetById(String id) {
    for (final b in budgets) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Where each row goes with the free rows going into [targetId] (the
  /// [defaultTarget] when null).
  CsvImportPlan plan([String? targetId]) {
    final target = targetId == null
        ? defaultTarget
        : (budgetById(targetId) ?? defaultTarget);
    final firstCurrency = rows.map((r) => r.currency).nonNulls.firstOrNull;
    final into = <CsvImportRow, String>{};
    final otherCurrency = <int>[];
    final outside = <int>[];
    for (final r in rows) {
      final String? id;
      if (r.budgetId != null) {
        id = r.budgetId;
      } else if (budgets.isEmpty) {
        // A budget is made for them, in the first currency the file names.
        id = r.currency == null || r.currency == firstCurrency
            ? newBudget
            : null;
      } else if (target != null &&
          (r.currency == null || r.currency == target.currency.toUpperCase())) {
        id = target.id;
      } else if (r.currency == null) {
        id = target?.id ?? _anyBudget();
      } else {
        id = _budgetForCurrency(r.currency!, r.date);
      }
      if (id == null) {
        otherCurrency.add(r.row);
        continue;
      }
      into[r] = id;
      final b = budgetById(id);
      if (id == newBudget
          ? !_thisMonth(r.date)
          : (b != null && !b.holds(r.date))) {
        outside.add(r.row);
      }
    }
    return CsvImportPlan(
      target: target,
      into: into,
      otherCurrencyRows: otherCurrency,
      outsideRows: outside,
      newBudgetCurrency: firstCurrency,
    );
  }

  /// Whether [date] falls in this month, the period of a budget made for
  /// the rows.
  static bool _thisMonth(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  /// The newest budget not archived, else the newest.
  String? _anyBudget() {
    final open = budgets.where((b) => !b.isArchived).toList();
    final pool = [...(open.isEmpty ? budgets : open)]
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    return pool.firstOrNull?.id;
  }

  /// A budget in [currency] for a row dated [date]: an unarchived one whose
  /// period holds the date, else any unarchived one, else any.
  String? _budgetForCurrency(String currency, DateTime date) {
    final same = budgets
        .where((b) => b.currency.toUpperCase() == currency)
        .toList();
    for (final b in same) {
      if (!b.isArchived && b.holds(date)) return b.id;
    }
    for (final b in same) {
      if (!b.isArchived) return b.id;
    }
    return same.isEmpty ? null : same.first.id;
  }

  @override
  List<Object?> get props => [path, rows, skipped, budgets];
}

/// Where a previewed spreadsheet's rows go, for one choice of budget.
class CsvImportPlan extends Equatable {
  /// The budget the free rows go into; null with no budget on this phone.
  final CsvImportBudget? target;

  /// Each row coming in and the id of the budget it goes into
  /// ([CsvImportPreview.newBudget] for one made for them).
  final Map<CsvImportRow, String> into;

  /// Rows with no budget in their currency.
  final List<int> otherCurrencyRows;

  /// Rows coming in but dated outside their budget's period: kept, but no
  /// budget counts them.
  final List<int> outsideRows;

  /// The currency of a budget made for the rows when there is none.
  final String? newBudgetCurrency;

  const CsvImportPlan({
    required this.target,
    required this.into,
    this.otherCurrencyRows = const [],
    this.outsideRows = const [],
    this.newBudgetCurrency,
  });

  int get count => into.length;

  /// The rows going into [budgetId].
  List<CsvImportRow> rowsInto(String budgetId) => [
    for (final MapEntry(key: row, value: id) in into.entries)
      if (id == budgetId) row,
  ];

  @override
  List<Object?> get props => [
    target,
    into,
    otherCurrencyRows,
    outsideRows,
    newBudgetCurrency,
  ];
}
