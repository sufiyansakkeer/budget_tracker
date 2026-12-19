import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_motion.dart';
import '../constants/preference_keys.dart';
import '../di/injection.dart';
import '../feedback/app_haptics.dart';
import '../theme/line_tokens.dart';
import '../widgets/app_snack.dart';
import 'nav_destination.dart';
import 'nav_glide.dart';
import 'nav_icon_moment.dart';
import 'tab_back_gesture.dart';
import '../../l10n/l10n.dart';

/// Monivo's bottom dock (spec §3 navigation).
///
/// Five slots on `nav-bg` under a `hair` top line, padded 6 / 4 / 22: the
/// [destinations] with an optional [center] (the add button) in the middle
/// slot. The active tab has its filled icon on a 56 × 30 `raised` pill with
/// a 3 dp `brand` bar at its foot and an `fg` 700 label; the others are
/// `muted` 600. Labels are 12 dp and follow large text up to 16 dp, so
/// whole words always fit their slot; icons keep their 22 dp size.
///
/// The dock has one pill, painted under the tabs ([GlidePainter]), and it
/// moves:
///
/// * **Tap a tab:** the pill glides there over [AppMotion.standard]. Its
///   leading edge goes first and its trailing edge follows, so it stretches
///   on the way (never past [GlideSpan.maxStretch]) and squashes from its
///   foot as it lands. The new tab lights when the leaving page has gone
///   ([AppMotion.navOut]), and its icon plays its moment ([NavIconMoment]).
/// * **Tap the current tab:** the pill gives one squash; the shell scrolls
///   the page to the top.
/// * **Drag along the dock:** the pill follows the finger 1:1, lighting the
///   tab under it with a haptic tick at each one; past the first or last
///   tab it gives a quarter of the pull. Letting go opens the tab under it.
///   Moving more than [scrubCancelReach] off the dock cancels: the bar
///   turns `track` and the pill goes home; coming back carries on. Drags
///   that start in the system's gesture insets are left to the system.
/// * **Android's predictive back** ([TabBackGesture]): the pill's leading
///   edge reaches toward Today with the thumb, up to 80 % of the way, and
///   Today lights past 30 %. Letting go glides it home from that shape.
///
/// After the first tapped switch the dock says once, "Drag along the dock
/// to switch", with a 6 dp lean toward the next tab (not with a screen
/// reader, which has no use for the drag). With reduced motion every move
/// jumps and the icons keep still; dragging still follows the finger.
///
/// The selected tab's semantics change with the tap; only the paint lags.
/// The dock knows nothing about routing; it only reports taps through
/// [onDestinationSelected], including a tap on the current tab (the shell
/// pops it back to its root). [center] is not a tab, so tab positions
/// ("Tab 2 of 4") count only [destinations]. The dock is announced as
/// "Main".
class AnimatedBottomNavigation extends StatefulWidget {
  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? center;

  /// The back gesture the dock follows; the app's own by default.
  final TabBackGesture? backGesture;

  const AnimatedBottomNavigation({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.center,
    this.backGesture,
  }) : assert(destinations.length >= 2),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  /// Height of a tab slot (spec §1.4: nav items 56 px).
  static const double itemHeight = 56;

  /// Dock padding: top, sides and bottom (spec §3: 6 / 4 / 22). The bottom
  /// grows to the system's own inset when that is larger.
  static const double padTop = 6;
  static const double padSide = 4;
  static const double padBottom = 22;

  /// The add button's diameter and how far above the tab slots it starts:
  /// it rests on the slot's foot and rises 4 dp above it, like the
  /// mockup's `margin-top: -22px` in a 56 dp row.
  static const double addSize = 60;

  /// How far above or below the dock a drag may stray before it cancels.
  static const double scrubCancelReach = 32;

  /// The one-time hint after the first tapped switch.
  static String get dragHint => L10n.current.navDragHint;

  @override
  State<AnimatedBottomNavigation> createState() =>
      _AnimatedBottomNavigationState();
}

/// Where the dock's tabs are, for the pill and the drag.
class _DockGeometry {
  final double width;
  final int tabs;
  final bool hasCenter;
  final bool rtl;

  /// Top of the pill in the slot row.
  final double pillTop;

  const _DockGeometry({
    required this.width,
    required this.tabs,
    required this.hasCenter,
    required this.rtl,
    required this.pillTop,
  });

  int get _slots => tabs + (hasCenter ? 1 : 0);

  double get _slotWidth => width / _slots;

  double _slotCenter(int slot) {
    final x = (slot + 0.5) * _slotWidth;
    return rtl ? width - x : x;
  }

  /// The middle of tab [tab]'s slot.
  double centerOf(int tab) =>
      _slotCenter(hasCenter && tab >= tabs ~/ 2 ? tab + 1 : tab);

  /// Whether [x] is over the add button's slot.
  bool overCenter(double x) {
    if (!hasCenter) return false;
    return (x - _slotCenter(tabs ~/ 2)).abs() < _slotWidth / 2;
  }

  /// The tab whose middle is nearest [x].
  int nearest(double x) {
    var best = 0;
    for (var i = 1; i < tabs; i++) {
      if ((centerOf(i) - x).abs() < (centerOf(best) - x).abs()) best = i;
    }
    return best;
  }

  /// [x] held to the tabs: past the first or last tab's middle it moves a
  /// quarter as far.
  double resist(double x) {
    final a = centerOf(0), b = centerOf(tabs - 1);
    final lo = math.min(a, b), hi = math.max(a, b);
    if (x < lo) return lo - (lo - x) * 0.25;
    if (x > hi) return hi + (x - hi) * 0.25;
    return x;
  }
}

/// A drag along the dock in progress.
class _Scrub {
  double center;
  int over;
  bool cancelled = false;

  _Scrub({required this.center, required this.over});
}

class _AnimatedBottomNavigationState extends State<AnimatedBottomNavigation>
    with TickerProviderStateMixin {
  /// The tab drawn as active: [AnimatedBottomNavigation.selectedIndex],
  /// once the leaving page has moved out.
  late int _lit = widget.selectedIndex;
  Timer? _litTimer;

  /// The pill's glide from [_from] to [_target]'s tab.
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: 1,
  );
  GlideSpan? _from;
  late int _target = widget.selectedIndex;

  /// The squash on tapping the current tab.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: 1,
  );

  /// The hint's lean toward the next tab.
  late final AnimationController _lean = AnimationController(
    vsync: this,
    duration: _leanDuration,
    value: 1,
  );
  static const Duration _leanDuration = Duration(milliseconds: 300);
  static const Duration _hintDelay = Duration(milliseconds: 260);
  Timer? _hintTimer;
  bool _taught = false;

  /// Moves the pill without rebuilding the tabs.
  final ValueNotifier<int> _scrubMoved = ValueNotifier(0);
  _Scrub? _scrub;

  /// Where the tabs are, from the last layout, and the pill as last drawn.
  _DockGeometry? _geometry;
  GlideSpan? _shown;

  /// Today is lit by the back preview.
  bool _backLit = false;

  TabBackGesture get _back => widget.backGesture ?? TabBackGesture.instance;

  @override
  void initState() {
    super.initState();
    _back.addListener(_onBack);
  }

  @override
  void didUpdateWidget(covariant AnimatedBottomNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldBack = oldWidget.backGesture ?? TabBackGesture.instance;
    if (!identical(oldBack, _back)) {
      oldBack.removeListener(_onBack);
      _back.addListener(_onBack);
    }
    final to = widget.selectedIndex;
    if (to == oldWidget.selectedIndex) return;
    _litTimer?.cancel();
    _backLit = false;
    final reduced = AppMotion.isReduced(context);
    // A drag let go here, or Back has already lit Today.
    final instant = reduced || _target == to || _back.committed;
    if (_target != to) _glideTo(to, from: _shownFor(oldWidget.selectedIndex));
    if (instant) {
      _lit = to;
    } else {
      _litTimer = Timer(AppMotion.navOut, () {
        if (mounted) setState(() => _lit = widget.selectedIndex);
      });
    }
  }

  @override
  void dispose() {
    _back.removeListener(_onBack);
    _litTimer?.cancel();
    _hintTimer?.cancel();
    _glide.dispose();
    _pulse.dispose();
    _lean.dispose();
    _scrubMoved.dispose();
    super.dispose();
  }

  /// The pill as it is on screen, or at rest on [tab] before any paint.
  GlideSpan? _shownFor(int tab) {
    final g = _geometry;
    return _shown ?? (g == null ? null : GlideSpan.at(g.centerOf(tab)));
  }

  void _glideTo(int tab, {GlideSpan? from}) {
    _target = tab;
    if (AppMotion.isReduced(context) || from == null) {
      _from = null;
      _glide.value = 1;
      return;
    }
    _from = from;
    _glide.forward(from: 0);
  }

  void _onBack() {
    // Held through a commit until the switch home lands.
    final lit =
        (_back.previewing || _back.committed) &&
        widget.selectedIndex != 0 &&
        _back.progress > 0.3;
    if (lit != _backLit) setState(() => _backLit = lit);
  }

  void _onTap(int index) {
    if (_scrub != null) return;
    if (index == widget.selectedIndex) {
      if (!AppMotion.isReduced(context)) _pulse.forward(from: 0);
    } else {
      AppHaptics.selection();
      _teachOnce(index);
    }
    widget.onDestinationSelected(index);
  }

  SharedPreferences? get _prefs => getIt.isRegistered<SharedPreferences>()
      ? getIt<SharedPreferences>()
      : null;

  /// After the first tapped switch, says once that the dock can be dragged.
  void _teachOnce(int to) {
    if (_taught) return;
    _taught = true;
    final prefs = _prefs;
    if (prefs == null ||
        (prefs.getBool(PreferenceKeys.dockDragHintShown) ?? false) ||
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    prefs.setBool(PreferenceKeys.dockDragHintShown, true);
    _hintTimer = Timer(_hintDelay, () {
      if (!mounted) return;
      AppSnack.show(context, AnimatedBottomNavigation.dragHint);
      if (!AppMotion.isReduced(context)) _lean.forward(from: 0);
    });
  }

  /// A drag means the dock needs no hint.
  void _taughtByDrag() {
    if (_taught) return;
    _taught = true;
    _prefs?.setBool(PreferenceKeys.dockDragHintShown, true);
  }

  // ----- the drag -----

  void _onDragStart(DragStartDetails details) {
    final g = _geometry;
    if (g == null || _back.previewing) return;
    final insets = MediaQuery.systemGestureInsetsOf(context);
    final screen = MediaQuery.sizeOf(context).width;
    final gx = details.globalPosition.dx;
    if (gx < insets.left || gx > screen - insets.right) return;
    final x = details.localPosition.dx;
    if (g.overCenter(x)) return;
    _glide.stop();
    _from = null;
    _taughtByDrag();
    final center = g.resist(x);
    setState(() => _scrub = _Scrub(center: center, over: g.nearest(center)));
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final s = _scrub;
    final g = _geometry;
    if (s == null || g == null) return;
    final dy = details.localPosition.dy;
    final off =
        dy < -AnimatedBottomNavigation.scrubCancelReach ||
        dy >
            AnimatedBottomNavigation.addSize +
                AnimatedBottomNavigation.scrubCancelReach;
    if (off != s.cancelled) {
      setState(() {
        s.cancelled = off;
        if (off) {
          _glideTo(widget.selectedIndex, from: _shown);
        } else {
          _glide.stop();
          _from = null;
        }
      });
    }
    if (off) return;
    s.center = g.resist(details.localPosition.dx);
    final over = g.nearest(s.center);
    if (over != s.over) {
      AppHaptics.tick();
      setState(() => s.over = over);
    }
    _scrubMoved.value++;
  }

  void _onDragEnd([DragEndDetails? _]) {
    final s = _scrub;
    if (s == null) return;
    setState(() => _scrub = null);
    if (s.cancelled) return;
    _glideTo(s.over, from: _shown);
    if (s.over == widget.selectedIndex) return;
    _litTimer?.cancel();
    _lit = s.over;
    AppHaptics.selection();
    widget.onDestinationSelected(s.over);
  }

  // ----- the pill -----

  GlideSpan _spanNow(_DockGeometry g) {
    final s = _scrub;
    if (s != null && !s.cancelled) return GlideSpan.at(s.center);
    final back = _back;
    if ((back.previewing || back.committed) && widget.selectedIndex != 0) {
      return _previewSpan(g, back.progress);
    }
    final to = GlideSpan.at(g.centerOf(_target));
    final from = _from;
    if (from == null || _glide.value >= 1) return to;
    return GlideSpan.lerp(from, to, _glide.value);
  }

  /// The back preview: the leading edge reaches toward Today, up to 80 %
  /// of the way, in step with the thumb; the trailing edge stays.
  GlideSpan _previewSpan(_DockGeometry g, double progress) {
    if (AppMotion.isReduced(context)) {
      return GlideSpan.at(g.centerOf(widget.selectedIndex));
    }
    final rest = GlideSpan.at(g.centerOf(widget.selectedIndex));
    final home = GlideSpan.at(g.centerOf(0));
    final lead = AppMotion.lineOut.transform(progress) * 0.8;
    return home.center < rest.center
        ? GlideSpan(rest.left + (home.left - rest.left) * lead, rest.right)
        : GlideSpan(rest.left, rest.right + (home.right - rest.right) * lead);
  }

  double _squashNow() {
    var squash = 1.0;
    if (_from != null && _glide.isAnimating) {
      squash = GlideSpan.squashAt(_glide.value);
    }
    if (_pulse.isAnimating) {
      // One small squash from the foot: 1 → 0.84 at 40 % → 1.
      final t = _pulse.value;
      squash *= t < 0.4
          ? 1 - 0.16 * AppMotion.lineOut.transform(t / 0.4)
          : 0.84 + 0.16 * AppMotion.lineOut.transform((t - 0.4) / 0.6);
    }
    return squash;
  }

  /// The hint's lean: out 6 dp toward the next tab by 40 %, then back.
  double _leanNow(_DockGeometry g) {
    if (!_lean.isAnimating) return 0;
    final t = _lean.value;
    final out = t < 0.4
        ? AppMotion.lineOut.transform(t / 0.4)
        : 1 - AppMotion.lineOut.transform((t - 0.4) / 0.6);
    final i = widget.selectedIndex;
    final next = i < widget.destinations.length - 1 ? i + 1 : i - 1;
    return 6 * out * (g.centerOf(next) > g.centerOf(i) ? 1 : -1);
  }

  /// The tab drawn lit: the one under a drag, Today in a back preview past
  /// 30 %, otherwise the current one.
  int get _litNow {
    final s = _scrub;
    if (s != null && !s.cancelled) return s.over;
    if (_backLit) return 0;
    return _lit;
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottom = math.max(
      MediaQuery.viewPaddingOf(context).bottom,
      AnimatedBottomNavigation.padBottom,
    );
    // The + rises 4 dp above the slots; that space comes out of the top
    // padding, so the slots sit 1 (hairline) + 6 dp below the dock's edge.
    const rise =
        AnimatedBottomNavigation.addSize - AnimatedBottomNavigation.itemHeight;
    final lit = _litNow.clamp(0, widget.destinations.length - 1);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: context.l10n.navMain,
      child: Material(
        color: line.navBg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: line.hair)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AnimatedBottomNavigation.padSide,
              1 + AnimatedBottomNavigation.padTop - rise,
              AnimatedBottomNavigation.padSide,
              bottom,
            ),
            // Labels follow large text up to 16 dp (12 dp × 4/3).
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 16 / 12,
              child: Builder(
                builder: (context) {
                  // The pill sits where a tab's column puts it: centred in
                  // the 56 dp slot with the 2 dp gap and the label under it.
                  final measure = TextPainter(
                    text: TextSpan(
                      text: widget.destinations.first.label,
                      style: NavTabItem.labelStyle(Theme.of(context), true),
                    ),
                    maxLines: 1,
                    textDirection: TextDirection.ltr,
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout();
                  final label = measure.height;
                  measure.dispose();
                  final pillTop =
                      rise +
                      (AnimatedBottomNavigation.itemHeight -
                              (GlideSpan.height + 2 + label)) /
                          2;
                  return SizedBox(
                    height: AnimatedBottomNavigation.addSize,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final g = _geometry = _DockGeometry(
                          width: constraints.maxWidth,
                          tabs: widget.destinations.length,
                          hasCenter: widget.center != null,
                          rtl: rtl,
                          pillTop: pillTop,
                        );
                        return GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          // The press point decides whether the drag is the
                          // dock's or the system's (its gesture insets).
                          dragStartBehavior: DragStartBehavior.down,
                          onHorizontalDragStart: _onDragStart,
                          onHorizontalDragUpdate: _onDragUpdate,
                          onHorizontalDragEnd: _onDragEnd,
                          onHorizontalDragCancel: _onDragEnd,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: _pill(g, line, dark),
                                ),
                              ),
                              _row(lit),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(_DockGeometry g, LineTokens line, bool dark) {
    return AnimatedBuilder(
      animation: Listenable.merge([_glide, _pulse, _lean, _back, _scrubMoved]),
      builder: (context, _) {
        var span = _spanNow(g);
        _shown = span;
        final lean = _leanNow(g);
        if (lean != 0) span = GlideSpan(span.left + lean, span.right + lean);
        return CustomPaint(
          key: const Key('nav_pill'),
          painter: GlidePainter(
            span: span,
            squash: _squashNow(),
            top: g.pillTop,
            fill: line.raised,
            bar: _scrub?.cancelled ?? false ? line.track : line.brand,
            // Dark has no shadows; a hairline keeps the pill's edge.
            border: dark ? line.hair : null,
          ),
        );
      },
    );
  }

  Widget _row(int lit) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < widget.destinations.length; i++) ...[
          if (widget.center != null && i == widget.destinations.length ~/ 2)
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: widget.center,
              ),
            ),
          Expanded(
            child: NavTabItem(
              key: widget.destinations[i].key,
              destination: widget.destinations[i],
              position: i + 1,
              count: widget.destinations.length,
              selected: i == widget.selectedIndex,
              lit: i == lit,
              paintPill: false,
              onTap: () => _onTap(i),
            ),
          ),
        ],
      ],
    );
  }
}

/// One tab of the dock or the rail: its icon in the 56 × 30 pill (`raised`
/// with a 3 dp `brand` bar at its foot when [lit]) over its label.
///
/// [selected] is what screen readers hear; [lit] is what is drawn, which
/// can lag the tap or lead it (a drag, a back preview). The rail draws its
/// own pill ([paintPill]); the dock paints one pill for all its tabs. As
/// the tab becomes current its icon plays its moment ([NavIconMoment]),
/// never on a tap of the current tab and not with reduced motion.
class NavTabItem extends StatefulWidget {
  final AppNavDestination destination;

  /// 1-based place in the bar and the number of tabs, read out as
  /// "Tab 2 of 4".
  final int position;
  final int count;
  final bool selected;
  final bool? _lit;
  final bool paintPill;
  final VoidCallback onTap;

  /// Drawn as the active tab: [selected] unless given.
  bool get lit => _lit ?? selected;

  /// The tap target's height: the dock's slot, or a rail destination.
  final double height;

  const NavTabItem({
    super.key,
    required this.destination,
    required this.position,
    required this.count,
    required this.selected,
    bool? lit,
    this.paintPill = true,
    required this.onTap,
    this.height = AnimatedBottomNavigation.itemHeight,
  }) : _lit = lit;

  /// The label's style (12 dp, 700 when lit, 600 otherwise), without its
  /// colour.
  static TextStyle labelStyle(ThemeData theme, bool lit) =>
      (theme.textTheme.labelSmall ?? const TextStyle()).copyWith(
        fontSize: 12,
        height: 1.2,
        letterSpacing: 0,
        fontWeight: lit ? FontWeight.w700 : FontWeight.w600,
      );

  @override
  State<NavTabItem> createState() => _NavTabItemState();
}

class _NavTabItemState extends State<NavTabItem>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _focused = false;

  /// The icon's moment, made the first time the tab becomes current.
  AnimationController? _moment;

  @override
  void didUpdateWidget(covariant NavTabItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = widget.selected && widget.lit;
    final was = oldWidget.selected && oldWidget.lit;
    if (now && !was && !AppMotion.isReduced(context)) {
      (_moment ??= AnimationController(
        vsync: this,
        duration: NavIconMoment.duration,
      )).forward(from: 0);
    }
  }

  @override
  void dispose() {
    _moment?.dispose();
    super.dispose();
  }

  /// The active pill (spec §3: 56 × 30, radius 15) and its brand bar.
  static const double _pillWidth = 56;
  static const double _pillHeight = 30;
  static const double _barHeight = 3;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final selected = widget.selected;
    final lit = widget.lit;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    final ink = lit ? scheme.onSurface : scheme.onSurfaceVariant;

    Widget icon = Icon(
      lit ? d.selectedIcon : d.icon,
      size: _iconSize,
      color: ink,
    );
    if (_moment case final moment?) {
      icon = AnimatedBuilder(
        animation: moment,
        child: icon,
        builder: (context, child) => NavIconMoment(
          id: d.id,
          icon: child!,
          t: moment.value,
          size: _iconSize,
          dot: line.brand,
        ),
      );
    }
    Widget pill = SizedBox(
      width: _pillWidth,
      height: _pillHeight,
      child: Center(child: icon),
    );
    if (lit && widget.paintPill) {
      pill = DecoratedBox(
        key: const Key('nav_pill'),
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(_pillHeight / 2),
          // Dark has no shadows; a hairline keeps the pill's edge.
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_pillHeight / 2),
          child: Stack(
            children: [
              pill,
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _barHeight,
                child: ColoredBox(
                  key: const Key('nav_pill_bar'),
                  color: line.brand,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (_pressed && !lit) {
      pill = DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(_pillHeight / 2),
        ),
        child: pill,
      );
    }

    // The tooltip is for long-press only: its text is the label, so in the
    // semantics tree it would be read twice. The position comes after the
    // name, as in Material's NavigationBar.
    final position = MaterialLocalizations.of(
      context,
    ).tabLabel(tabIndex: widget.position, tabCount: widget.count);
    return Semantics(
      button: true,
      selected: selected,
      label: '${d.label}\n$position',
      child: Tooltip(
        message: d.label,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: widget.onTap,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          containedInkWell: true,
          highlightShape: BoxShape.rectangle,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Container(
            height: widget.height,
            foregroundDecoration: _focused
                ? BoxDecoration(
                    border: Border.all(color: line.focus, width: 3),
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: _pressed ? 0.94 : 1,
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.micro,
                  ),
                  curve: AppMotion.lineOut,
                  child: pill,
                ),
                const SizedBox(height: 2),
                ExcludeSemantics(
                  child: DefaultTextStyle(
                    style: NavTabItem.labelStyle(
                      theme,
                      lit,
                    ).copyWith(color: ink),
                    child: Text(
                      d.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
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
}
