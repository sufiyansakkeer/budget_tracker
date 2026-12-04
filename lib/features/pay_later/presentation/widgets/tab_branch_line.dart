import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/pay_later_overview.dart';
import '../../domain/entities/settle_rhythm.dart';
import '../../domain/entities/tab_ledger.dart';
import 'tab_visuals.dart';

/// The mark at the left of a row on a tab's branch.
enum BranchMark {
  /// Owed from before the month: a hollow `spent` ring.
  older,

  /// A payment: a thin ring with a tick.
  paid,

  /// A purchase: a filled `spent` dot.
  purchase,

  /// The settle-up: a 19 dp `fg` ring.
  settle,

  /// Owed with no settle-up day: a dashed `fg` ring.
  open,
}

/// One row on a tab's branch: its mark, words and figure, and the purchase
/// or payment it is (so a tab's own screen can open it).
@immutable
class BranchRow {
  final BranchMark mark;
  final String title;
  final String subtitle;
  final String value;

  /// The purchase's expense, on a [BranchMark.purchase] row.
  final String? expenseId;

  /// The payment, on a [BranchMark.paid] row.
  final String? paymentId;

  /// The settle-up has money overdue: its ring is drawn in `over`.
  final bool overdue;

  const BranchRow(
    this.mark,
    this.title,
    this.subtitle,
    this.value, {
    this.expenseId,
    this.paymentId,
    this.overdue = false,
  });

  /// The settle-up (or "no day") row that ends a branch.
  bool get isEnd => mark == BranchMark.settle || mark == BranchMark.open;
}

/// Plan → Pay later (C4 spec §3.6 item 3): one vertical `spent` line. Its
/// first stop says the purchases are already counted; each tab then
/// branches off it, listing what is owed in date order (what was owed when
/// the month began, payments and purchases this month) down to its
/// settle-up, with an outline "Settle up" under it; the line ends at
/// "New tab".
///
/// Every figure is the ledger's own: purchases and payments as recorded and
/// what the tab owes ([TabLedger.owed]). "From before December" is the
/// tab's purchases before the month less its payments before it, so the
/// branch adds up to what is owed.
class TabBranchLine extends StatelessWidget {
  /// The tabs on the line, in the overview's order.
  final List<TabLedger> tabs;

  /// The day the overview is for.
  final DateTime today;

  /// Expense category names by id, to say what a purchase was.
  final Map<String, String> categoryNames;
  final ValueChanged<TabLedger> onOpenTab;
  final ValueChanged<TabLedger> onSettleUp;
  final VoidCallback onNewTab;

  const TabBranchLine({
    super.key,
    required this.tabs,
    required this.today,
    this.categoryNames = const {},
    required this.onOpenTab,
    required this.onSettleUp,
    required this.onNewTab,
  });

  /// Left edge of the main line inside the row.
  static const double lineStart = 6;

  /// Where every stop's words start.
  static const double bodyStart = 36;

  /// What a tab's branch lists, top to bottom. With [wholeHistory] (the
  /// tab's own screen) every purchase and payment is a row; otherwise those
  /// before this month are one "From before" row.
  static List<BranchRow> rows(
    TabLedger ledger, {
    required DateTime today,
    Map<String, String> categoryNames = const {},
    bool wholeHistory = false,
  }) {
    final code = ledger.tab.currency;
    final money = MoneyMath.forCurrency(code);
    String amt(double v) => AppMoney.format(v, currency: code);
    String minus(double v) => '−${amt(v)}';
    final monthStart = wholeHistory
        ? DateTime(1)
        : DateTime(today.year, today.month);
    bool before(DateTime d) => d.dateOnly.isBefore(monthStart);

    final olderUnits =
        money.sumUnits([
          for (final p in ledger.purchases)
            if (before(p.expense.date)) p.expense.amount,
        ]) -
        money.sumUnits([
          for (final p in ledger.payments)
            if (before(p.payment.paidDate)) p.payment.amount,
        ]);
    final older = money.toAmount(olderUnits);

    final items = <(DateTime, int, BranchRow)>[
      for (final p in ledger.payments)
        if (!before(p.payment.paidDate))
          (
            p.payment.paidDate.dateOnly,
            1,
            BranchRow(
              BranchMark.paid,
              PlanCopy.paid,
              // The tab's own screen also says where the payment left it.
              wholeHistory
                  ? '${PlanCopy.day(p.payment.paidDate, today)}. '
                        '${_balanceLine(p.balanceAfter, code)}'
                  : PlanCopy.day(p.payment.paidDate, today),
              minus(p.payment.amount),
              paymentId: p.payment.id,
            ),
          ),
      for (final p in ledger.purchases)
        if (!before(p.expense.date))
          (
            p.expense.date.dateOnly,
            0,
            BranchRow(
              BranchMark.purchase,
              purchaseTitle(
                p.expense,
                categoryName: categoryNames[p.expense.categoryId],
              ),
              PlanCopy.purchaseSub(
                p.expense.date,
                today,
                categoryNames[p.expense.categoryId],
              ),
              amt(p.expense.amount),
              expenseId: p.expense.id,
            ),
          ),
    ];
    // Date order; on one day, purchases before payments. The sort is
    // stable, so each keeps the ledger's own order within a day.
    items.sort((a, b) {
      final byDay = a.$1.compareTo(b.$1);
      return byDay != 0 ? byDay : a.$2.compareTo(b.$2);
    });
    final hasPurchases = items.any((i) => i.$3.mark == BranchMark.purchase);

    final BranchRow end;
    final next = ledger.nextSettleUp;
    if (ledger.owed > 0 && next != null) {
      final overdue = ledger.overdue > 0
          ? ' ${PlanCopy.overdue(amt(ledger.overdue))}'
          : '';
      end = BranchRow(
        BranchMark.settle,
        PlanCopy.settleUp,
        '${PlanCopy.settleWhen(next, today)}${overdue.isEmpty ? '' : '.$overdue'}',
        amt(ledger.owed),
        overdue: ledger.overdue > 0,
      );
    } else if (ledger.owed > 0) {
      end = BranchRow(
        BranchMark.open,
        PlanCopy.noDay,
        ledger.tab.rhythm is OnDemand
            ? PlanCopy.payWhenAsked
            : PlanCopy.setDate,
        amt(ledger.owed),
      );
    } else if (ledger.credit > 0) {
      end = BranchRow(
        BranchMark.settle,
        PlanCopy.inCredit,
        PlanCopy.paidAhead,
        amt(ledger.credit),
      );
    } else {
      end = BranchRow(
        BranchMark.settle,
        PlanCopy.settled,
        PlanCopy.nothingOwed,
        amt(0),
      );
    }

    return [
      if (olderUnits != 0)
        BranchRow(
          BranchMark.older,
          PlanCopy.fromBefore(today),
          PlanCopy.owedAtStart,
          older < 0 ? minus(-older) : amt(older),
        ),
      for (final i in items) i.$3,
      // The tab's own screen says "Nothing yet" in its figure.
      if (!hasPurchases && !wholeHistory)
        BranchRow(
          BranchMark.older,
          PlanCopy.noPurchases(today),
          PlanCopy.nothingAdded,
          amt(0),
        ),
      end,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final line = context.line;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PlanCopy.tabsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Stop(
            key: const Key('payLaterAlreadyCounted'),
            lineTop: 14,
            marker: _Halo(child: const MoneyShape(kind: MoneyShapeKind.spent)),
            markerTop: 3,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 18),
              child: _Measure(
                child: Text.rich(
                  const TextSpan(
                    children: [
                      TextSpan(
                        text: PlanCopy.alreadyCounted,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: PlanCopy.alreadyCountedBody),
                    ],
                  ),
                  style: TextStyle(fontSize: 15, height: 1.45, color: ink),
                ),
              ),
            ),
          ),
          for (final ledger in tabs)
            _Stop(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: line.hair)),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TabHeader(
                        ledger: ledger,
                        onTap: () => onOpenTab(ledger),
                      ),
                      const SizedBox(height: 2),
                      TabBranch(
                        key: Key('payLaterBranch_${ledger.tab.id}'),
                        name: ledger.tab.name,
                        rows: rows(
                          ledger,
                          today: today,
                          categoryNames: categoryNames,
                        ),
                      ),
                      if (ledger.owed > 0) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: LineOutlineButton(
                            key: Key('payLaterSettleUp_${ledger.tab.id}'),
                            label: PlanCopy.settleUp,
                            semanticLabel: PlanCopy.settleUpFor(
                              ledger.tab.name,
                            ),
                            icon: Icons.payments_outlined,
                            onPressed: () => onSettleUp(ledger),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          _Stop(
            lineHeight: 24,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: LineOutlineButton(
                  key: const Key('payLaterNewTabButton'),
                  label: PlanCopy.newTab,
                  icon: Icons.add_rounded,
                  onPressed: onNewTab,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One stop on the main line: the 4 dp `spent` line down its left (from
/// [lineTop], for [lineHeight] or to the bottom), an optional marker on it
/// and the stop's words after [TabBranchLine.bodyStart].
class _Stop extends StatelessWidget {
  final double lineTop;
  final double? lineHeight;
  final Widget? marker;
  final double markerTop;
  final Widget child;

  const _Stop({
    super.key,
    this.lineTop = 0,
    this.lineHeight,
    this.marker,
    this.markerTop = 0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final spent = context.line.spent;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        PositionedDirectional(
          start: TabBranchLine.lineStart,
          width: 4,
          top: lineTop,
          bottom: lineHeight == null ? 0 : null,
          height: lineHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: spent,
              borderRadius: lineHeight == null
                  ? null
                  : const BorderRadius.vertical(bottom: Radius.circular(2)),
            ),
          ),
        ),
        if (marker != null)
          PositionedDirectional(
            start: TabBranchLine.lineStart + 2 - 11,
            top: markerTop,
            child: marker!,
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: TabBranchLine.bodyStart,
          ),
          child: child,
        ),
      ],
    );
  }
}

/// A 16 dp shape on a 3 dp halo of the ground, so the line seems to pass
/// behind it.
class _Halo extends StatelessWidget {
  final Widget child;

  const _Halo({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      shape: BoxShape.circle,
    ),
    child: child,
  );
}

/// Descriptions are capped at 34 em (spec §1.3).
class _Measure extends StatelessWidget {
  final Widget child;

  const _Measure({required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 34 * 15),
      child: child,
    ),
  );
}

/// A tab's header: its icon, name and "Food and dining, settles every 15
/// days". Opens the tab.
class _TabHeader extends StatelessWidget {
  final TabLedger ledger;
  final VoidCallback onTap;

  const _TabHeader({required this.ledger, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final tab = ledger.tab;
    final kind =
        '${PlanCopy.tabKind(tab)}${tab.isArchived ? ', archived' : ''}';
    return Semantics(
      key: Key('payLaterTab_${tab.id}'),
      button: true,
      label: '${tab.name}, $kind',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: context.line.raised,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Icon(
                    tabCategoryIcon(tab.category),
                    size: 22,
                    color: ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tab.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      Text(
                        kind,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: muted,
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

/// A tab's branch: a 3 dp `spent` line, joined to the main line by a 3 dp
/// [arm] at its top on the overview, its rows hanging off it down to the
/// settle-up.
///
/// On the tab's own screen ([onRow] set) a purchase or payment row opens
/// it, and the settle-up row is `raised` with [endAction] under its words.
class TabBranch extends StatelessWidget {
  final String name;
  final List<BranchRow> rows;
  final bool arm;
  final ValueChanged<BranchRow>? onRow;
  final Widget? endAction;

  const TabBranch({
    super.key,
    required this.name,
    required this.rows,
    this.arm = true,
    this.onRow,
    this.endAction,
  });

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    // The arm reaches back from the branch to the main line's left edge.
    const armWidth = TabBranchLine.bodyStart - TabBranchLine.lineStart;
    final raisedEnd = onRow != null;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PlanCopy.branchLabel(name),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            start: 6,
            width: 3,
            top: arm ? 0 : 26,
            bottom: raisedEnd ? 40 : 26,
            child: ColoredBox(color: line.spent),
          ),
          if (arm)
            PositionedDirectional(
              start: -armWidth,
              width: armWidth + 9,
              top: 0,
              height: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: line.spent,
                  borderRadius: const BorderRadiusDirectional.only(
                    topEnd: Radius.circular(2),
                  ).resolve(Directionality.of(context)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, row) in rows.indexed)
                  _BranchRowView(
                    key: row.expenseId != null
                        ? Key('tabPurchase_${row.expenseId}')
                        : row.paymentId != null
                        ? Key('tabPayment_${row.paymentId}')
                        : null,
                    row: row,
                    first: i == 0,
                    raised: raisedEnd && row.isEnd,
                    action: row.isEnd ? endAction : null,
                    onTap:
                        onRow == null ||
                            (row.expenseId == null && row.paymentId == null)
                        ? null
                        : () => onRow!(row),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchRowView extends StatelessWidget {
  final BranchRow row;
  final bool first;

  /// The settle-up on the tab's own screen: a `raised` fill, radius 12.
  final bool raised;
  final Widget? action;
  final VoidCallback? onTap;

  const _BranchRowView({
    super.key,
    required this.row,
    required this.first,
    this.raised = false,
    this.action,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final type = context.appTypography;
    final line = context.line;
    final big = row.isEnd;
    final quiet = row.mark == BranchMark.older || row.mark == BranchMark.paid;
    final dot = big ? 19.0 : 15.0;
    // A raised row's words sit 12 dp inside its fill.
    final inset = raised ? 12.0 : 0.0;
    final words = MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            inset,
            raised ? 10 : 4,
            inset,
            4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      row.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: big ? FontWeight.w700 : FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    Text(
                      row.subtitle,
                      semanticsLabel: CurrencyFormatter.speechLabel(
                        row.subtitle,
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: row.overdue ? line.over : muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                row.value,
                semanticsLabel: CurrencyFormatter.forSpeech(row.value),
                style: AppTypography.figureAt(
                  type.moneyBody,
                  size: big ? 17 : 15,
                  weight: big
                      ? FontWeight.w800
                      : quiet
                      ? FontWeight.w600
                      : FontWeight.w700,
                ).copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        onTap == null
            ? words
            : Semantics(
                button: true,
                child: InkWell(
                  onTap: onTap,
                  highlightColor: line.raised,
                  splashFactory: NoSplash.splashFactory,
                  child: words,
                ),
              ),
        if (action != null)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(inset, 6, inset, 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: action,
            ),
          ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first || raised
            ? null
            : Border(top: BorderSide(color: line.hair)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: raised ? 8 : 0),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (raised)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: line.raised,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            body,
            PositionedDirectional(
              start: big ? -30 : -28,
              width: dot,
              top: raised ? 10 : 0,
              height: raised ? 52 : null,
              bottom: raised ? null : 0,
              child: Center(
                child: BranchDot(
                  mark: row.mark,
                  size: dot,
                  overdue: row.overdue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A branch mark on its own ([BranchMark.paid] marks a bill's payments
/// too), [size] across on a 3 dp halo of the ground.
class BranchDot extends StatelessWidget {
  final BranchMark mark;
  final double size;

  /// Draws the ring in `over` (an overdue settle-up).
  final bool overdue;

  const BranchDot({
    super.key,
    required this.mark,
    this.size = 15,
    this.overdue = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _DotPainter(
          mark: mark,
          spent: line.spent,
          ink: overdue ? line.over : theme.colorScheme.onSurface,
          ground: theme.scaffoldBackgroundColor,
        ),
      ),
    );
  }
}

/// The branch marks (spec §3.6; mockup `.c-bd`, `.c-bopen`): each on a
/// 3 dp halo of the ground.
class _DotPainter extends CustomPainter {
  final BranchMark mark;
  final Color spent;
  final Color ink;
  final Color ground;

  const _DotPainter({
    required this.mark,
    required this.spent,
    required this.ink,
    required this.ground,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r + 3, Paint()..color = ground);
    Paint stroke(Color color, double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    switch (mark) {
      case BranchMark.purchase:
        canvas.drawCircle(c, r, Paint()..color = spent);
      case BranchMark.older:
        canvas.drawCircle(c, r - 1.5, stroke(spent, 3));
      case BranchMark.paid:
        canvas.drawCircle(c, r - 1, stroke(spent, 2));
        final tick = Path()
          ..moveTo(c.dx - 3, c.dy)
          ..lineTo(c.dx - 0.8, c.dy + 2.2)
          ..lineTo(c.dx + 3.2, c.dy - 2.2);
        canvas.drawPath(
          tick,
          stroke(ink, 1.6)
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case BranchMark.settle:
        canvas.drawCircle(c, r - 2, stroke(ink, 4));
      case BranchMark.open:
        // A 3 dp dashed ring: ten dashes with equal gaps.
        final ring = Rect.fromCircle(center: c, radius: r - 1.5);
        const dashes = 10;
        const sweep = math.pi * 2 / (dashes * 2);
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(ring, i * sweep * 2, sweep, false, stroke(ink, 3));
        }
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.mark != mark ||
      old.spent != spent ||
      old.ink != ink ||
      old.ground != ground;
}

/// What a currency's tabs owe (spec §3.6 item 2): "₹2,600 owed on 3 tabs"
/// and "In December you added ₹1,050 and paid ₹600. Nothing is overdue."
/// One per currency: amounts in different currencies are never added.
class PayLaterHeadline extends StatelessWidget {
  final CurrencyTotals totals;

  /// Tabs in this currency that owe something.
  final int owingTabs;
  final DateTime today;

  /// Several currencies are in use: say which this is when nothing is owed.
  final bool several;

  const PayLaterHeadline({
    super.key,
    required this.totals,
    required this.owingTabs,
    required this.today,
    this.several = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final type = context.appTypography;
    final code = totals.currency;
    String amt(double v) => AppMoney.format(v, currency: code);
    final title = TextStyle(
      fontSize: 20,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: ink,
    );
    final headline = totals.owed > 0
        ? TextSpan(
            children: [
              TextSpan(
                text: amt(totals.owed),
                style: AppTypography.figureAt(
                  type.moneyDisplay,
                  size: 30,
                  weight: FontWeight.w800,
                ).copyWith(color: ink, letterSpacing: -0.9),
              ),
              TextSpan(text: PlanCopy.owedOn(owingTabs)),
            ],
          )
        : TextSpan(
            text: several
                ? '${PlanCopy.nothingOwed} in $code'
                : PlanCopy.nothingOwed,
          );
    return Column(
      key: Key('payLaterTotals_$code'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text.rich(
            headline,
            style: title,
            semanticsLabel: CurrencyFormatter.forSpeech(headline.toPlainText()),
          ),
        ),
        const SizedBox(height: 4),
        _Measure(
          child: Text(
            PlanCopy.monthMeta(
              today: today,
              added: amt(totals.addedThisMonth),
              paid: amt(totals.paidThisMonth),
              overdue: totals.overdue > 0 ? amt(totals.overdue) : null,
            ),
            semanticsLabel: CurrencyFormatter.forSpeech(
              PlanCopy.monthMeta(
                today: today,
                added: amt(totals.addedThisMonth),
                paid: amt(totals.paidThisMonth),
                overdue: totals.overdue > 0 ? amt(totals.overdue) : null,
              ),
            ),
            style: TextStyle(fontSize: 15, height: 1.45, color: muted),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// "Owed after: X", "Settled" or "In credit after: X" for a signed
/// balance (> 0 owed, < 0 in credit).
String _balanceLine(double balance, String currency) {
  final units = MoneyMath.forCurrency(currency).toUnits(balance);
  if (units == 0) return 'Settled';
  final amount = AppMoney.format(balance.abs(), currency: currency);
  return units > 0 ? 'Owed after: $amount' : 'In credit after: $amount';
}
