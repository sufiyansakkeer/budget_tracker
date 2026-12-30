import 'package:flutter/material.dart';

import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_parts.dart';
import 'loan_row.dart';
import 'loan_stop.dart';

/// One side's loans as a line in the order they are due: overdue, today,
/// what is still to come, then those with no date. Settled and cancelled
/// ones follow as plain rows.
///
/// A row a filter or a save brings in fades in while the rest glide to
/// their new places.
class LoanLineList extends StatefulWidget {
  /// In `LoansOverview.shown`'s order.
  final List<LoanLedger> loans;
  final DateTime today;
  final ValueChanged<LoanLedger> onOpen;
  final ValueChanged<LoanLedger> onRecord;

  const LoanLineList({
    super.key,
    required this.loans,
    required this.today,
    required this.onOpen,
    required this.onRecord,
  });

  @override
  State<LoanLineList> createState() => _LoanLineListState();
}

class _LoanLineListState extends State<LoanLineList> {
  /// Rows that mount with the list are simply there; later ones arrive.
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _settled = true);
  }

  Widget _moving(String key, Object token, Widget child) => LoanMoving(
    key: ValueKey(key),
    token: token,
    arrives: _settled,
    child: child,
  );

  LoanRow _row(LoanLedger l, {required bool marked}) => LoanRow(
    ledger: l,
    marked: marked,
    onOpen: () => widget.onOpen(l),
    onRecord: () => widget.onRecord(l),
  );

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final open = [
      for (final l in widget.loans)
        if (l.isOpen) l,
    ];
    final finished = [
      for (final l in widget.loans)
        if (!l.isOpen) l,
    ];
    final late = open.where((l) => l.status == LoanStatus.overdue).length;
    // Any change to what is listed, or how tall a row is.
    final token = Object.hashAll(widget.loans);
    final last = open.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Stop [late] of the line is today; the loans sit around it.
        if (open.isNotEmpty)
          for (var i = 0; i <= last; i++)
            if (i == late)
              _moving(
                'today',
                token,
                LoanStop(
                  mark: const LoanMark(LoanMarkKind.today),
                  before: i == 0 ? null : line.spent,
                  after: i == last ? null : line.track,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      context.l10n.loansTodayStop(
                        LoanCopy.day(widget.today, widget.today),
                      ),
                      style: LineType.action.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              )
            else if (open[i < late ? i : i - 1] case final l)
              _moving(
                l.loan.id,
                token,
                LoanStop(
                  mark: LoanMark(LoanMarkKind.of(l)),
                  markTop: 11,
                  before: i == 0
                      ? null
                      : i < late
                      ? line.spent
                      : line.track,
                  after: i == last
                      ? null
                      : i < late
                      ? line.spent
                      : line.track,
                  child: _row(l, marked: false),
                ),
              ),
        if (finished.isNotEmpty) ...[
          _moving(
            'finished',
            token,
            Padding(
              padding: EdgeInsets.only(top: open.isEmpty ? 0 : 24),
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.loansFinished,
                  style: LineType.status.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          for (final l in finished)
            _moving(l.loan.id, token, _row(l, marked: true)),
        ],
      ],
    );
  }
}
