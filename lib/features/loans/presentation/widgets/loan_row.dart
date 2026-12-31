import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_parts.dart';

/// The parts of a [LoanRow] that come together as a new loan flies to its
/// place.
enum LoanRowPart { name, amount, rest }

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

  /// From a stop's top to its mark's, beside the name.
  static const double markTop = 11;

  /// Puts its own around each part; null leaves them as they are.
  final Widget Function(LoanRowPart part, Widget child)? around;

  const LoanRow({
    super.key,
    required this.ledger,
    required this.onOpen,
    required this.onRecord,
    this.marked = true,
    this.around,
  });

  /// "₹4,500 left". The flight draws the figure and the words apart.
  static Widget standing(
    BuildContext context,
    LoanLedger l, {
    bool figure = true,
    bool words = true,
  }) {
    TextStyle shown(TextStyle style, bool on) =>
        on ? style : style.copyWith(color: Colors.transparent);
    return LoudText(
      LoanCopy.standing(l),
      style: shown(
        LineType.meta.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        words,
      ),
      loud: shown(loanAmountStyle(context, size: 15), figure),
    );
  }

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
    Widget part(LoanRowPart part, Widget child) =>
        around?.call(part, child) ?? child;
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
                        part(
                          LoanRowPart.name,
                          Text(
                            ledger.loan.person.name,
                            style: LineType.rowTitle.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        part(
                          LoanRowPart.rest,
                          LoudText(
                            LoanCopy.due(ledger),
                            style: meta,
                            loud: LineType.status.copyWith(
                              height: LineType.meta.height,
                              color: line.over,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // A repayment changes these in place.
                    amount: part(
                      LoanRowPart.amount,
                      FadeSwap(
                        swapKey: LoanCopy.standing(ledger),
                        alignment: AlignmentDirectional.topEnd,
                        child: standing(context, ledger),
                      ),
                    ),
                  ),
                  LoanSometimes(
                    child: ledger.isOpen && ledger.repaid > 0
                        ? Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: LoanBar(ledger),
                          )
                        : null,
                  ),
                  LoanSometimes(
                    child: more == null
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: part(
                              LoanRowPart.rest,
                              FadeSwap(
                                swapKey: more,
                                child: Text(more, style: meta),
                              ),
                            ),
                          ),
                  ),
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
                  child: part(
                    LoanRowPart.rest,
                    LineOutlineButton(
                      key: Key('loanRecord_${ledger.loan.id}'),
                      label: context.l10n.loanRecordRepayment,
                      labelAlign: TextAlign.center,
                      semanticLabel: context.l10n.loanRecordRepaymentFor(
                        ledger.loan.person.name,
                      ),
                      onPressed: onRecord,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
