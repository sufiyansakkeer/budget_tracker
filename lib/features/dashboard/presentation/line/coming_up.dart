import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../pay_later/domain/entities/tab_ledger.dart';
import 'home_copy.dart';
import 'line_copy.dart';
import 'line_list_row.dart';
import 'line_stop.dart';
import '../../../../core/theme/line_type.dart';

/// One thing due before the budget ends, as Home's Coming up lists it, or
/// a pay later tab that owes something.
class ComingUpItem {
  /// [LineStopKind.bill], [LineStopKind.tab] or [LineStopKind.notLinked].
  final LineStopKind kind;
  final String title;

  /// Null for a tab whose amount owed isn't known.
  final double? amount;

  /// Null for a tab with no settle-up day (paid whenever).
  final DateTime? day;

  /// Bill id or tab id.
  final String? id;

  /// A linked bill past due (still set aside), or a tab with money owed
  /// from a settle-up day that has passed.
  final bool overdue;

  /// The amount's currency when it isn't the budget's (a tab in another
  /// currency); null otherwise.
  final String? currency;

  const ComingUpItem({
    required this.kind,
    required this.title,
    required this.amount,
    required this.day,
    required this.id,
    this.overdue = false,
    this.currency,
  });

  @override
  bool operator ==(Object other) =>
      other is ComingUpItem &&
      other.kind == kind &&
      other.title == title &&
      other.amount == amount &&
      other.day == day &&
      other.id == id &&
      other.overdue == overdue &&
      other.currency == currency;

  @override
  int get hashCode =>
      Object.hash(kind, title, amount, day, id, overdue, currency);

  @override
  String toString() =>
      'ComingUpItem(${kind.name}, $title, $amount, '
      '${day?.toIso8601String().substring(0, 10)}, $id, overdue: $overdue'
      '${currency == null ? '' : ', $currency'})';
}

/// Coming up, in order: overdue linked bills, overdue tabs with no
/// settle-up this period, linked bills due today, bills not linked due
/// today, then every stop on the line except the end (by day, then
/// [LineStopKind] order), then the other tabs that owe something but settle
/// up after the period, in another currency or whenever. Overdue and
/// due-today bills are not stops (the line starts tomorrow), so they come
/// from the engine's commitments. A tab's amount is what its ledger
/// ([tabs]) says it owes; nothing here computes a figure.
List<ComingUpItem> comingUpItems(
  SafeToSpendEntity e,
  List<LineStop> stops, {
  List<TabLedger> tabs = const [],
  List<LineStop> unlinkedToday = const [],
}) {
  final today = e.today.dateOnly;
  final overdueBills = <ComingUpItem>[];
  final todayBills = <ComingUpItem>[];
  if (e.commitmentsAvailable) {
    for (final c in e.commitments) {
      final day = c.dueDate.dateOnly;
      if (!c.isOverdue && day != today) continue;
      (c.isOverdue ? overdueBills : todayBills).add(
        ComingUpItem(
          kind: LineStopKind.bill,
          title: c.title,
          amount: c.amount,
          day: day,
          id: c.billId,
          overdue: c.isOverdue,
        ),
      );
    }
    overdueBills.sort((a, b) => a.day!.compareTo(b.day!));
  }

  final ledgers = {for (final l in tabs) l.tab.id: l};
  final onLine = {
    for (final s in stops)
      if (s.kind == LineStopKind.tab && s.id != null) s.id!,
  };
  final otherTabs = [
    for (final l in tabs)
      if (!onLine.contains(l.tab.id) && l.owed > 0)
        ComingUpItem(
          kind: LineStopKind.tab,
          title: l.tab.name,
          amount: l.owed,
          day: l.nextSettleUp?.dateOnly,
          id: l.tab.id,
          overdue: l.overdue > 0,
          currency: l.tab.currency == e.currency ? null : l.tab.currency,
        ),
  ];

  return [
    ...overdueBills,
    ...otherTabs.where((i) => i.overdue),
    ...todayBills,
    // Not set aside and due today: the line starts tomorrow, so only here.
    if (e.commitmentsAvailable)
      for (final s in unlinkedToday)
        ComingUpItem(
          kind: LineStopKind.notLinked,
          title: s.title,
          amount: s.amount,
          day: s.day,
          id: s.id,
        ),
    for (final s in stops)
      if (s.kind != LineStopKind.end)
        ComingUpItem(
          kind: s.kind,
          title: s.title,
          amount: s.kind == LineStopKind.tab ? ledgers[s.id]?.owed : s.amount,
          day: s.day,
          id: s.id,
          overdue:
              s.kind == LineStopKind.tab && (ledgers[s.id]?.overdue ?? 0) > 0,
        ),
    ...otherTabs.where((i) => !i.overdue),
  ];
}

/// A Home section's heading: the title, and at its end a short fact
/// ("3 by 30 Dec", "₹300 spent").
class HomeSectionHeading extends StatelessWidget {
  final String title;
  final String? aside;

  const HomeSectionHeading({super.key, required this.title, this.aside});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = aside;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 12,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: LineType.heading.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          if (a != null)
            Text(
              a,
              semanticsLabel: CurrencyFormatter.speechLabel(a),
              style: LineType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Home's Coming up: one row per thing due before the budget ends, each
/// with the same shape as its stop on the line, its date, its amount and
/// whether it's set aside. Tapping a row opens its sheet.
///
/// The next [nearDays] days show, and so does every bill not set aside and
/// anything overdue, whatever its date; the rest fold under one row that
/// names them ("2 more by 30 Dec: Rent, Gym") and opens in place.
class ComingUpSection extends StatefulWidget {
  final SafeToSpendEntity entity;
  final List<ComingUpItem> items;
  final ValueChanged<ComingUpItem>? onOpen;

  /// Shown under the heading: bills couldn't load, or bills not linked
  /// that the rows don't account for. With a notice there, an empty list
  /// says nothing: "Nothing due" would contradict it.
  final Widget? notice;

  const ComingUpSection({
    super.key,
    required this.entity,
    required this.items,
    this.onOpen,
    this.notice,
  });

  /// How many days ahead always show.
  static const int nearDays = 7;

  /// [items] split into what shows and what folds, both in their order.
  static (List<ComingUpItem>, List<ComingUpItem>) split(
    List<ComingUpItem> items,
    DateTime today,
  ) {
    final shown = <ComingUpItem>[];
    final folded = <ComingUpItem>[];
    for (final i in items) {
      final day = i.day;
      final near = day == null || calendarDaysBetween(today, day) <= nearDays;
      (near || i.overdue || i.kind == LineStopKind.notLinked
              ? shown
              : folded)
          .add(i);
    }
    return (shown, folded);
  }

  @override
  State<ComingUpSection> createState() => _ComingUpSectionState();
}

class _ComingUpSectionState extends State<ComingUpSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final entity = widget.entity;
    final items = widget.items;
    final notice = widget.notice;
    final end = entity.endDate.dateOnly;
    // "3 by 30 Dec" counts what falls due in the period, not the tabs
    // that settle up later or whenever.
    final dueByEnd = items
        .where((i) => i.day != null && !i.day!.isAfter(end))
        .length;
    final (shown, folded) = ComingUpSection.split(
      items,
      entity.today.dateOnly,
    );
    final keys = {for (final (item, key) in _keyed(items)) item: key};
    Widget row(ComingUpItem item) => ComingUpRow(
      key: keys[item],
      item: item,
      entity: entity,
      onTap: widget.onOpen == null ? null : () => widget.onOpen!(item),
    );
    return Column(
      key: const Key('comingUp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeading(
          title: HomeCopy.comingUpTitle,
          // Bills couldn't load: the rows are tabs only, so a count would
          // claim to be all that's due.
          aside: dueByEnd == 0 || !entity.commitmentsAvailable
              ? null
              : HomeCopy.comingUpCount(dueByEnd, end),
        ),
        ?notice,
        if (items.isEmpty && notice == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              HomeCopy.nothingDue(end),
              style: LineType.bodyLarge.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          for (final item in shown) row(item),
          if (folded.isNotEmpty) ...[
            _FoldRow(
              label: HomeCopy.moreBy(
                folded.length,
                folded
                    .map((i) => i.day ?? end)
                    .reduce((a, b) => a.isAfter(b) ? a : b),
                [for (final i in folded) i.title],
              ),
              open: _open,
              onTap: () => setState(() => _open = !_open),
            ),
            if (_open)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: AppMotion.isReduced(context)
                    ? Duration.zero
                    : AppMotion.standard,
                curve: AppMotion.lineOut,
                builder: (context, t, child) =>
                    Opacity(opacity: t, child: child),
                child: Column(
                  key: const Key('comingUpMore'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final item in folded) row(item)],
                ),
              ),
          ],
        ],
      ],
    );
  }
}

/// "2 more by 30 Dec: Rent, Gym" with ▾, one button that opens the rest of
/// Coming up in place; ▾ turns as it opens.
class _FoldRow extends StatelessWidget {
  final String label;
  final bool open;
  final VoidCallback onTap;

  const _FoldRow({
    required this.label,
    required this.open,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final reduced = AppMotion.isReduced(context);
    return Semantics(
      button: true,
      expanded: open,
      label: CurrencyFormatter.forSpeech(label),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('comingUpFold'),
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          borderRadius: BorderRadius.circular(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: line.hair)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: reduced ? Duration.zero : AppMotion.standard,
                        curve: AppMotion.lineOut,
                        child: Icon(
                          Icons.expand_more_rounded,
                          size: 20,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: LineType.rowTitle.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Each item with its row key: [ComingUpRow.keyOf], plus the date when a
/// recurring bill is due twice in the period (keys must be unique).
List<(ComingUpItem, Key)> _keyed(List<ComingUpItem> items) {
  final seen = <String>{};
  final keyed = <(ComingUpItem, Key)>[];
  for (final i in items) {
    var name = ComingUpRow.keyName(i);
    if (!seen.add(name)) {
      name = '${name}_${i.day?.toIso8601String().substring(0, 10)}';
      seen.add(name);
    }
    keyed.add((i, Key(name)));
  }
  return keyed;
}

/// One Coming up row ([LineListRow]): shape | title over date | amount over
/// state. Pressing or focusing it lights its stop on the line.
class ComingUpRow extends StatelessWidget {
  final ComingUpItem item;
  final SafeToSpendEntity entity;
  final VoidCallback? onTap;

  const ComingUpRow({
    super.key,
    required this.item,
    required this.entity,
    this.onTap,
  });

  /// `comingUp_bill_electricity`, `comingUp_tab_ravi`.
  static Key keyOf(ComingUpItem i) => Key(keyName(i));

  static String keyName(ComingUpItem i) =>
      'comingUp_${i.kind.name}_${i.id ?? i.title}';

  static MoneyShapeKind shapeOf(LineStopKind k) => switch (k) {
    LineStopKind.bill => MoneyShapeKind.bill,
    LineStopKind.tab => MoneyShapeKind.tab,
    _ => MoneyShapeKind.branch,
  };

  /// "Tue 15 Dec, in 6 days", "Tue 15 Dec, tomorrow", "Today",
  /// "Mon 7 Dec, 2 days ago", "Pay later, any time" (a tab with no day).
  static String when(ComingUpItem i, DateTime today) {
    final day = i.day;
    if (day == null) return HomeCopy.anyTime;
    final n = calendarDaysBetween(today, day);
    if (n == 0) return 'Today';
    final date = AppDates.weekdayMonth(day);
    if (n < 0) return '$date, ${-n} ${n == -1 ? 'day' : 'days'} ago';
    return '$date, ${n == 1 ? 'tomorrow' : 'in $n days'}';
  }

  /// "Set aside", "Settle up", "Owed", "Not set aside", "Overdue",
  /// "Due today".
  static String state(ComingUpItem i, DateTime today) {
    if (i.overdue) return HomeCopy.overdue;
    if (i.kind == LineStopKind.bill && i.day == today) return HomeCopy.dueToday;
    return switch (i.kind) {
      LineStopKind.bill => HomeCopy.setAside,
      LineStopKind.tab when i.day == null => HomeCopy.owed,
      LineStopKind.tab => HomeCopy.settleUpWord,
      _ => HomeCopy.notSetAside,
    };
  }

  @override
  Widget build(BuildContext context) {
    final i = item;
    final code = entity.currency;
    final today = entity.today.dateOnly;
    final when = ComingUpRow.when(i, today);
    final state = ComingUpRow.state(i, today);
    final amount = i.amount == null
        ? null
        : LineCopy.amount(i.amount!, i.currency ?? code);
    return LineListRow(
      semantics: CurrencyFormatter.forSpeech(
        [
          i.title,
          ?amount,
          when,
          '${state[0].toLowerCase()}${state.substring(1)}. Open details',
        ].join(', '),
      ),
      leading: MoneyShape(kind: shapeOf(i.kind), size: 16),
      title: i.title,
      sub: when,
      amount: amount,
      state: state,
      loud: i.overdue || i.kind == LineStopKind.notLinked,
      onTap: onTap,
    );
  }
}
