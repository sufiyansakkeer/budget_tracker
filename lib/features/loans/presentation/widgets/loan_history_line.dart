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
import 'loan_mark.dart';
import 'loan_parts.dart';
import 'loan_stop.dart';

/// One loan as a line: the day the money moved, every repayment since, and
/// at its end the due date with the action, or the day it was settled.
class LoanHistoryLine extends StatefulWidget {
  final LoanLedger ledger;
  final String? Function(String? budgetId) budgetName;

  /// Opens a repayment to change it.
  final ValueChanged<LoanEntry> onEntry;

  /// Asks to count what was let go again.
  final VoidCallback onLetGo;
  final VoidCallback onRecord;

  /// On the button in the due card, to know when it is out of view.
  final Key? recordKey;

  const LoanHistoryLine({
    super.key,
    required this.ledger,
    required this.budgetName,
    required this.onEntry,
    required this.onLetGo,
    required this.onRecord,
    this.recordKey,
  });

  /// More repayments than this fold away, all but the last two.
  static const int foldAbove = 3;

  @override
  State<LoanHistoryLine> createState() => _LoanHistoryLineState();
}

class _LoanHistoryLineState extends State<LoanHistoryLine> {
  bool _unfolded = false;
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _settled = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.ledger;
    final t = context.l10n;
    final line = context.line;
    final token = Object.hash(l, _unfolded);
    final counts = !l.loan.isCancelled;
    final repaid = [
      for (final e in l.repayments)
        if (e.kind == LoanEntryKind.repayment) e,
    ];
    final folded = !_unfolded && repaid.length > LoanHistoryLine.foldAbove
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
            onTap: () => setState(() => _unfolded = true),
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
                subs: [_movement(e), _leftAfter(e)],
                amount: _less(e.amount),
                onTap: counts ? () => widget.onEntry(e) : null,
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
                onTap: counts ? widget.onLetGo : null,
              ),
            ),
      if (l.isOpen)
        (
          'due',
          LoanMark(LoanMarkKind.of(l)),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _DueCard(
              ledger: l,
              setAsideIn: widget.budgetName(l.loan.setAsideBudgetId),
              onRecord: widget.onRecord,
              recordKey: widget.recordKey,
            ),
          ),
        )
      else if (l.status == LoanStatus.settled)
        ('settled', const LoanMark(LoanMarkKind.done), _settledStop(context)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (key, mark, words)) in stops.indexed)
          LoanMoving(
            key: ValueKey(key),
            token: token,
            arrives: _settled,
            child: LoanStop(
              mark: mark,
              markTop: key == 'due' ? 14 : 11,
              before: i == 0 ? null : line.spent,
              after: i == stops.length - 1 ? null : line.spent,
              child: words,
            ),
          ),
      ],
    );
  }

  String _movement(LoanEntry e) => LoanCopy.movement(
    widget.ledger.loan,
    e,
    widget.budgetName(e.budgetId),
    widget.ledger.today,
  );

  String _leftAfter(LoanEntry e) {
    final left = widget.ledger.outstandingAfter(e);
    return left > 0
        ? context.l10n.loanLeft(_money(left))
        : context.l10n.loanNothingLeft;
  }

  String _money(double v) => LoanCopy.money(v, widget.ledger.loan.currency);
  String _less(double v) => LoanCopy.less(v, widget.ledger.loan.currency);

  double _sum(List<LoanEntry> entries) {
    final money = MoneyMath.forCurrency(widget.ledger.loan.currency);
    return money.toAmount(money.sumUnits(entries.map((e) => e.amount)));
  }

  Widget _settledStop(BuildContext context) {
    final l = widget.ledger;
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
        [title, ?amount, ...subs].join(context.l10n.commonListSeparator),
      ),
      onTap: onTap,
      child: body,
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
