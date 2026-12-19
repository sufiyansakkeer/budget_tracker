import 'package:flutter/material.dart';

import '../../../../core/widgets/empty_state.dart';
import 'report_copy.dart';

/// Shown when the period holds no expenses: "No expenses in 1 – 9 Dec",
/// what fills in once there are, and Add expense. It suggests nothing the
/// page doesn't have (R-11).
class EmptyReportsState extends StatelessWidget {
  /// The period's dates ("1 – 9 Dec").
  final String span;
  final VoidCallback? onAddExpense;

  const EmptyReportsState({super.key, required this.span, this.onAddExpense});

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.insights_rounded,
    title: ReportCopy.emptyTitle(span),
    message: ReportCopy.emptyMessage,
    actionLabel: ReportCopy.addExpense,
    actionIcon: Icons.add_rounded,
    onAction: onAddExpense,
  );
}
