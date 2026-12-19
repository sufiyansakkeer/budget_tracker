import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/theme/app_colors_extension.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../domain/entities/bill_entity.dart';
import '../../domain/entities/bill_enums.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../bloc/bill_state.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// Shared icon / status mapping for bills so the list, details and dashboard
/// always draw a bill the same way.
class BillVisuals {
  BillVisuals._();

  /// The time a bill without one is due (and reminded) at: the domain's
  /// 9:00 default ([BillEntity.reminderDateTime]). Show it with
  /// `format(context)` so it follows the 12/24-hour setting.
  static const TimeOfDay defaultDueTime = TimeOfDay(hour: 9, minute: 0);

  static IconData iconFor(BillCategory category) {
    switch (category) {
      case BillCategory.rent:
        return Icons.home_rounded;
      case BillCategory.utilities:
        return Icons.bolt_rounded;
      case BillCategory.electricity:
        return Icons.electric_bolt_rounded;
      case BillCategory.water:
        return Icons.water_drop_rounded;
      case BillCategory.internet:
        return Icons.wifi_rounded;
      case BillCategory.phone:
        return Icons.phone_rounded;
      case BillCategory.emi:
        return Icons.payments_rounded;
      case BillCategory.insurance:
        return Icons.shield_rounded;
      case BillCategory.subscription:
        return Icons.subscriptions_rounded;
      case BillCategory.education:
        return Icons.school_rounded;
      case BillCategory.healthcare:
        return Icons.local_hospital_rounded;
      case BillCategory.government:
        return Icons.account_balance_rounded;
      case BillCategory.creditCard:
        return Icons.credit_card_rounded;
      case BillCategory.other:
        return Icons.receipt_long_rounded;
    }
  }

  /// Semantic colour for a status.
  static Color colorFor(BuildContext context, BillStatus status) {
    final colors = context.appColors;
    return switch (status) {
      BillStatus.paid => colors.success,
      BillStatus.overdue => colors.error,
      BillStatus.dueToday => colors.warning,
      BillStatus.upcoming => colors.info,
    };
  }

  static IconData statusIcon(BillStatus status) => switch (status) {
    BillStatus.paid => Icons.check_circle_rounded,
    BillStatus.overdue => Icons.error_rounded,
    BillStatus.dueToday => Icons.today_rounded,
    BillStatus.upcoming => Icons.schedule_rounded,
  };

  static String statusLabel(BillStatus status) => switch (status) {
    BillStatus.paid => L10n.current.billStatusPaid,
    BillStatus.overdue => L10n.current.billStatusOverdue,
    BillStatus.dueToday => L10n.current.billStatusDueToday,
    BillStatus.upcoming => L10n.current.billStatusUpcoming,
  };

  /// Chip combining icon + label + colour for a status. The label wraps
  /// rather than overflowing at large text sizes.
  static StatusChip chip(BuildContext context, BillStatus status) => StatusChip(
    label: statusLabel(status),
    color: colorFor(context, status),
    icon: statusIcon(status),
    wrapLabel: true,
  );

  /// Unpaid bills due within this many days (today included) are "Due
  /// soon" in the list; later ones are "Later".
  static const int dueSoonDays = BillState.dueSoonDays;

  /// Whether an unpaid, not-overdue [bill] is due within [dueSoonDays] of
  /// [now]'s calendar day.
  static bool isDueSoon(BillEntity bill, DateTime now) =>
      BillState.isDueSoon(bill, now);

  /// The amounts of [bills] per currency, summed exactly in whole minor
  /// units and sorted by code. Different currencies are never added.
  static Map<String, double> totalsByCurrency(Iterable<BillEntity> bills) {
    final byCode = <String, List<double>>{};
    for (final b in bills) {
      (byCode[b.currency] ??= []).add(b.amount);
    }
    final codes = byCode.keys.toList()..sort();
    return {
      for (final code in codes)
        code: () {
          final math = MoneyMath.forCurrency(code);
          return math.toAmount(math.sumUnits(byCode[code]!));
        }(),
    };
  }

  /// "2 bills · ₹2,499" under a group of the list: the count, then one
  /// total per currency, never added across currencies, and never adding
  /// paid bills to unpaid ones.
  ///
  /// A group whose name already says whether it is paid ([labelled] false:
  /// Overdue, Due soon, Later, Paid) shows its unpaid totals plainly, and a
  /// paid-only group just its count. A mixed group ([labelled] true:
  /// Recurring, Not linked) names each total: "₹649 unpaid · ₹300 paid".
  static String groupSummary(List<BillEntity> bills, {bool labelled = false}) {
    final n = bills.length;
    final unpaid = totalsByCurrency(bills.where((b) => !b.isPaid));
    final paid = labelled
        ? totalsByCurrency(bills.where((b) => b.isPaid))
        : const <String, double>{};
    final t = L10n.current;
    String totals(
      Map<String, double> byCode,
      String Function(String amount) words,
    ) => [
      for (final MapEntry(key: code, value: amount) in byCode.entries)
        words(AppMoney.format(amount, currency: code)),
    ].join(' · ');
    return [
      t.billsCount(n),
      if (unpaid.isNotEmpty)
        totals(unpaid, labelled ? t.billsAmountUnpaid : (amount) => amount),
      if (paid.isNotEmpty) totals(paid, t.billsAmountPaid),
    ].join(' · ');
  }

  /// Human-friendly due text, e.g. "Due tomorrow", "3 days overdue",
  /// "Due in 2 weeks", "Due 14 Oct".
  static String dueText(BillEntity bill) {
    final t = L10n.current;
    if (bill.isPaid) {
      return bill.paidDate == null
          ? t.billStatusPaid
          : t.billPaidDate(AppDates.day(bill.paidDate!));
    }
    final diff = calendarDaysBetween(DateTime.now(), bill.dueDate);
    if (diff < 0) return t.billDaysOverdue(-diff);
    if (diff == 0) return t.billStatusDueToday;
    if (diff == 1) return t.billDueTomorrow;
    if (diff < 14) return t.billDueInDays(diff);
    if (diff < 60) return t.billDueInWeeks((diff / 7).round());
    return t.billDueOn(AppDates.day(bill.dueDate));
  }
}

/// How a bill row says where its money stands: set aside, not linked,
/// linked (due after the budget ends) or not set aside (linked to a budget
/// that doesn't hold it).
enum BillRowLink {
  setAside,
  notLinked,
  linked,
  notSetAside;

  /// The word the row shows after when it is due.
  String get label => switch (this) {
    setAside => L10n.current.billRowSetAside,
    notLinked => L10n.current.billRowNotLinked,
    linked => L10n.current.billRowLinked,
    notSetAside => L10n.current.billRowNotSetAside,
  };
}

/// One bill on Plan → Bills (the spec's plain list, in Home's Coming up
/// rows): its shape, the name and the amount on the first line; under
/// them when it is due ("Overdue since Sat 5 Dec" in bold ink, never
/// crimson) and its link state as a word, so it never rests on the shape
/// alone. A bill due within [BillVisuals.dueSoonDays] (or overdue) carries
/// a 48 dp "Mark paid" ([onPay]); the rest of the row opens the bill.
///
/// Shapes: the bill square when set aside or linked, the dashed branch
/// when not, a ticked ring once paid.
class BillListRow extends StatefulWidget {
  final BillEntity bill;
  final BillRowLink link;
  final VoidCallback? onTap;
  final VoidCallback? onPay;

  /// A payment shown ahead of the data (the Bills list's paid ending): the
  /// ticked ring and [BillRowPaid.words] where the row stands, with Mark
  /// paid fading where it was. The shape and the words cross-fade when it
  /// comes and goes.
  final BillRowPaid? paid;

  /// The row's own focus, so focus can follow the bill when it moves.
  final FocusNode? focusNode;

  /// "Now"; tests pass a fixed day.
  final DateTime? now;

  /// On a wide window's list and details, whether this bill is the one
  /// the details pane shows: drawn with the `raised` fill and a 4 dp ink
  /// bar at its start, and announced as selected. Null where rows open
  /// their bill's screen.
  final bool? selected;

  const BillListRow({
    super.key,
    required this.bill,
    required this.link,
    this.onTap,
    this.onPay,
    this.now,
    this.selected,
    this.paid,
    this.focusNode,
  });

  /// "Overdue since Sat 5 Dec", "Today", "Tomorrow", "Tue 15 Dec, in 6
  /// days", "Fri 18 Dec" or "Paid Thu 3 Dec"; [loud] when overdue.
  static ({String text, bool loud}) when(BillEntity bill, DateTime now) {
    final t = L10n.current;
    final today = DateTime(now.year, now.month, now.day);
    if (bill.isPaid) {
      final paid = bill.paidDate;
      return (
        text: paid == null
            ? t.billStatusPaid
            : calendarDaysBetween(today, paid) == 0
            ? t.billPaidToday
            : t.billPaidDate(AppDates.weekday(paid, now: today)),
        loud: false,
      );
    }
    final due = bill.dueDate;
    final day = AppDates.weekday(due, now: today);
    final diff = calendarDaysBetween(today, due);
    if (diff < 0) return (text: t.billOverdueSince(day), loud: true);
    if (diff == 0) return (text: t.billTodayDay(day), loud: false);
    if (diff == 1) return (text: t.billTomorrowDay(day), loud: false);
    if (diff < BillVisuals.dueSoonDays) {
      return (text: t.billDayInDays(diff, day), loud: false);
    }
    return (text: day, loud: false);
  }

  @override
  State<BillListRow> createState() => _BillListRowState();
}

class _BillListRowState extends State<BillListRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final type = context.appTypography;
    final bill = widget.bill;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    final now = widget.now ?? DateTime.now();
    final paidNow = widget.paid;
    final isPaid = bill.isPaid || paidNow != null;
    final when = paidNow == null
        ? BillListRow.when(bill, now)
        : (text: paidNow.words, loud: false);
    final amount = AppMoney.format(bill.amount, currency: bill.currency);
    final word = isPaid ? null : widget.link.label;

    final shapeKind = isPaid
        ? null
        : widget.link == BillRowLink.setAside ||
              widget.link == BillRowLink.linked
        ? MoneyShapeKind.bill
        : MoneyShapeKind.branch;
    final Widget shape = BillShapeSwap(
      swapKey: shapeKind ?? 'paid',
      pop: shapeKind == null,
      child: shapeKind == null
          ? Icon(
              Icons.check_circle_outline_rounded,
              key: const ValueKey('billPaidRing'),
              size: 18,
              color: ink,
            )
          : MoneyShape(key: const ValueKey('billShape'), kind: shapeKind),
    );
    final metaText = '${when.text}${word == null ? '' : ' · $word'}';
    final meta = FadeSwap(
      swapKey: metaText,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: when.text,
              style: when.loud
                  ? TextStyle(color: ink, fontWeight: FontWeight.w700)
                  : null,
            ),
            if (word != null) ...[
              const TextSpan(text: ' · '),
              TextSpan(
                text: word,
                style: TextStyle(color: ink, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
        style: LineType.meta.copyWith(color: muted),
      ),
    );
    final spoken = CurrencyFormatter.forSpeech(
      word == null
          ? context.l10n.billRowSpoken(bill.title, amount, when.text)
          : context.l10n.billRowSpokenWord(bill.title, amount, when.text, word),
    );

    // The whole row is the "open bill" button (so its target is the row's
    // full height); Mark paid stays its own button inside it.
    final picking = widget.selected != null;
    final picked = widget.selected ?? false;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      button: widget.onTap != null,
      selected: picking ? picked : null,
      label: spoken,
      onTap: widget.onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          focusNode: widget.focusNode,
          excludeFromSemantics: true,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedScale(
            scale: _pressed && !reduced ? 0.98 : 1,
            duration: reduced ? Duration.zero : AppMotion.micro,
            curve: AppMotion.lineOut,
            child: _pickedLook(
              context,
              picked,
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: picked ? Colors.transparent : line.hair,
                    ),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    // Rows that can be picked keep 12 dp inside the fill.
                    padding: EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: picking ? 12 : 0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 22,
                          child: Center(child: shape),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ExcludeSemantics(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            bill.title,
                                            style: LineType.rowTitle.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: isPaid ? muted : ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          amount,
                                          style: AppTypography.figureAt(
                                            type.moneyBody,
                                            size: 16,
                                            weight: FontWeight.w800,
                                          ).copyWith(color: ink),
                                        ),
                                      ],
                                    ),
                                    if (widget.onPay == null) meta,
                                  ],
                                ),
                              ),
                              if (widget.onPay != null)
                                _metaAndPay(
                                  context,
                                  ExcludeSemantics(child: meta),
                                  // Paid ahead of the data: it fades where
                                  // it stood (120 ms) and takes no taps.
                                  IgnorePointer(
                                    ignoring: paidNow != null,
                                    child: ExcludeSemantics(
                                      excluding: paidNow != null,
                                      child: AnimatedOpacity(
                                        opacity: paidNow == null ? 1 : 0,
                                        duration: reduced
                                            ? Duration.zero
                                            : AppMotion.micro,
                                        curve: AppMotion.lineIn,
                                        child: LineOutlineButton(
                                          key: const ValueKey('markPaid'),
                                          label: context.l10n.billMarkPaid,
                                          semanticLabel:
                                              CurrencyFormatter.forSpeech(
                                                context.l10n.billMarkPaidSpoken(
                                                  bill.title,
                                                  amount,
                                                ),
                                              ),
                                          onPressed: widget.onPay,
                                        ),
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
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The picked row's look: the `raised` fill (12 dp corners) and a 4 dp
  /// ink bar at its start.
  Widget _pickedLook(BuildContext context, bool picked, Widget row) {
    if (!picked) return row;
    final ink = Theme.of(context).colorScheme.onSurface;
    return DecoratedBox(
      key: const Key('billRowPicked'),
      decoration: BoxDecoration(
        color: context.line.raised,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            row,
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: ink),
            ),
          ],
        ),
      ),
    );
  }

  /// The meta words beside Mark paid; from large text, Mark paid goes
  /// under them so neither is squeezed.
  Widget _metaAndPay(BuildContext context, Widget meta, Widget pay) {
    if (AppSizes.isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [meta, const SizedBox(height: 6), pay],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: meta),
        const SizedBox(width: 12),
        pay,
      ],
    );
  }
}

/// How a row shows a payment ahead of its data ([BillListRow.paid]):
/// "Paid today · from December".
@immutable
class BillRowPaid {
  final String words;

  const BillRowPaid(this.words);

  @override
  bool operator ==(Object other) =>
      other is BillRowPaid && other.words == words;

  @override
  int get hashCode => words.hashCode;
}

/// A row's shape changing in place: the old one fades (120 ms
/// [AppMotion.lineIn]) as the new one fades in (160 ms [AppMotion.lineOut]);
/// the paid ring also grows from 0.6 ([pop]). At once with reduced motion.
class BillShapeSwap extends StatefulWidget {
  final Object swapKey;
  final bool pop;
  final AlignmentGeometry alignment;
  final Widget child;

  const BillShapeSwap({
    super.key,
    required this.swapKey,
    required this.pop,
    this.alignment = Alignment.center,
    required this.child,
  });

  @override
  State<BillShapeSwap> createState() => _BillShapeSwapState();
}

class _BillShapeSwapState extends State<BillShapeSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
    value: 1,
  );
  late final CurvedAnimation _in = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
  );
  late final Animation<double> _out = Tween(begin: 1.0, end: 0.0).animate(
    CurvedAnimation(
      parent: _c,
      curve: const Interval(0, 0.75, curve: AppMotion.lineIn),
    ),
  );
  late final Animation<double> _scale = Tween(
    begin: 0.6,
    end: 1.0,
  ).animate(_in);
  Widget? _old;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && _old != null && mounted) {
        setState(() => _old = null);
      }
    });
  }

  @override
  void didUpdateWidget(BillShapeSwap old) {
    super.didUpdateWidget(old);
    if (old.swapKey == widget.swapKey) return;
    if (AppMotion.isReduced(context)) {
      _old = null;
      _c.value = 1;
      return;
    }
    _old = old.child;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    final child = widget.pop && old != null
        ? ScaleTransition(scale: _scale, child: widget.child)
        : widget.child;
    return Stack(
      alignment: widget.alignment,
      clipBehavior: Clip.none,
      children: [
        if (old != null)
          FadeTransition(
            key: const ValueKey('shapeOld'),
            opacity: _out,
            child: old,
          ),
        FadeTransition(
          key: const ValueKey('shapeNew'),
          opacity: old == null ? kAlwaysCompleteAnimation : _in,
          child: child,
        ),
      ],
    );
  }
}
