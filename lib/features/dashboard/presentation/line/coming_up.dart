import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../pay_later/domain/entities/tab_ledger.dart';
import '../../../pay_later/presentation/widgets/tab_branch_line.dart';
import 'home_copy.dart';
import 'line_copy.dart';
import 'line_list_row.dart';
import 'line_motion.dart';
import 'line_stop.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';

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

  /// A bill past due (linked, so still set aside, or not linked), or a tab
  /// with money owed from a settle-up day that has passed.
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

/// Coming up, in order: overdue bills, linked or not (oldest first), overdue
/// tabs with no settle-up this period, linked bills due today, bills not
/// linked due today, then every stop on the line except the end (by day,
/// then [LineStopKind] order), then the other tabs that owe something but
/// settle up after the period, in another currency or whenever. Overdue and
/// due-today bills are not stops (the line starts tomorrow), so they come
/// from the engine's commitments and, for bills not linked,
/// [unlinkedBeforeLine] (`unlinkedBeforeLine` in line_stop.dart). A tab's
/// amount is what its ledger ([tabs]) says it owes; nothing here computes
/// a figure.
List<ComingUpItem> comingUpItems(
  SafeToSpendEntity e,
  List<LineStop> stops, {
  List<TabLedger> tabs = const [],
  List<LineStop> unlinkedBeforeLine = const [],
}) {
  final today = e.today.dateOnly;
  final overdueBills = <ComingUpItem>[];
  final todayBills = <ComingUpItem>[];
  // Loans are here even when the bills could not be read; then there are no
  // bills and none not linked.
  for (final c in e.commitments) {
    final day = c.dueDate.dateOnly;
    if (!c.isOverdue && day != today) continue;
    (c.isOverdue ? overdueBills : todayBills).add(
      ComingUpItem(
        kind: c.isLoan ? LineStopKind.loan : LineStopKind.bill,
        title: c.title,
        amount: c.amount,
        day: day,
        id: c.loanId ?? c.billId,
        overdue: c.isOverdue,
      ),
    );
  }
  // Not set aside and overdue: still owed, so with the overdue ones.
  for (final s in unlinkedBeforeLine) {
    if (!s.day.isBefore(today)) continue;
    overdueBills.add(
      ComingUpItem(
        kind: LineStopKind.notLinked,
        title: s.title,
        amount: s.amount,
        day: s.day,
        id: s.id,
        overdue: true,
      ),
    );
  }
  // Stable: same-day bills keep their order (linked first).
  final byDay = overdueBills.indexed.toList()
    ..sort((a, b) {
      final d = a.$2.day!.compareTo(b.$2.day!);
      return d != 0 ? d : a.$1.compareTo(b.$1);
    });
  overdueBills
    ..clear()
    ..addAll([for (final (_, i) in byDay) i]);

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
      for (final s in unlinkedBeforeLine)
        if (s.day == today)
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
/// ("3 by 30 Dec", "₹300 spent"). With [rollAside], a change to the fact
/// rolls its changed digits (the app's digit roll, spec §5 demo 7: 220 ms
/// each, rightmost first, within 300 ms); a change of length swaps it.
class HomeSectionHeading extends StatelessWidget {
  final String title;
  final String? aside;
  final bool rollAside;

  const HomeSectionHeading({
    super.key,
    required this.title,
    this.aside,
    this.rollAside = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = aside;
    final style = LineType.body.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );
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
            rollAside
                ? RollingText(a, style: style)
                : Text(
                    a,
                    semanticsLabel: CurrencyFormatter.speechLabel(a),
                    style: style,
                  ),
        ],
      ),
    );
  }
}

/// [text], whose changed digits roll when it changes to one of the same
/// length ([LineMotion.rollPlan]). A figure that changes length rolls whole
/// ([LineMotion.rollsWhole]): the old one leaves upward as the new one rises
/// in; a change mid-roll carries on from what is on screen. Any other
/// change (words) shows at once, unless [rollsWords]. While something is
/// leaving in front ([MotionHold]) the old text stays until it has gone.
/// Reduced motion: at once. Said once, as the new text.
class RollingText extends StatefulWidget {
  final String text;
  final TextStyle style;

  /// Words and a figure take each other's place as two figures do
  /// ("Nothing yet" → "₹120").
  final bool rollsWords;

  /// The text ends its row: the one leaving keeps its end where it was, and
  /// may run past the new one's start.
  final bool atEnd;

  const RollingText(
    this.text, {
    super.key,
    required this.style,
    this.rollsWords = false,
    this.atEnd = false,
  });

  @override
  State<RollingText> createState() => _RollingTextState();
}

class _RollingTextState extends State<RollingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed &&
            (_plan != null || _wholeFrom != null) &&
            mounted) {
          setState(() {
            _setPlan(null);
            _wholeFrom = null;
          });
        }
      });
    final total = LineMotion.rollWholeLength.inMicroseconds;
    _wholeOut = CurvedAnimation(
      parent: _c,
      curve: Interval(
        0,
        LineMotion.rollWholeOut.inMicroseconds / total,
        curve: AppMotion.lineIn,
      ),
    );
    _wholeIn = CurvedAnimation(
      parent: _c,
      curve: Interval(
        LineMotion.rollWholeDelay.inMicroseconds / total,
        1,
        curve: AppMotion.lineOut,
      ),
    );
  }

  /// The whole-figure roll ([LineMotion.rollsWhole]): the figure leaving,
  /// while it rolls; null otherwise.
  String? _wholeFrom;
  TextStyle? _wholeFromStyle;
  late final CurvedAnimation _wholeOut;
  late final CurvedAnimation _wholeIn;

  /// The leaving figure's opacity: from what it showed when the roll began
  /// (a figure still rising in when it changes again leaves from there).
  Animation<double> _leaving = const AlwaysStoppedAnimation(0);

  /// What stays on screen while a roll waits for [MotionHold]; null once it
  /// runs.
  (String, TextStyle)? _waiting;

  /// Starts the roll, once nothing is leaving in front of it.
  void _roll((String, TextStyle) from) {
    if (!MotionHold.active) {
      _c.forward(from: 0);
      return;
    }
    _c.value = 0;
    _waiting = from;
    MotionHold.after(() {
      if (!mounted || _waiting != from) return;
      _waiting = null;
      _c.forward(from: 0);
    });
  }

  /// The roll in flight: index → its column; null at rest.
  Map<int, (DigitRoll, CurvedAnimation)>? _plan;

  void _setPlan(Map<int, (DigitRoll, CurvedAnimation)>? next) {
    for (final (_, curve) in _plan?.values ?? const <Never>[]) {
      curve.dispose();
    }
    _plan = next;
  }

  @override
  void didUpdateWidget(RollingText old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    final reduced = AppMotion.isReduced(context);
    // A roll still waiting never showed the text it was waiting with.
    final from = _waiting ?? (old.text, old.style);
    _waiting = null;
    final plan = reduced ? null : LineMotion.rollPlan(from.$1, widget.text);
    // How much of the old text is on screen: all of it, unless it was
    // itself still rising in.
    final shown = _wholeFrom != null && _c.isAnimating ? _wholeIn.value : 1.0;
    _wholeFrom = null;
    if (plan == null) {
      _setPlan(null);
      final whole =
          LineMotion.rollsWhole(from.$1, widget.text) ||
          (widget.rollsWords && from.$1 != widget.text);
      if (!reduced && whole) {
        _wholeFrom = from.$1;
        _wholeFromStyle = from.$2;
        _leaving = Tween(begin: shown, end: 0.0).animate(_wholeOut);
        _c.duration = LineMotion.rollWholeLength;
        _roll(from);
        return;
      }
      _c.value = 0;
      return;
    }
    final length = LineMotion.rollLength(plan);
    final total = length.inMilliseconds.toDouble();
    final digit = LineMotion.rollDigit.inMilliseconds;
    _setPlan({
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
    });
    _c.duration = length;
    _roll(from);
  }

  @override
  void dispose() {
    _setPlan(null);
    _wholeOut.dispose();
    _wholeIn.dispose();
    _c.dispose();
    super.dispose();
  }

  /// A digit whose column is drawn over it.
  static const TextStyle _blank = TextStyle(color: Color(0x00000000));

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final plan = _plan;
    final spoken = CurrencyFormatter.speechLabel(text);
    if (_wholeFrom case final from?) return _whole(from, text, spoken);
    if (plan == null) {
      return Text(text, semanticsLabel: spoken, style: widget.style);
    }
    Widget digit(String d) => Text(d, style: widget.style);
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: _RollingDigits(
        indexes: [for (final i in plan.keys) i],
        children: [
          // The new text as it will rest, its rolling digits left blank: it
          // alone gives the size, the line breaks and each digit's place.
          Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < text.length; i++)
                  TextSpan(
                    text: text[i],
                    style: plan.containsKey(i) ? _blank : null,
                  ),
              ],
            ),
            style: widget.style,
          ),
          for (final (r, a) in plan.values)
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                widthFactor: 1,
                heightFactor: 0.5,
                child: PaintShift(
                  animation: a,
                  offset: (size) => Offset(0, -0.5 * a.value * size.height),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [digit(r.from), digit(r.to)],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The new figure rises into its own box as the old one leaves it
  /// upward; the box is the new figure's, and clips both, so the old one
  /// never runs over the words beside it. Paint-only moves.
  Widget _whole(String from, String text, String? spoken) => Semantics(
    label: spoken ?? text,
    excludeSemantics: true,
    child: ClipRect(
      clipper: widget.atEnd ? const _RowClip() : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PaintShift(
            animation: _wholeIn,
            offset: (size) =>
                Offset(0, 0.6 * (1 - _wholeIn.value) * size.height),
            child: FadeTransition(
              opacity: _wholeIn,
              child: Text(text, style: widget.style),
            ),
          ),
          PositionedDirectional(
            start: widget.atEnd ? null : 0,
            end: widget.atEnd ? 0 : null,
            top: 0,
            child: PaintShift(
              animation: _wholeOut,
              offset: (size) => Offset(0, -0.7 * _wholeOut.value * size.height),
              child: FadeTransition(
                opacity: _leaving,
                child: Text(
                  from,
                  style: _wholeFromStyle,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The first child, a text, with a rolling column over the digit at each of
/// [indexes] (the children after it, in the same order). It is laid out as
/// the text alone, so a roll never changes its size, and each column sits
/// where the text puts its digit: on any line, in either reading direction.
class _RollingDigits extends MultiChildRenderObjectWidget {
  final List<int> indexes;

  const _RollingDigits({required this.indexes, required super.children});

  @override
  _RenderRollingDigits createRenderObject(BuildContext context) =>
      _RenderRollingDigits(indexes);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRollingDigits renderObject,
  ) => renderObject.indexes = indexes;
}

class _DigitParentData extends ContainerBoxParentData<RenderBox> {
  /// False when the text doesn't show this digit (cut off).
  bool shown = true;
}

class _RenderRollingDigits extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _DigitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _DigitParentData> {
  _RenderRollingDigits(this._indexes);

  List<int> _indexes;
  set indexes(List<int> v) {
    if (listEquals(v, _indexes)) return;
    _indexes = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DigitParentData) {
      child.parentData = _DigitParentData();
    }
  }

  /// The text [box] draws, or the first one in it.
  static RenderParagraph? _paragraph(RenderObject box) {
    if (box is RenderParagraph) return box;
    RenderParagraph? found;
    box.visitChildren((c) => found ??= _paragraph(c));
    return found;
  }

  static Rect? _glyph(RenderParagraph? text, int index) => text
      ?.getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + 1),
      )
      .firstOrNull
      ?.toRect();

  @override
  void performLayout() {
    final text = firstChild!..layout(constraints, parentUsesSize: true);
    size = text.size;
    final paragraph = _paragraph(text);
    var column = childAfter(text);
    for (final index in _indexes) {
      if (column == null) return;
      column.layout(const BoxConstraints(), parentUsesSize: true);
      final data = column.parentData! as _DigitParentData;
      final place = _glyph(paragraph, index);
      final own = _glyph(_paragraph(column), 0);
      data.shown = place != null && own != null;
      if (place != null && own != null) {
        data.offset = Offset(
          place.center.dx - column.size.width / 2,
          place.top - own.top,
        );
      }
      column = childAfter(column);
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      firstChild!.getDryLayout(constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => firstChild!.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      firstChild!.getDistanceToActualBaseline(baseline);

  @override
  double computeMinIntrinsicWidth(double height) =>
      firstChild!.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      firstChild!.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      firstChild!.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      firstChild!.getMaxIntrinsicHeight(width);

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (
      RenderBox? child = firstChild;
      child != null;
      child = childAfter(child)
    ) {
      final data = child.parentData! as _DigitParentData;
      if (data.shown) context.paintChild(child, offset + data.offset);
    }
  }
}

/// Clips to the row's height only: a text at the row's end leaves above it,
/// but may be wider than the one taking its place.
class _RowClip extends CustomClipper<Rect> {
  const _RowClip();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-size.width * 8, 0, size.width * 9, size.height);

  @override
  bool shouldReclip(_RowClip old) => false;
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

  /// How long a row that has left takes to fade before its space closes.
  static const Duration leave = Duration(milliseconds: 160);

  /// Bumped each time a leaving row's space closes, so what sits under
  /// Coming up on Home glides to its place too.
  static final ValueNotifier<int> closed = ValueNotifier(0);

  /// Rows just paid or settled from their sheet, by the key the row had,
  /// and when: when one leaves, it leaves showing the paid mark, as the
  /// sheet did. A mark goes once its row has left, comes back (Undo) or
  /// stops showing mid-leave, and is ignored after [paidFor].
  static final Map<Key, DateTime> _paid = {};

  /// How long a mark waits for its row to leave: past the sheet's write
  /// and Home's reload. A row that goes later goes at once, unmarked.
  static const Duration paidFor = Duration(seconds: 30);

  /// The clock marks are timed by; tests replace it.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  static void markPaid(ComingUpItem item) =>
      _paid[ComingUpRow.keyOf(item)] = now();

  static void unmarkPaid(ComingUpItem item) =>
      _paid.remove(ComingUpRow.keyOf(item));

  static void _forget(Key key) => _paid.remove(key);

  /// [key] was paid from its sheet within [paidFor]; an older mark is
  /// dropped.
  static bool _isPaid(Key key) {
    final at = _paid[key];
    if (at == null) return false;
    if (now().difference(at) <= paidFor) return true;
    _paid.remove(key);
    return false;
  }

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
      (near || i.overdue || i.kind == LineStopKind.notLinked ? shown : folded)
          .add(i);
    }
    return (shown, folded);
  }

  @override
  State<ComingUpSection> createState() => _ComingUpSectionState();
}

class _ComingUpSectionState extends State<ComingUpSection> {
  bool _open = false;

  /// The rows as shown, in order: the items, and any row still leaving
  /// (kept in its old place until it has faded).
  late List<(ComingUpItem, Key)> _rows = _keyed(widget.items);

  /// Rows that left the items and are fading where they were.
  final Set<Key> _leaving = {};

  /// Bumped when a leaving row's space closes, so the rows under it glide.
  int _closed = 0;

  @override
  void didUpdateWidget(ComingUpSection old) {
    super.didUpdateWidget(old);
    if (identical(old.items, widget.items)) return;
    final next = _keyed(widget.items);
    final present = {for (final (_, k) in next) k};
    // A row back in the items (Undo) stops leaving, and isn't paid.
    _leaving.removeWhere((k) {
      if (!present.contains(k)) return false;
      ComingUpSection._forget(k);
      return true;
    });
    final merged = [...next];
    for (final (i, (item, key)) in _rows.indexed) {
      if (present.contains(key)) continue;
      // Only a row paid or settled from its sheet leaves slowly; any other
      // row that goes (a new day, a deleted bill) goes at once, as before.
      if (!_leaving.contains(key) && !ComingUpSection._isPaid(key)) {
        continue;
      }
      _leaving.add(key);
      // Where it was: after the nearest row above it that is still shown.
      var at = 0;
      for (var j = i - 1; j >= 0; j--) {
        final above = merged.indexWhere((r) => r.$2 == _rows[j].$2);
        if (above >= 0) {
          at = above + 1;
          break;
        }
      }
      merged.insert(at, (item, key));
    }
    _rows = merged;
  }

  @override
  void dispose() {
    // A row still leaving never finishes here: its mark goes with it.
    _leaving.forEach(ComingUpSection._forget);
    super.dispose();
  }

  void _gone(Key key) {
    if (!mounted || !_leaving.remove(key)) return;
    setState(() {
      _rows = [
        for (final r in _rows)
          if (r.$2 != key) r,
      ];
      _closed++;
    });
    ComingUpSection._forget(key);
    ComingUpSection.closed.value++;
  }

  @override
  Widget build(BuildContext context) {
    final entity = widget.entity;
    final notice = widget.notice;
    final end = entity.endDate.dateOnly;
    final items = [for (final (i, _) in _rows) i];
    // "3 by 30 Dec" counts what falls due in the period, not the tabs
    // that settle up later or whenever. A leaving row counts until it has
    // gone, so the count changes as its space closes.
    final dueByEnd = items
        .where((i) => i.day != null && !i.day!.isAfter(end))
        .length;
    final (shown, folded) = ComingUpSection.split(items, entity.today.dateOnly);
    final keys = {for (final (item, key) in _rows) item: key};
    Widget row(ComingUpItem item) {
      final key = keys[item]!;
      if (_leaving.contains(key)) {
        return _LeavingRow(
          key: key,
          onGone: () => _gone(key),
          child: ComingUpRow(
            item: item,
            entity: entity,
            done: ComingUpSection._paid.containsKey(key),
          ),
        );
      }
      return Glide(
        key: key,
        token: _closed,
        child: ComingUpRow(
          item: item,
          entity: entity,
          onTap: widget.onOpen == null ? null : () => widget.onOpen!(item),
        ),
      );
    }

    return Column(
      key: const Key('comingUp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeading(
          title: HomeCopy.comingUpTitle,
          rollAside: true,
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
            Glide(
              token: _closed,
              child: _FoldRow(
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

/// A Coming up row that has left the list: it stays in its place while
/// [MotionHold] holds (the sheet that paid it is still dropping), then
/// fades out ([ComingUpSection.leave], ease-in) and calls [onGone], when
/// its space closes and the rows under it glide up. With reduced motion it
/// goes as soon as the hold ends. It takes no taps while it goes.
class _LeavingRow extends StatefulWidget {
  final VoidCallback onGone;
  final Widget child;

  const _LeavingRow({super.key, required this.onGone, required this.child});

  @override
  State<_LeavingRow> createState() => _LeavingRowState();
}

class _LeavingRowState extends State<_LeavingRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: ComingUpSection.leave);
    _opacity = Tween(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _c, curve: AppMotion.lineIn));
    // After the first frame: the reduced-motion check reads the context.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => MotionHold.after(_start),
    );
  }

  void _start() {
    if (!mounted) return;
    if (AppMotion.isReduced(context)) {
      widget.onGone();
      return;
    }
    _c.forward().whenCompleteOrCancel(() {
      if (mounted) widget.onGone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: FadeTransition(opacity: _opacity, child: widget.child),
    ),
  );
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
/// tab shows twice in the period (keys must be unique).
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

  /// Paid (a bill) or settled (a tab) from its sheet, as it leaves: the
  /// paid ring or the settled mark, and the word.
  final bool done;

  const ComingUpRow({
    super.key,
    required this.item,
    required this.entity,
    this.onTap,
    this.done = false,
  });

  /// `comingUp_bill_electricity_2026-12-15`, `comingUp_tab_ravi`. A bill's
  /// row is one occurrence, so its day is in the key: paying a recurring
  /// bill takes that day's row away, and the next day's row stays itself.
  static Key keyOf(ComingUpItem i) => Key(keyName(i));

  static String keyName(ComingUpItem i) {
    final name = 'comingUp_${i.kind.name}_${i.id ?? i.title}';
    final day = i.day;
    if (i.kind == LineStopKind.tab || day == null) return name;
    return '${name}_${day.toIso8601String().substring(0, 10)}';
  }

  static MoneyShapeKind shapeOf(LineStopKind k) => switch (k) {
    LineStopKind.bill => MoneyShapeKind.bill,
    LineStopKind.loan => MoneyShapeKind.payBack,
    LineStopKind.tab => MoneyShapeKind.tab,
    _ => MoneyShapeKind.branch,
  };

  /// "Tue 15 Dec, in 6 days", "Tue 15 Dec, tomorrow", "Today",
  /// "Mon 7 Dec, 2 days ago", "Pay later, any time" (a tab with no day).
  static String when(ComingUpItem i, DateTime today) {
    final day = i.day;
    if (day == null) return HomeCopy.anyTime;
    final n = calendarDaysBetween(today, day);
    final t = L10n.current;
    if (n == 0) return t.commonToday;
    final date = AppDates.weekdayMonth(day);
    if (n < 0) return t.homeDaysAgo(-n, date);
    return n == 1 ? t.homeTomorrowOn(date) : t.homeInDays(n, date);
  }

  /// "Set aside", "Settle up", "Owed", "Not set aside", "Overdue",
  /// "Due today".
  static String state(ComingUpItem i, DateTime today) {
    if (i.overdue) return HomeCopy.overdue;
    if ((i.kind == LineStopKind.bill || i.kind == LineStopKind.loan) &&
        i.day == today) {
      return HomeCopy.dueToday;
    }
    return switch (i.kind) {
      LineStopKind.bill || LineStopKind.loan => HomeCopy.setAside,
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
    final tab = i.kind == LineStopKind.tab;
    final state = done
        ? (tab ? HomeCopy.settled : HomeCopy.paid)
        : ComingUpRow.state(i, today);
    final amount = i.amount == null
        ? null
        : LineCopy.amount(i.amount!, i.currency ?? code);
    return LineListRow(
      semantics: CurrencyFormatter.forSpeech(
        [
          i.title,
          ?amount,
          when,
          context.l10n.homeOpenDetails(
            '${state[0].toLowerCase()}${state.substring(1)}',
          ),
        ].join(context.l10n.commonListSeparator),
      ),
      leading: done
          ? BranchDot(
              mark: tab ? BranchMark.settled : BranchMark.paid,
              size: 16,
            )
          : MoneyShape(kind: shapeOf(i.kind), size: 16),
      title: i.title,
      sub: when,
      amount: amount,
      state: state,
      loud: !done && (i.overdue || i.kind == LineStopKind.notLinked),
      onTap: onTap,
    );
  }
}
