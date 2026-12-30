import 'package:flutter/material.dart';

import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../loans/presentation/loan_access.dart';
import '../../../bills/domain/entities/bill_failure.dart';
import '../../../bills/domain/usecases/get_bills_usecase.dart';
import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/not_running_copy.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../domain/entities/budget_error.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/services/budget_names.dart';
import '../../domain/services/safe_to_spend_calculator.dart';
import '../../domain/usecases/manage_budget_usecase.dart';
import '../new_period.dart';
import '../start_next_period.dart';

/// "Start new budget period" (the spec, Plan → Budget): a sheet that asks
/// the one real question, when the new period starts, as radio rows with
/// their consequence in words, the safe choice preselected. Facts below
/// follow the choice (the rolled name, dates, amount, the bills it sets
/// aside and those no budget sets aside); the pinned footer holds "Change
/// amount or set-asides", the figure it gives and the filled button, named
/// for what it does.
class StartPeriodSheet extends StatefulWidget {
  final BudgetEntity current;
  final List<NewPeriodOption> options;

  /// Which option is picked first.
  final int initial;
  final DateTime today;

  /// Opens the budget form for the period after [current]; hidden when
  /// null or when the picked option isn't that period.
  final VoidCallback? onChangeAmount;

  const StartPeriodSheet({
    super.key,
    required this.current,
    required this.options,
    required this.today,
    this.initial = 0,
    this.onChangeAmount,
  });

  /// "Today" for [open]. Tests pin it.
  static DateTime Function() clock = DateTime.now;

  /// Reads what the sheet needs, asks, and starts what is picked. [budget]
  /// is the budget whose page it opens from; [figures] its engine result
  /// today. [preferToday] picks "Today" first (a budget that hasn't
  /// started, from "Start it today instead"). Completes with the new
  /// period's id, or null when nothing started.
  static Future<String?> open(
    BuildContext context, {
    required BudgetEntity budget,
    SafeToSpendEntity? figures,
    bool preferToday = false,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final today = clock().dateOnly;
    final List<NewPeriodOption> options;
    try {
      options = await _options(budget, figures, today);
    } catch (e) {
      debugPrint('[error] Working out the new budget period: $e');
      if (messenger != null) {
        AppSnack.showOn(messenger, NewPeriodCopy.unavailable);
      }
      return null;
    }
    if (options.isEmpty || !context.mounted) return null;
    final todayAt = options.indexWhere((o) => o.when == NewPeriodWhen.today);
    var openForm = false;
    final picked = await AppBottomSheet.show<NewPeriodOption>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => StartPeriodSheet(
        current: budget,
        options: options,
        today: today,
        initial: preferToday && todayAt >= 0 ? todayAt : 0,
        onChangeAmount: () {
          openForm = true;
          Navigator.of(sheet).pop();
        },
      ),
    );
    if (openForm && context.mounted) {
      await StartNextPeriod.open(context, budget.id);
      return null;
    }
    if (picked == null) return null;
    return NewPeriodWriter.start(messenger, picked);
  }

  static Future<List<NewPeriodOption>> _options(
    BudgetEntity budget,
    SafeToSpendEntity? figures,
    DateTime today,
  ) async {
    final manage = getIt<ManageBudgetUseCase>();
    final bills = switch (await getIt<GetBillsUseCase>()()) {
      BillSuccess(:final data) => data,
      BillError(:final failure) => throw StateError(failure.message),
    };
    final budgets = await manage.getAll();
    final loans = await LoanAccess.read(today: today);
    if (loans == null) throw StateError('Loans could not be read');
    final current = budgets.firstWhere(
      (b) => b.id == budget.id,
      orElse: () => budget,
    );
    // A budget that hasn't started: the active one running today ends
    // yesterday if it starts today.
    BudgetEntity? running;
    SafeToSpendEntity? runningFigures;
    if (current.startDate.dateOnly.isAfter(today)) {
      final activeId = await manage.activeBudgetId();
      running = budgets
          .where(
            (b) =>
                b.id == activeId &&
                !b.isArchived &&
                b.currency == current.currency &&
                b.isActiveOn(today),
          )
          .firstOrNull;
      if (running != null && getIt.isRegistered<GetSafeToSpendUseCase>()) {
        final result = await getIt<GetSafeToSpendUseCase>()(
          budgetId: running.id,
          referenceDate: today,
        );
        if (result case BudgetSuccess(:final data)) runningFigures = data;
      }
    }
    return NewPeriodOptions.build(
      current: current,
      today: today,
      bills: bills,
      budgets: budgets,
      enumerator: getIt.isRegistered<BillOccurrenceEnumerator>()
          ? getIt<BillOccurrenceEnumerator>()
          : const BillOccurrenceEnumerator(),
      calculator: getIt<SafeToSpendCalculator>(),
      currentFigures: figures,
      running: running,
      runningFigures: runningFigures,
      loans: loans,
    );
  }

  @override
  State<StartPeriodSheet> createState() => _StartPeriodSheetState();
}

class _StartPeriodSheetState extends State<StartPeriodSheet> {
  late int _picked = widget.initial.clamp(0, widget.options.length - 1);

  NewPeriodOption get _o => widget.options[_picked];

  /// Whether "Change amount or set-asides" (the form, with the dates after
  /// the current period) fits the picked option.
  bool get _formFits {
    final o = _o;
    if (widget.onChangeAmount == null || !o.creates || o.cut != null) {
      return false;
    }
    final after = StartNextPeriod.datesAfter(widget.current);
    return o.budget.startDate.dateOnly == after.start;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final o = _o;
    final type = context.appTypography;
    final figure = LineCopy.safeFull(
      o.firstDay.dailySafeToSpend,
      o.budget.currency,
    );
    final link = LineTextLink(
      key: const Key('newPeriodChangeAmount'),
      label: NewPeriodCopy.changeAmount,
      onTap: widget.onChangeAmount,
    );
    // At 200 % text the footer would leave little room for the choice, so
    // the link moves to the end of the rows.
    final large = MediaQuery.textScalerOf(context).scale(10) >= 18;
    // At large text a date never breaks inside itself ("Mon 28 / Dec").
    String unbroken(String text) =>
        AppSizes.isLargeText(context) ? AppDates.keepTogether(text) : text;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: NewPeriodCopy.title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(title: NewPeriodCopy.title),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    unbroken(
                      NewPeriodCopy.question(widget.current, widget.today),
                    ),
                    style: LineType.bodyLarge.copyWith(color: ink),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    container: true,
                    label: NewPeriodCopy.startsLabel,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, option) in widget.options.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _OptionRow(
                            key: Key('newPeriodOption_${option.when.name}'),
                            title: unbroken(option.title),
                            detail: unbroken(option.detail),
                            selected: i == _picked,
                            onTap: () => setState(() => _picked = i),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppFadeSwap(
                    child: KeyedSubtree(
                      key: ValueKey(_picked),
                      child: FactRows(rows: _facts(o)),
                    ),
                  ),
                  if (large && _formFits) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: link,
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.line.hair)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!large && _formFits) ...[
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: link,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!o.changesNothing)
                    Semantics(
                      liveRegion: true,
                      label: CurrencyFormatter.forSpeech(
                        NewPeriodCopy.figureSpoken(figure, o),
                      ),
                      excludeSemantics: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            NewPeriodCopy.figureLabel,
                            style: LineType.meta.copyWith(
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text.rich(
                            key: const Key('newPeriodFigure'),
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: figure,
                                  style: AppTypography.figureAt(
                                    type.moneyBody,
                                    size: 22,
                                    weight: FontWeight.w800,
                                  ).copyWith(color: ink),
                                ),
                                TextSpan(
                                  text: unbroken('  ${NewPeriodCopy.when(o)}'),
                                  style: LineType.rowTitle.copyWith(color: ink),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  PrimaryButton(
                    buttonKey: const Key('newPeriodStart'),
                    label: o.action,
                    onPressed: () =>
                        Navigator.of(context).pop(o.changesNothing ? null : o),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FactRow> _facts(NewPeriodOption o) {
    final b = o.budget;
    final c = b.currency;
    final cur = widget.current;
    final rolled =
        b.name != cur.name &&
        cur.name == BudgetNames.forPeriod(cur.startDate, cur.endDate) &&
        !b.name.contains('–');
    final setAside =
        (cur.reservedAmount ?? 0) > 0 || (cur.savingsTarget ?? 0) > 0;
    final billNames = <String>{
      for (final occ in o.firstDay.billCommitments) occ.title,
    }.toList();
    final notLinked = o.notLinked;
    final notLinkedTotal = notLinked.fold<double>(0, (s, x) => s + x.amount);
    return [
      FactRow(
        label: NewPeriodCopy.name,
        value: b.name,
        sub: o.creates && rolled ? NewPeriodCopy.monthAfter(cur.name) : null,
      ),
      FactRow(
        label: NewPeriodCopy.dates,
        value: NewPeriodCopy.span(b.startDate, b.endDate),
        sub: NewPeriodCopy.days(o.firstDay.totalDays),
      ),
      FactRow(
        label: NewPeriodCopy.amount,
        value: LineCopy.amount(b.monthlyAmount, c),
        sub: !o.creates
            ? null
            : setAside
            ? NewPeriodCopy.sameSetAsides(cur.name)
            : NewPeriodCopy.sameAs(cur.name),
      ),
      FactRow(
        label: NewPeriodCopy.billsSetAside,
        value: o.firstDay.billsSetAside > 0
            ? LineCopy.amount(o.firstDay.billsSetAside, c)
            : NewPeriodCopy.none,
        sub: billNames.isEmpty ? null : NotRunningCopy.andList(billNames),
      ),
      if (o.firstDay.loansSetAside > 0)
        FactRow(
          label: HomeCopy.toPayBack,
          value: LineCopy.amount(o.firstDay.loansSetAside, c),
          sub: NotRunningCopy.andList(
            {for (final x in o.firstDay.loanCommitments) x.title}.toList(),
          ),
        ),
      if (notLinked.isNotEmpty)
        FactRow(
          label: NewPeriodCopy.notLinked,
          value: LineCopy.amount(notLinkedTotal, c),
          sub: NotRunningCopy.andList([for (final x in notLinked) x.title]),
        ),
    ];
  }
}

/// One answer: a 22 dp radio, the answer in 15/700 and what it does in
/// 13.5 muted, inside a 16 dp-round outline (1.5 dp `track`; picked, 2 dp
/// ink on `raised`). Pressed it settles to 0.98 over 120 ms.
class _OptionRow extends StatefulWidget {
  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  const _OptionRow({
    super.key,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_OptionRow> createState() => _OptionRowState();
}

class _OptionRowState extends State<_OptionRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final on = widget.selected;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: on,
      button: true,
      label: '${widget.title}. ${widget.detail}',
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.98 : 1,
          duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
          curve: AppMotion.lineOut,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: EdgeInsets.symmetric(
              horizontal: on ? 13.5 : 14,
              vertical: on ? 11.5 : 12,
            ),
            decoration: BoxDecoration(
              color: on ? line.raised : null,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: on ? ink : line.track,
                width: on ? 2 : 1.5,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.scaffoldBackgroundColor,
                      border: Border.all(
                        color: on ? ink : line.track,
                        width: on ? 7 : 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: LineType.rowTitle.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 34 * 13.5),
                        child: Text(
                          widget.detail,
                          semanticsLabel: CurrencyFormatter.speechLabel(
                            widget.detail,
                          ),
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
