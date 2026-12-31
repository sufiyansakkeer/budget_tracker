import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/loan_entry.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';
import 'loan_change_motion.dart';
import 'loan_mark.dart';
import 'loan_parts.dart';
import 'loan_stop.dart';

/// One loan as a line: the day the money moved, every repayment since, and
/// at its end the due date with the action, or the day it was settled. A
/// repayment sends the end stop down the line and lands where it was; the
/// one that settles the loan fills the end stop as it arrives.
class LoanHistoryLine extends StatelessWidget {
  final LoanLedger ledger;
  final LoanChange change;
  final String? Function(String? budgetId) budgetName;

  /// What settling did to today's amount, said at the end of the line.
  final String? payoff;

  /// Opens a repayment to change it.
  final ValueChanged<LoanEntry> onEntry;

  /// Asks to count what was let go again.
  final VoidCallback onLetGo;
  final VoidCallback onRecord;

  /// On the button in the due card, to know when it is out of view.
  final Key? recordKey;

  /// Every repayment shows, however many.
  final bool unfolded;
  final VoidCallback onUnfold;

  const LoanHistoryLine({
    super.key,
    required this.ledger,
    required this.change,
    required this.budgetName,
    required this.onEntry,
    required this.onLetGo,
    required this.onRecord,
    required this.unfolded,
    required this.onUnfold,
    this.payoff,
    this.recordKey,
  });

  /// More repayments than this fold away, all but the last two.
  static const int foldAbove = 3;

  @override
  Widget build(BuildContext context) {
    final l = ledger;
    final t = context.l10n;
    final counts = !l.loan.isCancelled;
    final repaid = [
      for (final e in l.repayments)
        if (e.kind == LoanEntryKind.repayment) e,
    ];
    final folded = !unfolded && repaid.length > foldAbove
        ? repaid.sublist(0, repaid.length - 2)
        : const <LoanEntry>[];
    final foldedIds = {for (final e in folded) e.id};

    // Each stop: its key, its mark and its words.
    final stops = <(String, Widget, Widget)>[
      (
        'principal',
        LoanMark(l.loan.isLent ? LoanMarkKind.lent : LoanMarkKind.borrowed),
        _row(
          context,
          title: l.loan.isLent ? t.loanYouLent : t.loanYouBorrowed,
          subs: [_movement(l.principal)],
          amount: LoanCopy.money(l.original, l.loan.currency),
        ),
      ),
      if (folded.isNotEmpty)
        (
          'fold',
          _CountMark(folded.length),
          _row(
            context,
            key: const Key('loanUnfold'),
            title: t.loanEarlier,
            subs: [
              t.loanSpan(
                LoanCopy.day(folded.first.date, l.today),
                LoanCopy.day(folded.last.date, l.today),
              ),
            ],
            amount: _less(_sum(folded)),
            icon: Icons.keyboard_arrow_down_rounded,
            onTap: onUnfold,
          ),
        ),
      for (final e in l.repayments)
        if (!foldedIds.contains(e.id))
          if (e.kind == LoanEntryKind.repayment)
            (
              e.id,
              const LoanMark(LoanMarkKind.done),
              _row(
                context,
                key: Key('loanEntry_${e.id}'),
                title: LoanCopy.repaidBy(l.loan),
                subs: [_movement(e), _leftAfter(context, e)],
                amount: _less(e.amount),
                onTap: counts ? () => onEntry(e) : null,
              ),
            )
          else
            (
              e.id,
              const LoanMark(LoanMarkKind.letGo),
              _row(
                context,
                key: Key('loanEntry_${e.id}'),
                title: t.loanLetGo,
                subs: [_movement(e)],
                amount: _less(e.amount),
                onTap: counts ? onLetGo : null,
              ),
            ),
    ];

    return LoanMotionColumn(
      change: change,
      rail: context.line.spent,
      items: [
        for (final (key, mark, words) in stops)
          LoanMotionItem(
            id: key,
            markTop: 11,
            // Its mark and its words come in on their own.
            delay: 0,
            length: 0,
            child: LoanStop(
              markTop: 11,
              before: null,
              after: null,
              mark: LoanEnter(
                change: change,
                kind: LoanEnterKind.land,
                delay: 80,
                length: 280,
                child: mark,
              ),
              child: LoanEnter(change: change, delay: 90, child: words),
            ),
          ),
        if (l.isOpen || l.status == LoanStatus.settled)
          LoanMotionItem(
            // One stop, due or settled, so it travels as itself.
            id: 'end',
            markTop: l.isOpen ? 14 : 11,
            child: LoanStop(
              markTop: l.isOpen ? 14 : 11,
              before: null,
              after: null,
              mark: _EndMark(ledger: l, change: change),
              child: LoanMotionColumn(
                change: change,
                items: [
                  if (l.isOpen)
                    LoanMotionItem(
                      id: 'due',
                      delay: 130,
                      leave: 70,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: _DueCard(
                          ledger: l,
                          setAsideIn: budgetName(l.loan.setAsideBudgetId),
                          onRecord: onRecord,
                          recordKey: recordKey,
                        ),
                      ),
                    )
                  else
                    LoanMotionItem(
                      id: 'settled',
                      delay: 190,
                      child: _settledStop(context),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _movement(LoanEntry e) =>
      LoanCopy.movement(ledger.loan, e, budgetName(e.budgetId), ledger.today);

  String _leftAfter(BuildContext context, LoanEntry e) {
    final left = ledger.outstandingAfter(e);
    return left > 0
        ? context.l10n.loanLeft(_money(left))
        : context.l10n.loanNothingLeft;
  }

  String _money(double v) => LoanCopy.money(v, ledger.loan.currency);
  String _less(double v) => LoanCopy.less(v, ledger.loan.currency);

  double _sum(List<LoanEntry> entries) {
    final money = MoneyMath.forCurrency(ledger.loan.currency);
    return money.toAmount(money.sumUnits(entries.map((e) => e.amount)));
  }

  Widget _settledStop(BuildContext context) {
    final l = ledger;
    final t = context.l10n;
    final days = calendarDaysBetween(l.principal.date, l.lastDate);
    final repayments = l.repayments
        .where((e) => e.kind == LoanEntryKind.repayment)
        .length;
    return _row(
      context,
      title: t.loanSettledOn(LoanCopy.day(l.lastDate, l.today)),
      subs: [
        [
          if (repayments > 0) t.loanRepaymentsCount(repayments),
          days == 0
              ? t.loanSameDay
              : l.loan.isLent
              ? t.loanDaysAfterLent(days)
              : t.loanDaysAfterBorrowed(days),
        ].join(t.commonListSeparator),
      ],
      payoff: payoff,
      last: true,
    );
  }

  /// Words and an amount; with [onTap] a button that ends in a chevron.
  Widget _row(
    BuildContext context, {
    Key? key,
    required String title,
    required List<String> subs,
    String? amount,
    IconData icon = Icons.chevron_right_rounded,
    VoidCallback? onTap,
    String? payoff,
    bool last = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final meta = LineType.meta.copyWith(color: scheme.onSurfaceVariant);
    final body = DecoratedBox(
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: context.line.hair)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: LoanWordsAndAmount(
            words: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: LineType.rowTitle.copyWith(color: scheme.onSurface),
                ),
                const SizedBox(height: 2),
                for (final sub in subs) Text(sub, style: meta),
                if (payoff != null)
                  LoanEnter(
                    change: change,
                    kind: LoanEnterKind.rise,
                    delay: 250,
                    length: 160,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        payoff,
                        key: const Key('loanPayoff'),
                        style: LineType.action.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            amount: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (amount != null)
                  Text(
                    amount,
                    softWrap: false,
                    style: loanAmountStyle(context, size: 15),
                  ),
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(icon, size: 18, color: scheme.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return LoanPressRow(
      key: key,
      semantics: CurrencyFormatter.forSpeech(
        [
          title,
          ?amount,
          ...subs,
          ?payoff,
        ].join(context.l10n.commonListSeparator),
      ),
      onTap: onTap,
      child: body,
    );
  }
}

/// The line's last mark: how the loan stands, filled by the tick once it is
/// settled. The ring stays under the tick until that covers it, and is back
/// at once when an Undo opens the loan again.
class _EndMark extends StatefulWidget {
  final LoanLedger ledger;
  final LoanChange change;

  const _EndMark({required this.ledger, required this.change});

  @override
  State<_EndMark> createState() => _EndMarkState();
}

class _EndMarkState extends State<_EndMark> {
  /// The ring last shown.
  LoanMarkKind? _ring;

  @override
  void initState() {
    super.initState();
    _ring = _open(widget.ledger);
  }

  static LoanMarkKind? _open(LoanLedger l) =>
      l.isOpen ? LoanMarkKind.of(l) : null;

  @override
  void didUpdateWidget(_EndMark old) {
    super.didUpdateWidget(old);
    _ring = _open(widget.ledger) ?? _ring;
  }

  @override
  Widget build(BuildContext context) {
    final settled = !widget.ledger.isOpen;
    return Stack(
      children: [
        if (_ring case final ring?)
          LoanEnter(
            key: const Key('loanEndRing'),
            change: widget.change,
            shown: !settled,
            length: 0,
            leaveDelay: 490,
            leaveLength: 0,
            child: LoanMark(ring),
          ),
        LoanEnter(
          key: const Key('loanEndTick'),
          change: widget.change,
          kind: LoanEnterKind.fill,
          shown: settled,
          delay: 210,
          length: 280,
          leaveLength: 120,
          child: const LoanMark(LoanMarkKind.done),
        ),
      ],
    );
  }
}

/// When it is due and what is set aside for it, with the page's action.
class _DueCard extends StatelessWidget {
  final LoanLedger ledger;
  final String? setAsideIn;
  final VoidCallback onRecord;
  final Key? recordKey;

  const _DueCard({
    required this.ledger,
    required this.setAsideIn,
    required this.onRecord,
    required this.recordKey,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final loan = ledger.loan;
    final sub = LoanCopy.dueSub(loan.direction, loan.dueDate, ledger.today);
    final meta = LineType.meta.copyWith(color: scheme.onSurfaceVariant);
    final aside = setAsideIn;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.line.raised,
        borderRadius: BorderRadius.circular(LineShapes.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            LoanCopy.dueTitle(loan.direction, loan.dueDate, ledger.today),
            style: LineType.action.copyWith(color: scheme.onSurface),
          ),
          if (sub != null) Text(sub, style: meta),
          if (aside != null && LoanCopy.isSetAside(ledger)) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                LoanMark(
                  LoanMarkKind.setAside,
                  size: 14,
                  ground: context.line.raised,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.loanSetAsideIn(
                      LoanCopy.money(ledger.outstanding, loan.currency),
                      aside,
                    ),
                    style: meta.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.smd),
          PrimaryButton(
            key: recordKey,
            buttonKey: const Key('loanRecordRepayment'),
            label: context.l10n.loanRecordRepayment,
            onPressed: onRecord,
          ),
        ],
      ),
    );
  }
}

/// How many repayments are folded away, on a filled mark.
class _CountMark extends StatelessWidget {
  final int count;

  const _CountMark(this.count);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: LoanStop.markSize,
      height: LoanStop.markSize,
      padding: const EdgeInsets.all(3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface,
        shape: BoxShape.circle,
      ),
      child: FittedBox(
        child: Text(
          '$count',
          style: LineType.status.copyWith(color: theme.scaffoldBackgroundColor),
        ),
      ),
    );
  }
}
