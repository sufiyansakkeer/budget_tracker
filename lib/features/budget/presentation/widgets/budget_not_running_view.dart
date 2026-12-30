import 'package:flutter/material.dart';

import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/home_not_started.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/not_running_copy.dart';
import '../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/services/budget_names.dart';
import '../start_next_period.dart';
import 'budget_list_items.dart' show BudgetPeriodCopy;
import 'budget_track.dart';
import '../../../../l10n/l10n.dart';

/// The words of Plan → Budget when the budget isn't running.
abstract final class NotRunningPlanCopy {
  static AppLocalizations get _t => L10n.current;

  static String get startNew => PlanCopy.startNewPeriod;
  static String get startTodayInstead => _t.budgetStartTodayInstead;

  /// "₹1,240 under at the close".
  static String underAtClose(String amount) => _t.budgetUnderAtClose(amount);

  /// "₹300 over at the close".
  static String overAtClose(String amount) => _t.budgetOverAtClose(amount);

  /// The closing balance in words, as [SafeToSpendEntity.balanceReading].
  static String Function(String) atClose(SafeToSpendEntity e) =>
      switch (e.balanceReading) {
        BalanceReading.over => overAtClose,
        BalanceReading.under => underAtClose,
        BalanceReading.left => _t.budgetLeftAtClose,
        BalanceReading.short => _t.budgetShortAtClose,
      };
  static String get averageADay => _t.budgetAverageADay;
  static String get billsDue => PlanCopy.billsDue;
  static String get notLinked => _t.budgetNotLinked;
  static String get firstDay => _t.budgetTodaysSafe;

  /// "Ran 1 – 30 Nov."
  static String ran(DateTime start, DateTime end) =>
      _t.budgetRan(AppDates.span(start, end));

  /// "Starts in 3 days. Runs 31 Dec to 29 Jan."
  static String startsIn(int days, DateTime start, DateTime end) =>
      _t.budgetStartsIn(
        NotRunningCopy.whenIn(days),
        NotRunningCopy.range(start, end),
      );

  static String overDays(int n) => _t.budgetOverIts(NotRunningCopy.days(n));

  /// "December: ₹30,000, with November’s set-asides and unpaid bills.
  /// Starts today unless you pick another day."
  static String nextCaption({
    required String next,
    required String amount,
    required String name,
    required bool setAsides,
    required bool startsToday,
  }) {
    final owner = LineCopy.possessive(name);
    final what = setAsides
        ? _t.budgetNextWithSetAsides(next, amount, owner, name)
        : _t.budgetNextWithBills(next, amount, owner, name);
    final when = startsToday
        ? _t.budgetStartsTodayUnless
        : _t.budgetYouPickStart;
    return '$what $when';
  }

  /// "₹12,800 free to spend from 31 Dec".
  static String Function(String amount) freeFrom(DateTime start) =>
      (amount) => _t.budgetFreeFrom(amount, AppDates.dayMonth(start));

  /// "₹3,000 short".
  static String short(String amount) => _t.planShort(amount);

  /// "December stays active until it ends. Home follows January from Thu
  /// 31 Dec."
  static String follows({
    required String name,
    required DateTime start,
    required String? activeName,
    required bool isActive,
    required bool successor,
  }) {
    final day = AppDates.weekdayMonth(start);
    if (isActive) return _t.budgetTodayFollows(name, day);
    if (activeName == null) return _t.budgetStartsOn(name, day);
    if (successor) return _t.budgetStaysUntilEnds(activeName, name, day);
    return _t.budgetStaysActive(activeName);
  }

  static String billsSub(SafeToSpendEntity e) => NotRunningCopy.andList([
    for (final c in e.billCommitments)
      _t.budgetBillOnDate(c.title, AppDates.dayMonth(c.dueDate)),
  ]);

  static String notLinkedSub(int count) => _t.budgetNotLinkedSub(count);

  /// "on Thu 31 Dec, if nothing changes before then".
  static String firstDaySub(DateTime start) =>
      _t.budgetFirstDaySub(AppDates.weekdayMonth(start));
}

/// A budget's total: "₹28,000 budget" (spec §3.5).
class BudgetTotalFigure extends StatelessWidget {
  final double amount;
  final String currency;

  const BudgetTotalFigure({
    super.key,
    required this.amount,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = PlanCopy.budgetAmount(LineCopy.amount(amount, currency));
    final around = PlanCopy.around(PlanCopy.budgetAmount);
    return Text.rich(
      TextSpan(
        children: [
          if (around.before.isNotEmpty) TextSpan(text: around.before),
          TextSpan(
            text: LineCopy.amount(amount, currency),
            style: context.appTypography.sheetFigure.copyWith(
              color: theme.colorScheme.onSurface,
              letterSpacing: -0.96,
            ),
          ),
          TextSpan(text: around.after),
        ],
      ),
      style: TextStyle(fontSize: 15, color: theme.colorScheme.onSurfaceVariant),
      semanticsLabel: CurrencyFormatter.forSpeech(text),
    );
  }
}

TextStyle _caption(BuildContext context) => TextStyle(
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

/// Plan → Budget for a budget that has ended (the spec): the closed track
/// (spent to scale, what was left at the close hatched, the buffer stop),
/// "₹1,240 under at the close", then "Start new budget period" right
/// under it, a line on what the next period carries, and the spent and
/// average a day.
class BudgetEndedView extends StatelessWidget {
  final BudgetEntity budget;
  final SafeToSpendEntity e;

  /// The title row on the tab; a status line under an app bar.
  final Widget? title;
  final VoidCallback? onStartNew;
  final VoidCallback? onOpenSpent;
  final List<Widget> footer;

  /// The budget that already carries on from this one: instead of Start,
  /// one quiet line says so, with a link to it ([onOpenCarriedOn]).
  final BudgetEntity? carriedOnBy;
  final VoidCallback? onOpenCarriedOn;

  const BudgetEndedView({
    super.key,
    required this.budget,
    required this.e,
    this.title,
    this.onStartNew,
    this.onOpenSpent,
    this.footer = const [],
    this.carriedOnBy,
    this.onOpenCarriedOn,
  });

  /// "Today", for whether the next period starts today. Tests pin it.
  static DateTime Function() clock = DateTime.now;

  @override
  Widget build(BuildContext context) {
    final c = e.currency;
    final left = e.availableBalance;
    final money = MoneyMath.forCurrency(c);
    final average = e.totalDays < 1
        ? 0.0
        : money.toAmount(money.toUnits(e.periodSpent) / e.totalDays);
    final after = StartNextPeriod.datesAfter(budget);
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final next = BudgetNames.next(budget, after.start, after.end);
    final sub = _caption(context);
    final spent = LineCopy.amount(e.periodSpent, c);
    final leftText = LineCopy.amount(e.balanceAmount, c);

    return Column(
      key: const Key('budgetEndedView'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?title,
        Text(NotRunningPlanCopy.ran(e.startDate, e.endDate), style: sub),
        const SizedBox(height: 14),
        BudgetTotalFigure(amount: e.budgetAmount, currency: e.currency),
        const SizedBox(height: 6),
        BudgetTrack(
          mode: BudgetTrackMode.closed,
          budget: e.budgetAmount,
          spent: e.periodSpent,
          bills: 0,
          kept: 0,
          savings: 0,
          lent: e.loanEffect < 0 ? -e.loanEffect : 0,
          free: left < 0 ? 0 : left,
          billsAvailable: true,
          currency: c,
          left: left < 0 ? -e.balanceAmount : left,
          words: NotRunningPlanCopy.atClose(e),
          semanticsLabel: switch (e.balanceReading) {
            BalanceReading.over => context.l10n.budgetClosedTrackOver,
            BalanceReading.short => context.l10n.budgetClosedTrackShort,
            _ => context.l10n.budgetClosedTrackLeft,
          }(LineCopy.amount(e.budgetAmount, c), spent, leftText, e.budgetName),
        ),
        if (carriedOnBy case final next?) ...[
          const SizedBox(height: 20),
          _measure(
            Text(
              BudgetPeriodCopy.carriedOn(next, now),
              key: const Key('budgetCarriedOn'),
              style: sub,
            ),
          ),
          if (onOpenCarriedOn != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineTextLink(
                key: const Key('budgetOpenCarriedOn'),
                label: BudgetPeriodCopy.open(next),
                onTap: onOpenCarriedOn,
              ),
            ),
        ] else if (onStartNew != null) ...[
          const SizedBox(height: 20),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              key: const Key('budgetStartNewPeriod'),
              label: NotRunningPlanCopy.startNew,
              icon: Icons.keyboard_tab_rounded,
              onPressed: onStartNew,
            ),
          ),
          const SizedBox(height: 4),
          _measure(
            Text(
              NotRunningPlanCopy.nextCaption(
                next: next,
                amount: LineCopy.amount(budget.monthlyAmount, c),
                name: budget.name,
                setAsides:
                    (budget.reservedAmount ?? 0) > 0 ||
                    (budget.savingsTarget ?? 0) > 0,
                startsToday: after.start == today,
              ),
              semanticsLabel: CurrencyFormatter.forSpeech(
                NotRunningPlanCopy.nextCaption(
                  next: next,
                  amount: LineCopy.amount(budget.monthlyAmount, c),
                  name: budget.name,
                  setAsides:
                      (budget.reservedAmount ?? 0) > 0 ||
                      (budget.savingsTarget ?? 0) > 0,
                  startsToday: after.start == today,
                ),
              ),
              style: sub,
            ),
          ),
        ],
        const SizedBox(height: 12),
        BudgetKey(
          entries: [
            BudgetKeyEntry(
              shape: MoneyShapeKind.spent,
              label: PlanCopy.spent,
              value: spent,
              onTap: onOpenSpent,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.end,
              id: 'average',
              label: NotRunningPlanCopy.averageADay,
              sub: NotRunningPlanCopy.overDays(e.totalDays),
              value: LineCopy.amount(average, c),
            ),
          ],
        ),
        ...footer,
      ],
    );
  }
}

/// Plan → Budget for a budget that hasn't started (the spec): its
/// set-asides drawn solid and its free money dashed, "₹12,800 free to
/// spend from 31 Dec", when Today will follow it, "Start it today
/// instead", and the key with its first day's figure.
class BudgetNotStartedView extends StatelessWidget {
  final BudgetEntity budget;
  final SafeToSpendEntity e;
  final Widget? title;
  final bool isActive;

  /// The active budget's name when it is another one.
  final String? activeName;

  /// Whether the active budget ends the day before this one starts, so
  /// Today moves on to this one by itself.
  final bool successor;
  final VoidCallback? onStartToday;
  final VoidCallback? onOpenBills;
  final VoidCallback? onOpenLoans;
  final VoidCallback? onChangeTarget;
  final VoidCallback? onShowWorking;
  final List<Widget> footer;

  const BudgetNotStartedView({
    super.key,
    required this.budget,
    required this.e,
    this.title,
    required this.isActive,
    this.activeName,
    this.successor = false,
    this.onStartToday,
    this.onOpenBills,
    this.onOpenLoans,
    this.onChangeTarget,
    this.onShowWorking,
    this.footer = const [],
  });

  @override
  Widget build(BuildContext context) {
    final c = e.currency;
    final kept = e.reservedAmount ?? 0;
    final savings = e.remainingSavingsTarget ?? 0;
    final sub = _caption(context);
    final short = e.shortfall > 0;
    String amt(double v) => LineCopy.amount(v, c);
    final first = LineCopy.safeFull(NotStartedFigures.firstDay(e), c);
    final spoken = context.l10n.budgetNotStartedTrack(
      amt(e.budgetAmount),
      AppDates.dayMonth(e.startDate),
      amt(e.billsSetAside),
      amt(kept),
      amt(savings),
      LineCopy.safeShort(e.freeToSpend, c),
    );

    return Column(
      key: const Key('budgetNotStartedView'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?title,
        Text(
          NotRunningPlanCopy.startsIn(e.daysUntilStart, e.startDate, e.endDate),
          style: sub,
        ),
        const SizedBox(height: 14),
        BudgetTotalFigure(amount: e.budgetAmount, currency: e.currency),
        const SizedBox(height: 6),
        BudgetTrack(
          mode: BudgetTrackMode.future,
          budget: e.budgetAmount,
          spent: 0,
          bills: e.upcomingCommitments,
          payBack: e.loansSetAside,
          kept: kept,
          savings: savings,
          free: e.freeToSpend,
          shortfall: e.shortfall,
          billsAvailable: e.commitmentsAvailable,
          currency: c,
          left: short ? -e.shortfall : e.freeToSpend,
          words: short
              ? NotRunningPlanCopy.short
              : NotRunningPlanCopy.freeFrom(e.startDate),
          semanticsLabel: e.loansSetAside > 0
              ? context.l10n.planTrackPayBack(spoken, amt(e.loansSetAside))
              : spoken,
        ),
        const SizedBox(height: 10),
        _measure(
          Text(
            NotRunningPlanCopy.follows(
              name: budget.name,
              start: e.startDate,
              activeName: activeName,
              isActive: isActive,
              successor: successor,
            ),
            style: sub,
          ),
        ),
        if (onStartToday != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              key: const Key('budgetStartToday'),
              label: NotRunningPlanCopy.startTodayInstead,
              icon: Icons.keyboard_tab_rounded,
              onPressed: onStartToday,
            ),
          ),
        ],
        const SizedBox(height: 12),
        BudgetKey(
          entries: [
            BudgetKeyEntry(
              shape: MoneyShapeKind.bill,
              label: NotRunningPlanCopy.billsDue,
              sub: e.billCommitments.isEmpty
                  ? null
                  : NotRunningPlanCopy.billsSub(e),
              value: !e.commitmentsAvailable
                  ? PlanCopy.unavailable
                  : e.billsSetAside > 0
                  ? amt(e.billsSetAside)
                  : PlanCopy.none,
              onTap: onOpenBills,
            ),
            if (e.loansSetAside > 0)
              BudgetKeyEntry(
                shape: MoneyShapeKind.payBack,
                id: 'payBack',
                label: HomeCopy.toPayBack,
                value: amt(e.loansSetAside),
                onTap: onOpenLoans,
              ),
            if (!e.unlinked.isEmpty)
              BudgetKeyEntry(
                shape: MoneyShapeKind.branch,
                id: 'notLinked',
                label: NotRunningPlanCopy.notLinked,
                sub: NotRunningPlanCopy.notLinkedSub(e.unlinked.count),
                value: amt(e.unlinked.total),
                onTap: onOpenBills,
              ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.kept,
              label: PlanCopy.keptAside,
              value: kept > 0 ? amt(kept) : PlanCopy.notSet,
              onTap: onChangeTarget,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.save,
              label: PlanCopy.savingsGoal,
              value: savings > 0 ? amt(savings) : PlanCopy.notSet,
              onTap: onChangeTarget,
            ),
            BudgetKeyEntry(
              shape: MoneyShapeKind.day,
              id: 'firstDay',
              label: NotRunningPlanCopy.firstDay,
              sub: NotRunningPlanCopy.firstDaySub(e.startDate),
              value: first,
              onTap: onShowWorking,
            ),
          ],
        ),
        ...footer,
      ],
    );
  }
}
