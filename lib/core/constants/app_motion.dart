import 'package:flutter/widgets.dart';

/// Central motion tokens for Monivo.
///
/// One motion language for the whole app:
/// * Micro interaction ≈120–150 ms (press, chip, icon crossfade)
/// * Small component transition ≈240–250 ms (state switches, indicators)
/// * Screen transition and complex reveal ≤ 300 ms (routes, sheets,
///   count-ups, progress sweeps, charts)
///
/// Nothing runs longer than 300 ms (C4 decision D6), and frequent motion
/// stays at 200 ms or less. Curves are deliberately gentle so the app feels
/// calm rather than bouncy; C4 surfaces use [lineOut], [lineIn] and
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
  static const Duration standard = Duration(milliseconds: 250);

  /// Screen-level cross-fades and expanding/collapsing sections.
  static const Duration medium = Duration(milliseconds: 240);

  /// Number count-ups, progress bar sweeps and chart reveals: the 300 ms
  /// ceiling.
  static const Duration emphasized = Duration(milliseconds: 300);

  /// Route push. Pops use [standard] so going back feels snappier.
  static const Duration page = Duration(milliseconds: 300);

  /// Modal bottom sheet entrance; [sheetExit] is used when dismissing.
  static const Duration sheet = Duration(milliseconds: 300);
  static const Duration sheetExit = Duration(milliseconds: 220);

  /// C4 New expense (spec §5 demo 2): rises over [addSheet], drops over
  /// [addSheetExit].
  static const Duration addSheet = Duration(milliseconds: 200);
  static const Duration addSheetExit = Duration(milliseconds: 160);

  /// Dialog entrance and exit.
  static const Duration dialog = Duration(milliseconds: 220);

  /// Changing tabs from the dock (spec §5 demo 6): the leaving page moves
  /// out over [navOut] on [lineIn], then the arriving page moves in over
  /// [navIn] on [lineOut]. The dock's tab mark switches between the two.
  static const Duration navOut = Duration(milliseconds: 80);
  static const Duration navIn = Duration(milliseconds: 120);

  /// How far a page moves sideways while changing tabs.
  static const double navShift = 16;

  /// Entrance stagger step between consecutive list items.
  static const Duration staggerStep = Duration(milliseconds: 40);

  /// Skeleton shimmer sweep.
  static const Duration shimmer = Duration(milliseconds: 1400);

  // ── Curves ────────────────────────────────────────────────────────────

  /// General purpose curve — quick start, soft landing.
  static const Curve standardCurve = Curves.easeOutCubic;

  /// For elements entering the screen.
  static const Curve enter = Curves.easeOutCubic;

  /// For elements leaving the screen.
  static const Curve exit = Curves.easeInCubic;

  /// For values (money, percentages) changing in place.
  static const Curve value = Curves.easeInOutCubic;

  /// Material 3 emphasized curve for larger transitions.
  static const Curve emphasizedCurve = Curves.easeInOutCubicEmphasized;

  /// Material 3 "emphasized decelerate": for things arriving on screen.
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Material 3 "emphasized accelerate": for things leaving the screen.
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);

  /// C4 ease-out, `cubic-bezier(0.16, 1, 0.3, 1)`: things arriving or
  /// growing (sheet rise, new pieces, the line's marks).
  static const Curve lineOut = Cubic(0.16, 1, 0.3, 1);

  /// C4 ease-in, `cubic-bezier(0.4, 0, 1, 1)`: things leaving (sheet drop,
  /// departing pieces, the outgoing page).
  static const Curve lineIn = Cubic(0.4, 0, 1, 1);

  /// C4 ease-in-out, `cubic-bezier(0.65, 0, 0.35, 1)`: things that move
  /// and stay (the midnight day step).
  static const Curve lineInOut = Cubic(0.65, 0, 0.35, 1);

  // ── Scales ────────────────────────────────────────────────────────────

  /// Scale applied to cards and buttons while pressed. Close to 1 on
  /// purpose — a hint, not a bounce.
  static const double pressedScale = 0.98;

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

  /// Returns [duration] or [Duration.zero] when the platform asks to reduce
  /// motion, so animations degrade gracefully for accessibility.
  static Duration respectReducedMotion(
    BuildContext context,
    Duration duration,
  ) {
    return isReduced(context) ? Duration.zero : duration;
  }
}
