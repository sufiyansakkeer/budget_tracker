import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/presentation/widgets/money_map.dart';
import '../line/home_copy.dart';
import '../line/home_sheets.dart';
import '../line/line_copy.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';

/// "How it’s worked out" (spec §3.1): the whole working as one list,
/// with an operator column, from the budget down to today's amount:
///
/// ```
///    December budget                                     ₹30,000
/// −  Spent so far                                         ₹6,000
/// =  Left in this budget                                 ₹24,000
/// −  Electricity, due 15 Dec                              ₹2,200
/// −  Kept aside                                           ₹1,000
/// −  Savings goal                                         ₹2,000
/// =  Free to spend                                       ₹18,800
/// +  Spent today (added back, so today’s amount stays fixed)  ₹300
/// ÷  22 days left, today included                        22 days
/// =  Today’s Safe Spending                               ₹868.18
/// ```
///
/// Then one note: today's amount is fixed until midnight. When bills could
/// not load, "− Bills · Unavailable" and "Free to spend, bills not
/// included". A budget that is not running stops at Free to spend.
abstract final class SafeToSpendWorkingSheet {
  /// [note], when given, closes the sheet (Home: the change since
  /// yesterday). With [map] (Home), where the budget's whole amount is
  /// comes first: the budget track and its key, which Home itself no
  /// longer shows, so it has one map.
  static Future<void> show(
    BuildContext context,
    SafeToSpendEntity e, {
    String? note,
    bool map = false,
  }) {
    return TitledSheet.show(
      context,
      title: HomeCopy.howWorkedOut,
      builder: (context) => note == null && !map
          ? SafeToSpendWorkingList(entity: e)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (map) ...[
                  MoneyMap(key: const Key('workingMoneyMap'), safeToSpend: e),
                  const SizedBox(height: 20),
                ],
                SafeToSpendWorkingList(entity: e),
                if (note != null)
                  Padding(
                    key: const Key('changeLine'),
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      note,
                      semanticsLabel: CurrencyFormatter.speechLabel(note),
                      style: LineType.body.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// One line of the working.
typedef _Line = ({String op, String label, String value, bool strong});

/// The working itself, for the sheet and for Plan → Budget, which shows
/// it inline in a surface card (spec §3.5 item 6) without the note.
class SafeToSpendWorkingList extends StatelessWidget {
  final SafeToSpendEntity entity;

  /// "Today’s amount is fixed until midnight…" under the list.
  final bool showNote;

  const SafeToSpendWorkingList({
    super.key,
    required this.entity,
    this.showNote = true,
  });

  List<_Line> _lines() {
    final e = entity;
    final c = e.currency;
    String amt(double v) => LineCopy.amount(v, c);
    _Line l(String op, String label, String value, {bool strong = false}) =>
        (op: op, label: label, value: value, strong: strong);
    return [
      l('', HomeCopy.budgetLine(e), amt(e.budgetAmount)),
      l('−', HomeCopy.spentSoFar, amt(e.periodSpent)),
      if (e.loanEffect != 0)
        l(
          e.loanEffect < 0 ? '−' : '+',
          HomeCopy.lentAndBorrowed,
          amt(e.loanEffect.abs()),
        ),
      l('=', HomeCopy.leftInBudget, amt(e.availableBalance), strong: true),
      if (!e.commitmentsAvailable)
        l('−', HomeCopy.bills, HomeCopy.unavailable)
      else
        for (final o in e.commitments)
          l(
            '−',
            o.isLoan ? HomeCopy.payBackLine(o) : HomeCopy.billLine(o),
            amt(o.amount),
          ),
      if ((e.reservedAmount ?? 0) > 0)
        l('−', HomeCopy.keptAside, amt(e.reservedAmount!)),
      if ((e.remainingSavingsTarget ?? 0) > 0)
        l('−', HomeCopy.savingsGoal, amt(e.remainingSavingsTarget!)),
      l(
        '=',
        e.commitmentsAvailable
            ? HomeCopy.freeToSpend
            : HomeCopy.freeToSpendNoBills,
        e.shortfall > 0
            ? L10n.current.homeAmountShort(amt(e.shortfall))
            : LineCopy.safeShort(e.freeToSpend, c),
        strong: true,
      ),
      if (e.isRunning) ...[
        l('+', HomeCopy.spentTodayBack, amt(e.todayDiscretionary)),
        l('÷', HomeCopy.daysDivisor(e), HomeCopy.daysValue(e)),
        l(
          '=',
          HomeCopy.todaysSafe,
          LineCopy.safeFull(e.dailySafeToSpend, c),
          strong: true,
        ),
      ],
      // Before it starts: the first day's share, if nothing changes.
      if (e.status == SafeToSpendStatus.notStarted && e.totalDays > 0) ...[
        l('÷', HomeCopy.daysInPeriod(e), HomeCopy.daysValue(e)),
        l(
          '=',
          HomeCopy.firstDaysSafe,
          LineCopy.safeFull(e.freeToSpend / e.totalDays, c),
          strong: true,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final hair = context.line.hair;
    final lines = _lines();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, line) in lines.indexed)
          DecoratedBox(
            key: line.label == HomeCopy.todaysSafe
                ? const Key('workingTodaysSafe')
                : null,
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(top: BorderSide(color: hair)),
            ),
            child: MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SizedBox(
                      width: 16,
                      child: ExcludeSemantics(
                        excluding: line.op.isEmpty,
                        child: Text(
                          line.op,
                          style: LineType.action.copyWith(
                            fontWeight: FontWeight.w800,
                            color: line.strong ? ink : muted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        line.label,
                        style: LineType.bodyLarge.copyWith(
                          fontWeight: line.strong
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      line.value,
                      semanticsLabel: CurrencyFormatter.speechLabel(line.value),
                      style: AppTypography.figureAt(
                        type.moneyBody,
                        size: i == lines.length - 1 && entity.isRunning
                            ? 17
                            : 15,
                        weight: line.strong ? FontWeight.w800 : FontWeight.w600,
                      ).copyWith(color: ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (showNote)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              HomeCopy.workingNote,
              style: LineType.body.copyWith(color: muted),
            ),
          ),
      ],
    );
  }
}
