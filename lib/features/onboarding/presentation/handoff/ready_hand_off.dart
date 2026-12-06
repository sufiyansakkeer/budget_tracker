import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/navigation/animated_bottom_navigation.dart';
import '../../../../core/navigation/app_nav_destinations.dart';
import '../../../../core/navigation/nav_add_button.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/presentation/widgets/money_map.dart';
import '../../../dashboard/domain/entities/budget_daily_limit_entity.dart';
import '../../../dashboard/domain/entities/spending_target_status.dart';
import '../../../budget/domain/entities/budget_status.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../dashboard/presentation/line/line_stop.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../dashboard/presentation/line/today_block.dart';
import '../../../dashboard/presentation/line/today_rows.dart';
import '../../../dashboard/presentation/pages/dashboard_screen.dart';
import '../../../dashboard/presentation/widgets/budget_chips.dart';
import '../../../dashboard/presentation/widgets/safe_to_spend_copy.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_state.dart';
import '../widgets/ready_step_widget.dart';

/// Ready → Home (the spec, `design-artifacts/onboarding/HANDOVER.md` §3).
///
/// Create inserts a layer into the root overlay that draws Home's first
/// day with Home's own widgets (the budget chip, the hero, Spent today,
/// Coming up, This budget and the dock), inert, at full height (the
/// keyboard's inset removed). Being in the root overlay it outlives Ready
/// and the route change behind it; it owns its controllers, so nothing
/// depends on Ready's State once Ready is disposed.
///
/// The timeline, from the tap (one controller, [_timeline]):
/// * the hero stays put: Home's hero is drawn where Ready's was and glides
///   up into Home's place (240 ms, [AppMotion.lineInOut]);
/// * Ready leaves underneath (its own moves), through the layer, which
///   stays clear until they are done or the next page could show;
/// * Home's parts settle in 24 ms apart: the status (y −6, from 94 ms),
///   Spent today (118), Coming up (142), This budget (166), each 200 ms
///   [AppMotion.lineOut] from 8 dp below; the dock rises 16 dp from
///   140 ms with its + hidden; the budget chip and its name seat together
///   (scale .96 → 1 about their start, from 110 ms);
/// * the CTA becomes the dock's +: its pill closes to a circle of the +'s
///   size where it is (a clip, 160 ms [AppMotion.lineIn]; the words go
///   over 90 ms, the plus glides to the centre over 100 ms from 60 ms),
///   then the circle, drawn as the + with its halo, rises onto the dock
///   (140 ms [AppMotion.lineOut], the halo fading in, linear). The real +
///   shows once it and the dock have landed.
///
/// It leaves when the timeline has ended, the budget is written, the shell
/// page has arrived and Home has drawn its loaded content
/// ([DashboardScreen.nextLoad]), with a 160 ms cross-fade (Home may show
/// more on day one than this draws). Then the result is said once. A
/// failed write fades it out over 160 ms and Ready restores itself.
///
/// Reduced motion: Home fades in over Ready (160 ms, linear) at once, then
/// the same end.
class ReadyHandOff {
  ReadyHandOff._();

  /// The layer's key.
  static const Key layerKey = Key('readyHandOffLayer');

  /// Where the last hand-off drew the hero first (Ready's hero), for tests.
  @visibleForTesting
  static Rect? debugHeroFrom;

  static Completer<void>? _settled;

  /// Completes when the last hand-off's timeline has played (at once when
  /// none is running). The parent opens Home's page only then, so building
  /// it never lands mid-animation; the layer covers it while it builds.
  static Future<void> get settled => _settled?.future ?? Future.value();

  /// Starts the hand-off from Ready's [context]: [heroFrom] and [ctaFrom]
  /// are Ready's hero and CTA in global coordinates, read in the Create
  /// tap. Call before the parent submits.
  static void start(
    BuildContext context, {
    required OnboardingBloc bloc,
    required ReadyFacts facts,
    required Rect heroFrom,
    required Rect ctaFrom,
  }) {
    debugHeroFrom = heroFrom;
    final settled = _settled = Completer<void>();
    final reduced = AppMotion.isReduced(context);
    // Listened to from the tap: a local write can finish before the
    // layer's first frame.
    final outcome = ValueNotifier<OnboardingStatus?>(null);
    final watch = bloc.stream.listen((state) {
      if (state.status == OnboardingStatus.success ||
          state.status == OnboardingStatus.failure) {
        outcome.value ??= state.status;
      }
    });
    final loaded = DashboardScreen.nextLoad();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _HandOffLayer(
        key: layerKey,
        outcome: outcome,
        homeLoaded: loaded,
        onSettled: () {
          if (!settled.isCompleted) settled.complete();
        },
        onClose: () {
          watch.cancel();
          outcome.dispose();
          if (!settled.isCompleted) settled.complete();
        },
        facts: facts,
        heroFrom: heroFrom,
        ctaFrom: ctaFrom,
        reduced: reduced,
        onRemove: () {
          entry.remove();
          entry.dispose();
        },
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(entry);
  }
}

/// The whole timeline (the This budget section ends last, 166 + 200 ms).
const int _timelineMs = 366;
const Duration _timeline = Duration(milliseconds: _timelineMs);

/// When each of Home's later sections starts to show (ms): Spent today,
/// the dock, Coming up, This budget. Each is built [_buildAhead] earlier.
const List<int> _buildAt = [118, 140, 142, 166];
const int _buildAhead = 48;

/// Ready's leaving moves are done by then (rows: 12 + 120 ms).
const int _readyGoneMs = 132;

/// The shell page's fade-through keeps the arriving page hidden for its
/// first 30 % (`AppPageTransitions`, 0.3 × [AppMotion.page]); the layer
/// must be opaque by then.
const Duration _shellHidden = Duration(milliseconds: 90);

/// Home's state switcher fades its loaded content in over
/// [AppMotion.medium] after the first loaded frame.
const Duration _homeFadeIn = AppMotion.medium;

/// If Home never says it has loaded, the layer leaves after this anyway.
const Duration _loadCap = Duration(seconds: 2);

/// The CTA morph's steps (ms): the shape closes, the words go, the plus
/// glides, then the circle rises; the real + shows once the dock is in.
const int _closeMs = 160;
const int _wordsMs = 90;
const int _plusFrom = 60;
const int _plusMs = 100;
const int _riseMs = 140;
const int _addShownMs = 340;

/// Mirrors Home's page padding (`dashboard_screen.dart` `_linePadding`).
const EdgeInsets _homePadding = EdgeInsets.fromLTRB(20, 2, 20, 32);

class _HandOffLayer extends StatefulWidget {
  /// The write's outcome: success or failure, once known.
  final ValueListenable<OnboardingStatus?> outcome;

  /// [DashboardScreen.nextLoad], asked for at the tap.
  final Future<void> homeLoaded;

  /// The timeline has played: the parent may open Home's page.
  final VoidCallback onSettled;

  /// Stops watching the write.
  final VoidCallback onClose;
  final ReadyFacts facts;
  final Rect heroFrom;
  final Rect ctaFrom;
  final bool reduced;
  final VoidCallback onRemove;

  const _HandOffLayer({
    super.key,
    required this.outcome,
    required this.homeLoaded,
    required this.onSettled,
    required this.onClose,
    required this.facts,
    required this.heroFrom,
    required this.ctaFrom,
    required this.reduced,
    required this.onRemove,
  });

  @override
  State<_HandOffLayer> createState() => _HandOffLayerState();
}

class _HandOffLayerState extends State<_HandOffLayer>
    with TickerProviderStateMixin {
  /// The timeline (motion) or Home's fade-in (reduced motion).
  late final AnimationController _main = AnimationController(
    vsync: this,
    duration: widget.reduced ? AppMotion.crossFade : _timeline,
  )..addStatusListener(_onMainStatus);

  /// The layer leaving: the end cross-fade, or the fade on a failure.
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
  )..addStatusListener(_onExitStatus);

  final GlobalKey _addKey = GlobalKey(debugLabel: 'hand-off add');
  final List<Timer> _timers = [];

  bool _timelineDone = false;
  bool _written = false;
  bool _shellStarted = false;

  /// How many of Home's sections are built: each is built a few frames
  /// before it starts to show ([_buildAt]), so the tap's frame stays light.
  int _built = 0;
  bool _shellArrived = false;
  bool _homeLoaded = false;
  bool _shellShowing = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    widget.outcome.addListener(_onOutcome);
    widget.homeLoaded.then((_) {
      if (mounted) _after(_respect(_homeFadeIn), () => _homeLoaded = true);
    });
    // Reduced motion fades Home in whole: nothing to stagger.
    if (widget.reduced) _built = _buildAt.length;
    _main.addListener(_buildDue);
    _main.forward();
    _buildDue();
    _onOutcome();
  }

  /// Builds the next section once its time has come, one a frame, so a
  /// slow frame never builds several at once.
  void _buildDue() {
    if (_built < _buildAt.length && _ms >= _buildAt[_built] - _buildAhead) {
      setState(() => _built++);
    }
  }

  /// [build]'s section once it is built; nothing before.
  Widget _section(int index, Widget Function() build) =>
      _built > index ? build() : const SizedBox.shrink();

  @override
  void dispose() {
    widget.outcome.removeListener(_onOutcome);
    widget.onClose();
    for (final t in _timers) {
      t.cancel();
    }
    _main.dispose();
    _exit.dispose();
    super.dispose();
  }

  Duration _respect(Duration d) => widget.reduced ? Duration.zero : d;

  /// Runs [then] after [delay], then checks whether the layer can leave.
  void _after(Duration delay, VoidCallback then) {
    _timers.add(
      Timer(delay, () {
        if (!mounted) return;
        setState(then);
        _maybeEnd();
      }),
    );
  }

  void _onOutcome() {
    if (!mounted || _failed) return;
    switch (widget.outcome.value) {
      case OnboardingStatus.success when !_written:
        _written = true;
        _startShell();
      case OnboardingStatus.failure:
        _failed = true;
        _main.stop();
        _exit.forward();
      default:
        break;
    }
  }

  void _onMainStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _timelineDone = true;
    widget.onSettled();
    _startShell();
    _maybeEnd();
  }

  /// Home's page is opened once the timeline has played and the budget is
  /// written ([ReadyHandOff.settled]); its arrival is timed from then.
  void _startShell() {
    if (_shellStarted || !_timelineDone || !_written) return;
    _shellStarted = true;
    _after(_respect(_shellHidden), () => _shellShowing = true);
    _after(_respect(AppMotion.page), () => _shellArrived = true);
    _after(_loadCap, () => _homeLoaded = true);
  }

  void _maybeEnd() {
    if (_failed || _exit.isAnimating || _exit.isCompleted) return;
    if (_timelineDone && _written && _shellArrived && _homeLoaded) {
      _exit.forward();
    }
  }

  void _onExitStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final said = _failed ? null : widget.facts.announcement;
    final direction = Directionality.of(context);
    widget.onRemove();
    // Home is the route underneath, already focused by its navigator;
    // the layer never took focus. Say the result once.
    if (said != null) SemanticsService.announce(said, direction);
  }

  /// Milliseconds into the timeline (its end under reduced motion).
  double get _ms =>
      widget.reduced ? _timelineMs.toDouble() : _main.value * _timelineMs;

  /// [curve] over [length] ms from [from] ms, at [ms].
  static double _p(double ms, int from, int length, Curve curve) =>
      curve.transform(((ms - from) / length).clamp(0.0, 1.0));

  /// [child] settling in from [dy] below over 200 ms from [from] ms.
  Widget _settle(int from, double dy, Widget child) => AnimatedBuilder(
    animation: _main,
    child: child,
    builder: (context, child) {
      final p = _p(
        _ms,
        from,
        AppMotion.standard.inMilliseconds,
        AppMotion.lineOut,
      );
      return Opacity(
        opacity: p,
        child: Transform.translate(
          offset: Offset(0, dy * (1 - p)),
          child: child,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final facts = widget.facts;
    final e = facts.entity!;
    final notStarted = facts.notStarted;
    final copy = TodayBlock.lineAt(e, const [], 320).$2;
    final stops = [
      if (e.endDate.dateOnly.isAfter(e.today.dateOnly))
        LineStop(day: e.endDate.dateOnly, kind: LineStopKind.end, title: ''),
    ];
    final statusLabel = notStarted
        ? SafeToSpendCopy.statusLabel(SafeToSpendStatus.notStarted)
        : copy.status;

    // The chip and its name seat together.
    final chip = AnimatedBuilder(
      animation: _main,
      child: BudgetChips(
        limits: [_limitFor(facts)],
        activeBudgetId: e.budgetId,
        onSelect: (_) {},
        onOpenActive: () {},
      ),
      builder: (context, child) {
        final p = _p(_ms, 110, 200, AppMotion.lineOut);
        return Opacity(
          opacity: p,
          child: Transform.scale(
            scale: 0.96 + 0.04 * p,
            alignment: AlignmentDirectional.centerStart.resolve(
              Directionality.of(context),
            ),
            child: child,
          ),
        );
      },
    );

    final status = statusLabel == null
        ? null
        : AnimatedBuilder(
            animation: _main,
            child: LineStatusChip(
              label: statusLabel,
              status: notStarted ? SafeToSpendStatus.notStarted : e.status,
            ),
            builder: (context, child) {
              final p = _p(_ms, 94, 200, AppMotion.lineOut);
              return Opacity(
                opacity: p,
                child: Transform.translate(
                  offset: Offset(0, -6 * (1 - p)),
                  child: child,
                ),
              );
            },
          );

    // Drawn where Ready's hero was, gliding into Home's place.
    final hero = _PaintShift(
      repaint: _main,
      shift: (box) {
        final p = _p(
          _ms,
          0,
          AppMotion.medium.inMilliseconds,
          AppMotion.lineInOut,
        );
        if (p >= 1) return Offset.zero;
        return (widget.heroFrom.topLeft - box.localToGlobal(Offset.zero)) *
            (1 - p);
      },
      child: ReadyHero(facts: facts, status: status),
    );

    final home = ListView(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: _homePadding,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                chip,
                const SizedBox(height: AppSpacing.sm),
                hero,
                _section(
                  0,
                  () => _settle(118, 8, SpentTodayHeading(entity: e)),
                ),
                _section(
                  2,
                  () => _settle(
                    142,
                    8,
                    ComingUpSection(
                      entity: e,
                      items: comingUpItems(e, stops),
                      onOpen: (_) {},
                    ),
                  ),
                ),
                _section(
                  3,
                  () => _settle(
                    166,
                    8,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HomeSectionHeading(
                          title: HomeCopy.thisBudgetTitle,
                          aside: HomeCopy.daysLeft(e),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        MoneyMap(
                          safeToSpend: e,
                          heading: false,
                          onShowWorking: () {},
                        ),
                        TheSum(entity: e, onWorking: () {}),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final dock = _section(
      1,
      () => _settle(
        140,
        16,
        AnimatedBottomNavigation(
          destinations: appNavDestinations,
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          center: KeyedSubtree(
            key: _addKey,
            child: AnimatedBuilder(
              animation: _main,
              child: NavAddButton(
                key: const Key('readyHandOffAdd'),
                onPressed: () {},
              ),
              builder: (context, child) =>
                  Opacity(opacity: _ms >= _addShownMs ? 1 : 0, child: child),
            ),
          ),
        ),
      ),
    );

    final body = Stack(
      children: [
        // Clear while Ready leaves underneath; opaque before anything
        // else could show there.
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _main,
            builder: (context, _) {
              final opaque =
                  widget.reduced || _shellShowing || _ms >= _readyGoneMs;
              return ColoredBox(
                color: opaque
                    ? theme.scaffoldBackgroundColor
                    : Colors.transparent,
              );
            },
          ),
        ),
        Positioned.fill(
          child: Column(
            children: [
              Expanded(child: SafeArea(bottom: false, child: home)),
              dock,
            ],
          ),
        ),
        if (!widget.reduced)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _main,
              builder: (context, _) => _ctaFlight(_ms, theme, line),
            ),
          ),
      ],
    );

    return MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: IgnorePointer(
        child: ExcludeFocus(
          child: ExcludeSemantics(
            child: AnimatedBuilder(
              animation: Listenable.merge([_main, _exit]),
              child: Material(type: MaterialType.transparency, child: body),
              builder: (context, child) {
                final arrive = widget.reduced ? _main.value : 1.0;
                return Opacity(
                  opacity: (arrive * (1 - _exit.value)).clamp(0.0, 1.0),
                  child: child,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// The CTA on its way to the dock's +, at [ms].
  Widget _ctaFlight(double ms, ThemeData theme, LineTokens line) {
    if (ms >= _addShownMs) return const SizedBox.shrink();
    final cta = widget.ctaFrom;
    final circle = Rect.fromCenter(
      center: cta.center,
      width: NavAddButton.size,
      height: NavAddButton.size,
    );
    if (ms < _closeMs) {
      final box = cta.expandToInclude(circle);
      final p = _p(ms, 0, _closeMs, AppMotion.lineIn);
      final clip = RRect.lerp(
        RRect.fromRectAndRadius(
          cta.shift(-box.topLeft),
          Radius.circular(cta.height / 2),
        ),
        RRect.fromRectAndRadius(
          circle.shift(-box.topLeft),
          const Radius.circular(NavAddButton.size / 2),
        ),
        p,
      )!;
      final words = 1 - _p(ms, 0, _wordsMs, AppMotion.lineIn);
      final glide = _p(ms, _plusFrom, _plusMs, AppMotion.lineInOut);
      final label =
          theme.filledButtonTheme.style?.textStyle?.resolve(const {}) ??
          theme.textTheme.labelLarge;
      return Stack(
        children: [
          Positioned.fromRect(
            rect: box,
            child: ClipRRect(
              clipper: _RRectClip(clip),
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: line.action)),
                  Positioned.fromRect(
                    rect: cta.shift(-box.topLeft),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _PaintShift(
                            shift: (b) =>
                                (cta.center -
                                    b.localToGlobal(
                                      b.size.center(Offset.zero),
                                    )) *
                                glide,
                            child: Transform.scale(
                              // The CTA's 20 dp plus grows to the +'s 28.
                              scale: 1 + (28 / AppSizes.iconMd - 1) * glide,
                              child: Icon(
                                Icons.add_rounded,
                                size: AppSizes.iconMd,
                                color: line.onBrand,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Opacity(
                              opacity: words,
                              child: Text(
                                'Create budget',
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                softWrap: false,
                                style: label?.copyWith(color: line.onBrand),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    final rise = _p(ms, _closeMs, _riseMs, AppMotion.lineOut);
    final halo = _p(ms, _closeMs, _riseMs, Curves.linear);
    final dark = theme.brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fromRect(
          rect: circle,
          child: _PaintShift(
            shift: (b) {
              final slot = _addKey.currentContext?.findRenderObject();
              if (slot is! RenderBox || !slot.hasSize) return Offset.zero;
              final target = slot.localToGlobal(slot.size.center(Offset.zero));
              return (target - b.localToGlobal(b.size.center(Offset.zero))) *
                  rise;
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: line.action,
                boxShadow: [
                  if (!dark)
                    BoxShadow(
                      color: line.scrim.withValues(alpha: line.scrim.a * halo),
                      offset: const Offset(0, 6),
                      blurRadius: 14,
                      spreadRadius: -6,
                    ),
                  BoxShadow(
                    color: line.navBg.withValues(alpha: line.navBg.a * halo),
                    spreadRadius: NavAddButton.ring,
                  ),
                ],
              ),
              child: Icon(Icons.add_rounded, size: 28, color: line.onBrand),
            ),
          ),
        ),
      ],
    );
  }
}

/// Home's chip for the new budget (only its name, amount and currency are
/// drawn for the active chip).
BudgetDailyLimitEntity _limitFor(ReadyFacts facts) {
  final e = facts.entity!;
  return BudgetDailyLimitEntity(
    budgetId: e.budgetId,
    budgetName: facts.state.budgetName,
    dailyLimit: e.dailySafeToSpend,
    spentToday: 0,
    remainingToday: e.remainingToday,
    exceededToday: 0,
    progress: 0,
    isOverLimit: false,
    status: SpendingTargetStatus.onTrack,
    budgetStatus: BudgetStatus.underBudget,
    budgetUtilization: 0,
    monthlyAmount: e.budgetAmount,
    totalSpent: 0,
    remainingBudget: e.budgetAmount,
    remainingDays: e.remainingDays,
    weeklyTarget: 0,
    weeklySpent: 0,
    weeklyRemaining: 0,
    weeklyExceeded: 0,
    weeklyProgress: 0,
    weeklyStatus: SpendingTargetStatus.onTrack,
    currency: e.currency,
    startDate: e.startDate,
    endDate: e.endDate,
    safeToSpend: e,
  );
}

class _RRectClip extends CustomClipper<RRect> {
  final RRect rrect;

  const _RRectClip(this.rrect);

  @override
  RRect getClip(Size size) => rrect;

  @override
  bool shouldReclip(_RRectClip old) => old.rrect != rrect;
}

/// Paints [child] moved by [shift], worked out at paint time from the
/// child's own box (so it can aim at global positions on the first
/// frame, before anything could be measured). Paint only: layout, hit
/// testing and semantics keep the child's own place.
class _PaintShift extends SingleChildRenderObjectWidget {
  final Offset Function(RenderBox box) shift;
  final Listenable? repaint;

  const _PaintShift({required this.shift, this.repaint, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPaintShift(shift, repaint);

  @override
  void updateRenderObject(BuildContext context, _RenderPaintShift r) {
    r
      ..shift = shift
      ..repaint = repaint;
  }
}

class _RenderPaintShift extends RenderProxyBox {
  _RenderPaintShift(this._shift, this._repaint);

  Offset Function(RenderBox box) _shift;
  set shift(Offset Function(RenderBox box) value) {
    _shift = value;
    markNeedsPaint();
  }

  Listenable? _repaint;
  set repaint(Listenable? value) {
    if (identical(value, _repaint)) return;
    if (attached) _repaint?.removeListener(markNeedsPaint);
    _repaint = value;
    if (attached) _repaint?.addListener(markNeedsPaint);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final d = _shift(this);
    super.paint(context, offset + Offset(d.dx, d.dy));
  }
}
