import 'dart:async';

import 'package:flutter/material.dart';

import 'home_copy.dart';
import '../../../../l10n/l10n.dart';
import '../../../../core/constants/app_spacing.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/services/budget_names.dart';
import '../../../budget/presentation/start_next_period.dart';
import '../../domain/services/next_period_planner.dart';
import '../../domain/services/period_ending.dart';
import 'home_budget_actions.dart';
import 'home_figure.dart';
import 'home_sheets.dart';
import 'line_copy.dart';
import 'line_list_row.dart';
import 'line_stop.dart';
import 'not_running_copy.dart';
import 'period_line.dart';

/// How the ended budget came out, from the engine's ended result.
class EndedResult {
  final SafeToSpendEntity e;

  const EndedResult(this.e);

  bool get over => e.isOverBudget;
  double get overBy => e.balanceAmount;
  double get left => e.availableBalance;
  double get kept => e.reservedAmount ?? 0;
  double get savings => e.savingsTarget ?? 0;

  /// What was left beyond what was kept aside and saved.
  double get notSpent => PeriodEnding(e).notSpent;

  bool get savingsMet => PeriodEnding(e).savingsMet;

  String get title => NotRunningCopy.endedOn(e.budgetName, e.endDate);

  String get result => over
      ? NotRunningCopy.endedOver(LineCopy.amount(overBy, e.currency))
      : left < 0
      ? L10n.current.homeAmountShort(LineCopy.amount(-left, e.currency))
      : NotRunningCopy.endedLeft(
          LineCopy.amount(left, e.currency),
          savingsMet: savingsMet,
        );
}

/// "November ended Mon 30 Nov / ₹3,640 left, savings goal met": one row
/// that opens how it went.
class EndedRecap extends StatelessWidget {
  final SafeToSpendEntity entity;

  const EndedRecap({super.key, required this.entity});

  @override
  Widget build(BuildContext context) {
    final r = EndedResult(entity);
    return LineListRow(
      key: const Key('endedRecap'),
      semantics: NotRunningCopy.endedSpoken(r.title, r.result),
      leading: MoneyShape(
        kind: r.over ? MoneyShapeKind.over : MoneyShapeKind.end,
      ),
      title: r.title,
      sub: r.result,
      loud: r.over,
      onTap: () => EndedResultSheet.show(context, entity),
    );
  }
}

/// How the ended budget went: spent, kept aside, the savings goal and what
/// wasn't spent, or spent and how far over.
abstract final class EndedResultSheet {
  static Future<void> show(BuildContext context, SafeToSpendEntity e) {
    final r = EndedResult(e);
    String amt(double v) => LineCopy.amount(v, e.currency);
    return TitledSheet.show(
      context,
      title: NotRunningCopy.howItWent(e.budgetName),
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _KeyRow(
            kind: MoneyShapeKind.spent,
            title: NotRunningCopy.spent,
            value: amt(e.periodSpent),
          ),
          if (e.loanEffect != 0)
            _KeyRow(
              kind: MoneyShapeKind.lent,
              title: HomeCopy.lentAndBorrowed,
              value: HomeCopy.signed(e.loanEffect, e.currency),
            ),
          if (r.over)
            _KeyRow(
              kind: MoneyShapeKind.over,
              title: NotRunningCopy.over,
              sub: r.kept + r.savings > 0 ? NotRunningCopy.overWhy : null,
              value: amt(r.overBy),
            )
          else ...[
            if (r.kept > 0)
              _KeyRow(
                kind: MoneyShapeKind.kept,
                title: NotRunningCopy.keptAside,
                sub: NotRunningCopy.stillThere,
                value: amt(r.kept),
              ),
            if (r.savings > 0)
              _KeyRow(
                kind: MoneyShapeKind.save,
                title: NotRunningCopy.savingsGoal,
                sub: r.savingsMet ? NotRunningCopy.met : null,
                value: amt(r.savings),
              ),
            _KeyRow(
              kind: MoneyShapeKind.day,
              title: NotRunningCopy.notSpent,
              value: amt(r.notSpent < 0 ? 0 : r.notSpent),
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  final MoneyShapeKind kind;
  final String title;
  final String? sub;
  final String value;

  const _KeyRow({
    required this.kind,
    required this.title,
    this.sub,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final s = sub;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.line.hair)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              MoneyShape(kind: kind),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LineType.rowTitle.copyWith(color: ink)),
                    if (s != null)
                      Text(s, style: LineType.meta.copyWith(color: muted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                value,
                semanticsLabel: CurrencyFormatter.speechLabel(value),
                style: LineType.rowTitle.copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The period after the ended one, ready to start (the spec's "Same again,
/// one tap"): what it is (amount, dates, bills set aside, kept aside and
/// savings goal), the figure it starts at, its line, and the one tap that
/// starts it, with Undo. After an overspend, changing the amount leads.
///
/// One tap starts one period: from the frame of the tap both buttons
/// ignore taps; if the start takes longer than [busyAfter], the start
/// button says "Starting December…" with a spinner (keeping its fill and
/// size) and the other greys out, until Home moves on. A start that fails
/// gives both back.
class NextPeriodReady extends StatefulWidget {
  final SafeToSpendEntity ended;
  final NextPeriodPlan plan;
  final List<LineStop> stops;

  const NextPeriodReady({
    super.key,
    required this.ended,
    required this.plan,
    required this.stops,
  });

  /// A quick start never flickers through the busy look.
  static const Duration busyAfter = Duration(milliseconds: 150);

  @override
  State<NextPeriodReady> createState() => _NextPeriodReadyState();
}

class _NextPeriodReadyState extends State<NextPeriodReady> {
  /// Set on the frame of the tap: both buttons ignore taps from then.
  bool _starting = false;

  /// The start has run past [NextPeriodReady.busyAfter]: it says so.
  bool _showBusy = false;
  Timer? _busyTimer;

  @override
  void dispose() {
    _busyTimer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    _busyTimer = Timer(NextPeriodReady.busyAfter, () {
      if (mounted) setState(() => _showBusy = true);
    });
    final ok = await HomeBudgetActions.startNext(
      context,
      widget.plan,
      endedId: widget.ended.budgetId,
      ended: widget.ended,
    );
    _busyTimer?.cancel();
    if (!mounted) return;
    // Started: Home moves on to the new period. Until it does, the buttons
    // keep ignoring taps, so a second tap can't start it again. Failed:
    // both come back (the reason is said).
    setState(() {
      _starting = ok;
      _showBusy = false;
    });
  }

  @override
  void didUpdateWidget(covariant NextPeriodReady old) {
    super.didUpdateWidget(old);
    // Another period to start (Undo brought the ended one back).
    if (old.plan != widget.plan || old.ended != widget.ended) {
      _starting = false;
    }
  }

  void _change() {
    if (_starting) return;
    StartNextPeriod.open(context, widget.ended.budgetId, toHome: true);
  }

  @override
  Widget build(BuildContext context) {
    final ended = widget.ended;
    final plan = widget.plan;
    final stops = widget.stops;
    final theme = Theme.of(context);
    final stacked = AppSizes.isLargeText(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final r = EndedResult(ended);
    final b = plan.budget;
    final first = plan.firstDay;
    final c = b.currency;
    String amt(double v) => LineCopy.amount(v, c);
    final daily = first.isRunning ? first.dailySafeToSpend : 0.0;
    final figure = LineCopy.safeFull(daily, c);

    final names = <String>[];
    for (final o in first.billCommitments) {
      if (!names.contains(o.title)) names.add(o.title);
    }
    final billsSum = first.billsSetAside;
    final toRepay = first.loansSetAside;
    final kept = b.reservedAmount ?? 0;
    final savings = b.savingsTarget ?? 0;
    final named = b.name == BudgetNames.forPeriod(b.startDate, b.endDate);
    final tabs = [
      for (final s in stops)
        if (s.kind == LineStopKind.tab) s,
    ];
    final note = StringBuffer();
    if (names.isNotEmpty) {
      note.write(
        NotRunningCopy.billsFirst(
          names,
          amt(billsSum),
          named ? b.name : NotRunningCopy.range(b.startDate, b.endDate),
        ),
      );
    }
    for (final t in tabs) {
      note.write(NotRunningCopy.tabCounted(t.title, t.day));
    }
    final notLinked = <String>[];
    for (final s in stops) {
      if (s.kind == LineStopKind.notLinked && !notLinked.contains(s.title)) {
        notLinked.add(s.title);
      }
    }
    if (notLinked.isNotEmpty) note.write(NotRunningCopy.notSetAside(notLinked));
    final noteText = note.toString().trim();

    final rows = <(String, String)>[
      (NotRunningCopy.amount, amt(b.monthlyAmount)),
      (NotRunningCopy.dates, NotRunningCopy.range(b.startDate, b.endDate)),
      if (names.isNotEmpty) (NotRunningCopy.billsSetAside, amt(billsSum)),
      if (toRepay > 0) (HomeCopy.toPayBack, amt(toRepay)),
      if (kept > 0 || savings > 0)
        (
          kept > 0 && savings > 0
              ? NotRunningCopy.keptAndSavings
              : kept > 0
              ? NotRunningCopy.keptAside
              : NotRunningCopy.savingsGoal,
          kept > 0 && savings > 0
              ? '${amt(kept)} + ${amt(savings)}'
              : amt(kept > 0 ? kept : savings),
        ),
    ];

    // The start button keeps its look while it runs; after busyAfter its
    // words become "Starting December…" with a spinner.
    Widget startLabel(String words) => _showBusy
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // In the button's own text colour.
              Builder(
                builder: (context) => SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: DefaultTextStyle.of(context).style.color,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(child: Text(NotRunningCopy.starting(b.name))),
            ],
          )
        : Text(words);
    final changeOff = _showBusy;
    final start = FilledButton(
      key: const Key('startNextPeriod'),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: _start,
      child: startLabel(NotRunningCopy.start(b.name)),
    );
    final change = OutlinedButton(
      key: const Key('changeNextPeriod'),
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: changeOff ? null : _change,
      child: Text(NotRunningCopy.changeFirst),
    );
    // After an overspend the amount is the first thing to look at.
    final Widget lead = r.over
        ? FilledButton(
            key: const Key('changeNextPeriod'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: changeOff ? null : _change,
            child: Text(NotRunningCopy.changeAmountFirst),
          )
        : start;
    final Widget second = r.over
        ? OutlinedButton(
            key: const Key('startNextPeriod'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _start,
            child: startLabel(NotRunningCopy.startAsItIs(b.name)),
          )
        : change;

    final leadText = r.over
        ? NotRunningCopy.sameAgainOver(
            ended.budgetName,
            LineCopy.amount(r.overBy, ended.currency),
          )
        : NotRunningCopy.sameAgain(ended.budgetName);

    return Column(
      key: const Key('nextPeriodReady'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            NotRunningCopy.readyToStart(b.name),
            style: LineType.sheetTitle.copyWith(color: ink, fontSize: 22),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          leadText,
          semanticsLabel: CurrencyFormatter.speechLabel(leadText),
          style: LineType.body.copyWith(color: muted),
        ),
        const SizedBox(height: 12),
        for (final (label, value) in rows)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              // At large text the value goes under its label, as FactRows
              // does, so neither is squeezed to a word a line.
              child: Flex(
                direction: stacked ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: stacked
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  if (stacked)
                    Text(label, style: LineType.body.copyWith(color: muted))
                  else
                    Expanded(
                      child: Text(
                        label,
                        style: LineType.body.copyWith(color: muted),
                      ),
                    ),
                  if (!stacked) const SizedBox(width: 12),
                  Text(
                    value,
                    semanticsLabel: CurrencyFormatter.speechLabel(value),
                    style: LineType.body.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        Semantics(
          label: NotRunningCopy.wouldStart(b.name, figure, names.length),
          child: HomeFigure(
            key: const Key('nextPeriodFigure'),
            figure: figure,
            word: NotRunningCopy.aDay,
            size: 40,
          ),
        ),
        const SizedBox(height: 12),
        PeriodLine(
          today: first.today,
          start: b.startDate,
          end: b.endDate,
          stops: stops,
          semanticsLabel: NotRunningCopy.nextLine(
            b.name,
            b.startDate,
            b.endDate,
          ),
        ),
        if (noteText.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            noteText,
            semanticsLabel: CurrencyFormatter.speechLabel(noteText),
            style: LineType.body.copyWith(color: muted),
          ),
        ],
        const SizedBox(height: 20),
        lead,
        const SizedBox(height: 10),
        second,
      ],
    );
  }
}

/// The next period couldn't be worked out (bills or budgets unreadable):
/// the prefilled form instead of the one tap.
class NextPeriodFallback extends StatelessWidget {
  final SafeToSpendEntity ended;

  const NextPeriodFallback({super.key, required this.ended});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: FilledButton(
        key: const Key('changeNextPeriod'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () =>
            StartNextPeriod.open(context, ended.budgetId, toHome: true),
        child: Text(NotRunningCopy.startNewPeriod),
      ),
    );
  }
}
