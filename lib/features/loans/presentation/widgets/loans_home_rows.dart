import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../dashboard/presentation/line/line_list_row.dart';
import '../../domain/entities/loan.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loans_overview.dart';
import '../bloc/loans_cubit.dart';
import '../bloc/loans_state.dart';
import '../loan_copy.dart';
import '../loan_routes.dart';

/// Home's "Loans" section: what is owed to you and what you owe, one row
/// each, with the next due date and what is overdue. A row opens the Loans
/// tab on its side.
///
/// Renders nothing, and takes no space, while nothing is owed either way,
/// while the loans load, and when they could not be read.
class LoansHomeRows extends StatelessWidget {
  /// The borrowed loans Home already lists in Coming up. "You owe" is left
  /// out when those are all of them.
  final Set<String> listed;

  const LoansHomeRows({super.key, this.listed = const {}});

  @override
  Widget build(BuildContext context) {
    final LoansState state;
    try {
      state = context.watch<LoansCubit>().state;
    } on ProviderNotFoundException {
      // Home shown without the shell's loans (tests, previews).
      return const SizedBox.shrink();
    }
    final today = state.today;
    if (today == null) return const SizedBox.shrink();
    final open = [
      for (final l in state.loans)
        if (l.isOpen) l,
    ];
    final sides = [
      if (open.any((l) => l.loan.isLent)) LoanDirection.lent,
      if (open.any((l) => !l.loan.isLent && !listed.contains(l.loan.id)))
        LoanDirection.borrowed,
    ];
    if (sides.isEmpty) return const SizedBox.shrink();
    final late = open.any(
      (l) => l.status == LoanStatus.overdue && sides.contains(l.loan.direction),
    );
    final t = context.l10n;
    return Column(
      key: const Key('loansHome'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeading(
          title: t.loansTab,
          aside: late ? t.payLaterSomethingOverdue : null,
        ),
        for (final side in sides) _row(context, side, open, today),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    LoanDirection side,
    List<LoanLedger> open,
    DateTime today,
  ) {
    final totals = LoansOverview.totals(open, side);
    final owed = LoanCopy.joined([
      for (final t in totals) LoanCopy.money(t.outstanding, t.currency),
    ]);
    final late = LoanCopy.overdue(totals);
    final due = LoansOverview.nextDue(open, side);
    final next = due == null ? null : LoanCopy.next(due, today);
    final title = LoanCopy.sideTitle(side);
    return LineListRow(
      key: Key('loansHome_${side.key}'),
      semantics: CurrencyFormatter.forSpeech(
        [title, owed, ?late, ?next].join(context.l10n.commonListSeparator),
      ),
      leading: MoneyShape(
        kind: side == LoanDirection.lent
            ? MoneyShapeKind.lent
            : MoneyShapeKind.payBack,
        size: 16,
      ),
      title: title,
      sub: next,
      amount: owed,
      state: late,
      loud: late != null,
      onTap: () => context.go(LoanRoutes.tab(side)),
    );
  }
}
