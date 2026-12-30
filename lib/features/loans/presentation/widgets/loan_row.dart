import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_parts.dart';

/// One loan in a list: who, what is left and when it is due; a bar once
/// something is repaid. An overdue loan carries its action.
///
/// On the overview's line the mark sits on the line, so [marked] is false
/// there.
class LoanRow extends StatelessWidget {
  final LoanLedger ledger;
  final VoidCallback onOpen;
  final VoidCallback onRecord;
  final bool marked;

  const LoanRow({
    super.key,
    required this.ledger,
    required this.onOpen,
    required this.onRecord,
    this.marked = true,
  });

  /// Under the due line: "₹3,000 of ₹10,000 repaid · Bike repair", or the
  /// note alone while nothing is repaid.
  static String? detail(LoanLedger l) {
    final note = l.loan.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    if (l.isOpen && l.repaid > 0) {
      final repaid = LoanCopy.ofRepaid(l);
      return hasNote ? '$repaid · $note' : repaid;
    }
    return l.isOpen && hasNote ? note : null;
  }

  static String spoken(LoanLedger l) => CurrencyFormatter.forSpeech(
    [
      l.loan.person.name,
      LoanCopy.standing(l).text,
      LoanCopy.due(l).text,
      ?detail(l),
      if (l.loan.isCancelled) L10n.current.loanNotCounted,
    ].join(L10n.current.commonListSeparator),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final meta = LineType.meta.copyWith(color: muted);
    final overdue = ledger.status == LoanStatus.overdue;
    final more = detail(ledger);
    final divider = BoxDecoration(
      border: Border(bottom: BorderSide(color: line.hair)),
    );

    final row = LoanPressRow(
      key: Key('loanRow_${ledger.loan.id}'),
      semantics: spoken(ledger),
      onTap: onOpen,
      child: Padding(
        padding: EdgeInsets.only(top: 12, bottom: overdue ? 8 : 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (marked) ...[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: LoanMark(LoanMarkKind.of(ledger)),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LoanWordsAndAmount(
                    words: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ledger.loan.person.name,
                          style: LineType.rowTitle.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        LoudText(
                          LoanCopy.due(ledger),
                          style: meta,
                          loud: LineType.status.copyWith(
                            height: LineType.meta.height,
                            color: line.over,
                          ),
                        ),
                      ],
                    ),
                    amount: LoudText(
                      LoanCopy.standing(ledger),
                      style: meta,
                      loud: loanAmountStyle(context, size: 15),
                    ),
                  ),
                  if (ledger.isOpen && ledger.repaid > 0) ...[
                    const SizedBox(height: 8),
                    LoanBar(ledger),
                  ],
                  if (more != null) ...[
                    const SizedBox(height: 4),
                    Text(more, style: meta),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return DecoratedBox(
      decoration: divider,
      child: !overdue
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                row,
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: marked ? 36 : 0,
                    bottom: 14,
                  ),
                  child: LineOutlineButton(
                    key: Key('loanRecord_${ledger.loan.id}'),
                    label: context.l10n.loanRecordRepayment,
                    labelAlign: TextAlign.center,
                    semanticLabel: context.l10n.loanRecordRepaymentFor(
                      ledger.loan.person.name,
                    ),
                    onPressed: onRecord,
                  ),
                ),
              ],
            ),
    );
  }
}
