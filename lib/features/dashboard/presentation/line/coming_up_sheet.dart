import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../bills/presentation/pay/bill_pay_preview.dart';
import '../../../bills/presentation/pay/bill_pay_sheet.dart';
import '../../../bills/presentation/widgets/bill_parts.dart';
import '../../../expenses/presentation/quick_add/add_copy.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../pay_later/domain/entities/tab_ledger.dart';
import '../../../pay_later/presentation/widgets/tab_branch_line.dart';
import '../../../plan/presentation/plan_copy.dart';
import 'coming_up.dart';
import 'coming_up_pay.dart';
import 'home_copy.dart';
import 'home_sheets.dart';
import 'line_copy.dart';
import 'line_stop.dart';
import 'the_sum.dart';
import '../../../../l10n/l10n.dart';

/// Coming up's sheet for a bill it can pay or a tab it can settle (the
/// spec): the row, what paying does to today said once before the tap, one
/// filled action ("Mark paid ₹1,850", "Settle up ₹1,240") and text links.
///
/// A set-aside bill says it in one sentence ("Today’s amount stays
/// ₹868.18."). A bill that isn't set aside comes out of what is spent that
/// day, so it shows the Add preview first; an overdue one also asks when it
/// was paid (Today, or its due day), and the preview follows the choice.
/// Every figure is the engine's ([BillPayPreview]).
///
/// The ending plays here: the button presses and its words become a tick
/// and "Paid" (160 ms), the row's mark becomes the paid ring, a dwell lets
/// it be seen ([dwell]; [dwellReduced] with reduced motion), and the sheet
/// drops. [MotionHold] keeps Coming up's row in place until then; it then
/// leaves ([ComingUpSection]) and Undo rises ([noticeAfter]).
class ComingUpPaySheet extends StatefulWidget {
  final ComingUpItem item;
  final SafeToSpendEntity entity;

  /// The bill it pays, or null for a tab.
  final ComingUpBill? bill;

  /// The tab it settles, or null for a bill.
  final TabLedger? ledger;

  /// Records the payment on the day chosen; true once it is recorded.
  final Future<bool> Function(DateTime day)? onPay;

  /// Settles the tab; true once it is recorded.
  final Future<bool> Function()? onSettle;

  /// Opens the built pay sheet ("Change amount or date").
  final VoidCallback? onChange;
  final VoidCallback? onOpenBill;
  final VoidCallback? onOpenTab;
  final VoidCallback? onLinkBills;

  /// The link's words: "Link Netflix to December" for the row's own bill.
  /// The link action's words; "Link bills" when null.
  final String? linkLabel;

  /// What linking it does to today, said above the links; null when it
  /// couldn't be read.
  final ({String before, String after})? link;

  const ComingUpPaySheet({
    super.key,
    required this.item,
    required this.entity,
    this.bill,
    this.ledger,
    this.onPay,
    this.onSettle,
    this.onChange,
    this.onOpenBill,
    this.onOpenTab,
    this.onLinkBills,
    this.linkLabel,
    this.link,
  });

  /// How long the tick is held before the sheet drops.
  static const Duration dwell = Duration(milliseconds: 560);
  static const Duration dwellReduced = Duration(milliseconds: 400);

  /// From the sheet's drop to the row starting to leave: the drop itself
  /// and a short pause, so the eye lands on Coming up first.
  static const Duration afterDrop = Duration(milliseconds: 160 + 220);

  /// From the tap to the Undo notice: the dwell, the drop, the row's
  /// leaving ([ComingUpSection.leave]) and a short pause. With reduced
  /// motion, once the dwell is over.
  static Duration noticeAfter(bool reduced) => reduced
      ? dwellReduced
      : dwell +
            afterDrop +
            ComingUpSection.leave +
            const Duration(milliseconds: 240);

  /// How the Undo notice ends for [bill] paid on [day]: today's figure in
  /// bold and its words ("**₹169.18** left today."), or nothing when the
  /// payment leaves today as it was (set aside: the line under Spent today
  /// says so) or the figures couldn't be read.
  static ({String figure, String words})? noticeEnd(
    ComingUpBill bill,
    DateTime day,
  ) {
    final input = bill.input;
    if (input == null || bill.setAside) return null;
    final before = BillPayPreview.before(input);
    if (!before.isRunning) return null;
    final after = BillPayPreview.after(
      input,
      bill: bill.bill,
      amount: bill.bill.amount,
      date: day,
      committed: false,
    );
    return (figure: AddCopy.figure(after), words: ' ${AddCopy.words(after)}.');
  }

  @override
  State<ComingUpPaySheet> createState() => _ComingUpPaySheetState();
}

class _ComingUpPaySheetState extends State<ComingUpPaySheet> {
  late final DateTime _today = widget.entity.today.dateOnly;
  late DateTime _day = _today;
  bool _done = false;
  bool _busy = false;
  String? _error;

  ComingUpItem get _item => widget.item;
  ComingUpBill? get _bill => widget.bill;
  TabLedger? get _ledger => widget.ledger;
  bool get _isTab => _ledger != null;
  String get _code => widget.entity.currency;
  bool get _paidToday => _day == _today;

  /// Today before, and as it would be once paid on [_day].
  (SafeToSpendEntity, SafeToSpendEntity)? get _figures {
    final bill = _bill;
    final input = bill?.input;
    if (bill == null || input == null) return null;
    final before = BillPayPreview.before(input);
    if (!before.isRunning) return null;
    final after = BillPayPreview.after(
      input,
      bill: bill.bill,
      amount: bill.bill.amount,
      date: _day,
      committed: bill.setAside,
    );
    return (before, after);
  }

  String get _amount {
    final ledger = _ledger;
    if (ledger != null) {
      return LineCopy.amount(ledger.owed, ledger.tab.currency);
    }
    return LineCopy.amount(_bill!.bill.amount, _bill!.bill.currency);
  }

  Future<void> _go() async {
    if (_done || _busy) return;
    final reduced = AppMotion.isReduced(context);
    final dwell = reduced
        ? ComingUpPaySheet.dwellReduced
        : ComingUpPaySheet.dwell;
    // Coming up's row waits for the sheet to drop before it leaves.
    MotionHold.hold(
      dwell + (reduced ? Duration.zero : ComingUpPaySheet.afterDrop),
    );
    final clock = Stopwatch()..start();
    setState(() {
      _busy = true;
      _done = true;
      _error = null;
    });
    ComingUpSection.markPaid(_item);
    final ok = _isTab
        ? await (widget.onSettle?.call() ?? Future.value(false))
        : await (widget.onPay?.call(_day) ?? Future.value(false));
    if (!mounted) return;
    if (!ok) {
      MotionHold.hold(Duration.zero);
      ComingUpSection.unmarkPaid(_item);
      setState(() {
        _busy = false;
        _done = false;
        _error = HomeCopy.payFailed;
      });
      return;
    }
    // A settle-up taps its own confirm() (the Pay later branch's flow).
    if (!_isTab) unawaited(AppHaptics.confirm());
    final left = dwell - clock.elapsed;
    if (left > Duration.zero) await Future<void>.delayed(left);
    if (!mounted) return;
    if (!reduced) MotionHold.hold(ComingUpPaySheet.afterDrop);
    TitledSheet.close(context);
  }

  void _choose(bool dueDay) {
    final day = dueDay ? _bill!.bill.dueDate.dateOnly : _today;
    if (day == _day || _busy) return;
    setState(() => _day = day);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final bill = _bill;
    final ledger = _ledger;
    final figures = _figures;
    final setAside = bill?.setAside ?? false;
    final budget = widget.entity.budgetName;

    final String sub;
    final String doneSub;
    if (ledger != null) {
      sub = _item.overdue ? HomeCopy.tabOverdueSub : HomeCopy.tabSub;
      doneSub = HomeCopy.settledSub;
    } else {
      sub = switch (_item.kind) {
        LineStopKind.bill when _item.overdue => HomeCopy.overdueSub,
        LineStopKind.bill when _item.day == _today => HomeCopy.dueTodaySub,
        LineStopKind.bill => HomeCopy.billSub,
        _ when _item.overdue => HomeCopy.notLinkedOverdueSub,
        _ => HomeCopy.notLinkedSub,
      };
      doneSub = HomeCopy.paidSub(
        HomeCopy.paidWhen(_day, _today),
        _amount,
        bill!.budget.name,
      );
    }

    final Widget? effect;
    if (ledger != null) {
      effect = _Words(HomeCopy.settleEffect(_amount), key: _effectKey);
    } else if (setAside) {
      final (before, after) = figures ?? (null, null);
      final safe = after == null
          ? null
          : LineCopy.safeFull(after.dailySafeToSpend, _code);
      final was = before == null
          ? null
          : LineCopy.safeFull(before.dailySafeToSpend, _code);
      effect = _Words(
        safe == null
            ? L10n.current.homeFromBudgetSetAside(
                HomeCopy.paidWhen(_day, _today),
                budget,
              )
            : HomeCopy.setAsideEffect(
                day: _day,
                today: _today,
                budget: budget,
                safe: safe,
                was: safe == was ? null : was,
              ),
        key: _effectKey,
      );
    } else if (figures != null) {
      final (before, after) = figures;
      effect = BillPayPlatform(
        key: _effectKey,
        before: before,
        after: after,
        draft: _paidToday ? bill!.bill.amount : 0,
        note: _paidToday
            ? HomeCopy.draftToday
            : HomeCopy.datedEffect(
                _day,
                after.remainingDays,
                LineCopy.safeFull(after.dailySafeToSpend, _code),
              ),
        noteShape: null,
      );
    } else {
      effect = null;
    }

    final links = <Widget>[
      if (bill != null && widget.onChange != null)
        LineTextLink(
          key: const Key('comingUpChange'),
          label: bill.dueDayPayable
              ? HomeCopy.changeAmount
              : HomeCopy.changeAmountOrDate,
          onTap: _busy ? null : widget.onChange,
        ),
      if (_item.kind == LineStopKind.notLinked && widget.onLinkBills != null)
        LineTextLink(
          key: const Key('comingUpLinkBills'),
          label: widget.linkLabel ?? HomeCopy.linkBills,
          onTap: _busy ? null : widget.onLinkBills,
        ),
      if (bill != null && widget.onOpenBill != null)
        LineTextLink(
          key: const Key('comingUpOpenBill'),
          label: HomeCopy.openBill,
          onTap: _busy ? null : widget.onOpenBill,
        ),
      if (ledger != null && widget.onOpenTab != null)
        LineTextLink(
          key: const Key('comingUpOpenTab'),
          label: HomeCopy.openTab,
          onTap: _busy ? null : widget.onOpenTab,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _PayRow(
          mark: _done
              ? BranchDot(
                  key: const ValueKey('done'),
                  mark: _isTab ? BranchMark.settled : BranchMark.paid,
                  size: 16,
                )
              : MoneyShape(
                  key: const ValueKey('due'),
                  kind: ComingUpRow.shapeOf(_item.kind),
                  size: 16,
                ),
          title: ComingUpRow.when(_item, _today),
          sub: _done ? doneSub : sub,
          trailing: _amount,
        ),
        if (bill != null && bill.dueDayPayable) ...[
          const SizedBox(height: 8),
          Text(HomeCopy.paidOn, style: LineType.meta.copyWith(color: muted)),
          const SizedBox(height: 4),
          BillChoice<bool>(
            key: const Key('comingUpPaidOn'),
            label: HomeCopy.paidOn,
            options: [
              (value: false, label: HomeCopy.paidOnToday),
              (
                value: true,
                label: HomeCopy.paidOnDueDay(bill.bill.dueDate.dateOnly),
              ),
            ],
            selected: !_paidToday,
            onChanged: _busy ? (_) {} : _choose,
          ),
        ],
        if (effect != null)
          Padding(padding: const EdgeInsets.only(top: 10), child: effect),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _error!,
              key: const Key('comingUpPayError'),
              style: LineType.body.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 16),
        PrimaryButton(
          buttonKey: const Key('comingUpPay'),
          label: _isTab
              ? PlanCopy.settleUpAmount(_amount)
              : HomeCopy.markPaid(_amount),
          isDone: _done,
          doneLabel: _isTab ? HomeCopy.settled : HomeCopy.paid,
          onPressed: _go,
        ),
        if (widget.link case final link?
            when _item.kind == LineStopKind.notLinked &&
                widget.onLinkBills != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: LinkEffect(before: link.before, after: link.after),
          ),
        if (links.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(spacing: 20, children: links),
          ),
      ],
    );
  }

  static const _effectKey = Key('comingUpEffect');
}

/// One plain sentence under the row.
class _Words extends StatelessWidget {
  final String text;

  const _Words(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
    text,
    semanticsLabel: CurrencyFormatter.speechLabel(text),
    style: LineType.body.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );
}

/// The sheet's row ([SheetRow]'s layout): its mark, when, why and amount.
/// The mark and the why cross-fade when it is paid (160 ms, the mark
/// popping from 0.6); with reduced motion they change at once.
class _PayRow extends StatelessWidget {
  final Widget mark;
  final String title;
  final String sub;
  final String trailing;

  const _PayRow({
    required this.mark,
    required this.title,
    required this.sub,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 20,
                child: AnimatedSwitcher(
                  duration: reduced ? Duration.zero : AppMotion.crossFade,
                  switchInCurve: AppMotion.lineOut,
                  switchOutCurve: AppMotion.lineIn,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.6, end: 1.0).animate(a),
                      child: child,
                    ),
                  ),
                  child: mark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: LineType.rowTitle.copyWith(color: ink)),
                    FadeSwap(
                      swapKey: sub,
                      child: Text(
                        sub,
                        semanticsLabel: CurrencyFormatter.speechLabel(sub),
                        style: LineType.meta.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                trailing,
                semanticsLabel: CurrencyFormatter.speechLabel(trailing),
                style: AppTypography.figureAt(
                  type.moneyBody,
                  weight: FontWeight.w700,
                ).copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What linking a bill does to today, said before the tap: "Linking sets
/// it aside. Today’s amount ₹868.18 → ₹838.68."
class LinkEffect extends StatelessWidget {
  final String before;
  final String after;

  const LinkEffect({super.key, required this.before, required this.after});

  @override
  Widget build(BuildContext context) {
    final text = HomeCopy.linkEffect(before, after);
    return Text(
      text,
      key: const Key('comingUpLinkEffect'),
      semanticsLabel: HomeCopy.linkEffectSpoken(before, after),
      style: LineType.meta.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}
