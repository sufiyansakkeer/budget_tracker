import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/splash/splash_host.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../dashboard/presentation/line/line_geometry.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../../../dashboard/presentation/line/line_row_layout.dart';
import '../bloc/onboarding_bloc.dart';
import 'day_bar_preview.dart';
import 'welcome_sample.dart';
import 'welcome_share_painter.dart';
import '../../../../l10n/l10n.dart';
import 'end_ruler.dart';

/// The share's wait before it moves on arrival (no token).
const Duration _shareDelay = Duration(milliseconds: 120);

/// The share's move from the wheel into the bar (no token).
const Duration _shareMove = Duration(milliseconds: 280);

/// The pause on replay between the share's return and its move (no token).
const Duration _replayPause = Duration(milliseconds: 80);

/// The shortest move of the share (no token).
const Duration _shortestMove = Duration(milliseconds: 80);

/// Reduced motion: the bar's fade waits this long (no token).
const Duration _reducedBarDelay = Duration(milliseconds: 200);

/// How far the settling parts rise.
const double _rise = 6;

/// A settling part's fade ([AppMotion.crossFade]) and the bracket's wipe
/// ([AppMotion.standard]), in ms.
final double _fadeMs = AppMotion.crossFade.inMilliseconds.toDouble();
final double _wipeMs = AppMotion.standard.inMilliseconds.toDouble();

/// The headline and description, then the private line and the foot,
/// settle from these times after the arrival starts (ms).
const double _headAt = 80;
const double _footAt = 104;
final double _introMs = _footAt + _fadeMs;

/// The bar's details, the sum and Play again come in from these times
/// after the share lands (ms): ring and bracket at 0, the stop at 24, the
/// words at 48; on arrival the sum at 20 and Play again at 60, on replay
/// both at 0 (the spec §2.1).
const double _detailsMs = 220;

/// The head's words.
String get _headline => L10n.current.onboardingWelcomeHeadline;
String get _description => L10n.current.onboardingWelcomeDescription;
String get _private => L10n.current.onboardingWelcomePrivate;

/// Welcome, step 0 (the spec, `design-artifacts/onboarding/HANDOVER.md`
/// §2.1, with nits N1–N4 of §5): the headline, a sample budget drawn as
/// the icon's wheel whose share for today unrolls into Home's day bar, the
/// private line, then "Set up my budget" and "Restore from backup" pinned
/// at the foot. The content scrolls (at large text its last 24 px fade
/// out under the foot).
///
/// **Contract with `OnboardingScreen`** (fixed; ask the lead before adding
/// a parameter):
/// * [onContinue]: call it from "Set up my budget"; the parent moves to
///   Amount. [onRestore] (null hides the link) runs the restore flow;
///   while [isRestoring] both actions rest and the link reads "Restoring…".
/// * [playArrival]: true the first time Welcome shows; false when it is
///   reached with Back (show the picture at rest, no arrival motion). It
///   does not account for reduced motion: checked here.
/// * [focusNode]: on the headline (a `Focus` around the heading
///   `Semantics(header: true)`). Never autofocused here.
/// * The parent gives Welcome the whole safe area (no chrome above it),
///   with no horizontal padding: the content pads itself (20).
/// * The arrival starts once the launch animation has left
///   ([SplashHost.finished]; at once when there is none).
///
/// **The picture's motion**: the share's place `q` (0 in the wheel, 2 in
/// the bar) is one controller, so a replay starts from wherever it is. On
/// arrival the share moves at 120 ms for 280 ms, and the bar's details,
/// the sum and Play again settle once it lands. Play again (or a tap on
/// the wheel) fades the details, the sum and itself out (120 ms), brings
/// the share back to the wheel, pauses 80 ms and plays the move again.
/// Under reduced motion everything is in place and only the bar fades in.
class WelcomeStepWidget extends StatefulWidget {
  final VoidCallback onContinue;

  /// Restores a backup instead of making a first budget (a new phone or a
  /// reinstall). Hidden when null.
  final VoidCallback? onRestore;

  /// A restore is running: both actions rest until it ends.
  final bool isRestoring;

  /// Play the picture's arrival; false when reached with Back.
  final bool playArrival;

  /// Attach to the headline; the parent focuses it once a move settles.
  final FocusNode? focusNode;

  const WelcomeStepWidget({
    super.key,
    required this.onContinue,
    this.onRestore,
    this.isRestoring = false,
    this.playArrival = true,
    this.focusNode,
  });

  @override
  State<WelcomeStepWidget> createState() => _WelcomeStepWidgetState();
}

class _WelcomeStepWidgetState extends State<WelcomeStepWidget>
    with TickerProviderStateMixin {
  /// Where the share is: 0 in the wheel, 2 in the bar.
  late final AnimationController _q;

  /// The head and foot settling on arrival, over [_introMs] (linear time).
  late final AnimationController _intro;

  /// The details, the sum and Play again settling, over [_detailsMs].
  late final AnimationController _details;

  /// On replay, the details, the sum and Play again leaving (0 shown).
  late final AnimationController _out;

  /// Reduced motion: the whole bar's fade.
  late final AnimationController _barFade;

  late final Animation<double> _headIn;
  late final Animation<double> _footIn;

  /// The arrival's offsets for the sum and Play again (else the replay's).
  bool _arrivalOffsets = true;

  /// Bumped by every arrival, replay and settle, so a stale one stops.
  int _run = 0;
  bool _started = false;

  final GlobalKey _stageKey = GlobalKey();
  final GlobalKey _slotKey = GlobalKey();
  final GlobalKey _barKey = GlobalKey();

  /// Keeps the scroll position when the foot's fade comes and goes.
  final GlobalKey _scrollKey = GlobalKey();

  /// Whether the content runs on under the foot (then it fades out).
  final ValueNotifier<bool> _more = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _q = AnimationController(
      vsync: this,
      lowerBound: 0,
      upperBound: 2,
      value: 2,
    );
    _intro = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _introMs.round()),
      value: 1,
    );
    _details = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _detailsMs.round()),
      value: 1,
    );
    _out = AnimationController(vsync: this, duration: AppMotion.micro);
    // Its own reduced-motion fade: kept at full length when the platform
    // shortens animations.
    _barFade = AnimationController(
      vsync: this,
      value: 1,
      animationBehavior: AnimationBehavior.preserve,
    );
    _headIn = CurvedAnimation(
      parent: _intro,
      curve: Interval(
        _headAt / _introMs,
        (_headAt + _fadeMs) / _introMs,
        curve: AppMotion.lineOut,
      ),
    );
    _footIn = CurvedAnimation(
      parent: _intro,
      curve: Interval(_footAt / _introMs, 1, curve: AppMotion.lineOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.playArrival) return; // at rest
    final reduced = AppMotion.isReduced(context);
    if (reduced) {
      _barFade.value = 0;
    } else {
      _q.value = 0;
      _intro.value = 0;
      _details.value = 0;
    }
    final run = _run;
    SplashHost.finished.then((_) {
      if (!mounted || run != _run) return;
      if (reduced) {
        _fadeBar(delay: _reducedBarDelay);
      } else {
        _arrive();
      }
    });
  }

  @override
  void dispose() {
    _q.dispose();
    _intro.dispose();
    _details.dispose();
    _out.dispose();
    _barFade.dispose();
    _more.dispose();
    super.dispose();
  }

  /// Reduced motion: the whole bar fades in, linear, after [delay].
  void _fadeBar({Duration delay = Duration.zero}) {
    final total = delay + AppMotion.crossFade;
    _barFade
      ..value = 0
      ..animateTo(
        1,
        duration: total,
        curve: Interval(delay.inMicroseconds / total.inMicroseconds, 1),
      );
  }

  Future<void> _arrive() async {
    final run = ++_run;
    _arrivalOffsets = true;
    _intro.forward(from: 0);
    _details.value = 0;
    _out.value = 0;
    _q.value = 0;
    final total = _shareDelay + _shareMove;
    await _moveShare(
      run,
      2,
      total,
      Interval(
        _shareDelay.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppMotion.lineInOut,
      ),
    );
  }

  /// Play again, or a tap on the wheel. A tap mid-replay starts again from
  /// wherever the share is.
  Future<void> _replay() async {
    final run = ++_run;
    if (AppMotion.isReduced(context)) {
      _fadeBar();
      return;
    }
    // From where they are now, the details, the sum and Play again leave.
    _details.stop();
    _intro.value = 1;
    _out.forward();
    final from = _q.value;
    if (from > 0) {
      final back = _moveTime(from);
      final ok = await _moveShare(run, 0, back, AppMotion.lineOut, land: false);
      if (!ok) return;
    }
    final total = _replayPause + _shareMove;
    _arrivalOffsets = false;
    await _moveShare(
      run,
      2,
      total,
      Interval(
        _replayPause.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppMotion.lineInOut,
      ),
    );
  }

  /// 100 ms per unit of travel and 180 per unit of unroll between [from]
  /// and the wheel, never under [_shortestMove].
  static Duration _moveTime(double from) {
    final travel = math.min(1.0, from);
    final unroll = math.max(0.0, from - 1);
    final ms = math.max(
      _shortestMove.inMilliseconds.toDouble(),
      100 * travel + 180 * unroll,
    );
    return Duration(microseconds: (ms * 1000).round());
  }

  /// Moves the share to [target]; once it lands in the bar the details
  /// come in. False when another run took over.
  Future<bool> _moveShare(
    int run,
    double target,
    Duration duration,
    Curve curve, {
    bool land = true,
  }) async {
    try {
      await _q.animateTo(target, duration: duration, curve: curve).orCancel;
    } on TickerCanceled {
      return false;
    }
    if (!mounted || run != _run) return false;
    if (land) {
      _out.value = 0;
      _details.forward(from: 0);
    }
    return true;
  }

  /// Leaving: anything still moving goes to its rest at once.
  void _settle() {
    _run++;
    _q.value = 2;
    _intro.value = 1;
    _details.value = 1;
    _out.value = 0;
    _barFade.value = 1;
  }

  /// How far a detail that starts [atMs] after the share lands and lasts
  /// [ms] has come, faded by a replay's leaving.
  double _detail(double atMs, {double? ms}) {
    final t = ((_details.value * _detailsMs - atMs) / (ms ?? _fadeMs)).clamp(
      0.0,
      1.0,
    );
    return AppMotion.lineOut.transform(t) * _shown;
  }

  double get _shown => 1 - AppMotion.lineIn.transform(_out.value);

  /// Where the slot and the platform are, in the picture's coordinates.
  WelcomeShareLayout? _layout() {
    final stage = _stageKey.currentContext?.findRenderObject();
    final slot = _slotKey.currentContext?.findRenderObject();
    final bar = _barKey.currentContext?.findRenderObject();
    if (stage is! RenderBox || slot is! RenderBox || bar is! RenderBox) {
      return null;
    }
    if (!stage.hasSize || !slot.hasSize || !bar.hasSize) return null;
    // The platform as DayBarPreview draws it: Home's map with nothing spent.
    final frame = LineFrame.of(
      LineGeometry.map(
        rowWidth: bar.size.width,
        safe: 1,
        spentInOrder: const [],
        daysAfterToday: 0,
        today: DateTime(2000),
      ),
    );
    final rest = frame.rest;
    if (rest == null) return null;
    final top = bar.localToGlobal(
      const Offset(0, RowLayout.mapAbove),
      ancestor: stage,
    );
    return WelcomeShareLayout(
      slot: slot.localToGlobal(Offset.zero, ancestor: stage),
      platform: Rect.fromLTWH(top.dx + rest.x, top.dy + 6, rest.w, 14),
    );
  }

  bool _onScroll(Notification n) {
    final metrics = switch (n) {
      ScrollMetricsNotification(:final metrics) => metrics,
      ScrollNotification(:final metrics) => metrics,
      _ => null,
    };
    if (metrics != null) _more.value = metrics.extentAfter > 2;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.select(
      (OnboardingBloc b) => b.state.selectedCurrency,
    );
    final sample = WelcomeSample.of(currency, DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _content(context, sample)),
        _Rise(animation: _footIn, child: _foot(context)),
      ],
    );
  }

  Widget _content(BuildContext context, WelcomeSample sample) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final scaler = MediaQuery.textScalerOf(context);
    final headline = theme.textTheme.headlineMedium?.copyWith(
      fontSize: 28,
      height: 1.1,
      letterSpacing: -0.025 * 28,
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    final description = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 15,
      height: 1.45,
      color: muted,
    );
    final private = theme.textTheme.labelMedium?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.4,
      color: muted,
    );
    // The picture reaches 4 into the end padding, where Play again's
    // target sits; the words beside it keep the 20.
    const end = EdgeInsetsDirectional.only(end: 4);

    return LayoutBuilder(
      builder: (context, box) => NotificationListener<Notification>(
        onNotification: _onScroll,
        child: ValueListenableBuilder<bool>(
          valueListenable: _more,
          child: SingleChildScrollView(
            key: _scrollKey,
            padding: const EdgeInsetsDirectional.fromSTEB(20, 36, 16, 10),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, box.maxHeight - 46),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: end,
                        child: _Rise(
                          animation: _headIn,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Focus(
                                focusNode: widget.focusNode,
                                child: Semantics(
                                  header: true,
                                  child: _Balanced(_headline, style: headline),
                                ),
                              ),
                              const SizedBox(height: 10),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: scaler.scale(15) * 34,
                                ),
                                child: Text(_description, style: description),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _picture(context, sample),
                    ],
                  ),
                  // Pushed to the foot of the content; 24 under the words,
                  // Play again's target reaching 10 below them.
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 14, end: 4),
                    child: _Rise(
                      animation: _footIn,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: scaler.scale(13) * 34,
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 6,
                                    ),
                                    child: Icon(
                                      Icons.lock_outline_rounded,
                                      size: scaler.scale(13 * 1.15),
                                      color: muted,
                                    ),
                                  ),
                                ),
                                TextSpan(text: _private),
                              ],
                            ),
                            style: private,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          builder: (context, more, child) => more
              ? ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Colors.white,
                      Colors.white,
                      Color(0x00FFFFFF),
                    ],
                    stops: [
                      0,
                      rect.height <= 24 ? 0 : (rect.height - 24) / rect.height,
                      1,
                    ],
                  ).createShader(rect),
                  child: child,
                )
              : child!,
        ),
      ),
    );
  }

  /// The wheel and the sum, today's bar under them with Play again at the
  /// end of its words row, and the moving share over them all.
  Widget _picture(BuildContext context, WelcomeSample sample) {
    final theme = Theme.of(context);
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    const end = EdgeInsetsDirectional.only(end: 4);
    final days = DateWords.days(sample.days);
    final imageLabel = L10n.current.onboardingWelcomeImage(
      sample.totalText,
      days,
      sample.dailyText,
    );

    return Semantics(
      key: const Key('welcomeSample'),
      container: true,
      explicitChildNodes: true,
      label: L10n.current.onboardingWelcomeSampleLabel,
      child: Stack(
        key: _stageKey,
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: end,
                child: _top(context, sample, days, imageLabel),
              ),
              const SizedBox(height: AppSpacing.lg),
              Padding(padding: end, child: _bar()),
              // DayBarPreview's 1 dp, then the words with Play again at
              // their end: its 40 dp disc ends on the bar's end, under the
              // bracket, its 48 dp target reaching 4 past it.
              const SizedBox(height: 1),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _words(sample)),
                  _RiseWith(
                    animation: Listenable.merge([_details, _out]),
                    value: () => _detail(_arrivalOffsets ? 60 : 0),
                    child: _playAgain(context),
                  ),
                ],
              ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: WelcomeSharePainter(
                    q: _q,
                    layout: _layout,
                    rind: dark ? line.hair : line.raised,
                    brand: line.brand,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The wheel's slot with the sum beside it, or under it when the sum
  /// can't have 8 em beside the wheel.
  Widget _top(
    BuildContext context,
    WelcomeSample sample,
    String days,
    String imageLabel,
  ) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final sentence = theme.textTheme.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: 0,
      color: ink,
    );
    final figure = theme.textTheme.headlineSmall?.copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.02 * 24,
      color: ink,
    );
    final sideMin = MediaQuery.textScalerOf(context).scale(16) * 8;
    final slot = GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: _replay,
      child: Semantics(
        image: true,
        label: CurrencyFormatter.speechLabel(imageLabel) ?? imageLabel,
        child: SizedBox.fromSize(
          key: _slotKey,
          size: WelcomeSharePainter.slotSize,
        ),
      ),
    );

    // The sentence around the total, which is set in the figure's type.
    const mark = '\u0000';
    final sumText = L10n.current.onboardingWelcomeSum(mark, days);
    final sumBefore = sumText.substring(0, sumText.indexOf(mark));
    final sumAfter = sumText.substring(sumText.indexOf(mark) + mark.length);

    Widget sum({required bool stacked}) => ExcludeSemantics(
      child: _RiseWith(
        animation: Listenable.merge([_details, _out]),
        value: () => _detail(_arrivalOffsets ? 20 : 0),
        child: Text.rich(
          // N2: one sentence, the total the sum's figure (N1: the result is
          // the bar's words, not repeated here).
          TextSpan(
            children: [
              TextSpan(
                text: stacked ? '${sumBefore.trimRight()}\n' : sumBefore,
              ),
              TextSpan(text: sample.totalText, style: figure),
              TextSpan(text: stacked ? '\n${sumAfter.trimLeft()}' : sumAfter),
            ],
          ),
          style: sentence,
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final beside =
            box.maxWidth - WelcomeSharePainter.slotSize.width - 16 >= sideMin;
        if (beside) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              slot,
              const SizedBox(width: AppSpacing.md),
              Expanded(child: sum(stacked: true)),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            slot,
            const SizedBox(height: AppSpacing.smd),
            sum(stacked: false),
          ],
        );
      },
    );
  }

  /// Today's bar, as Home draws it, its parts revealed as the share lands.
  Widget _bar() => KeyedSubtree(
    key: _barKey,
    child: AnimatedBuilder(
      animation: Listenable.merge([_q, _details, _out, _barFade]),
      builder: (context, _) {
        final ring = _detail(0);
        final stop = _detail(24);
        return Opacity(
          opacity: _barFade.value,
          child: DayBarPreview(
            showPlatform: _q.value >= 2,
            ringOpacity: ring,
            ringScale: 0.9 + 0.1 * ring,
            stopOpacity: stop,
            stopScaleY: 0.9 + 0.1 * stop,
            bracketReveal: _detail(0, ms: _wipeMs),
          ),
        );
      },
    ),
  );

  /// The bar's words, "₹967.74 left today", 52 clear of the end for Play
  /// again (the spec's words row).
  Widget _words(WelcomeSample sample) => AnimatedBuilder(
    animation: Listenable.merge([_details, _out, _barFade]),
    child: Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ExcludeSemantics(
        child: DayBarWords(
          figure: sample.dailyText,
          words: L10n.current.onboardingLeftToday,
        ),
      ),
    ),
    builder: (context, child) =>
        Opacity(opacity: _barFade.value, child: _risen(_detail(48), child!)),
  );

  Widget _playAgain(BuildContext context) {
    final line = context.line;
    return IconButton(
      key: const Key('welcomePlayAgain'),
      onPressed: _replay,
      style: IconButton.styleFrom(
        backgroundColor: line.raised,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        minimumSize: const Size.square(40),
        fixedSize: const Size.square(40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      icon: Icon(
        Icons.replay_rounded,
        size: 18,
        semanticLabel: context.l10n.onboardingPlayAgain,
      ),
    );
  }

  Widget _foot(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final onRestore = widget.onRestore;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: PrimaryButton(
              buttonKey: const Key('welcomeSetUpButton'),
              label: context.l10n.onboardingSetUpMyBudget,
              onPressed: widget.isRestoring
                  ? null
                  : () {
                      _settle();
                      widget.onContinue();
                    },
            ),
          ),
          if (onRestore != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: TextButton(
                key: const Key('welcomeRestoreButton'),
                onPressed: widget.isRestoring
                    ? null
                    : () {
                        _settle();
                        onRestore();
                      },
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(
                    AppSizes.touchTarget,
                    AppSizes.touchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                ),
                child: Text(
                  widget.isRestoring
                      ? context.l10n.onboardingRestoring
                      : context.l10n.onboardingRestoreFromBackup,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: line.track,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Fades [child] in and lifts it [_rise] px as [animation] runs 0 → 1.
class _Rise extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const _Rise({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) => _risen(animation.value, child!),
  );
}

/// As [_Rise], for a value read from several controllers.
class _RiseWith extends StatelessWidget {
  final Listenable animation;
  final double Function() value;
  final Widget child;

  const _RiseWith({
    required this.animation,
    required this.value,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) => _risen(value(), child!),
  );
}

Widget _risen(double p, Widget child) => Opacity(
  opacity: p.clamp(0.0, 1.0),
  child: Transform.translate(offset: Offset(0, _rise * (1 - p)), child: child),
);

/// [text] wrapped to balanced lines: as narrow as it can be without
/// taking another line, so a two-line headline doesn't leave one word
/// alone on its second line.
class _Balanced extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const _Balanced(this.text, {this.style});

  @override
  Widget build(BuildContext context) {
    final span = TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    );
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        int lines(double width) {
          final painter = TextPainter(
            text: span,
            textDirection: direction,
            textScaler: scaler,
          )..layout(maxWidth: width);
          final n = painter.computeLineMetrics().length;
          painter.dispose();
          return n;
        }

        final full = box.maxWidth;
        final count = lines(full);
        var width = full;
        if (count > 1 && full.isFinite) {
          var narrow = 0.0;
          for (var i = 0; i < 12; i++) {
            final mid = (narrow + width) / 2;
            if (lines(mid) > count) {
              narrow = mid;
            } else {
              width = mid;
            }
          }
          width = math.min(full, width.ceilToDouble() + 1);
        }
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: width,
            child: Text(text, style: style),
          ),
        );
      },
    );
  }
}
