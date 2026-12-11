import 'package:flutter/widgets.dart';

/// Central motion tokens for Monivo.
///
/// One motion language for the whole app:
/// * Micro interaction ≈120–150 ms (press, chip, icon crossfade)
/// * Small component transition ≈240–250 ms (state switches, indicators)
/// * Screen transition and complex reveal ≤ 300 ms (routes, sheets,
///   count-ups, progress sweeps, charts)
///
/// Nothing runs longer than 300 ms (decision D6), and frequent motion
/// stays at 200 ms or less. Curves are deliberately gentle so the app feels
/// calm rather than bouncy; surfaces use [lineOut], [lineIn] and
/// [lineInOut].
/// Every animation should go through [respectReducedMotion] (or check
/// [isReduced]) so the app degrades gracefully for accessibility.
class AppMotion {
  AppMotion._();

  // ── Durations ─────────────────────────────────────────────────────────

  /// Press feedback, icon crossfades, tiny scale changes.
  static const Duration micro = Duration(milliseconds: 120);

  /// Chip selection, small state toggles, label fades.
  static const Duration fast = Duration(milliseconds: 150);

  /// Default for implicit animations (AnimatedContainer, AnimatedSwitcher).
  /// Frequent motion, so it stays at the 200 ms budget.
  static const Duration standard = Duration(milliseconds: 200);

  /// Screen-level cross-fades and expanding/collapsing sections.
  static const Duration medium = Duration(milliseconds: 240);

  /// Cross-fade (spec §5): figures, bracket words, rows and notes swap
  /// over this.
  static const Duration crossFade = Duration(milliseconds: 160);

  /// Move (spec §5): pieces, bars and glides travel over this.
  static const Duration move = Duration(milliseconds: 200);

  /// Number count-ups, progress bar sweeps and chart reveals: the 300 ms
  /// ceiling.
  static const Duration emphasized = Duration(milliseconds: 300);

  /// Route push. Pops use [standard] so going back feels snappier.
  static const Duration page = Duration(milliseconds: 300);

  /// Modal bottom sheet entrance; [sheetExit] is used when dismissing.
  /// Sheets open often, so they keep to the 200 ms budget (spec §5 demo 2).
  static const Duration sheet = Duration(milliseconds: 200);
  static const Duration sheetExit = Duration(milliseconds: 160);

  /// New expense (spec §5 demo 2): rises over [addSheet], drops over
  /// [addSheetExit].
  static const Duration addSheet = Duration(milliseconds: 200);
  static const Duration addSheetExit = Duration(milliseconds: 160);

  /// Dialog entrance ([dialog], on [lineOut]) and exit ([dialogExit], on
  /// [lineIn]).
  static const Duration dialog = Duration(milliseconds: 200);
  static const Duration dialogExit = Duration(milliseconds: 160);

  /// Changing tabs from the dock (spec §5 demo 6): the leaving page moves
  /// out over [navOut] on [lineIn], then the arriving page moves in over
  /// [navIn] on [lineOut]. The dock's tab mark switches between the two.
  static const Duration navOut = Duration(milliseconds: 80);
  static const Duration navIn = Duration(milliseconds: 120);

  /// How far a page moves sideways while changing tabs.
  static const double navShift = 16;

  /// Entrance stagger step between consecutive list items, and how many
  /// steps a cascade may take: an item moves over [move], so the last one
  /// lands within the 300 ms ceiling (200 + 4 × 25).
  static const Duration staggerStep = Duration(milliseconds: 25);
  static const int staggerMaxSteps = 4;

  /// Skeleton shimmer sweep.
  static const Duration shimmer = Duration(milliseconds: 1400);

  // ── Curves ────────────────────────────────────────────────────────────

  // The role names below predate the redesign. They now all resolve to its
  // three curves, so every screen moves with one set of curves (spec §5).

  /// General purpose curve: ease-out.
  static const Curve standardCurve = lineOut;

  /// For elements entering the screen: ease-out.
  static const Curve enter = lineOut;

  /// For elements leaving the screen: ease-in.
  static const Curve exit = lineIn;

  /// For values (money, percentages) changing in place: ease-in-out.
  static const Curve value = lineInOut;

  /// For larger moves that stay on screen: ease-in-out.
  static const Curve emphasizedCurve = lineInOut;

  /// For things arriving on screen: ease-out.
  static const Curve emphasizedDecelerate = lineOut;

  /// For things leaving the screen: ease-in.
  static const Curve emphasizedAccelerate = lineIn;

  /// Ease-out, `cubic-bezier(0.16, 1, 0.3, 1)`: things arriving or
  /// growing (sheet rise, new pieces, the line's marks).
  static const Curve lineOut = Cubic(0.16, 1, 0.3, 1);

  /// Ease-in, `cubic-bezier(0.4, 0, 1, 1)`: things leaving (sheet drop,
  /// departing pieces, the outgoing page).
  static const Curve lineIn = Cubic(0.4, 0, 1, 1);

  /// Ease-in-out, `cubic-bezier(0.65, 0, 0.35, 1)`: things that move
  /// and stay (the midnight day step).
  static const Curve lineInOut = Cubic(0.65, 0, 0.35, 1);

  // ── Scales ────────────────────────────────────────────────────────────

  /// Scale applied to rows and cards while pressed (spec §5). Close to 1 on
  /// purpose — a hint, not a bounce.
  static const double pressedScale = 0.98;

  /// Scale applied to buttons and chips while pressed (spec §5).
  static const double buttonPressedScale = 0.96;

  // ── Accessibility ─────────────────────────────────────────────────────

  /// True when the platform asks to reduce motion.
  ///
  /// Two platform signals count. `disableAnimations` (Android's "Remove
  /// animations", and what tests set through [MediaQuery]) is read from the
  /// nearest [MediaQuery], falling back to the platform setting above the
  /// app's [MediaQuery] (e.g. in `MaterialApp` construction). iOS reports
  /// Settings → Accessibility → Motion → Reduce Motion as a separate
  /// `reduceMotion` flag that [MediaQuery] does not carry, so it is read from
  /// the platform directly.
  static bool isReduced(BuildContext context) {
    final features =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
    final disabled =
        MediaQuery.maybeDisableAnimationsOf(context) ??
        features.disableAnimations;
    return disabled || features.reduceMotion;
  }

  /// A popup menu's open and close (`PopupMenuButton.popUpAnimationStyle`):
  /// opens over [dialog] (200 ms, [lineOut]) and closes faster, within the
  /// first [dialogExit] (160 ms) of its reverse. Flutter's popup route runs
  /// its reverse as long as its forward, so the close lives in the reverse
  /// curve's interval (0.2 = 1 − 160 / 200) and the tail is already
  /// invisible; played backwards, [lineOut] reads as an ease-in exit. In
  /// place with reduced motion.
  static AnimationStyle menuStyle(BuildContext context) => isReduced(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: dialog,
          curve: lineOut,
          reverseCurve: Interval(0.2, 1, curve: lineOut),
        );

  /// Returns [duration] or [Duration.zero] when the platform asks to reduce
  /// motion, so animations degrade gracefully for accessibility.
  static Duration respectReducedMotion(
    BuildContext context,
    Duration duration,
  ) {
    return isReduced(context) ? Duration.zero : duration;
  }
}
