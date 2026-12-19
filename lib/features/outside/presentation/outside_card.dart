/// Shortcuts A's result card (IMPLEMENT.md §1.3, §3.3, §3.4): Monivo's
/// answer over the launcher when a usual is tapped.
///
/// It grows out of the tapped row (or the pinned icon), says "Adding Lunch
/// ₹120…" while the save runs, then what was added, where it went, today's
/// line taking the piece and "₹448.18 left today, was ₹568.18", with Change
/// and Undo for 4 s, and shrinks back into the row.
///
/// Motion (the design's table, §3.4), transform and opacity only:
/// - in: scale 0.86 → 1 from the source rect's centre with opacity, 200 ms
///   lineOut, over a 32 % scrim; out: back to 0.86, 160 ms lineIn, from
///   wherever it is;
/// - the save: [AppHaptics.confirm] (or [AppHaptics.threshold] when it
///   goes over), the title cross-fades (160 ms), the new piece grows from
///   its left edge and the rest moves (FLIP, 200 ms lineOut; the overrun
///   swells once to 1.4×), and the figure rolls digit by digit;
/// - the countdown: linear, Android's "Time to take action" long; it waits
///   while a finger is on the card and doesn't run under TalkBack;
/// - Undo: the piece shrinks away (160 ms lineIn), the figure rolls back,
///   a 1.2 s dwell, the card leaves.
/// Reduced motion: the card and scrim fade 120 ms, the line and figures
/// change at once, the countdown still runs.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_motion.dart';
import '../../../core/currency/currency_formatter.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/line_tokens.dart';
import '../../../core/widgets/change_motion.dart';
import '../../../core/widgets/line_outline_button.dart';
import '../../../core/widgets/money_shape.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../dashboard/presentation/line/coming_up.dart' show RollingText;
import '../../dashboard/presentation/line/line_copy.dart';
import '../../dashboard/presentation/line/line_geometry.dart';
import '../../dashboard/presentation/line/line_motion.dart';
import '../../dashboard/presentation/line/line_row.dart';
import '../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../expenses/presentation/quick_add/add_copy.dart';
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../outside_copy.dart';
import 'outside_launch.dart';
import 'outside_window_copy.dart';
import 'outside_window_source.dart';

/// Where the card is in its life.
enum OutsideCardPhase {
  /// The save is running: "Adding Lunch ₹120…".
  adding,

  /// Recorded: Change and Undo, the countdown running.
  added,

  /// Undo or Change is taking it back.
  removing,

  /// Taken back: "Lunch ₹120 removed", then the card leaves.
  removed,

  /// Nothing to add to (no budget, not started, ended, another day).
  refused,

  /// The save failed: Try again.
  failed,
}

class OutsideCard extends StatefulWidget {
  /// A card launch; its [OutsideLaunch.request] is set.
  final OutsideLaunch launch;
  final OutsideWindowSource source;

  /// The card has left: the window closes.
  final VoidCallback onClosed;

  /// Change: the purchase was taken back and Quick add opens with it (in
  /// the budget's currency).
  final void Function(OutsideRequest request, String currency) onChange;

  /// Opens Monivo at a route (the start state when nothing could be added).
  final ValueChanged<String> onOpenApp;

  /// The card's first frame is drawn (native's placeholder can go).
  final VoidCallback? onShown;

  const OutsideCard({
    super.key,
    required this.launch,
    required this.source,
    required this.onClosed,
    required this.onChange,
    required this.onOpenApp,
    this.onShown,
  });

  /// The card's distance from the window's sides.
  static const double side = 16;

  /// How long "Lunch ₹120 removed" stays before the card leaves.
  static const Duration undoDwell = Duration(milliseconds: 1200);

  /// The scale the card grows from and shrinks back to.
  static const double fromScale = 0.86;

  /// The scrim behind the card: 32 % of the ink in light, 50 % black in
  /// dark (the design).
  static Color scrimColor(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0x80000000)
      : const Color(0x520E1530);

  @override
  State<OutsideCard> createState() => OutsideCardState();
}

@visibleForTesting
class OutsideCardState extends State<OutsideCard>
    with TickerProviderStateMixin {
  late final AnimationController _presence = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    reverseDuration: AppMotion.addSheetExit,
  );
  late final CurvedAnimation _shown = CurvedAnimation(
    parent: _presence,
    curve: AppMotion.lineOut,
    reverseCurve: AppMotion.lineIn,
  );

  /// 1 → 0 over the Undo time; runs under reduced motion too.
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: widget.launch.undoTime,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onCountdown);

  OutsideCardPhase _phase = OutsideCardPhase.adding;
  OutsideCardPhase get phase => _phase;

  OutsideCardStart? _start;
  SafeToSpendEntity? _after;
  List<LineExpense> _pieces = const [];
  String? _savedId;
  OutsideTabTotal? _tab;
  String? _reason;
  bool _leaving = false;
  bool _held = false;
  bool _reduced = false;

  OutsideRequest get _request => widget.launch.request!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown?.call();
    });
    unawaited(_run());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.isReduced(context);
    if (reduced != _reduced || _presence.value == 0) {
      _reduced = reduced;
      _presence.duration = reduced ? AppMotion.micro : AppMotion.standard;
      _presence.reverseDuration = reduced
          ? AppMotion.micro
          : AppMotion.addSheetExit;
    }
    if (_presence.status == AnimationStatus.dismissed && !_leaving) {
      _presence.forward();
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    _presence.dispose();
    _countdown.dispose();
    super.dispose();
  }

  // ── The save ─────────────────────────────────────────────────────────

  Future<void> _run() async {
    final start = await widget.source.start();
    if (!mounted) return;
    setState(() {
      _start = start;
      _pieces = start.pieces;
    });
    final today = start.today;
    if (start.state != OutsideState.ready || today == null) {
      return _refuse(start.state);
    }
    await _record(today);
  }

  Future<void> _record(SafeToSpendEntity before) async {
    final r = _request;
    final outcome = await widget.source.record(r);
    if (!mounted) return;
    switch (outcome.status) {
      case OutsideStatus.saved || OutsideStatus.alreadySaved:
        final id = outcome.expenseId ?? r.key;
        final results = await Future.wait<Object?>([
          widget.source.figures(before.budgetId),
          if (r.tabId != null) widget.source.tab(r.tabId!),
        ]);
        if (!mounted) return;
        final after = results[0] as SafeToSpendEntity?;
        final shown = after ?? before;
        final crossed = shown.overToday > 0 && before.overToday <= 0;
        unawaited(crossed ? AppHaptics.threshold() : AppHaptics.confirm());
        setState(() {
          _phase = OutsideCardPhase.added;
          _savedId = id;
          _after = after;
          _tab = results.length > 1 ? results[1] as OutsideTabTotal? : null;
          _pieces = [
            ..._start!.pieces,
            (id: id, title: r.note ?? r.title, amount: r.amount),
          ];
        });
        _startCountdown();
      case OutsideStatus.staleDay:
        _refuse(null, reason: OutsideWindowCopy.staleDay);
      case OutsideStatus.noBudget:
        _refuse(OutsideState.noBudget);
      case OutsideStatus.notRunning:
        _refuse(OutsideState.ended);
      case OutsideStatus.failed || OutsideStatus.undone:
        AppHaptics.reject();
        setState(() => _phase = OutsideCardPhase.failed);
    }
  }

  void _refuse(OutsideState? state, {String? reason}) {
    final s = _start;
    final why =
        reason ??
        switch (state) {
          OutsideState.ended
              when s?.budgetName != null && s?.budgetEnd != null =>
            OutsideWindowCopy.ended(s!.budgetName!, s.budgetEnd!),
          OutsideState.notStarted
              when s?.budgetName != null && s?.budgetStart != null =>
            OutsideWindowCopy.notStarted(s!.budgetName!, s.budgetStart!),
          OutsideState.error => OutsideCopy.failed,
          _ => OutsideWindowCopy.noBudget,
        };
    setState(() {
      _phase = OutsideCardPhase.refused;
      _reason = why;
    });
  }

  Future<void> _retry() async {
    final before = _start?.today;
    if (before == null) return;
    setState(() => _phase = OutsideCardPhase.adding);
    await _record(before);
  }

  // ── Undo and Change ──────────────────────────────────────────────────

  Future<bool> _takeBack() async {
    final id = _savedId;
    if (id == null) return false;
    _countdown.stop();
    setState(() => _phase = OutsideCardPhase.removing);
    final outcome = await widget.source.undo(
      OutsideUndo(source: _request.source, expenseId: id),
    );
    if (!mounted) return false;
    if (outcome.status == OutsideStatus.undone) return true;
    AppHaptics.reject();
    setState(() {
      _phase = OutsideCardPhase.added;
      _reason = OutsideWindowCopy.undoFailed;
    });
    _startCountdown();
    return false;
  }

  Future<void> undo() async {
    if (_phase != OutsideCardPhase.added) return;
    if (!await _takeBack()) return;
    setState(() {
      _phase = OutsideCardPhase.removed;
      _pieces = _start!.pieces;
      _after = null;
    });
    await Future<void>.delayed(OutsideCard.undoDwell);
    if (mounted) _leave();
  }

  Future<void> change() async {
    if (_phase != OutsideCardPhase.added) return;
    if (!await _takeBack()) return;
    final currency = _currency;
    _leave(then: () => widget.onChange(_request, currency));
  }

  // ── Countdown and leaving ────────────────────────────────────────────

  void _startCountdown() {
    _countdown.value = 1;
    // TalkBack: the card stays until it is answered or closed, as the
    // app's own Undo notice does.
    if (MediaQuery.accessibleNavigationOf(context)) return;
    if (!_held) _countdown.reverse(from: _countdown.value);
  }

  void _onCountdown(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        _phase == OutsideCardPhase.added) {
      _leave();
    }
  }

  void _hold(bool held) {
    _held = held;
    if (_phase != OutsideCardPhase.added) return;
    if (held) {
      _countdown.stop();
    } else if (!MediaQuery.accessibleNavigationOf(context) &&
        _countdown.value > 0) {
      _countdown.reverse(from: _countdown.value);
    }
  }

  /// Back, the scrim, the countdown's end: the card shrinks back to where
  /// it came from. What was recorded stays.
  void _leave({VoidCallback? then}) {
    if (_leaving) return;
    _leaving = true;
    _countdown.stop();
    _presence.reverse().whenCompleteOrCancel(() {
      if (!mounted) return;
      (then ?? widget.onClosed)();
    });
  }

  /// Back or a tap outside.
  void dismiss() => _leave();

  // ── Drawing ──────────────────────────────────────────────────────────

  String get _currency => _start?.today?.currency ?? _after?.currency ?? 'INR';

  String get _title {
    final r = _request;
    final name = r.note ?? r.title;
    return switch (_phase) {
      OutsideCardPhase.adding => OutsideWindowCopy.adding(
        name,
        r.amount,
        _currency,
      ),
      OutsideCardPhase.added || OutsideCardPhase.removing => OutsideCopy.added(
        title: name,
        value: r.amount,
        currency: _currency,
        tab: _tab?.name,
      ),
      OutsideCardPhase.removed => OutsideCopy.removed(
        title: name,
        value: r.amount,
        currency: _currency,
      ),
      OutsideCardPhase.refused => OutsideWindowCopy.notAdded(
        name,
        r.amount,
        _currency,
      ),
      OutsideCardPhase.failed => OutsideCopy.failedFor(name),
    };
  }

  /// "To December" when another budget also runs; the tab's new total.
  List<String> get _sub {
    final today = _start?.today;
    final recorded =
        _phase == OutsideCardPhase.added || _phase == OutsideCardPhase.removing;
    return [
      if (recorded && (_start?.severalRunning ?? false) && today != null)
        OutsideCopy.toBudget(today.budgetName),
      if (recorded && _tab != null)
        OutsideWindowCopy.tabNow(_tab!.name, _tab!.owed, _tab!.currency),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) dismiss();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final top = math.max(media.padding.top + 24, size.height * 0.25);
          final origin =
              widget.launch.origin?.center ??
              Offset(size.width / 2, size.height);
          // The point the card grows from, in the card's own coordinates.
          final pivot = origin - Offset(OutsideCard.side, top);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const Key('outsideCardScrim'),
                  behavior: HitTestBehavior.opaque,
                  onTap: dismiss,
                  child: FadeTransition(
                    opacity: _shown,
                    child: ColoredBox(
                      color: OutsideCard.scrimColor(theme.brightness),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: OutsideCard.side,
                right: OutsideCard.side,
                top: top,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.max(
                      0,
                      size.height - top - media.padding.bottom - 16,
                    ),
                  ),
                  child: FadeTransition(
                    opacity: _shown,
                    child: AnimatedBuilder(
                      animation: _shown,
                      builder: (context, child) {
                        final scale = _reduced
                            ? 1.0
                            : OutsideCard.fromScale +
                                  (1 - OutsideCard.fromScale) * _shown.value;
                        return Transform(
                          transform: Matrix4.diagonal3Values(scale, scale, 1),
                          origin: pivot,
                          child: child,
                        );
                      },
                      child: RepaintBoundary(child: _card(context)),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final surface = theme.colorScheme.surface;
    final title = _title;
    final recorded =
        _phase == OutsideCardPhase.added || _phase == OutsideCardPhase.removing;
    final before = _start?.today;
    final shape = switch (_phase) {
      OutsideCardPhase.refused || OutsideCardPhase.failed => null,
      _ when _request.tabId != null => MoneyShapeKind.tab,
      _ => MoneyShapeKind.spent,
    };
    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      color: ink,
      fontSize: 17,
      fontWeight: FontWeight.w700,
      height: 1.3,
    );
    final small = theme.textTheme.bodySmall!.copyWith(
      color: muted,
      fontSize: 13,
    );
    final sub = _sub;

    return Listener(
      onPointerDown: (_) => _hold(true),
      onPointerUp: (_) => _hold(false),
      onPointerCancel: (_) => _hold(false),
      child: Semantics(
        key: const Key('outsideCard'),
        container: true,
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: OutsideWindowCopy.cardLabel,
        child: Material(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: theme.brightness == Brightness.dark
                ? BorderSide(color: line.hair)
                : BorderSide.none,
          ),
          shadowColor: Colors.black,
          clipBehavior: Clip.antiAlias,
          child: Theme(
            // The line's cuts are drawn in the ground colour: the card's.
            data: theme.copyWith(scaffoldBackgroundColor: surface),
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (shape != null)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  top: 5,
                                  end: 10,
                                ),
                                child: MoneyShape(kind: shape, size: 12),
                              ),
                            Expanded(
                              child: FadeSwap(
                                swapKey: title,
                                child: Text(
                                  title,
                                  key: const Key('outsideCardTitle'),
                                  semanticsLabel: CurrencyFormatter.forSpeech(
                                    title,
                                  ),
                                  style: titleStyle,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (sub.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            sub.join(' · '),
                            key: const Key('outsideCardSub'),
                            semanticsLabel: CurrencyFormatter.forSpeech(
                              sub.join('. '),
                            ),
                            style: small,
                          ),
                        ),
                      if (_phase == OutsideCardPhase.refused) ...[
                        const SizedBox(height: 8),
                        Text(
                          _reason ?? '',
                          key: const Key('outsideCardReason'),
                          style: theme.textTheme.bodyMedium!.copyWith(
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: LineOutlineButton(
                            key: const Key('outsideCardOpenApp'),
                            label: OutsideWindowCopy.openMonivo,
                            onPressed: () => _leave(
                              then: () => widget.onOpenApp('/app/home'),
                            ),
                          ),
                        ),
                      ] else if (before != null) ...[
                        const SizedBox(height: 14),
                        _CardLine(
                          before: before,
                          after: _after ?? before,
                          pieces: _pieces,
                          showWas: recorded,
                          reduced: _reduced,
                        ),
                        if (recorded && _reason != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_reason!, style: small),
                          ),
                        _actions(recorded),
                      ] else if (_phase == OutsideCardPhase.failed)
                        _actions(false),
                    ],
                  ),
                ),
                if (recorded)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 4,
                    height: 3,
                    child: ExcludeSemantics(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _countdown,
                          builder: (context, child) => Transform.scale(
                            scaleX: _countdown.value,
                            alignment: AlignmentDirectional.centerStart,
                            child: child,
                          ),
                          child: DecoratedBox(
                            key: const Key('outsideCardCountdown'),
                            decoration: BoxDecoration(
                              color: line.brand,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actions(bool recorded) {
    if (_phase == OutsideCardPhase.failed) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: LineOutlineButton(
            key: const Key('outsideCardRetry'),
            label: OutsideWindowCopy.tryAgain,
            onPressed: _retry,
          ),
        ),
      );
    }
    final active = _phase == OutsideCardPhase.added;
    // Present from the first frame so nothing moves when they arrive; they
    // fade in (160 ms) once the save is in.
    return AnimatedOpacity(
      opacity: recorded ? 1 : 0,
      duration: _reduced ? Duration.zero : AppMotion.crossFade,
      curve: AppMotion.lineOut,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeSemantics(
          excluding: !recorded,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 20,
              runSpacing: 4,
              children: [
                LineOutlineButton(
                  key: const Key('outsideCardChange'),
                  label: OutsideWindowCopy.change,
                  onPressed: active ? change : null,
                ),
                LineTextLink(
                  key: const Key('outsideCardUndo'),
                  label: OutsideCopy.undo,
                  onTap: active ? undo : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Today's line and its words on the card: Home's map with today's pieces
/// (the new one once recorded), and "₹448.18 left today, was ₹568.18" or
/// "₹51.82 over today, was ₹568.18" with how the overspend is shared.
class _CardLine extends StatefulWidget {
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;
  final List<LineExpense> pieces;
  final bool showWas;
  final bool reduced;

  const _CardLine({
    required this.before,
    required this.after,
    required this.pieces,
    required this.showWas,
    required this.reduced,
  });

  @override
  State<_CardLine> createState() => _CardLineState();
}

class _CardLineState extends State<_CardLine> with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: LineMotion.move,
    value: 1,
  );
  late final AnimationController _close = AnimationController(vsync: this);
  late final LinePlayback _playback = LinePlayback(move: _move, close: _close);
  LineGeometry? _g;

  @override
  void dispose() {
    _move.dispose();
    _close.dispose();
    super.dispose();
  }

  LineGeometry _geometry(double width) => LineGeometry.map(
    rowWidth: width,
    safe: widget.before.dailySafeToSpend,
    spentInOrder: [for (final p in widget.pieces) (p.id, p.amount)],
    daysAfterToday: 0,
    today: widget.before.today,
  );

  /// Moves the marks from where they are drawn to [to] (FLIP, 200 ms; the
  /// overrun swells once as it arrives).
  void _moveTo(LineGeometry to) {
    final from = _g;
    _g = to;
    if (from == null ||
        from == to ||
        widget.reduced ||
        from.rowWidth != to.rowWidth) {
      _playback.transition = null;
      _move.value = 1;
      return;
    }
    final marks = _playback.running
        ? _playback.transition!.marksAt(_playback.ms)
        : LineMotion.marksOf(from);
    final t = LineTransition.between(
      marks,
      to,
      overrun: OverrunMotion.crossing,
    );
    _playback.transition = t;
    _move.duration = t.length;
    _move.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final before = widget.before;
    final after = widget.after;
    final code = after.currency;
    final over = after.overToday > 0;

    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 15,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: ink,
    );
    final figure = AppTypography.figureAt(
      type.bracketFigure,
      size: 22,
    ).copyWith(color: over ? line.over : ink, letterSpacing: -0.4);
    final small = words.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: muted,
    );
    final was = widget.showWas ? AddCopy.was(before) : null;
    final note = over ? OutsideWindowCopy.overNote(after) : null;
    final spoken = AddCopy.spokenWords(before, after, hasDraft: widget.showWas);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final g = _geometry(constraints.maxWidth);
            if (g != _g) _moveTo(g);
            return LineRow.preview(
              key: const Key('outsideCardLine'),
              geometry: g,
              copy: LineCopy.preview(
                after,
                g,
                currencyCode: code,
                expenses: widget.pieces,
              ),
              playback: _playback,
            );
          },
        ),
        const SizedBox(height: 6),
        Semantics(
          key: const Key('outsideCardWords'),
          container: true,
          label: spoken,
          excludeSemantics: true,
          child: FadeSwap(
            // Left and over are different words: they cross-fade; within
            // one the figure rolls.
            swapKey: over,
            alignment: AlignmentDirectional.topEnd,
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (over)
                      const Padding(
                        padding: EdgeInsetsDirectional.only(end: 6),
                        child: MoneyShape(kind: MoneyShapeKind.over),
                      ),
                    RollingText(AddCopy.figure(after), style: figure),
                  ],
                ),
                Text(AddCopy.words(after), style: words),
                if (was != null) Text(was, style: small),
              ],
            ),
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              note,
              key: const Key('outsideCardOverNote'),
              semanticsLabel: CurrencyFormatter.forSpeech(note),
              style: small.copyWith(color: ink, fontWeight: FontWeight.w400),
            ),
          ),
      ],
    );
  }
}
