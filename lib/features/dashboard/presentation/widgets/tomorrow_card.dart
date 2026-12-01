import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'ledger.dart';
import 'safe_to_spend_copy.dart';

/// Tomorrow's target as two outcomes, one line each: stop now, or spend the
/// rest of today's target (then tomorrow's equals today's, exactly). Over
/// today, the second is what each later day loses instead. Nothing on the
/// last day of the period.
class TomorrowCard extends StatelessWidget {
  final SafeToSpendEntity safeToSpend;

  const TomorrowCard({super.key, required this.safeToSpend});

  @override
  Widget build(BuildContext context) {
    final e = safeToSpend;
    final tomorrow = e.tomorrowIfNoMoreSpending;
    if (tomorrow == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final perDay = e.overTodayPerRemainingDay;
    final first = (
      'If you spend nothing more today',
      SafeToSpendCopy.safeAmount(tomorrow, e.currency),
    );
    final second = e.overToday > 0
        ? (
            'Each later day',
            perDay == null || perDay <= 0
                ? '—'
                : '−${SafeToSpendCopy.amount(perDay, e.currency)}',
          )
        : (
            'If you spend the rest',
            SafeToSpendCopy.safeAmount(e.dailySafeToSpend, e.currency),
          );

    // Two plain lines, not two cards: neither outcome is a choice to tap,
    // and the title matches its peers ("Today", "Coming up").
    return Semantics(
      container: true,
      label: CurrencyFormatter.forSpeech(
        "Tomorrow's target. ${first.$1}, ${first.$2}. "
        '${second.$1}, ${second.$2}.',
      ),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Tomorrow's target", style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Ledger(
            lines: [
              LedgerLine(first.$1, first.$2),
              LedgerLine(second.$1, second.$2, muted: true),
            ],
          ),
        ],
      ),
    );
  }
}
