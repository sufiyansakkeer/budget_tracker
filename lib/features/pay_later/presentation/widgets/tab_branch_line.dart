import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/pay_later_overview.dart';
import '../../domain/entities/settle_rhythm.dart';
import '../../domain/entities/tab_ledger.dart';
import 'already_counted_label.dart';
import 'settle_up.dart';
import 'tab_visuals.dart';
import '../../../../l10n/l10n.dart';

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

  /// Settled, nothing owed: the settle-up ring filled, an `fg` disc with a
  /// cut-out tick.
  settled,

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

  /// A purchase (or what was owed from before) that payments have paid
  /// off: its mark is filled with a cut-out tick, so it can't be taken for
  /// a payment's ring.
  final bool paidOff;

  /// Money a settle-up pays off: a purchase, or a positive "From before".
  /// Only these tick ([SettleUp.ticks]); "No purchases this month" and a
  /// "From before" that was paid ahead never do.
  final bool owes;

  const BranchRow(
    this.mark,
    this.title,
    this.subtitle,
    this.value, {
    this.expenseId,
    this.paymentId,
    this.overdue = false,
    this.paidOff = false,
    this.owes = false,
  });

  /// The settle-up (or "no day") row that ends a branch.
  bool get isEnd =>
      mark == BranchMark.settle ||
      mark == BranchMark.settled ||
      mark == BranchMark.open;

  /// Which row this is across rebuilds: its purchase or payment, "from
  /// before", or the end.
  String get identity =>
      expenseId ??
      paymentId ??
      (isEnd ? 'end' : (mark == BranchMark.older ? 'older:$title' : title));
}

/// Plan → Pay later (spec §3.6 item 3): one vertical `spent` line (that
/// the purchases are already counted is the label under the headline,
/// [PayLaterHeadline]); each tab branches off it, listing what is owed in date order (what was owed when
/// the month began, payments and purchases this month) down to its
/// settle-up, with an outline "Settle up" under it; the line ends at
/// "New tab".
///
/// Every figure is the ledger's own: purchases and payments as recorded and
/// what the tab owes ([TabLedger.owed]). "From before December" is the
/// tab's purchases before the month less its payments before it, so the
/// branch adds up to what is owed.
///
/// Each owing tab's button says what it settles, "Settle up ₹1,240"; one
/// tap settles the whole amount (the spec). While a tab in [settling] is
/// being settled its purchases tick oldest first and its button fades
/// ([SettleUp]); when the payment arrives the tabs below glide to their
/// new places.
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

  /// Tabs (by id) whose whole amount has just been paid.
  final Set<String> settling;

  const TabBranchLine({
    super.key,
    required this.tabs,
    required this.today,
    this.categoryNames = const {},
    required this.onOpenTab,
    required this.onSettleUp,
    required this.onNewTab,
    this.settling = const {},
  });

  /// Left edge of the main line inside the row.
  static const double lineStart = 6;

  /// Where every stop's words start.
  static const double bodyStart = 36;

  /// What a tab's branch lists, top to bottom. With [wholeHistory] (the
  /// tab's own screen) every purchase and payment is a row; otherwise those
  /// before this month are one "From before" row. A purchase that owes
  /// nothing ([PurchaseLine.owes]) is paid off, and so is "From before"
  /// once every purchase in it is; with [settling] (the whole amount has
  /// just been paid) every one of them is.
  static List<BranchRow> rows(
    TabLedger ledger, {
    required DateTime today,
    Map<String, String> categoryNames = const {},
    bool wholeHistory = false,
    bool settling = false,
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
    bool paidOff(PurchaseLine p) => settling || money.toUnits(p.owes) <= 0;
    final olderPaidOff = ledger.purchases
        .where((p) => before(p.expense.date))
        .every(paidOff);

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
                  ? _t.payLaterSentences(
                      PlanCopy.day(p.payment.paidDate, today),
                      _balanceLine(p.balanceAfter, code),
                    )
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
              paidOff: paidOff(p),
              owes: true,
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
      final when = PlanCopy.settleWhen(next, today);
      end = BranchRow(
        BranchMark.settle,
        PlanCopy.settleUp,
        ledger.overdue > 0
            ? _t.payLaterSentences(when, PlanCopy.overdue(amt(ledger.overdue)))
            : when,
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
        BranchMark.settled,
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
          paidOff: older > 0 && olderPaidOff,
          owes: older > 0,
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
    final line = context.line;
    // Changes when a payment (or a purchase) changes what is listed, so
    // the tabs under a branch that grew or lost its button glide.
    final layout = Object.hashAll([
      for (final l in tabs)
        (l.tab.id, l.owed, l.payments.length, l.purchases.length),
    ]);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PlanCopy.tabsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, ledger) in tabs.indexed)
            Glide(
              // Keyed by tab, so a tab keeps its branch (and the branch
              // sees its own settle-up) when the list reorders.
              key: ValueKey('payLaterStop_${ledger.tab.id}'),
              token: layout,
              child: _Stop(
                // The line starts a little below the first tab's hairline.
                lineTop: i == 0 ? 10 : 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: line.hair)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 20),
                    child: _tab(ledger),
                  ),
                ),
              ),
            ),
          Glide(
            token: layout,
            child: _Stop(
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
          ),
        ],
      ),
    );
  }

  /// A tab's header, its branch and, while it owes, "Settle up ₹1,240".
  Widget _tab(TabLedger ledger) {
    final settlingThis = settling.contains(ledger.tab.id);
    List<BranchRow> rowsOf({required bool settling}) => TabBranchLine.rows(
      ledger,
      today: today,
      categoryNames: categoryNames,
      settling: settling,
    );
    final rows = rowsOf(settling: settlingThis);
    final ticks = settlingThis ? SettleUp.ticks(rowsOf(settling: false)) : 0;
    final owed = AppMoney.format(ledger.owed, currency: ledger.tab.currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TabHeader(ledger: ledger, onTap: () => onOpenTab(ledger)),
        const SizedBox(height: 2),
        TabBranch(
          key: Key('payLaterBranch_${ledger.tab.id}'),
          name: ledger.tab.name,
          rows: rows,
        ),
        if (ledger.owed > 0) ...[
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            // Once the ticks are done, the button fades: the branch's end
            // says it is settled.
            child: FadeAway(
              gone: settlingThis,
              delay: SettleUp.beforeBranch(ticks) - SettleUp.buttonOut,
              child: LineOutlineButton(
                key: Key('payLaterSettleUp_${ledger.tab.id}'),
                label: PlanCopy.settleUpAmount(owed),
                semanticLabel: CurrencyFormatter.forSpeech(
                  PlanCopy.settleUpForAmount(ledger.tab.name, owed),
                ),
                icon: Icons.payments_outlined,
                // Out of reach while it fades ([FadeAway]); never shown
                // disabled, which would dim it before it goes.
                onPressed: () => onSettleUp(ledger),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One stop on the main line: the 4 dp `spent` line down its start side
/// (from [lineTop], for [lineHeight] or to the bottom) and the stop's
/// words after [TabBranchLine.bodyStart].
class _Stop extends StatelessWidget {
  final double lineTop;
  final double? lineHeight;
  final Widget child;

  const _Stop({this.lineTop = 0, this.lineHeight, required this.child});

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
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(lineTop > 0 ? 2 : 0),
                bottom: Radius.circular(lineHeight == null ? 0 : 2),
              ),
            ),
          ),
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
    final kind = tab.isArchived
        ? _t.payLaterKindArchived(PlanCopy.tabKind(tab))
        : PlanCopy.tabKind(tab);
    return Semantics(
      key: Key('payLaterTab_${tab.id}'),
      button: true,
      label: [tab.name, kind].join(_t.commonListSeparator),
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
///
/// Changes play in place (the spec's settle-up): marks that become paid
/// off tick in date order ([SettleUp.tickDelay]); a new row fades in and
/// the rows under it glide down (200 ms); the end's ring fills into the
/// settled mark (200 ms) as its words cross-fade. Reduced motion: at once.
class TabBranch extends StatefulWidget {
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
  State<TabBranch> createState() => _TabBranchState();
}

class _TabBranchState extends State<TabBranch>
    with SingleTickerProviderStateMixin {
  /// When each row's mark change starts, for the change in flight.
  Map<String, Duration> _delays = const {};

  /// Rows that arrived with the last change: they fade in and their dot
  /// lands with a small overshoot (0.4 → 1.12 → 1).
  Set<String> _arriving = const {};
  late final AnimationController _arrive;
  late final Animation<double> _arriveOpacity;
  late final Animation<double> _arriveScale;

  /// 40 ms after the rows start to glide, a 160 ms fade.
  static const Duration _arriveLength = Duration(milliseconds: 200);

  /// Changes when the rows change, so the rows under a new one glide.
  int _layout = 0;

  /// The branch's end (the spec): when the tab is settled, its Settle up
  /// button has gone, so focus moves here, to the stop that names the
  /// result. Reached only that way, never by Tab.
  final FocusNode _end = FocusNode(
    debugLabel: 'Settled stop',
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    _arrive = AnimationController(
      vsync: this,
      duration: _arriveLength,
      value: 1,
    );
    _arriveOpacity = CurvedAnimation(
      parent: _arrive,
      curve: const Interval(40 / 200, 1, curve: AppMotion.lineOut),
    );
    _arriveScale = TweenSequence([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.4,
          end: 1.12,
        ).chain(CurveTween(curve: AppMotion.lineOut)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.12,
          end: 1.0,
        ).chain(CurveTween(curve: AppMotion.lineInOut)),
        weight: 40,
      ),
    ]).animate(_arrive);
  }

  @override
  void didUpdateWidget(TabBranch old) {
    super.didUpdateWidget(old);
    final before = {for (final r in old.rows) r.identity: r};
    final ids = [for (final r in widget.rows) r.identity];
    if (ids.length != old.rows.length || !ids.every(before.containsKey)) {
      _layout++;
    }
    final reduced = AppMotion.isReduced(context);
    final ticking = [
      for (final r in widget.rows)
        if (before[r.identity] case final b? when !b.paidOff && r.paidOff)
          r.identity,
    ];
    _delays = {
      for (final (i, id) in ticking.indexed)
        id: SettleUp.tickDelay(i, ticking.length),
    };
    _arriving = reduced || old.rows.isEmpty
        ? const {}
        : {
            for (final id in ids)
              if (!before.containsKey(id)) id,
          };
    if (_arriving.isNotEmpty) _arrive.forward(from: 0);
    if (!_settled(old.rows) && _settled(widget.rows) && old.rows.isNotEmpty) {
      // After the frame the button left in: unless something else has
      // taken focus since (a field, a sheet), the settled stop takes it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final now = FocusManager.instance.primaryFocus;
        if (now == null || now is FocusScopeNode) _end.requestFocus();
      });
    }
  }

  static bool _settled(List<BranchRow> rows) =>
      rows.any((r) => r.isEnd && r.mark == BranchMark.settled);

  @override
  void dispose() {
    _arrive.dispose();
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final rows = widget.rows;
    // The arm reaches back from the branch to the main line's left edge.
    const armWidth = TabBranchLine.bodyStart - TabBranchLine.lineStart;
    final raisedEnd = widget.onRow != null;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PlanCopy.branchLabel(widget.name),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            start: 6,
            width: 3,
            top: widget.arm ? 0 : 26,
            bottom: raisedEnd ? 40 : 26,
            child: ColoredBox(color: line.spent),
          ),
          if (widget.arm)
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
                  Glide(
                    key: ValueKey(row.identity),
                    token: _layout,
                    child: _arrivingRow(
                      row,
                      focus: row.isEnd ? _end : null,
                      _BranchRowView(
                        key: row.expenseId != null
                            ? Key('tabPurchase_${row.expenseId}')
                            : row.paymentId != null
                            ? Key('tabPayment_${row.paymentId}')
                            : null,
                        row: row,
                        first: i == 0,
                        raised: raisedEnd && row.isEnd,
                        action: row.isEnd ? widget.endAction : null,
                        markDelay: _delays[row.identity] ?? Duration.zero,
                        landing: _arriving.contains(row.identity)
                            ? _arriveScale
                            : null,
                        onTap:
                            widget.onRow == null ||
                                (row.expenseId == null && row.paymentId == null)
                            ? null
                            : () => widget.onRow!(row),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _arrivingRow(BranchRow row, Widget child, {FocusNode? focus}) {
    final shown = focus == null ? child : _FocusRing(node: focus, child: child);
    return _arriving.contains(row.identity)
        ? FadeTransition(opacity: _arriveOpacity, child: shown)
        : shown;
  }
}

/// A row that can take focus from code ([_TabBranchState._end]); a 3 dp
/// `focus` ring shows while it has it and the keyboard is in use.
class _FocusRing extends StatelessWidget {
  final FocusNode node;
  final Widget child;

  const _FocusRing({required this.node, required this.child});

  @override
  Widget build(BuildContext context) {
    final ring = context.line.focus;
    return Focus(
      focusNode: node,
      child: ListenableBuilder(
        listenable: node,
        builder: (context, child) {
          final shown =
              node.hasPrimaryFocus &&
              FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional;
          return DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: shown ? Border.all(color: ring, width: 3) : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: child,
          );
        },
        child: child,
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

  /// When a change of this row's mark starts.
  final Duration markDelay;

  /// A row that has just arrived: its dot's scale as it lands.
  final Animation<double>? landing;

  const _BranchRowView({
    super.key,
    required this.row,
    required this.first,
    this.raised = false,
    this.action,
    this.onTap,
    this.markDelay = Duration.zero,
    this.landing,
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
    // The end's words cross-fade as it settles (160 ms).
    Widget swap(String key, Widget child) =>
        big ? FadeSwap(swapKey: key, child: child) : child;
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
                    swap(
                      row.title,
                      Text(
                        row.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: big ? FontWeight.w700 : FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                    swap(
                      row.subtitle,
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
                    ),
                    if (row.paidOff)
                      Semantics(
                        label: PlanCopy.paidOff,
                        child: const SizedBox(),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // ₹1,240 → ₹0 differ in length: a cross-fade, not a roll.
              swap(
                row.value,
                Text(
                  row.value,
                  semanticsLabel: CurrencyFormatter.forSpeech(row.value),
                  // An amount reads left to right in every language: a
                  // payment's minus stays before the sign.
                  textDirection: TextDirection.ltr,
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
                child: ScaleTransition(
                  scale: landing ?? kAlwaysCompleteAnimation,
                  child: _MarkSwap(
                    mark: row.mark,
                    paidOff: row.paidOff,
                    size: dot,
                    overdue: row.overdue,
                    delay: markDelay,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A row's mark that changes in place (the spec's settle-up): the new mark
/// pops from 0.6 and fades in after [delay] (160 ms; the settled mark
/// 200 ms) as the old one fades out (120 ms). At once with reduced motion.
class _MarkSwap extends StatefulWidget {
  final BranchMark mark;
  final bool paidOff;
  final double size;
  final bool overdue;
  final Duration delay;

  const _MarkSwap({
    required this.mark,
    required this.paidOff,
    required this.size,
    required this.overdue,
    required this.delay,
  });

  @override
  State<_MarkSwap> createState() => _MarkSwapState();
}

class _MarkSwapState extends State<_MarkSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  (BranchMark, bool, bool)? _old;

  /// The change in flight; a newer one takes over its old mark.
  int _run = 0;
  Animation<double> _in = kAlwaysCompleteAnimation;
  Animation<double> _out = kAlwaysDismissedAnimation;
  Animation<double> _scale = kAlwaysCompleteAnimation;

  @override
  void initState() {
    super.initState();
    // Made here, not on first use: dispose must never be the first use.
    _c = AnimationController(vsync: this, value: 1);
  }

  @override
  void didUpdateWidget(_MarkSwap old) {
    super.didUpdateWidget(old);
    if (old.mark == widget.mark && old.paidOff == widget.paidOff) return;
    if (AppMotion.isReduced(context)) {
      _old = null;
      _c.value = 1;
      return;
    }
    final grow = widget.mark == BranchMark.settled
        ? SettleUp.fill
        : SettleUp.tick;
    final total = widget.delay + grow;
    double at(Duration d) => d.inMicroseconds / total.inMicroseconds;
    final from = at(widget.delay);
    _old = (old.mark, old.paidOff, old.overdue);
    _in = CurvedAnimation(
      parent: _c,
      curve: Interval(from, 1, curve: AppMotion.lineOut),
    );
    _scale = Tween(begin: 0.6, end: 1.0).animate(_in);
    _out = Tween(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _c,
        curve: Interval(
          from,
          math.min(1, at(widget.delay + const Duration(milliseconds: 120))),
          curve: AppMotion.lineIn,
        ),
      ),
    );
    _c.duration = total;
    final run = ++_run;
    _c.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted && run == _run) setState(() => _old = null);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mark = BranchDot(
      mark: widget.mark,
      size: widget.size,
      overdue: widget.overdue,
      paidOff: widget.paidOff,
    );
    final old = _old;
    if (old == null) return mark;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        FadeTransition(
          opacity: _out,
          child: BranchDot(
            mark: old.$1,
            size: widget.size,
            paidOff: old.$2,
            overdue: old.$3,
          ),
        ),
        FadeTransition(
          opacity: _in,
          child: ScaleTransition(scale: _scale, child: mark),
        ),
      ],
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

  /// A purchase (or "from before") paid off: filled, with a cut-out tick.
  final bool paidOff;

  const BranchDot({
    super.key,
    required this.mark,
    this.size = 15,
    this.overdue = false,
    this.paidOff = false,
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
          paidOff: paidOff,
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
  final bool paidOff;
  final Color spent;
  final Color ink;
  final Color ground;

  const _DotPainter({
    required this.mark,
    required this.paidOff,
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
    // A tick cut out of a filled disc, scaled to it.
    void filledTick(Color fill, double w) {
      canvas.drawCircle(c, r, Paint()..color = fill);
      final k = r / 7.5;
      final tick = Path()
        ..moveTo(c.dx - 3.4 * k, c.dy + 0.2 * k)
        ..lineTo(c.dx - 0.9 * k, c.dy + 2.7 * k)
        ..lineTo(c.dx + 3.6 * k, c.dy - 2.4 * k);
      canvas.drawPath(
        tick,
        stroke(ground, w)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    if (paidOff && (mark == BranchMark.purchase || mark == BranchMark.older)) {
      filledTick(spent, 2.2);
      return;
    }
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
      case BranchMark.settled:
        filledTick(ink, 2.4);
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
      old.paidOff != paidOff ||
      old.spent != spent ||
      old.ink != ink ||
      old.ground != ground;
}

/// What a currency's tabs owe (spec §3.6 item 2): "₹2,600 owed on 3 tabs"
/// and "In December you added ₹1,050 and paid ₹600. Nothing is overdue."
/// One per currency: amounts in different currencies are never added.
///
/// When a tab is settled the total rolls digit by digit where the lengths
/// match (₹2,600 → ₹1,360: 220 ms a digit, rightmost first, within
/// 300 ms), and the sentence under it cross-fades; otherwise, with reduced
/// motion or when the line wraps, the new words show at once.
class PayLaterHeadline extends StatefulWidget {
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
  State<PayLaterHeadline> createState() => _PayLaterHeadlineState();
}

class _PayLaterHeadlineState extends State<PayLaterHeadline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && _plan != null && mounted) {
          setState(() => _plan = null);
        }
      });
  }

  /// The roll in flight: index → its column; null at rest.
  Map<int, (DigitRoll, Animation<double>)>? _plan;

  String _figure(PayLaterHeadline w) =>
      AppMoney.format(w.totals.owed, currency: w.totals.currency);

  @override
  void didUpdateWidget(PayLaterHeadline old) {
    super.didUpdateWidget(old);
    final from = old.totals.owed > 0 ? _figure(old) : '';
    final to = widget.totals.owed > 0 ? _figure(widget) : '';
    if (from == to) return;
    final plan = AppMotion.isReduced(context) || from.isEmpty || to.isEmpty
        ? null
        : LineMotion.rollPlan(from, to);
    if (plan == null) {
      _plan = null;
      _c.value = 0;
      return;
    }
    final length = LineMotion.rollLength(plan);
    final total = length.inMilliseconds.toDouble();
    final digit = LineMotion.rollDigit.inMilliseconds;
    _plan = {
      for (final r in plan)
        r.index: (
          r,
          CurvedAnimation(
            parent: _c,
            curve: Interval(
              r.delayMs / total,
              (r.delayMs + digit) / total,
              curve: AppMotion.lineOut,
            ),
          ),
        ),
    };
    _c.duration = length;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final type = context.appTypography;
    final totals = widget.totals;
    final today = widget.today;
    final code = totals.currency;
    String amt(double v) => AppMoney.format(v, currency: code);
    final title = TextStyle(
      fontSize: 20,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: ink,
    );
    final figureStyle = AppTypography.figureAt(
      type.moneyDisplay,
      size: 30,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -0.9);
    final words = PlanCopy.owedOn(widget.owingTabs);
    final headline = totals.owed > 0
        ? TextSpan(
            children: [
              TextSpan(text: amt(totals.owed), style: figureStyle),
              TextSpan(text: words),
            ],
          )
        : TextSpan(
            text: widget.several
                ? _t.payLaterNothingOwedIn(code)
                : PlanCopy.nothingOwed,
          );
    final plain = headline.toPlainText();
    final meta = PlanCopy.monthMeta(
      today: today,
      added: amt(totals.addedThisMonth),
      paid: amt(totals.paidThisMonth),
      overdue: totals.overdue > 0 ? amt(totals.overdue) : null,
    );
    final plan = _plan;
    return Column(
      key: Key('payLaterTotals_$code'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          label: CurrencyFormatter.forSpeech(plain),
          excludeSemantics: true,
          child: plan == null
              ? Text.rich(headline, style: title)
              : _rolling(amt(totals.owed), words, plan, figureStyle, title),
        ),
        // What's owed was counted when it was bought (the spec): a label
        // with the spent dot, under the amount owed. It never moves.
        if (totals.owed > 0) ...[
          const SizedBox(height: 4),
          const AlreadyCountedLabel(key: Key('payLaterAlreadyCounted')),
        ],
        const SizedBox(height: 4),
        _Measure(
          child: FadeSwap(
            swapKey: meta,
            child: Text(
              meta,
              semanticsLabel: CurrencyFormatter.forSpeech(meta),
              style: TextStyle(fontSize: 15, height: 1.45, color: muted),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  /// The figure while it rolls: unchanged characters as they are, each
  /// changed digit a column moving up one line; the words after it. On
  /// one line (the figure only rolls when the line fits).
  Widget _rolling(
    String figure,
    String words,
    Map<int, (DigitRoll, Animation<double>)> plan,
    TextStyle figureStyle,
    TextStyle title,
  ) {
    final parts = <Widget>[];
    final run = StringBuffer();
    void flush() {
      if (run.isEmpty) return;
      parts.add(Text(run.toString(), style: figureStyle));
      run.clear();
    }

    for (var i = 0; i < figure.length; i++) {
      final column = plan[i];
      if (column == null) {
        run.write(figure[i]);
        continue;
      }
      flush();
      parts.add(
        _RollColumn(
          from: column.$1.from,
          to: column.$1.to,
          style: figureStyle,
          progress: column.$2,
        ),
      );
    }
    flush();
    return LayoutBuilder(
      builder: (context, constraints) {
        final p = TextPainter(
          text: TextSpan(
            children: [
              TextSpan(text: figure, style: figureStyle),
              TextSpan(text: words, style: title),
            ],
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fits = p.width <= constraints.maxWidth;
        p.dispose();
        if (!fits) {
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(text: figure, style: figureStyle),
                TextSpan(text: words),
              ],
            ),
            style: title,
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            ...parts,
            Text(words, style: title),
          ],
        );
      },
    );
  }
}

/// One digit column of the roll: the old digit above the new, clipped to
/// one line, moved up by [progress] at paint time.
class _RollColumn extends StatelessWidget {
  final String from;
  final String to;
  final TextStyle style;
  final Animation<double> progress;

  const _RollColumn({
    required this.from,
    required this.to,
    required this.style,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 0.5,
        child: PaintShift(
          animation: progress,
          offset: (size) => Offset(0, -0.5 * progress.value * size.height),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(from, style: style),
              Text(to, style: style),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Owed after: X", "Settled" or "In credit after: X" for a signed
/// balance (> 0 owed, < 0 in credit).
String _balanceLine(double balance, String currency) {
  final units = MoneyMath.forCurrency(currency).toUnits(balance);
  if (units == 0) return _t.planSettled;
  final amount = AppMoney.format(balance.abs(), currency: currency);
  return units > 0
      ? _t.payLaterOwedAfter(amount)
      : _t.payLaterInCreditAfter(amount);
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
