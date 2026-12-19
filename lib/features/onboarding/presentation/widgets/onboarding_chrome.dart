import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../l10n/l10n.dart';

/// The row above Amount, Dates and Ready (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.0): Back, a three-stop
/// track and "n of 3". Welcome has none.
///
/// [step] is 1, 2 or 3. The fill scales from the start to (step − 1) / 2
/// over 240 ms on [AppMotion.lineOut], from where it is; the stops change
/// colour over 200 ms, linear (done = `fg`; here = `bg` with an `fg`
/// border; ahead = `bg` with a `hair` border); moving forward, the stop
/// just reached pulses 1 → 1.35 → 1 (200 ms, after 200 ms). All instant,
/// and no pulse, under reduced motion.
///
/// [locked] (Create has started): Back shows at .38 and ignores taps,
/// keys and assistive actions.
class OnboardingChrome extends StatefulWidget {
  /// 1 (Amount), 2 (Dates) or 3 (Ready).
  final int step;
  final VoidCallback onBack;
  final bool locked;

  const OnboardingChrome({
    super.key,
    required this.step,
    required this.onBack,
    this.locked = false,
  });

  static const int steps = 3;

  /// The row's height.
  static const double height = 56;

  static const Key backKey = Key('onboardingBack');
  static const Key progressKey = Key('onboardingProgress');

  @override
  State<OnboardingChrome> createState() => _OnboardingChromeState();
}

class _OnboardingChromeState extends State<OnboardingChrome>
    with SingleTickerProviderStateMixin {
  /// The pulse of the stop just reached: 200 ms of wait, then 200 ms.
  late final AnimationController _pulse;

  /// Which stop pulses (0-based).
  int _pulsing = -1;

  static final Animatable<double> _pulseScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 1.35,
      ).chain(CurveTween(curve: AppMotion.lineOut)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.35,
        end: 1,
      ).chain(CurveTween(curve: AppMotion.lineOut)),
      weight: 1,
    ),
  ]).chain(CurveTween(curve: const Interval(0.5, 1)));

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: AppMotion.standard * 2);
  }

  @override
  void didUpdateWidget(OnboardingChrome old) {
    super.didUpdateWidget(old);
    if (widget.step > old.step && !AppMotion.isReduced(context)) {
      _pulsing = widget.step - 1;
      _pulse.forward(from: 0);
    } else if (widget.step != old.step) {
      _pulse.value = 0;
      _pulsing = -1;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onSurface;
    final bg = theme.scaffoldBackgroundColor;
    final hair = context.line.hair;
    final step = widget.step.clamp(1, OnboardingChrome.steps);
    final colourTime = AppMotion.respectReducedMotion(
      context,
      AppMotion.standard,
    );

    Widget stop(int index) {
      final done = index < step - 1;
      final here = index == step - 1;
      final dot = AnimatedContainer(
        duration: colourTime,
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? fg : bg,
          border: Border.all(color: done || here ? fg : hair, width: 2.5),
        ),
      );
      // Always in a ScaleTransition, so starting a pulse keeps the dot's
      // colour change running.
      return ScaleTransition(
        scale: index == _pulsing
            ? _pulseScale.animate(_pulse)
            : const AlwaysStoppedAnimation(1),
        child: dot,
      );
    }

    final track = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final centres = [6.0, w / 2, w - 6];
        return SizedBox(
          height: 20,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 8,
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: hair,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 8,
                height: 4,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: (step - 1) / (OnboardingChrome.steps - 1)),
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.medium,
                  ),
                  curve: AppMotion.lineOut,
                  builder: (context, value, child) => Transform.scale(
                    scaleX: value,
                    alignment: AlignmentDirectional.centerStart.resolve(
                      Directionality.of(context),
                    ),
                    child: child,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fg,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              for (final (i, x) in centres.indexed)
                PositionedDirectional(start: x - 6, top: 4, child: stop(i)),
            ],
          ),
        );
      },
    );

    final back = Opacity(
      opacity: widget.locked ? 0.38 : 1,
      child: IconButton(
        key: OnboardingChrome.backKey,
        onPressed: widget.locked ? null : widget.onBack,
        tooltip: context.l10n.onboardingBack,
        color: fg,
        disabledColor: fg,
        constraints: const BoxConstraints.tightFor(
          width: AppSizes.touchTarget,
          height: AppSizes.touchTarget,
        ),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
    );

    return SizedBox(
      height: OnboardingChrome.height,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.xs,
          end: AppSpacing.mlg,
        ),
        child: Row(
          children: [
            back,
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Semantics(
                key: OnboardingChrome.progressKey,
                container: true,
                label: context.l10n.onboardingProgressLabel,
                value: context.l10n.onboardingStepOf(
                  step,
                  OnboardingChrome.steps,
                ),
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      Expanded(child: track),
                      const SizedBox(width: AppSpacing.smd),
                      Text(
                        context.l10n.onboardingStepShort(
                          step,
                          OnboardingChrome.steps,
                        ),
                        maxLines: 1,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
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
