import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_copy.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/monthly_statistics_entity.dart';
import 'budget_not_running_view.dart';
import 'budget_track.dart';
import '../../../../l10n/l10n.dart';

/// The words of a budget's page when it is archived or its figures can't
/// be worked out (the spec).
abstract final class KnownViewCopy {
  static AppLocalizations get _t => L10n.current;

  static String get archived => _t.budgetArchivedLabel;
  static String get cantWorkOut => _t.budgetCantWorkOut;
  static String get someCant => _t.budgetSomeCant;
  static String get tryAgain => _t.commonTryAgain;
  static String get tryingAgain => _t.budgetTryingAgain;

  /// "Tried again at 2:05 PM. Still can’t be worked out."
  static String triedAt(String time) => _t.budgetTriedAt(time);

  /// Why the gaps are there, and that the rest is real.
  static String why(String name) =>
      _t.budgetCantWorkOutWhy(LineCopy.possessive(name), name);

  /// "Ran Thu 1 Oct to Sat 31 Oct", or "Runs …" while its dates last.
  static String dates(DateTime start, DateTime end, {required bool ended}) {
    final from = AppDates.weekdayMonth(start);
    final to = AppDates.weekdayMonth(end);
    return ended ? _t.budgetRanFromTo(from, to) : _t.budgetRunsFromTo(from, to);
  }

  /// "Active budget, 1 Dec to 30 Dec", or the dates alone.
  static String range(DateTime start, DateTime end, {required bool active}) {
    final from = AppDates.dayMonth(start);
    final to = AppDates.dayMonth(end);
    return active ? _t.planActiveRange(from, to) : _t.budgetFromTo(from, to);
  }

  static String expenses(int n) => _t.budgetExpenseCount(n);

  /// What archiving means for it, and where Reports keeps it.
  static String archivedNote({required int expenses, required bool ended}) => [
    expenses == 0 ? _t.budgetNothingSetAside : _t.budgetExpensesKept(expenses),
    _t.budgetUnarchiveToRecord,
    if (ended) _t.budgetReportsKeepsIt,
  ].join(' ');

  static String restore(String name) => _t.budgetUnarchiveName(name);
  static String seeInReports(String name) => _t.budgetSeeInReports(name);
}

/// A key value for a set-aside the budget may not have: "Not set" (never
/// ₹0), its amount otherwise (₹0 when set to 0).
BudgetKeyEntry _setting(
  MoneyShapeKind shape,
  String label,
  double? amount,
  String currency, {
  VoidCallback? onTap,
}) => BudgetKeyEntry(
  shape: shape,
  label: label,
  value: amount == null ? PlanCopy.notSet : LineCopy.amount(amount, currency),
  quiet: amount == null,
  onTap: onTap,
);

TextStyle _sub(BuildContext context) => TextStyle(
  fontSize: 14,
  height: 1.45,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

/// Descriptions are capped at 34 em (spec §1.3).
Widget _measure(Widget child) => Align(
  alignment: AlignmentDirectional.centerStart,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 34 * 15),
    child: child,
  ),
);

/// The closing block under the key: a hairline, then what this page means
/// and its actions.
class _Closing extends StatelessWidget {
  final List<Widget> children;

  const _Closing({required this.children});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 24),
    padding: const EdgeInsets.only(top: 18),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.line.hair)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// An archived budget's page (the spec): the ended view's grammar (its
/// track to the buffer stop, "₹1,900 over at the close") read from the
/// budget and what was spent in it, with an Archived status, the key
/// ("Not set", never ₹0, for set-asides it never had) and a closing block
/// with Restore and where Reports keeps it. Nothing here needs the engine.
///
/// Opening it, the track draws itself in once (200 ms on
/// [AppMotion.lineOut]); with reduced motion it is drawn in place.
class BudgetArchivedView extends StatelessWidget {
  final BudgetEntity budget;
  final MonthlyStatisticsEntity stats;

  /// The title row on the tab; null under an app bar.
  final Widget? title;
  final VoidCallback? onRestore;

  /// Opens Reports on this budget; shown once it has ended.
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenSpent;
  final List<Widget> footer;

  const BudgetArchivedView({
    super.key,
    required this.budget,
    required this.stats,
    this.title,
    this.onRestore,
    this.onOpenReports,
    this.onOpenSpent,
    this.footer = const [],
  });

  /// "Today", for whether it has ended. Tests pin it.
  static DateTime Function() clock = DateTime.now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final c = budget.currency;
    final money = MoneyMath.forCurrency(c);
    final spent = stats.totalSpent;
    // Remaining Budget (A) = budget − spent; below 0 it closed over.
    final left = money.subtract(budget.monthlyAmount, spent);
    final over = left < 0;
    final ended = budget.endDate.dateOnly.isBefore(clock().dateOnly);
    final days = calendarDaysBetween(budget.startDate, budget.endDate) + 1;
    final average = days < 1
        ? 0.0
        : money.toAmount(money.toUnits(spent) / days);
    final spentText = LineCopy.amount(spent, c);
    final leftText = LineCopy.amount(left.abs(), c);

    return Column(
      key: const Key('budgetArchivedView'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?title,
        Wrap(
          spacing: 10,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.archive_outlined, size: 16, color: ink),
                const SizedBox(width: 6),
                Text(
                  KnownViewCopy.archived,
                  style: LineType.status.copyWith(fontSize: 14, color: ink),
                ),
              ],
            ),
            Text(
              KnownViewCopy.dates(
                budget.startDate,
                budget.endDate,
                ended: ended,
              ),
              style: _sub(context),
            ),
          ],
        ),
        const SizedBox(height: 14),
        BudgetTotalFigure(amount: budget.monthlyAmount, currency: c),
        const SizedBox(height: 6),
        BudgetTrack(
          // Ended: what was left at the close hatched; still in its dates:
          // the rest outlined, since nothing is worked out for it.
          mode: ended ? BudgetTrackMode.closed : BudgetTrackMode.unknown,
          budget: budget.monthlyAmount,
          spent: spent,
          bills: 0,
          kept: 0,
          savings: 0,
          free: over ? 0 : left,
          billsAvailable: true,
          currency: c,
          left: left,
          words: !ended
              ? null
              : over
              ? NotRunningPlanCopy.overAtClose
              : NotRunningPlanCopy.underAtClose,
          drawIn: true,
          semanticsLabel: switch ((over, ended)) {
            (true, true) => context.l10n.budgetClosedTrackOver(
              LineCopy.amount(budget.monthlyAmount, c),
              spentText,
              leftText,
              budget.name,
            ),
            (false, true) => context.l10n.budgetClosedTrackLeft(
              LineCopy.amount(budget.monthlyAmount, c),
              spentText,
              leftText,
              budget.name,
            ),
            (true, false) => context.l10n.budgetTrackOver(
              LineCopy.amount(budget.monthlyAmount, c),
              spentText,
              leftText,
            ),
            (false, false) => context.l10n.budgetTrackLeft(
              LineCopy.amount(budget.monthlyAmount, c),
              spentText,
              leftText,
            ),
          },
        ),
        const SizedBox(height: 12),
        BudgetKey(
          entries: [
            BudgetKeyEntry(
              shape: MoneyShapeKind.spent,
              label: PlanCopy.spent,
              sub: KnownViewCopy.expenses(stats.expenseCount),
              value: spentText,
              onTap: onOpenSpent,
            ),
            if (ended)
              BudgetKeyEntry(
                shape: MoneyShapeKind.end,
                id: 'average',
                label: NotRunningPlanCopy.averageADay,
                sub: NotRunningPlanCopy.overDays(days),
                value: LineCopy.amount(average, c),
              ),
            _setting(
              MoneyShapeKind.kept,
              PlanCopy.keptAside,
              budget.reservedAmount,
              c,
            ),
            _setting(
              MoneyShapeKind.save,
              PlanCopy.savingsGoal,
              budget.savingsTarget,
              c,
            ),
          ],
        ),
        _Closing(
          children: [
            _measure(
              Text(
                KnownViewCopy.archivedNote(
                  expenses: stats.expenseCount,
                  ended: ended && onOpenReports != null,
                ),
                style: LineType.bodyLarge.copyWith(color: ink),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 20,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LineOutlineButton(
                  key: const Key('budgetRestore'),
                  label: KnownViewCopy.restore(budget.name),
                  icon: Icons.unarchive_outlined,
                  onPressed: onRestore,
                ),
                if (ended && onOpenReports != null)
                  LineTextLink(
                    key: const Key('budgetSeeInReports'),
                    label: KnownViewCopy.seeInReports(budget.name),
                    onTap: onOpenReports,
                  ),
              ],
            ),
          ],
        ),
        ...footer,
      ],
    );
  }
}

/// A budget whose figures can't be worked out (no engine result), on the
/// page it has when they can (the spec): what is known stays in its place
/// (spent, kept aside and the savings goal drawn to scale, "₹24,000 left in
/// this budget" as budget − spent), the rest of the track is outlined, and
/// every figure that needs the engine (Bills due, Free to spend) says
/// "Can’t be worked out" in its own row, with the unknown mark instead of a
/// money shape. Never ₹0, never a guess. The closing block says why, with
/// Try again; a failed retry says when it tried.
class BudgetNoFiguresView extends StatelessWidget {
  final BudgetEntity budget;
  final MonthlyStatisticsEntity stats;
  final bool isActive;

  /// The title row on the tab; null under an app bar.
  final Widget? title;
  final bool retrying;

  /// When the last retry failed; null before any.
  final DateTime? triedAt;
  final VoidCallback? onRetry;

  /// "Edit budget" (on the tab; under an app bar it is the bar's).
  final VoidCallback? onEdit;

  /// "Make active", for a budget in use that isn't the active one.
  final VoidCallback? onMakeActive;
  final VoidCallback? onOpenSpent;
  final VoidCallback? onOpenBills;
  final VoidCallback? onChangeTarget;
  final List<Widget> footer;

  const BudgetNoFiguresView({
    super.key,
    required this.budget,
    required this.stats,
    required this.isActive,
    this.title,
    this.retrying = false,
    this.triedAt,
    this.onRetry,
    this.onEdit,
    this.onMakeActive,
    this.onOpenSpent,
    this.onOpenBills,
    this.onChangeTarget,
    this.footer = const [],
  });

  /// "Today", for which dates line it shows. Tests pin it.
  static DateTime Function() clock = DateTime.now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final c = budget.currency;
    final money = MoneyMath.forCurrency(c);
    final spent = stats.totalSpent;
    final kept = budget.reservedAmount ?? 0;
    final savings = budget.savingsTarget ?? 0;
    // Remaining Budget (A) = budget − spent needs no engine; what part of
    // it is bills due (and so free to spend) does.
    final left = money.subtract(budget.monthlyAmount, spent);
    final rest = math.max(
      0.0,
      money.subtract(money.subtract(left, kept), savings),
    );
    final today = clock().dateOnly;
    final ended = budget.endDate.dateOnly.isBefore(today);
    final upcoming = today.isBefore(budget.startDate.dateOnly);
    final when = triedAt;
    final whenText = when == null
        ? null
        : KnownViewCopy.triedAt(AppDates.time(context, when));
    String amt(double v) => LineCopy.amount(v, c);

    return Column(
      key: const Key('budgetNoFiguresView'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?title,
        Text(
          ended
              ? NotRunningPlanCopy.ran(budget.startDate, budget.endDate)
              : KnownViewCopy.range(
                  budget.startDate,
                  budget.endDate,
                  active: isActive && !upcoming,
                ),
          style: _sub(context),
        ),
        const SizedBox(height: 14),
        BudgetTotalFigure(amount: budget.monthlyAmount, currency: c),
        const SizedBox(height: 6),
        BudgetTrack(
          mode: BudgetTrackMode.unknown,
          budget: budget.monthlyAmount,
          spent: spent,
          bills: 0,
          kept: kept,
          savings: savings,
          free: rest,
          billsAvailable: false,
          currency: c,
          left: left,
          semanticsLabel: context.l10n.budgetUnknownTrack(
            amt(budget.monthlyAmount),
            amt(spent),
            amt(kept),
            amt(savings),
          ),
        ),
        const SizedBox(height: 12),
        BudgetKey(
          entries: [
            BudgetKeyEntry(
              shape: MoneyShapeKind.spent,
              label: PlanCopy.spent,
              value: amt(spent),
              onTap: onOpenSpent,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.unknown,
              label: PlanCopy.billsDue,
              value: KnownViewCopy.cantWorkOut,
              quiet: true,
              onTap: onOpenBills,
            ),
            _setting(
              MoneyShapeKind.kept,
              PlanCopy.keptAside,
              budget.reservedAmount,
              c,
              onTap: onChangeTarget,
            ),
            _setting(
              MoneyShapeKind.save,
              PlanCopy.savingsGoal,
              budget.savingsTarget,
              c,
              onTap: onChangeTarget,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.unknown,
              label: PlanCopy.freeToSpend,
              value: KnownViewCopy.cantWorkOut,
              quiet: true,
            ),
          ],
        ),
        _Closing(
          children: [
            Semantics(
              header: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      KnownViewCopy.someCant,
                      style: LineType.rowTitle.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            _measure(
              Text(
                KnownViewCopy.why(budget.name),
                style: LineType.bodyLarge.copyWith(color: ink),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LineTextLink(
                  key: const Key('budgetTryAgain'),
                  label: retrying
                      ? KnownViewCopy.tryingAgain
                      : KnownViewCopy.tryAgain,
                  onTap: retrying ? null : onRetry,
                ),
                Semantics(
                  liveRegion: true,
                  child: whenText == null
                      ? const SizedBox.shrink()
                      : Text(
                          whenText,
                          key: const Key('budgetTriedAt'),
                          style: LineType.meta.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                ),
              ],
            ),
            if (onEdit != null || onMakeActive != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (onMakeActive != null)
                    LineOutlineButton(
                      key: const Key('budgetMakeActive'),
                      label: AppTerms.makeActive,
                      icon: Icons.check_rounded,
                      semanticLabel: context.l10n.budgetMakeActiveSpoken,
                      onPressed: onMakeActive,
                    ),
                  if (onEdit != null)
                    LineOutlineButton(
                      key: const Key('budgetEdit'),
                      label: PlanCopy.editBudget,
                      icon: Icons.edit_outlined,
                      onPressed: onEdit,
                    ),
                ],
              ),
            ],
          ],
        ),
        ...footer,
      ],
    );
  }
}
