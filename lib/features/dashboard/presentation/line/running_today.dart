import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/presentation/widgets/active_budget_selector.dart';
import '../../domain/entities/budget_daily_limit_entity.dart';
import '../widgets/spending_status.dart';
import 'coming_up.dart';
import 'home_figure.dart';
import 'home_sheets.dart';
import 'line_copy.dart';
import 'line_list_row.dart';
import 'not_running_copy.dart';
import '../../../../l10n/l10n.dart';

/// The budgets running today when the active one isn't: a heading, then
/// one row each (its own amount today). A row opens a sheet that makes it
/// the active budget, so Home shows its figure.
class RunningToday extends StatelessWidget {
  final List<BudgetDailyLimitEntity> limits;

  /// The heading: "Running today" when null, or "Or use a budget you
  /// have".
  final String? title;

  /// Whether the heading says "Its own amount" beside it.
  final bool withAside;

  const RunningToday({
    super.key,
    required this.limits,
    this.title,
    this.withAside = true,
  });

  @override
  Widget build(BuildContext context) {
    if (limits.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('runningToday'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeading(
          title: title ?? NotRunningCopy.runningToday,
          aside: withAside ? NotRunningCopy.ownAmount : null,
        ),
        for (final limit in limits)
          _Row(key: ValueKey('running_${limit.budgetId}'), limit: limit),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final BudgetDailyLimitEntity limit;

  const _Row({super.key, required this.limit});

  @override
  Widget build(BuildContext context) {
    final e = limit.safeToSpend;
    final status = e == null
        ? null
        : SafeToSpendStatusVisuals.of(context, e.status).label;
    return LineListRow(
      semantics: NotRunningCopy.runningSpoken(
        limit.budgetName,
        limit.dailyLimit,
        limit.currency,
        status,
        makeActive: true,
      ),
      leading: const MoneyShape(kind: MoneyShapeKind.day, size: 16),
      title: limit.budgetName,
      sub: e == null
          ? status
          : NotRunningCopy.runningSub(e.startDate, e.endDate, status),
      amount: LineCopy.safeFull(limit.dailyLimit, limit.currency),
      state: NotRunningCopy.today,
      onTap: () => RunningBudgetSheet.show(context, limit),
    );
  }
}

/// A running budget's sheet: its amount today, then "Make it active" and
/// "Open budget".
abstract final class RunningBudgetSheet {
  static Future<void> show(BuildContext context, BudgetDailyLimitEntity limit) {
    final e = limit.safeToSpend;
    return TitledSheet.show(
      context,
      title: limit.budgetName,
      builder: (sheet) {
        final muted = Theme.of(sheet).colorScheme.onSurfaceVariant;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (e != null)
              Text(
                NotRunningCopy.range(e.startDate, e.endDate),
                style: LineType.body.copyWith(color: muted),
              ),
            const SizedBox(height: 8),
            Semantics(
              label: CurrencyFormatter.forSpeech(
                sheet.l10n.homeSafeToday(
                  LineCopy.safeFull(limit.dailyLimit, limit.currency),
                ),
              ),
              child: HomeFigure(
                figure: LineCopy.safeFull(limit.dailyLimit, limit.currency),
                word: NotRunningCopy.today,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('makeActive'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () {
                Navigator.of(sheet).pop();
                ActiveBudgetSelector.select(limit.budgetId);
              },
              child: Text(sheet.l10n.homeMakeActive(limit.budgetName)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.of(sheet).pop();
                context.pushUnique('/app/budgets/${limit.budgetId}');
              },
              child: Text(sheet.l10n.homeOpenBudget),
            ),
          ],
        );
      },
    );
  }
}
