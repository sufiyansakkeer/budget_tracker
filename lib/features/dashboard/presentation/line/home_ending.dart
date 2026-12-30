import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/services/period_ending.dart';
import 'home_copy.dart';
import 'home_ended.dart';
import 'line_copy.dart';
import 'line_list_row.dart';
import 'month_close.dart';
import 'not_running_copy.dart';
import 'the_sum.dart';
import 'line_direction.dart';

/// Whether an ended period's ending has been seen on Home, and when it
/// folded into one row (the spec's "the ending waits on Home"). One stored
/// value: the ended budget, how it ended (so the row can name it on the
/// next period's Home), and the day it folded, if it has.
class EndingRecord {
  final String id;
  final String name;
  final DateTime end;
  final EndingVerdict verdict;
  final double amount;
  final String currency;

  /// The day the ending folded into its row (Start, or "See day by day");
  /// null while it still leads Home.
  final DateTime? folded;

  const EndingRecord({
    required this.id,
    required this.name,
    required this.end,
    required this.verdict,
    required this.amount,
    required this.currency,
    this.folded,
  });

  factory EndingRecord.of(SafeToSpendEntity e) {
    final r = PeriodEnding(e);
    return EndingRecord(
      id: e.budgetId,
      name: e.budgetName,
      end: e.endDate.dateOnly,
      verdict: r.verdict,
      amount: r.verdictAmount,
      currency: e.currency,
    );
  }

  EndingRecord foldedOn(DateTime day) => EndingRecord(
    id: id,
    name: name,
    end: end,
    verdict: verdict,
    amount: amount,
    currency: currency,
    folded: day.dateOnly,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'end': end.toIso8601String(),
    'verdict': verdict.name,
    'amount': amount,
    'currency': currency,
    'folded': folded?.toIso8601String(),
  };

  static EndingRecord? fromJson(Map<String, Object?> j) {
    final end = DateTime.tryParse(j['end'] as String? ?? '');
    final verdict = EndingVerdict.values
        .where((v) => v.name == j['verdict'])
        .firstOrNull;
    final id = j['id'];
    if (end == null || verdict == null || id is! String) return null;
    final folded = j['folded'];
    return EndingRecord(
      id: id,
      name: j['name'] as String? ?? '',
      end: end,
      verdict: verdict,
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
      currency: j['currency'] as String? ?? 'INR',
      folded: folded is String ? DateTime.tryParse(folded) : null,
    );
  }
}

/// Where the [EndingRecord] lives: the app's preferences, as the day
/// close's last look does.
abstract final class EndingStore {
  static const String key = 'home.ending';

  /// Null (the ending shows at rest and nothing is kept) when the app's
  /// preferences aren't registered, as in widget tests that don't set them
  /// up.
  @visibleForTesting
  static SharedPreferences? Function() prefs = _registered;

  static SharedPreferences? _registered() =>
      getIt.isRegistered<SharedPreferences>()
      ? getIt<SharedPreferences>()
      : null;

  static EndingRecord? read() {
    try {
      final raw = prefs()?.getString(key);
      if (raw == null) return null;
      final j = jsonDecode(raw);
      return j is Map<String, Object?> ? EndingRecord.fromJson(j) : null;
    } catch (e) {
      debugPrint('[error] Reading the ending seen on Home: $e');
      return null;
    }
  }

  static void write(EndingRecord r) {
    final p = prefs();
    if (p == null) return;
    unawaited(
      p.setString(key, jsonEncode(r.toJson())).catchError((Object e) {
        // The ending plays again next time; nothing else is lost.
        debugPrint('[error] Saving the ending seen on Home: $e');
        return false;
      }),
    );
  }

  /// The ending of [ended] has folded into its row on [day]: it was
  /// started, or its days were opened. Only an ending already seen folds.
  static void fold(String ended, DateTime day) {
    final r = read();
    if (r == null || r.id != ended || r.folded != null) return;
    write(r.foldedOn(day));
  }
}

/// The words of the ending on Home.
abstract final class EndingCopy {
  /// The strings in the app's language (lib/l10n/).
  static AppLocalizations get _t => L10n.current;

  static String verdict(EndingVerdict v, String name, String amount) =>
      switch (v) {
        EndingVerdict.savingsMet => _t.closeSavingsMet,
        EndingVerdict.savingsShort => _t.closeSavingsShort(amount),
        EndingVerdict.under => _t.closeClosedUnder(name, amount),
        EndingVerdict.left => _t.closeClosedLeft(name, amount),
        EndingVerdict.short => _t.closeClosedShort(name, amount),
        EndingVerdict.over => _t.closeRanOver(name, amount),
      };

  /// What the period did, for after its name: "savings goal met".
  static String result(EndingVerdict v, String amount) => switch (v) {
    EndingVerdict.savingsMet => _t.closeResultSavingsMet,
    EndingVerdict.savingsShort => _t.closeResultSavingsShort(amount),
    EndingVerdict.under => _t.closeResultUnder(amount),
    EndingVerdict.left => _t.closeResultLeft(amount),
    EndingVerdict.short => _t.closeResultShort(amount),
    EndingVerdict.over => _t.closeResultOver(amount),
  };

  /// The folded row: "November: savings goal met".
  static String row(EndingVerdict v, String name, String amount) =>
      _t.closeRow(name, result(v, amount));

  static String rowSub(DateTime end) =>
      _t.closeRowSub(AppDates.weekdayMonth(end));

  /// The folded row, said once: "November ended Monday 30 November:
  /// savings goal met. See how it went".
  static String rowSpoken(
    String name,
    DateTime end,
    EndingVerdict v,
    String amount,
  ) => CurrencyFormatter.forSpeech(
    _t.closeRowSpoken(name, AppDates.longWeekday(end), result(v, amount)),
  );

  static String get seeDays => _t.closeSeeDays;

  /// Under the bracket at the close: "₹3,240 left at the close".
  static String get leftAtClose => _t.closeLeftAtClose;

  /// The labels under the month's end, enlarged.
  static String get moreNotSpent => _t.closeMoreNotSpent;
  static String get keptAside => _t.closeKeptAside;
  static String get savingsGoal => _t.closeSavingsGoal;
  static String get spentFromGoal => _t.closeSpent;

  /// Beside Spent: "of ₹28,000".
  static String ofAmount(String amount) => _t.lineOfAmount(amount);

  /// Bills set aside that were never marked paid count as left in the
  /// result: "Water (₹350) wasn’t marked paid, so it counts as left. It’s
  /// still owed, so December sets it aside." [next] names the period that
  /// sets them aside now, if one does.
  static String unpaidNote(List<String> names, String sum, {String? next}) {
    final list = NotRunningCopy.andList(names);
    final first = _t.closeUnpaid(names.length, list, sum);
    if (next == null) return first;
    return '$first ${_t.closeUnpaidOwed(names.length, next)}';
  }

  static String billsInSpent(String bills) => _t.closeBillsInSpent(bills);

  static String overWhy({required bool kept, required bool savings}) =>
      kept && savings
      ? NotRunningCopy.overWhy
      : savings
      ? _t.closeSavingsSpentToo
      : _t.closeKeptSpentToo;

  /// The period's bar, said once.
  static String bar(PeriodEnding r, String Function(double) amt) {
    final e = r.e;
    final whole = _t.closeBarWhole(e.budgetName, amt(e.budgetAmount));
    if (r.over) return _t.closeBarOver(whole, amt(r.overBy));
    final parts = [_t.homeSpentAmount(amt(e.periodSpent))];
    if (r.notSpent > 0) {
      parts.add(
        r.savings > 0 || r.kept > 0
            ? _t.closeMoreNotSpentAmount(amt(r.notSpent))
            : _t.closeNotSpentAmount(amt(r.notSpent)),
      );
    }
    // Spending past the goal eats into what was kept aside.
    final kept = math.min(r.kept, math.max(0.0, r.left));
    if (kept > 0) parts.add(_t.homePartKept(amt(kept)));
    if (r.savings > 0) {
      parts.add(
        r.savingsMet
            ? _t.closeGoalByEnd(amt(r.savings))
            : _t.closeGoalPartByEnd(
                amt(r.savings - r.savingsShortBy),
                amt(r.savings),
              ),
      );
    }
    return _t.closeBarParts(whole, NotRunningCopy.andList(parts));
  }
}

/// The ended period on Home, then [child] ("Same again, one tap", as
/// built): the ending leads Home until it is started or its days are
/// opened, then folds into one row until midnight; after that the muted
/// [EndedRecap] as before.
class EndedHomeEnding extends StatefulWidget {
  final SafeToSpendEntity entity;
  final Widget child;

  /// The period's last day, for the month close ([MonthCloseBlock]).
  final DayTarget? lastDay;

  /// Bills set aside in the period and never marked paid.
  final List<CommitmentOccurrence> unpaid;

  /// The period that sets [unpaid] aside now, if one does.
  final String? nextName;

  /// The month closes after the last day: the title lets go of it.
  final VoidCallback? onMonth;

  const EndedHomeEnding({
    super.key,
    required this.entity,
    required this.child,
    this.lastDay,
    this.unpaid = const [],
    this.nextName,
    this.onMonth,
  });

  /// Whether the ending of [e] plays its last day first on this look: the
  /// first look at an ending the month close tells, with the day's
  /// figures. Read before the ending is stored as seen.
  static bool playsDay(SafeToSpendEntity e, DayTarget? lastDay) {
    if (EndingStore.prefs() == null) return false;
    if (EndingStore.read()?.id == e.budgetId) return false;
    return MonthCloseBlock.playsDay(e, lastDay);
  }

  @override
  State<EndedHomeEnding> createState() => _EndedHomeEndingState();
}

class _EndedHomeEndingState extends State<EndedHomeEnding> {
  late EndingRecord? _record = EndingStore.read();
  late bool _play = _firstLook();

  /// The ending hasn't been seen: it plays once, and is stored as seen.
  bool _firstLook() {
    if (EndingStore.prefs() == null) return false;
    final r = _record;
    if (r != null && r.id == widget.entity.budgetId) return false;
    final seen = EndingRecord.of(widget.entity);
    EndingStore.write(seen);
    _record = seen;
    return true;
  }

  @override
  void didUpdateWidget(EndedHomeEnding old) {
    super.didUpdateWidget(old);
    // A reload (another day, Undo of a start): read what is stored again.
    if (old.entity != widget.entity) _record = EndingStore.read();
  }

  void _openDays() {
    final e = widget.entity;
    EndingStore.fold(e.budgetId, e.today);
    setState(() {
      _record = EndingStore.read();
      _play = false;
    });
    context.go(AppRouter.reportLocation(e.budgetId));
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entity;
    final r = _record;
    final folded = r != null && r.id == e.budgetId ? r.folded : null;
    if (folded != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Folded today: one row until midnight; later, the muted recap.
          if (folded == e.today.dateOnly)
            EndingFoldRow(record: r!)
          else
            EndedRecap(key: ValueKey('paused_${e.budgetId}'), entity: e),
          widget.child,
        ],
      );
    }
    if (MonthCloseBlock.covers(e)) {
      return MonthCloseBlock(
        key: ValueKey('ending_${e.budgetId}'),
        entity: e,
        play: _play,
        lastDay: widget.lastDay,
        unpaid: widget.unpaid,
        nextName: widget.nextName,
        onMonth: widget.onMonth,
        onOpenDays: _openDays,
        child: widget.child,
      );
    }
    return PeriodEndingBlock(
      key: ValueKey('ending_${e.budgetId}'),
      entity: e,
      play: _play,
      onOpenDays: _openDays,
      child: widget.child,
    );
  }
}

/// The ending as Home's first block (the spec's "the ending waits on
/// Home"): "November ended Mon 30 Nov", the verdict with its shape
/// ("Savings goal met" with the savings ring, "November ran ₹640 over"
/// with the crossed ring, "November closed ₹3,240 under" with the closed
/// ring), the period to scale (spent, not spent, kept aside and the goal by
/// the stop; over, the overspend past it), the figures with their shapes,
/// and "See day by day"; then [child].
///
/// With [play] (the first time it is seen) it plays once: the spent piece
/// sweeps (300 ms, [AppMotion.lineInOut]), what wasn't spent grows
/// (160 ms), the goal lands by the stop (200 ms), the ring and verdict
/// (200 ms) with `confirm()` (a lighter tap when over), the rows (160 ms,
/// 30 ms apart), then [child] rises 8 dp into place (200 ms). Any tap
/// finishes it. Reduced motion: shown at rest.
class PeriodEndingBlock extends StatefulWidget {
  final SafeToSpendEntity entity;
  final bool play;
  final VoidCallback? onOpenDays;
  final Widget child;

  const PeriodEndingBlock({
    super.key,
    required this.entity,
    required this.child,
    this.play = false,
    this.onOpenDays,
  });

  @override
  State<PeriodEndingBlock> createState() => _PeriodEndingBlockState();
}

class _PeriodEndingBlockState extends State<PeriodEndingBlock>
    with SingleTickerProviderStateMixin {
  static const double _peakMs = 600;
  static const double _totalMs = 1140;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1140),
    value: 1,
  );
  bool _started = false;
  bool _listening = false;
  Timer? _haptic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.play) return;
    final r = PeriodEnding(widget.entity);
    final reduced = AppMotion.isReduced(context);
    // The peak of the cycle: confirm() as the verdict lands.
    void tap() => r.over ? AppHaptics.selection() : AppHaptics.confirm();
    if (reduced) {
      tap();
      return;
    }
    _haptic = Timer(const Duration(milliseconds: 600), tap);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _listening = true;
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _stopListening();
    });
    _c.forward(from: 0);
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent && _c.isAnimating) _c.value = 1;
  }

  void _stopListening() {
    if (!_listening) return;
    _listening = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    _haptic?.cancel();
    _stopListening();
    for (final p in _parts.values) {
      p.dispose();
    }
    _c.dispose();
    super.dispose();
  }

  final Map<(double, double, Curve), CurvedAnimation> _parts = {};

  /// 0–1 through a part starting at [from] ms lasting [length] ms (made
  /// once, so rebuilds add no listeners).
  Animation<double> _part(double from, double length, Curve curve) =>
      _parts.putIfAbsent(
        (from, length, curve),
        () => CurvedAnimation(
          parent: _c,
          curve: Interval(
            from / _totalMs,
            math.min(1, (from + length) / _totalMs),
            curve: curve,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final e = widget.entity;
    final r = PeriodEnding(e);
    final c = e.currency;
    String amt(double v) => LineCopy.amount(v, c);
    final verdict = EndingCopy.verdict(
      r.verdict,
      e.budgetName,
      amt(r.verdictAmount),
    );
    // Headings grow with text size up to the spec's cap (28 → 36 dp).
    final scaler = MediaQuery.textScalerOf(context);
    final size = math.min(scaler.scale(28), 36.0);

    final ring = _part(_peakMs, 200, AppMotion.lineOut);
    final words = _part(_peakMs + 40, 200, AppMotion.lineOut);

    final rows = <(MoneyShapeKind, String, String?, String, String?)>[
      (
        MoneyShapeKind.spent,
        NotRunningCopy.spent,
        r.over
            ? (r.kept + r.savings > 0
                  ? EndingCopy.overWhy(kept: r.kept > 0, savings: r.savings > 0)
                  : null)
            : e.committedSpentInPeriod > 0
            ? EndingCopy.billsInSpent(amt(e.committedSpentInPeriod))
            : null,
        amt(e.periodSpent),
        null,
      ),
      if (e.loanEffect != 0)
        (
          MoneyShapeKind.lent,
          HomeCopy.lentAndBorrowed,
          null,
          HomeCopy.signed(e.loanEffect, c),
          null,
        ),
      if (!r.over && r.kept > 0)
        (
          MoneyShapeKind.kept,
          NotRunningCopy.keptAside,
          NotRunningCopy.stillThere,
          amt(r.kept),
          null,
        ),
      if (!r.over && r.savings > 0)
        (
          MoneyShapeKind.save,
          NotRunningCopy.savingsGoal,
          null,
          amt(r.savings),
          r.savingsMet ? NotRunningCopy.met : null,
        ),
      if (!r.over && r.savings > 0)
        (
          MoneyShapeKind.day,
          NotRunningCopy.notSpent,
          null,
          amt(r.notSpent < 0 ? 0 : r.notSpent),
          null,
        ),
    ];

    Widget fade(Animation<double> a, Widget child, {double rise = 0}) =>
        AnimatedBuilder(
          animation: a,
          builder: (context, child) => Opacity(
            opacity: a.value,
            child: Transform.translate(
              offset: Offset(0, rise * (1 - a.value)),
              child: child,
            ),
          ),
          child: child,
        );

    final ringShape = switch (r.verdict) {
      EndingVerdict.savingsMet => const MoneyShape(
        kind: MoneyShapeKind.save,
        size: 28,
      ),
      EndingVerdict.over => const MoneyShape(
        kind: MoneyShapeKind.over,
        size: 28,
      ),
      _ => const ClosedRing(size: 28),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          key: const Key('periodEnding'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(
              NotRunningCopy.endedOn(e.budgetName, e.endDate),
              style: LineType.body.copyWith(
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            const SizedBox(height: 6),
            Semantics(
              header: true,
              label: CurrencyFormatter.forSpeech(verdict),
              excludeSemantics: true,
              child: Row(
                children: [
                  AnimatedBuilder(
                    animation: ring,
                    builder: (context, child) => Opacity(
                      opacity: ring.value,
                      child: Transform.scale(
                        scale: 0.6 + 0.4 * ring.value,
                        child: child,
                      ),
                    ),
                    child: ringShape,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: fade(
                      words,
                      rise: 6,
                      Text(
                        verdict,
                        key: const Key('endingVerdict'),
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: size,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.02 * size,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Semantics(
              image: true,
              label: CurrencyFormatter.forSpeech(EndingCopy.bar(r, amt)),
              child: SizedBox(
                height: 28,
                child: CustomPaint(
                  painter: PeriodBarPainter(
                    ending: r,
                    line: context.line,
                    ink: ink,
                    ground: theme.scaffoldBackgroundColor,
                    spent: _part(0, 300, AppMotion.lineInOut),
                    rest: _part(300, 160, AppMotion.lineOut),
                    over: _part(320, 200, AppMotion.lineOut),
                    goal: _part(420, 200, AppMotion.lineOut),
                    direction: Directionality.of(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (final (i, (kind, title, sub, value, state)) in rows.indexed)
              fade(
                _part(_peakMs + 160 + i * 30, 160, AppMotion.lineOut),
                EndingFactRow(
                  kind: kind,
                  title: title,
                  sub: sub,
                  value: value,
                  state: state,
                  first: i == 0,
                ),
              ),
            if (widget.onOpenDays != null)
              fade(
                _part(_peakMs + 260, 160, AppMotion.lineOut),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LineTextLink(
                    key: const Key('endingSeeDays'),
                    label: EndingCopy.seeDays,
                    onTap: widget.onOpenDays,
                  ),
                ),
              ),
          ],
        ),
        fade(
          _part(_peakMs + 340, 200, AppMotion.lineOut),
          rise: 8,
          widget.child,
        ),
      ],
    );
  }
}

/// One figure of the ending: its shape, title over sub, the amount over
/// its state ("Met"). [first] has no rule above it.
class EndingFactRow extends StatelessWidget {
  final MoneyShapeKind kind;
  final String title;
  final String? sub;
  final String value;
  final String? state;
  final bool first;

  const EndingFactRow({
    super.key,
    required this.kind,
    required this.title,
    required this.sub,
    required this.value,
    required this.state,
    required this.first,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final s = sub;
    final st = state;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first
              ? null
              : Border(top: BorderSide(color: context.line.hair)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                MoneyShape(
                  kind: kind,
                  size: kind == MoneyShapeKind.day ? 20 : 16,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: LineType.rowTitle.copyWith(color: ink),
                      ),
                      if (s != null)
                        Text(s, style: LineType.meta.copyWith(color: muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      value,
                      semanticsLabel: CurrencyFormatter.speechLabel(value),
                      style: LineType.rowTitle.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (st != null)
                      Text(st, style: LineType.status.copyWith(color: ink)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The period to scale (to its budget amount): spent in `spent`, what
/// wasn't spent in `brand`, kept aside in `kept`, the savings goal in
/// `savings` by the stop; over, all of it spent, the stop, then the
/// overspend in `over` to the same scale (shortened when it doesn't fit).
/// Each piece grows from its start as its animation runs.
class PeriodBarPainter extends CustomPainter {
  final PeriodEnding ending;
  final LineTokens line;
  final Color ink;
  final Color ground;
  final Animation<double> spent;
  final Animation<double> rest;
  final Animation<double> over;
  final Animation<double> goal;

  /// Right to left, the drawing is mirrored (paintInDirection).
  final TextDirection direction;
  PeriodBarPainter({
    required this.ending,
    required this.line,
    required this.ink,
    required this.ground,
    required this.spent,
    required this.rest,
    required this.over,
    required this.goal,
    this.direction = TextDirection.ltr,
  }) : super(repaint: Listenable.merge([spent, rest, over, goal]));

  static const double _top = 6;
  static const double _h = 16;
  static const double _stop = 6;
  static const double _gap = 2;

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    final e = ending.e;
    final amount = e.budgetAmount;
    if (amount <= 0) return;
    Paint fill(Color c, [double o = 1]) =>
        Paint()..color = c.withValues(alpha: c.a * o);
    void piece(
      double x,
      double w,
      Color c, {
      bool first = false,
      bool last = false,
      double o = 1,
    }) {
      if (w <= 0) return;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, _top, w, _h),
          topLeft: Radius.circular(first ? 8 : 0),
          bottomLeft: Radius.circular(first ? 8 : 0),
          topRight: Radius.circular(last ? 3 : 0),
          bottomRight: Radius.circular(last ? 3 : 0),
        ),
        fill(c, o),
      );
    }

    void stopAt(double x) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 0, _stop, 28),
        const Radius.circular(3),
      ),
      fill(ink),
    );

    if (ending.over) {
      final room = size.width * 0.86;
      piece(0, room * spent.value, line.spent, first: true);
      stopAt(room + _gap);
      final k = room / amount;
      final start = room + _gap + _stop + 3;
      final w = math
          .min(ending.overBy * k, size.width - start)
          .clamp(2.0, size.width);
      piece(start, w * over.value, line.over, last: true);
      return;
    }
    final room = size.width - _stop - _gap;
    final k = room / amount;
    final left = math.max(0.0, ending.left);
    final keptW = math.min(ending.kept, left);
    final goalW = math.min(ending.savings, math.max(0.0, left - keptW));
    final restW = math.max(0.0, left - keptW - goalW);
    final s = math.max(0.0, room - left * k);
    piece(0, s * spent.value, line.spent, first: true);
    var x = s;
    // What wasn't spent, then kept aside: they grow after the sweep.
    for (final (v, color) in [(restW, line.brand), (keptW, line.kept)]) {
      if (v <= 0) continue;
      final w = v * k;
      piece(x + _gap, (w - _gap) * rest.value, color);
      x += w;
    }
    if (goalW > 0) {
      // The goal lands by the stop: in from 10 dp, growing from 40 %.
      final w = goalW * k;
      final p = goal.value;
      final gw = (w - _gap) * (0.4 + 0.6 * p);
      piece(x + _gap + 10 * (1 - p), gw, line.savings, o: p);
    }
    stopAt(room + _gap);
  }

  @override
  bool shouldRepaint(PeriodBarPainter old) =>
      old.ending.e != ending.e ||
      old.line != line ||
      old.ink != ink ||
      old.ground != ground ||
      old.direction != direction;
}

/// The closed ring the day close uses: a `brand` ring with its centre
/// filled with `spent` (a period that closed under, no savings goal).
class ClosedRing extends StatelessWidget {
  final double size;

  const ClosedRing({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _ClosedRingPainter(brand: line.brand, spent: line.spent),
        ),
      ),
    );
  }
}

class _ClosedRingPainter extends CustomPainter {
  final Color brand;
  final Color spent;

  const _ClosedRingPainter({required this.brand, required this.spent});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = brand);
    canvas.drawCircle(c, r * 0.57, Paint()..color = spent);
  }

  @override
  bool shouldRepaint(_ClosedRingPainter old) =>
      old.brand != brand || old.spent != spent;
}

/// The ending folded into one row (after Start, or "See day by day"),
/// until midnight: "November: savings goal met / Ended Mon 30 Nov. Here
/// until midnight, then in Reports." It opens the ended period in Reports.
class EndingFoldRow extends StatelessWidget {
  final EndingRecord record;

  const EndingFoldRow({super.key, required this.record});

  /// The ending folded on [today] for a budget other than [activeId] (the
  /// next period runs): its row; null otherwise.
  static EndingFoldRow? forHome(String? activeId, DateTime today) {
    final r = EndingStore.read();
    if (r == null || r.id == activeId || r.folded != today.dateOnly) {
      return null;
    }
    return EndingFoldRow(key: const Key('endingFoldRow'), record: r);
  }

  @override
  Widget build(BuildContext context) {
    final r = record;
    final amount = LineCopy.amount(r.amount, r.currency);
    final title = EndingCopy.row(r.verdict, r.name, amount);
    final shape = switch (r.verdict) {
      EndingVerdict.savingsMet => const MoneyShape(
        kind: MoneyShapeKind.save,
        size: 20,
      ),
      EndingVerdict.over => const MoneyShape(
        kind: MoneyShapeKind.over,
        size: 20,
      ),
      _ => const ClosedRing(),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: LineListRow(
        semantics: EndingCopy.rowSpoken(r.name, r.end, r.verdict, amount),
        leading: shape,
        title: title,
        sub: EndingCopy.rowSub(r.end),
        onTap: () => context.go(AppRouter.reportLocation(r.id)),
      ),
    );
  }
}
