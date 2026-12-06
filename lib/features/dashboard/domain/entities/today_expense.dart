import 'package:equatable/equatable.dart';

import 'recent_expense_entity.dart';

/// One of today's expenses on Home, with the Pay later tab it was bought on
/// (null when it was paid now).
class TodayExpense extends Equatable {
  final RecentExpenseEntity expense;

  /// Name of the tab [expense] is a purchase on; null when on no tab.
  final String? tabName;

  const TodayExpense({required this.expense, this.tabName});

  @override
  List<Object?> get props => [expense, tabName];
}
