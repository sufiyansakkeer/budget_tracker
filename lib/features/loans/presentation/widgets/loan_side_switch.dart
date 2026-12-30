import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/loan.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loans_overview.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_switch.dart';

/// "Owed to you | You owe": each half is that side's total, what it was
/// out of, and what is overdue or due next. Choosing one lists its loans.
class LoanSideSwitch extends StatelessWidget {
  final List<LoanLedger> loans;
  final DateTime today;

  /// What a side with nothing on it reads zero in.
  final String fallbackCurrency;
  final LoanDirection selected;
  final ValueChanged<LoanDirection> onChanged;

  const LoanSideSwitch({
    super.key,
    required this.loans,
    required this.today,
    required this.fallbackCurrency,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => LoanSwitch(
    label: context.l10n.loansWhichSide,
    selected: selected.index,
    onChanged: (i) => onChanged(LoanDirection.values[i]),
    options: [for (final side in LoanDirection.values) _option(side)],
  );

  LoanSwitchOption _option(LoanDirection side) {
    final totals = LoansOverview.totals(loans, side);
    final owed = [
      for (final t in totals)
        if (t.outstanding > 0) LoanCopy.money(t.outstanding, t.currency),
    ];
    if (owed.isEmpty) {
      owed.add(
        LoanCopy.money(
          0,
          totals.isEmpty ? fallbackCurrency : totals.first.currency,
        ),
      );
    }
    final of = totals.isEmpty ? null : LoanCopy.ofTotal(side, totals);
    final late = LoanCopy.overdue(totals);
    final next = LoanCopy.next(LoansOverview.nextDue(loans, side), today);
    return LoanSwitchOption(
      key: Key('loanSide_${side.key}'),
      semantics: CurrencyFormatter.forSpeech(
        [
          LoanCopy.sideTitle(side),
          ...owed,
          ?of,
          late ?? next,
        ].join(L10n.current.commonListSeparator),
      ),
      builder: (context, ink) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              LoanCopy.sideTitle(side),
              textAlign: TextAlign.center,
              style: LineType.status.copyWith(color: ink),
            ),
            for (final amount in owed)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  amount,
                  maxLines: 1,
                  style: AppTypography.figureAt(
                    context.appTypography.moneyTitle,
                    size: owed.length > 1 ? 20 : 26,
                    weight: FontWeight.w800,
                  ).copyWith(color: ink, height: 1.2),
                ),
              ),
            if (of != null)
              Text(
                of,
                textAlign: TextAlign.center,
                style: LineType.meta.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (late != null) ...[
                  LoanOverdueCross(
                    color: ink,
                    size: AppSizes.inlineIcon(context, 16),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    late ?? next,
                    textAlign: TextAlign.center,
                    style: LineType.meta.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "All 4 | Active 2 | Overdue 1 | Settled 1": which loans are listed, with
/// how many each would list.
class LoanFilterSwitch extends StatelessWidget {
  /// How many loans [LoanFilter] would list.
  final int Function(LoanFilter filter) count;
  final LoanFilter selected;
  final ValueChanged<LoanFilter> onChanged;

  const LoanFilterSwitch({
    super.key,
    required this.count,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => LoanSwitch(
    quiet: true,
    label: context.l10n.loansFilterShow,
    selected: selected.index,
    onChanged: (i) => onChanged(LoanFilter.values[i]),
    options: [
      for (final filter in LoanFilter.values)
        LoanSwitchOption(
          key: Key('loanFilter_${filter.name}'),
          semantics: L10n.current.loansFilterSpoken(
            count(filter),
            LoanCopy.filter(filter),
          ),
          builder: (context, ink) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: LoanCopy.filter(filter),
                    style: TextStyle(
                      fontWeight: filter == selected
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: ' ${count(filter)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              style: LineType.body.copyWith(color: ink),
            ),
          ),
        ),
    ],
  );
}
