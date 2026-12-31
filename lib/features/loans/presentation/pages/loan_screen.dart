import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../plan/presentation/plan_tab.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loan_reminders.dart';
import '../bloc/loans_cubit.dart';
import '../bloc/loans_state.dart';
import '../loan_actions.dart';
import '../loan_copy.dart';
import '../loan_payoff.dart';
import '../loan_routes.dart';
import '../widgets/loan_change_motion.dart';
import '../widgets/loan_figure.dart';
import '../widgets/loan_history_line.dart';
import '../widgets/loan_mark.dart';
import '../widgets/loan_parts.dart';
import '../widgets/loan_sheets.dart';
import '../widgets/repayment_sheet.dart';
import 'loans_overview_screen.dart';

enum _Menu { settle, cancel, delete, bringBack }

/// One loan: what is still owed, then its whole history as a line that ends
/// at the due date and the action. The rest of what is known follows.
class LoanScreen extends StatefulWidget {
  final String loanId;

  const LoanScreen({super.key, required this.loanId});

  @override
  State<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends State<LoanScreen>
    with SingleTickerProviderStateMixin {
  /// What moves when the loan does.
  late final LoanChange _change;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _record = GlobalKey();

  /// The due card's button is out of view, so the pinned one stands in.
  final ValueNotifier<bool> _pinned = ValueNotifier(false);

  /// The loan as last shown, kept while its page leaves after a delete.
  LoanLedger? _last;

  /// The loan as last open: what the pinned button says as it leaves.
  LoanLedger? _lastOpen;

  /// Repayments folded away on the line were asked for.
  bool _unfolded = false;
  bool _leaving = false;
  bool _busy = false;

  /// The contact was just copied; said for a moment in its place.
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void initState() {
    super.initState();
    _change = LoanChange(this);
    _change.clock.addStatusListener(_onChangeStatus);
    _scroll.addListener(_checkPinned);
    context.read<LoansCubit>().load();
  }

  @override
  void dispose() {
    _change.dispose();
    _copiedTimer?.cancel();
    _scroll.dispose();
    _pinned.dispose();
    super.dispose();
  }

  /// The parts have settled where they stay, so the button may have moved.
  void _onChangeStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPinned());
  }

  void _checkPinned() {
    if (!mounted) return;
    if (!(_last?.isOpen ?? false)) {
      _pinned.value = false;
      return;
    }
    final button = _record.currentContext?.findRenderObject();
    final page = context.findRenderObject();
    if (button is! RenderBox || page is! RenderBox || !button.hasSize) {
      // Scrolled out of the list's reach.
      _pinned.value = true;
      return;
    }
    final top = button.localToGlobal(Offset.zero, ancestor: page).dy;
    final bottom = page.size.height - MediaQuery.paddingOf(context).bottom;
    final under =
        MediaQuery.paddingOf(context).top + kToolbarHeight - button.size.height;
    _pinned.value = top + button.size.height > bottom || top < under;
  }

  /// Starts the motion before the page builds with the loan as it is now.
  void _onLoans(BuildContext context, LoansState state) {
    final before = _last;
    final after = state.byId(widget.loanId);
    if (_leaving || before == null || after == null || before == after) return;
    _change.begin(
      reduced: AppMotion.isReduced(context),
      back: after.outstanding > before.outstanding,
    );
  }

  void _unfold() {
    _change.begin(reduced: AppMotion.isReduced(context));
    setState(() => _unfolded = true);
  }

  // ── Actions ────────────────────────────────────────────────────────────

  /// Back to the top once something moved, where the figure changes.
  void _toTop(bool changed) {
    if (!changed || !mounted || !_scroll.hasClients) return;
    if (AppMotion.isReduced(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: AppMotion.move, curve: AppMotion.lineOut);
    }
  }

  Future<void> _recordRepayment(LoanLedger l) async =>
      _toTop(await RepaymentSheet.record(context, l));

  Future<void> _settle(LoanLedger l) =>
      _once(() async => _toTop(await SettleLoanSheet.show(context, l)));

  /// Runs one write at a time.
  Future<void> _once(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _countAgain(LoanLedger l) => _once(() async {
    if (!await CountAgainSheet.show(context, l) || !mounted) return;
    _toTop(await LoanActions.countAgain(context, l) != null);
  });

  Future<void> _cancel(LoanLedger l) => _once(() async {
    if (!await CancelLoanSheet.show(context, l) || !mounted) return;
    _toTop(await LoanActions.cancel(context, l) != null);
  });

  Future<void> _bringBack(LoanLedger l) => _once(() async {
    _toTop(await LoanActions.bringBack(context, l) != null);
  });

  /// Undo is offered, so it isn't asked first. The page leaves with it.
  Future<void> _delete(LoanLedger l) => _once(() async {
    _leaving = true;
    final deleted = await LoanActions.delete(context, l);
    if (!mounted) return;
    if (deleted == null) {
      _leaving = false;
      return;
    }
    context.canPop() ? context.pop() : context.go(PlanTab.loans.location);
  });

  Future<void> _changeDueDate(LoanLedger l) => _once(() async {
    final start = l.principal.date.dateOnly;
    final first = start.isAfter(l.today) ? start : l.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: first,
      firstDate: first,
      lastDate: DateTime(l.today.year + 20, 12, 31),
      helpText: context.l10n.loanNewDueDate,
    );
    if (picked == null || !mounted) return;
    await LoanActions.changeDueDate(context, l, picked.dateOnly);
  });

  Future<void> _copy(String contact) async {
    await Clipboard.setData(ClipboardData(text: contact));
    if (!mounted) return;
    AppHaptics.confirm();
    SemanticsService.announce(
      context.l10n.loanCopied,
      Directionality.of(context),
    );
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) => BlocConsumer<LoansCubit, LoansState>(
    listener: _onLoans,
    builder: (context, state) {
      final ledger = _leaving ? _last : state.byId(widget.loanId);
      _last = ledger;
      if (ledger?.isOpen ?? false) _lastOpen = ledger;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkPinned());
      final t = context.l10n;
      return Scaffold(
        appBar: AppBar(
          title: ledger == null ? null : Text(ledger.loan.person.name),
          actions: [
            if (ledger != null) ...[
              if (!ledger.loan.isCancelled)
                IconButton(
                  key: const Key('loanEdit'),
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: t.loanEdit,
                  onPressed: _busy
                      ? null
                      : () => LoanRoutes.edit(context, ledger.loan.id),
                ),
              _menu(ledger),
            ],
          ],
        ),
        body: AppStateSwitcher(
          child: ledger != null
              ? KeyedSubtree(
                  key: const ValueKey('content'),
                  child: _content(context, state, ledger),
                )
              : switch (state.status) {
                  LoansStatus.loading => const FormSkeleton(
                    key: ValueKey('loading'),
                    rows: 4,
                  ),
                  LoansStatus.error => LoansLoadError(
                    key: const ValueKey('error'),
                    onRetry: () => context.read<LoansCubit>().load(retry: true),
                  ),
                  LoansStatus.loaded => EmptyState(
                    key: const ValueKey('gone'),
                    icon: Icons.search_off_rounded,
                    title: t.loanGoneTitle,
                    message: t.loanGoneBody,
                    actionLabel: t.loanBackToLoans,
                    actionIcon: Icons.arrow_back_rounded,
                    onAction: () => context.canPop()
                        ? context.pop()
                        : context.go(PlanTab.loans.location),
                  ),
                },
        ),
      );
    },
  );

  Widget _menu(LoanLedger l) {
    final t = context.l10n;
    PopupMenuItem<_Menu> item(_Menu value, String title, [String? hint]) =>
        PopupMenuItem(
          key: Key('loanMenu_${value.name}'),
          value: value,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title),
              if (hint != null)
                Text(
                  hint,
                  style: LineType.meta.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        );
    return PopupMenuButton<_Menu>(
      key: const Key('loanMore'),
      tooltip: t.loanMore,
      enabled: !_busy,
      popUpAnimationStyle: AppMotion.menuStyle(context),
      onSelected: (choice) => switch (choice) {
        _Menu.settle => _settle(l),
        _Menu.cancel => _cancel(l),
        _Menu.delete => _delete(l),
        _Menu.bringBack => _bringBack(l),
      },
      itemBuilder: (_) => [
        if (l.loan.isCancelled)
          item(_Menu.bringBack, t.loanBringBack, t.loanBringBackHint)
        else ...[
          if (l.isOpen) item(_Menu.settle, t.loanMarkSettled),
          item(_Menu.cancel, t.loanCancel, t.loanCancelHint),
        ],
        // One with repayments keeps its history: it is cancelled instead.
        if (!l.hasRepayments)
          item(_Menu.delete, t.loanDelete, t.loanDeleteHint),
      ],
    );
  }

  Widget _content(BuildContext context, LoansState state, LoanLedger l) {
    // Room for the pinned button over the last row.
    final foot = l.isOpen
        ? MediaQuery.textScalerOf(context).scale(20) + 68
        : 0.0;
    return Stack(
      children: [
        AppPageBody(
          builder: (context, padding) => ListView(
            controller: _scroll,
            padding: padding.copyWith(
              top: AppSpacing.sm,
              bottom: padding.bottom + foot,
            ),
            children: [
              LoanMotionColumn(
                change: _change,
                items: _items(context, state, l),
              ),
            ],
          ),
        ),
        // Once the loan is settled it stays to slide away.
        if (_lastOpen case final open?)
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: _PinnedRecord(
              shown: _pinned,
              label: context.l10n.loanRecordLeft(
                LoanCopy.money(open.outstanding, open.loan.currency),
              ),
              onPressed: () => _recordRepayment(open),
            ),
          ),
      ],
    );
  }

  /// The page from top to bottom, each part known by what it says: after a
  /// change the parts that stay travel to their places, and the rest fade.
  List<LoanMotionItem> _items(
    BuildContext context,
    LoansState state,
    LoanLedger l,
  ) {
    final t = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final muted = LineType.bodyLarge.copyWith(color: scheme.onSurfaceVariant);
    final note = l.loan.note?.trim() ?? '';
    final others = [
      for (final other in state.loans)
        if (other.loan.id != l.loan.id &&
            other.isOpen &&
            other.loan.person.id == l.loan.person.id)
          other,
    ];
    final ofRepaid = LoanCopy.ofRepaid(l);
    final inAll = _inAll(l, others);
    return [
      if (note.isNotEmpty)
        LoanMotionItem(
          id: 'note $note',
          child: Text(note, style: muted),
        ),
      LoanMotionItem(
        id: 'figure',
        child: LoanFigure(
          key: const Key('loanFigure'),
          change: _change,
          figure: LoanCopy.money(LoanCopy.figure(l), l.loan.currency),
          word: LoanCopy.figureWord(l),
          later: l.loan.isCancelled,
        ),
      ),
      if (l.isOpen && l.repaid > 0)
        LoanMotionItem(
          id: 'repaid $ofRepaid',
          child: Text(
            ofRepaid,
            semanticsLabel: CurrencyFormatter.forSpeech(ofRepaid),
            style: muted,
          ),
        ),
      if (l.status == LoanStatus.overdue)
        LoanMotionItem(id: 'late', child: _late(context, l)),
      if (l.loan.isCancelled)
        LoanMotionItem(
          id: 'leftOut',
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const LoanMark(LoanMarkKind.cancelled),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.loanLeftOut,
                    style: LineType.action.copyWith(color: scheme.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ),
      LoanMotionItem(
        id: 'line',
        child: Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.lg,
          ),
          child: LoanHistoryLine(
            key: ValueKey(l.loan.id),
            ledger: l,
            change: _change,
            budgetName: state.budgetName,
            payoff: LoanPayoff.of(l, state.budgets),
            onEntry: (e) async =>
                _toTop(await RepaymentSheet.edit(context, l, e)),
            onLetGo: () => _countAgain(l),
            onRecord: () => _recordRepayment(l),
            recordKey: _record,
            unfolded: _unfolded,
            onUnfold: _unfold,
          ),
        ),
      ),
      ..._facts(context, l),
      for (final other in others)
        LoanMotionItem(
          id: 'other ${other.loan.id}',
          child: _other(context, other),
        ),
      if (inAll != null)
        LoanMotionItem(
          id: inAll,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: LoudText(
              inAll,
              style: LineType.bodyLarge.copyWith(color: scheme.onSurface),
              loud: loanAmountStyle(context, size: 15),
            ),
          ),
        ),
      if (l.isOpen)
        LoanMotionItem(
          id: 'settle',
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineTextLink(
              key: const Key('loanSettle'),
              label: t.loanMarkSettled,
              onTap: () => _settle(l),
            ),
          ),
        ),
      if (l.loan.isCancelled)
        LoanMotionItem(
          id: 'bringBack',
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineOutlineButton(
                key: const Key('loanBringBack'),
                icon: Icons.undo_rounded,
                label: t.loanBringBack,
                labelAlign: TextAlign.center,
                onPressed: _busy ? null : () => _bringBack(l),
              ),
            ),
          ),
        ),
    ];
  }

  /// "4 days late", and the way to change that.
  Widget _late(BuildContext context, LoanLedger l) {
    final t = context.l10n;
    final over = context.line.over;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LoanOverdueCross(color: over),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                t.loanDaysLate(-l.daysUntilDue!),
                style: LineType.action.copyWith(color: over),
              ),
            ),
          ],
        ),
        LineTextLink(
          key: const Key('loanMoreTime'),
          label: l.loan.isLent ? t.loanGiveMoreTime : t.loanChangeDate,
          onTap: _busy ? null : () => _changeDueDate(l),
        ),
      ],
    );
  }

  /// The reminder and the contact, each on its own so the one that stays
  /// travels when the other goes.
  List<LoanMotionItem> _facts(BuildContext context, LoanLedger l) {
    final t = context.l10n;
    final contact = l.loan.person.contact?.trim() ?? '';
    final reminds = l.isOpen && l.loan.dueDate != null;
    return [
      if (reminds)
        LoanMotionItem(
          id: 'reminder',
          // Once the contact has made way for it.
          delay: 160,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: contact.isEmpty ? AppSpacing.sm : 0,
            ),
            child: FactRows(
              rows: [
                FactRow(label: t.billReminder, value: _reminder(context, l)),
              ],
            ),
          ),
        ),
      if (contact.isNotEmpty)
        LoanMotionItem(
          id: 'contact',
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: reminds
                    ? Border(top: BorderSide(color: context.line.hair))
                    : null,
              ),
              child: FactRows(
                rows: [
                  FactRow(
                    key: const Key('loanContact'),
                    label: t.loanContact,
                    value: _copied ? t.loanCopied : LoanCopy.ltr(contact),
                    trailing: Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 18,
                      semanticLabel: MaterialLocalizations.of(
                        context,
                      ).copyButtonLabel,
                    ),
                    onTap: () => _copy(contact),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  String _reminder(BuildContext context, LoanLedger l) {
    final t = context.l10n;
    final all = LoanReminders.of(l);
    if (all.isEmpty) return t.loanReminderOff;
    final next = LoanReminders.next(all, context.read<LoansCubit>().clock());
    return next == null
        ? t.loanLastReminder(LoanCopy.day(all.last.at, l.today))
        : t.loanReminderAt(
            LoanCopy.day(next, l.today),
            AppDates.time(context, next),
          );
  }

  /// "Rahul owes you ₹12,000 in all": this loan and the [others] that go
  /// the same way in its currency. Null when there is nothing to add up.
  ({String text, String loud})? _inAll(LoanLedger l, List<LoanLedger> others) {
    final same = [
      for (final o in others)
        if (o.loan.direction == l.loan.direction &&
            o.loan.currency == l.loan.currency)
          o,
    ];
    if (!l.isOpen || same.isEmpty) return null;
    final money = MoneyMath.forCurrency(l.loan.currency);
    final amount = LoanCopy.money(
      money.toAmount(
        money.sumUnits([l.outstanding, for (final o in same) o.outstanding]),
      ),
      l.loan.currency,
    );
    final name = LoanCopy.first(l.loan.person.name);
    final t = context.l10n;
    return (
      text: l.loan.isLent
          ? t.loanOwesInAll(name, amount)
          : t.loanYouOweInAll(name, amount),
      loud: amount,
    );
  }

  /// "Rahul also owes you ₹2,000": another open loan with the same person.
  Widget _other(BuildContext context, LoanLedger other) {
    final t = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final name = LoanCopy.first(other.loan.person.name);
    final amount = LoanCopy.money(other.outstanding, other.loan.currency);
    final words = other.loan.isLent
        ? t.loanAlsoOwesYou(name, amount)
        : t.loanYouAlsoOwe(name, amount);
    final note = other.loan.note?.trim() ?? '';
    return LoanPressRow(
      key: Key('loanOther_${other.loan.id}'),
      semantics: CurrencyFormatter.forSpeech(
        [words, if (note.isNotEmpty) note].join(t.commonListSeparator),
      ),
      onTap: () => context.pushReplacement(LoanRoutes.loan(other.loan.id)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.line.hair)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LoudText(
                    (text: words, loud: amount),
                    style: LineType.bodyLarge.copyWith(color: scheme.onSurface),
                    loud: loanAmountStyle(context, size: 15),
                  ),
                  if (note.isNotEmpty)
                    Text(
                      note,
                      style: LineType.meta.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// The page's action, pinned while the one on the line is out of view. It
/// slides up over 200 ms and turns round if that comes back.
class _PinnedRecord extends StatelessWidget {
  final ValueNotifier<bool> shown;
  final String label;
  final VoidCallback onPressed;

  const _PinnedRecord({
    required this.shown,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    return ValueListenableBuilder<bool>(
      valueListenable: shown,
      builder: (context, on, child) => ExcludeSemantics(
        excluding: !on,
        child: IgnorePointer(
          ignoring: !on,
          child: ExcludeFocus(
            excluding: !on,
            child: AnimatedSlide(
              offset: Offset(0, on ? 0 : 1.1),
              duration: AppMotion.respectReducedMotion(context, AppMotion.move),
              curve: on ? AppMotion.lineOut : AppMotion.lineIn,
              child: child,
            ),
          ),
        ),
      ),
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: line.navBg,
            border: Border(top: BorderSide(color: line.hair)),
          ),
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  child: PrimaryButton(
                    buttonKey: const Key('loanRecordPinned'),
                    label: label,
                    onPressed: onPressed,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
