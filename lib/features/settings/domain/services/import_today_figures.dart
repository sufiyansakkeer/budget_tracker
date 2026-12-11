import 'package:equatable/equatable.dart';

/// One running budget's figures for today, as an import's preview and
/// result say them.
class TodayFigure extends Equatable {
  final String budgetId;
  final String budgetName;
  final String currency;

  /// Today's Safe Spending.
  final double daily;

  /// What is left of it today.
  final double leftToday;

  /// How far today's spending is over it.
  final double overToday;

  const TodayFigure({
    required this.budgetId,
    required this.budgetName,
    required this.currency,
    required this.daily,
    required this.leftToday,
    this.overToday = 0,
  });

  @override
  List<Object?> get props => [
    budgetId,
    budgetName,
    currency,
    daily,
    leftToday,
    overToday,
  ];
}

/// Today's figures, read from the safe-to-spend engine, for an import to
/// say what it does to today. Settings has no engine of its own: the app
/// wires these to it.
class ImportTodayFigures {
  /// The budget Today follows, while it runs; null otherwise.
  final Future<TodayFigure?> Function() active;

  /// [budgetId]'s figures now and once [added] expenses are recorded in it
  /// (a dry run, nothing written); null when it isn't running today.
  final Future<({TodayFigure before, TodayFigure after})?> Function(
    String budgetId,
    List<({double amount, DateTime date})> added,
  )
  withExpenses;

  const ImportTodayFigures({required this.active, required this.withExpenses});
}
