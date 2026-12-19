import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/pay_later_failure.dart';
import '../../domain/entities/tab_ledger.dart';
import '../../domain/usecases/tab_payment_usecase.dart';
import '../pay_later_failure_copy.dart';
import 'tab_branch_line.dart';
import '../../../../l10n/l10n.dart';

/// Settling a tab in one tap (the spec): the branch's "Settle up ₹1,240"
/// pays the whole amount the tab owes, today, as one payment, with Undo.
/// No sheet: tab purchases were counted when they were bought, so settling
/// never changes today's amount and there is nothing to show before it.
/// Part payments stay on the tab's screen ("Record a part payment").
///
/// The branch is the ending, one move after another: the purchases the
/// money pays off tick oldest first (40 ms apart, 160 ms each), the button
/// fades (160 ms); then the payment row takes its place and the rows below
/// glide (200 ms), the settle-up ring fills into the settled mark (200 ms)
/// and the total rolls; then Undo rises with its 4 s countdown. Reduced
/// motion: all at once, the countdown stays.
abstract final class SettleUp {
  /// The gap between two ticks; all of them start within [tickSpread].
  static const Duration tickStep = Duration(milliseconds: 40);
  static const Duration tickSpread = Duration(milliseconds: 120);

  /// One tick: the mark pops from 0.6 and fades in.
  static const Duration tick = Duration(milliseconds: 160);

  /// The settle-up ring filling into the settled mark.
  static const Duration fill = Duration(milliseconds: 200);

  /// The Settle up button fading out once the ticks are done.
  static const Duration buttonOut = Duration(milliseconds: 160);

  /// From the branch taking the payment to Undo rising: the row's arrival,
  /// the ring and the total's roll (within 300 ms), and a short dwell.
  static const Duration beforeNotice = Duration(milliseconds: 540);

  /// When the [i]th of [n] ticks starts: [tickStep] apart, closer when
  /// there are many, so the last starts by [tickSpread].
  static Duration tickDelay(int i, int n) {
    if (n < 2) return Duration.zero;
    final step = math.min(
      tickStep.inMilliseconds,
      tickSpread.inMilliseconds ~/ (n - 1),
    );
    return Duration(milliseconds: i * step);
  }

  /// How long the ticks of [n] rows and the button's fade take: when the
  /// branch takes the payment.
  static Duration beforeBranch(int n) =>
      tickDelay(math.max(0, n - 1), n) + tick + buttonOut;

  /// How many rows on [rows] the payment will tick: the money it pays
  /// off ([BranchRow.owes]) not yet paid off.
  static int ticks(List<BranchRow> rows) =>
      rows.where((r) => r.owes && !r.paidOff).length;

  /// Records the whole of what [ledger] owes as one payment on [today].
  /// On success: the `confirm()` tap, then, once the branch has ticked
  /// ([rows], [reduced]), [RefreshBuses.payLater] so every screen takes
  /// the payment, then the Undo notice on [messenger]. On failure the
  /// notice says why. Returns whether it was recorded.
  ///
  /// With [noticeAfter] (Home's Coming up sheet, which has no branch to
  /// tick) every screen hears at once and Undo rises after it, once the
  /// sheet has dropped and the tab's row has left.
  static Future<bool> settle({
    required ScaffoldMessengerState messenger,
    required TabPaymentUseCase payments,
    required TabLedger ledger,
    required DateTime today,
    required List<BranchRow> rows,
    required bool reduced,
    Duration? noticeAfter,
  }) async {
    final id = const Uuid().v4();
    final amount = ledger.owed;
    final result = await payments.record(
      paymentId: id,
      tabId: ledger.tab.id,
      amount: amount,
      paidDate: DateTime(today.year, today.month, today.day),
    );
    switch (result) {
      case PayLaterSuccess():
        AppHaptics.confirm();
        ending(
          messenger: messenger,
          payments: payments,
          ledger: ledger,
          paymentId: id,
          rows: rows,
          reduced: reduced,
          noticeAfter: noticeAfter,
        );
        return true;
      case PayLaterError(:final failure):
        debugPrint('[error] Settling a tab: ${failure.message}');
        if (messenger.mounted) {
          AppSnack.showOn(
            messenger,
            failure.shown(_t.payLaterCouldntSettle),
          );
        }
        return false;
    }
  }

  /// What follows a recorded payment ([paymentId]) that cleared [ledger]:
  /// once the branch has ticked ([rows], [reduced]) every screen hears of
  /// it ([RefreshBuses.payLater]), then Undo rises on [messenger]. With
  /// [noticeAfter] every screen hears at once and Undo rises after it.
  /// The one-tap settle-up ends this way, and so does a payment from the
  /// payment sheet that pays the tab off.
  static void ending({
    required ScaffoldMessengerState messenger,
    required TabPaymentUseCase payments,
    required TabLedger ledger,
    required String paymentId,
    required List<BranchRow> rows,
    required bool reduced,
    Duration? noticeAfter,
  }) {
    void offer() {
      if (!messenger.mounted) return;
      offerUndo(
        messenger,
        tabName: ledger.tab.name,
        amount: ledger.owed,
        currency: ledger.tab.currency,
        paymentId: paymentId,
        payments: payments,
      );
    }

    if (noticeAfter != null) {
      RefreshBuses.payLater.notifyChanged();
      Timer(noticeAfter, offer);
    } else if (reduced) {
      RefreshBuses.payLater.notifyChanged();
      offer();
    } else {
      // Not tied to the screen: the payment is recorded, so every
      // screen hears of it even if this one has gone.
      Timer(beforeBranch(ticks(rows)), () {
        RefreshBuses.payLater.notifyChanged();
        Timer(beforeNotice, offer);
      });
    }
  }

  /// "Ravi’s canteen settled, ₹1,240." with Undo, which deletes the
  /// payment (the tab owes it again).
  static void offerUndo(
    ScaffoldMessengerState messenger, {
    required String tabName,
    required double amount,
    required String currency,
    required String paymentId,
    required TabPaymentUseCase payments,
  }) {
    final text = PlanCopy.settledNotice(
      tabName,
      AppMoney.format(amount, currency: currency),
    );
    AppSnack.presentUndo(
      messenger,
      key: const Key('settleUpSnackBar'),
      actionKey: const Key('settleUpUndo'),
      // The notice says its figures aloud itself.
      message: TextSpan(text: text),
      onUndo: () async {
        final undone = await payments.delete(paymentId);
        switch (undone) {
          case PayLaterSuccess():
            RefreshBuses.payLater.notifyChanged();
          case PayLaterError(:final failure):
            debugPrint('[error] Undoing a settle-up: ${failure.message}');
            if (messenger.mounted) {
              AppSnack.showOn(
                messenger,
                failure.shown(_t.payLaterCouldntUndo),
              );
            }
        }
      },
    );
  }

  /// Whether [ledger] owes nothing, in its currency's units.
  static bool isSettled(TabLedger ledger) =>
      MoneyMath.forCurrency(ledger.tab.currency).toUnits(ledger.owed) <= 0;
}

/// Fades [child] out once [gone] (after [delay], 160 ms ease-in) and keeps
/// it out of reach while it goes. With reduced motion it goes at once.
class FadeAway extends StatefulWidget {
  final bool gone;
  final Duration delay;
  final Widget child;

  const FadeAway({
    super.key,
    required this.gone,
    this.delay = Duration.zero,
    required this.child,
  });

  @override
  State<FadeAway> createState() => _FadeAwayState();
}

class _FadeAwayState extends State<FadeAway>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, value: widget.gone ? 1 : 0);
    _opacity = _curve();
  }

  Animation<double> _curve() {
    final total = widget.delay + SettleUp.buttonOut;
    final start = total == Duration.zero
        ? 0.0
        : widget.delay.inMicroseconds / total.inMicroseconds;
    return Tween(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _c,
        curve: Interval(start, 1, curve: AppMotion.lineIn),
      ),
    );
  }

  @override
  void didUpdateWidget(FadeAway old) {
    super.didUpdateWidget(old);
    if (old.gone == widget.gone) return;
    if (!widget.gone || AppMotion.isReduced(context)) {
      _c.value = widget.gone ? 1 : 0;
      return;
    }
    _c.duration = widget.delay + SettleUp.buttonOut;
    _opacity = _curve();
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: widget.gone,
    child: ExcludeSemantics(
      excluding: widget.gone,
      child: FadeTransition(opacity: _opacity, child: widget.child),
    ),
  );
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
