import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/coming_up.dart' show RollingText;
import '../../domain/entities/loan.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loans_overview.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_switch.dart';

/// "Owed to you | You owe": each half is that side's total, what it was
/// out of, and what is overdue or due next. Choosing one lists its loans.
/// The totals roll as a loan or a repayment changes them, and the words
/// under them cross-fade.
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
                child: _Rolling(
                  amount,
                  style: AppTypography.figureAt(
                    context.appTypography.moneyTitle,
                    size: owed.length > 1 ? 20 : 26,
                    weight: FontWeight.w800,
                  ).copyWith(color: ink, height: 1.2),
                ),
              ),
            if (of != null)
              FadeSwap(
                swapKey: of,
                alignment: Alignment.topCenter,
                child: Text(
                  of,
                  textAlign: TextAlign.center,
                  style: LineType.meta.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 2),
            FadeSwap(
              swapKey: late ?? next,
              alignment: Alignment.topCenter,
              child: Row(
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
            ),
          ],
        ),
      ),
    );
  }
}

/// A figure that rolls to its new value over the room its text takes at
/// rest. The switch asks how tall its answers are, which a rolling figure
/// can't say. It reads left to right in every language: rolling splits it
/// into digits, which right-to-left text would set in the wrong order.
class _Rolling extends StatelessWidget {
  final String text;
  final TextStyle style;

  const _Rolling(this.text, {required this.style});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Visibility.maintain(
          visible: false,
          child: Text(text, maxLines: 1, style: style),
        ),
        // As wide as it needs: a digit takes all the width it is given.
        Positioned(left: 0, top: 0, child: RollingText(text, style: style)),
      ],
    ),
  );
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  LoanCopy.filter(filter),
                  maxLines: 1,
                  style: LineType.body.copyWith(
                    color: ink,
                    fontWeight: filter == selected
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
                _Rolling(
                  // The space is on the name's side.
                  Directionality.of(context) == TextDirection.rtl
                      ? '${count(filter)} '
                      : ' ${count(filter)}',
                  style: LineType.body.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
