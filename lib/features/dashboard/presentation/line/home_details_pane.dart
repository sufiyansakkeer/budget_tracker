import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_window.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../l10n/l10n.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/presentation/widgets/money_map.dart';
import '../../domain/entities/today_expense.dart';
import '../widgets/free_to_spend_summary.dart';
import 'coming_up.dart';
import 'home_copy.dart';
import 'the_sum.dart';

/// The words the tablet Home adds (lib/l10n/, `tabletHome…`).
abstract final class TabletHomeCopy {
  static AppLocalizations get _t => L10n.current;

  /// The toggle on How it's worked out's heading row.
  static String get showMap => _t.tabletHomeShowMap;
  static String get hideMap => _t.tabletHomeHideMap;

  /// Beside "Tomorrow about ₹895.23".
  static String get ifNothingMore => _t.tabletHomeIfNothingMore;

  /// The pane, for screen readers.
  static String get details => _t.tabletHomeDetails;
}

/// What the details pane shows, by the item that opened it. Home's rows and
/// sheets build the same value for the same item, so a pick can be checked
/// against what Home lists now.
abstract final class HomePick {
  /// How it's worked out, with the budget's map open (the figure header).
  static const String working = 'working';

  static String expense(String id) => 'x:$id';

  /// "N earlier today": the expenses behind it, newest first.
  static String earlier(List<TodayExpense> expenses) =>
      'earlier:${[for (final t in expenses) t.expense.id].join(',')}';

  static String comingUp(ComingUpItem item) =>
      'c:${item.kind.name}:${item.id ?? item.title}:'
      '${item.day?.toIso8601String() ?? ''}';

  /// The earlier expenses [TodayRows] folds into one row, newest first:
  /// all but the newest two once there are more than three.
  static List<TodayExpense> earlierOf(List<TodayExpense> oldestFirst) {
    final newest = oldestFirst.reversed.toList();
    return newest.length > 3 ? newest.skip(2).toList() : const [];
  }
}

/// What the details pane shows: Home's working ([pick] null, or
/// [HomePick.working] with the budget's map open), or one item's details
/// beside it.
@immutable
class HomePaneView {
  /// Changes with every swap, so the pane knows a new view arrived.
  final int serial;
  final Object? pick;
  final String? title;
  final WidgetBuilder? builder;
  final bool mapOpen;

  /// Where the tap (or the focused opener) was, in global coordinates: the
  /// new view grows from there.
  final Offset? origin;

  /// The new view takes focus (its heading): it was opened by the user.
  final bool focus;

  const HomePaneView._({
    required this.serial,
    this.pick,
    this.title,
    this.builder,
    this.mapOpen = false,
    this.origin,
    this.focus = false,
  });

  bool get isDetail => builder != null;
}

/// The tablet Home's list and details (the spec's tablet layout): which
/// item the pane shows, where focus goes back to, and where the last tap
/// was. Owned by Home; [hasPane] only while a [HomeDetailsPane] is on
/// screen, so on a phone (or at large text) sheets open as before.
class HomeDetailsController extends ChangeNotifier {
  int _panes = 0;
  int _serial = 0;
  HomePaneView _view = const HomePaneView._(serial: 0);
  Completer<void>? _done;

  /// Where focus returns when the details close.
  FocusNode? _opener;

  /// The row the list marks as picked (null: none).
  FocusNode? _mark;

  Offset? _pointer;
  DateTime? _pointerAt;

  HomePaneView get view => _view;
  bool get hasPane => _panes > 0;
  FocusNode? get mark => _view.pick == null ? null : _mark;

  /// The controller whose pane is on screen above [context], if any.
  static HomeDetailsController? paneOf(BuildContext context) {
    final c = context
        .getInheritedWidgetOfExactType<HomeDetailsScope>()
        ?.controller;
    return c != null && c.hasPane ? c : null;
  }

  /// A pointer went down on the page (the origin of what it opens).
  void notePointer(Offset position) {
    _pointer = position;
    _pointerAt = DateTime.now();
  }

  /// The tap that just happened, or null when the last tap was a while ago
  /// (a keyboard opened it).
  Offset? get _recentPointer {
    final at = _pointerAt;
    if (at == null) return null;
    return DateTime.now().difference(at) < const Duration(seconds: 1)
        ? _pointer
        : null;
  }

  /// What opened the view: the focused row when it is where the tap was
  /// (rows take focus on a tap), or the focused element for a keyboard.
  (FocusNode?, Offset?) _openerNow() {
    final focused = FocusManager.instance.primaryFocus;
    final tap = _recentPointer;
    final rect = focused?.context?.mounted == true ? focused!.rect : null;
    if (tap != null) {
      final ok = rect != null && rect.inflate(2).contains(tap);
      return (ok ? focused : null, tap);
    }
    return (focused, rect?.center);
  }

  void _attach() => _panes++;

  void _detach() {
    _panes = math.max(0, _panes - 1);
    if (_panes > 0) return;
    // The pane went (turned, text made larger, another state): what it
    // showed goes with it.
    _done?.complete();
    _done = null;
    _opener = null;
    _mark = null;
    _view = HomePaneView._(serial: ++_serial);
  }

  /// Shows [builder]'s details, titled [title], in the pane. [mark]: the
  /// row that opened it is marked as picked in the list. Completes once
  /// they are closed or replaced.
  Future<void> show({
    required Object pick,
    required String title,
    required WidgetBuilder builder,
    bool mark = true,
  }) {
    if (_view.pick == pick && _done != null) return _done!.future;
    final (opener, origin) = _openerNow();
    _done?.complete();
    final done = _done = Completer<void>();
    // From a row in the pane (an earlier expense), focus goes back to the
    // row in the list that opened the first details.
    if (opener != null && !_inPane(opener)) {
      _opener = opener;
      _mark = mark ? opener : null;
    } else if (!mark) {
      _mark = null;
    }
    _view = HomePaneView._(
      serial: ++_serial,
      pick: pick,
      title: title,
      builder: builder,
      origin: origin,
      focus: true,
    );
    notifyListeners();
    return done.future;
  }

  /// How it's worked out with the budget's map open, its heading focused
  /// (the figure header).
  void openWorking() {
    if (_view.pick == HomePick.working) return;
    final (_, origin) = _openerNow();
    _done?.complete();
    _done = null;
    _opener = null;
    _mark = null;
    _view = HomePaneView._(
      serial: ++_serial,
      pick: HomePick.working,
      mapOpen: true,
      origin: origin,
      focus: true,
    );
    notifyListeners();
  }

  /// Back to Home's working; focus returns to what opened the details.
  void close({bool restoreFocus = true}) {
    if (_view.pick == null) return;
    final opener = _opener;
    _done?.complete();
    _done = null;
    _opener = null;
    _mark = null;
    final serial = ++_serial;
    _view = HomePaneView._(serial: serial);
    notifyListeners();
    if (!restoreFocus || opener == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Something else opened meanwhile: leave its focus alone.
      if (_view.serial != serial) return;
      if (opener.context?.mounted == true && opener.canRequestFocus) {
        opener.requestFocus();
      }
    });
  }

  bool _inPane(FocusNode node) {
    final context = node.context;
    if (context == null || !context.mounted) return false;
    return context.findAncestorWidgetOfExactType<_PaneArea>() != null;
  }

  @override
  void dispose() {
    _done?.complete();
    super.dispose();
  }
}

/// Puts Home's [HomeDetailsController] above everything Home opens.
class HomeDetailsScope extends InheritedWidget {
  final HomeDetailsController controller;

  const HomeDetailsScope({
    super.key,
    required this.controller,
    required super.child,
  });

  static HomeDetailsController? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HomeDetailsScope>()?.controller;

  @override
  bool updateShouldNotify(HomeDetailsScope old) => old.controller != controller;
}

/// Inside details shown in the pane: what "close the sheet" does there
/// (back to Home's working), so a sheet body's own actions work in both.
class HomePaneCloser extends InheritedWidget {
  final VoidCallback close;

  const HomePaneCloser({super.key, required this.close, required super.child});

  static VoidCallback? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HomePaneCloser>()?.close;

  @override
  bool updateShouldNotify(HomePaneCloser old) => false;
}

/// Marks the pane's subtree, so an opener inside it is told apart from
/// one in the list.
class _PaneArea extends StatelessWidget {
  final Widget child;

  const _PaneArea({required this.child});

  @override
  Widget build(BuildContext context) => child;
}

// ── The split ───────────────────────────────────────────────────────────────

/// The list (400 dp) and the details pane beside it, as Spending has on a
/// tablet ([AppWindow.listAndDetails]). Escape closes the details; a tap
/// anywhere is noted so what it opens grows from there.
class HomeSplit extends StatelessWidget {
  final HomeDetailsController controller;
  final Widget list;
  final Widget pane;

  const HomeSplit({
    super.key,
    required this.controller,
    required this.list,
    required this.pane,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    const listWidth = AppWindow.listPaneWidth;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): controller.close,
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => controller.notePointer(e.position),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: listWidth,
              child: AppPaneMedia(width: listWidth, atEnd: false, child: list),
            ),
            ColoredBox(
              color: context.line.hair,
              child: const SizedBox(width: 1),
            ),
            Expanded(
              child: AppPaneMedia(
                width: math.max(0, width - listWidth - 1),
                atStart: false,
                child: _PaneArea(child: pane),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The split while Home loads: the list's skeleton, and the working's
/// shapes in the pane (hidden from screen readers; the list says Loading).
class HomeSplitSkeleton extends StatelessWidget {
  const HomeSplitSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    const listWidth = AppWindow.listPaneWidth;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: listWidth,
          child: AppPaneMedia(
            width: listWidth,
            atEnd: false,
            child: const DashboardSkeleton(),
          ),
        ),
        ColoredBox(color: context.line.hair, child: const SizedBox(width: 1)),
        Expanded(
          child: AppPaneMedia(
            width: math.max(0, width - listWidth - 1),
            atStart: false,
            child: const ExcludeSemantics(
              child: Shimmer(
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(32, 28, 32, 24),
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: SizedBox(
                      width: 600,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 330, height: 30),
                          SizedBox(height: 12),
                          SkeletonBox(width: 480, height: 14),
                          SizedBox(height: 30),
                          SkeletonBox(width: 270, height: 22),
                          SizedBox(height: 14),
                          SkeletonBox(height: 360, radius: LineShapes.card),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── The pane ───────────────────────────────────────────────────────────────

/// The details pane. With nothing picked: [working], one column of up to
/// 600 dp. With an item picked: its details (up to 400 dp) beside the
/// working, or above it where the pane is too narrow for both (an open
/// foldable).
///
/// A new view grows from where it was opened: from the list's side,
/// scaled from 96 % around the tapped row's height, over [AppMotion.move]
/// on [AppMotion.lineOut] after a 40 ms beat, while the old one leaves
/// over [AppMotion.navOut] on [AppMotion.lineIn]. A pick mid-flight starts
/// the leaving view from its current opacity and transform. Reduced
/// motion: fades only.
class HomeDetailsPane extends StatefulWidget {
  final HomeDetailsController controller;

  /// Home's working column for [view] (Tomorrow, How it's worked out and
  /// its list, the notes).
  final Widget Function(BuildContext context, HomePaneView view) working;

  /// The pick is still on Home (an expense deleted elsewhere is not): a
  /// pick that isn't closes.
  final bool Function(Object pick) isLive;

  const HomeDetailsPane({
    super.key,
    required this.controller,
    required this.working,
    required this.isLive,
  });

  /// Room a detail needs beside the working: 400 + 28 + 320 dp.
  static const double besideMin = 748;
  static const double detailWidth = 400;
  static const double workingMin = 330;
  static const double workingMax = 600;

  @override
  State<HomeDetailsPane> createState() => _HomeDetailsPaneState();
}

class _HomeDetailsPaneState extends State<HomeDetailsPane>
    with TickerProviderStateMixin {
  final List<_Slot> _slots = [];

  HomeDetailsController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c._attach();
    _c.addListener(_onView);
    _slots.add(_Slot.settled(_c.view, this));
  }

  @override
  void didUpdateWidget(HomeDetailsPane old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller
        ..removeListener(_onView)
        .._detach();
      widget.controller
        .._attach()
        ..addListener(_onView);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_onView);
    _c._detach();
    for (final s in _slots) {
      s.dispose();
    }
    super.dispose();
  }

  void _onView() {
    final view = _c.view;
    final current = _slots.last;
    if (current.view.serial == view.serial || !mounted) return;
    final reduced = AppMotion.isReduced(context);
    // What is already leaving goes at once; the current view leaves from
    // where it is now.
    for (final s in _slots.where((s) => s.leaving).toList()) {
      _slots.remove(s);
      s.dispose();
    }
    final (dx, alignY) = _origin(view.origin);
    current.leave(
      reduced: reduced,
      toDx: dx == 0 ? current.dx : -dx / 2,
      toScale: dx == 0 ? 0.98 : current.scale,
      onDone: () {
        if (!mounted || !_slots.contains(current)) return;
        setState(() {
          _slots.remove(current);
          current.dispose();
        });
      },
    );
    final next = _Slot.arriving(view, this, dx: dx, alignY: alignY)
      ..arrive(reduced: reduced);
    setState(() => _slots.add(next));
  }

  /// From the list's side (16 dp) when the opener is outside the pane, and
  /// scaled around its height.
  (double, double) _origin(Offset? global) {
    final box = context.findRenderObject();
    if (global == null || box is! RenderBox || !box.hasSize) return (0, -0.8);
    final local = box.globalToLocal(global);
    final h = box.size.height;
    final y = h <= 0 ? -0.8 : (local.dy / h).clamp(0.0, 1.0) * 2 - 1;
    final dx = local.dx < 0
        ? -16.0
        : local.dx > box.size.width
        ? 16.0
        : 0.0;
    return (dx, y);
  }

  void _checkLive() {
    final pick = _c.view.pick;
    if (pick == null || pick == HomePick.working || widget.isLive(pick)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _c.view.pick == pick) _c.close(restoreFocus: false);
    });
  }

  Widget _content(BuildContext context, HomePaneView view) {
    final working = widget.working(context, view);
    if (!view.isDetail) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(32, 0, 32, 24),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: HomeDetailsPane.workingMax,
            ),
            child: working,
          ),
        ),
      );
    }
    final detail = _PaneDetail(view: view, onClose: _c.close);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 6, 24, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < HomeDetailsPane.besideMin) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: HomeDetailsPane.detailWidth,
                  ),
                  child: detail,
                ),
                const SizedBox(height: 28),
                working,
              ],
            );
          }
          // The working keeps about 330 dp of text; the detail gives up
          // what it must, down from 400 dp.
          final detailWidth = math.min(
            HomeDetailsPane.detailWidth,
            constraints.maxWidth - 14 - 1 - 28 - HomeDetailsPane.workingMin,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: detailWidth, child: detail),
              const SizedBox(width: 14),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(color: context.line.hair),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 28),
                    child: working,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _checkLive();
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: TabletHomeCopy.details,
      child: Stack(
        children: [
          for (final s in _slots)
            Positioned.fill(
              key: ValueKey(s.view.serial),
              child: s.wrap(
                SingleChildScrollView(
                  primary: false,
                  child: _content(context, s.view),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One view in the pane, arriving or leaving.
class _Slot {
  final HomePaneView view;
  final AnimationController _c;
  bool leaving = false;

  double _dx0 = 0;
  double _alignY = -0.8;
  double _beat = 0;
  bool _reduced = false;

  // Leaving: from where it was, to where it goes.
  double _fromOpacity = 1;
  double _fromDx = 0;
  double _fromScale = 1;
  double _toDx = 0;
  double _toScale = 1;

  _Slot._(this.view, TickerProvider vsync)
    : _c = AnimationController(vsync: vsync);

  factory _Slot.settled(HomePaneView view, TickerProvider vsync) =>
      _Slot._(view, vsync).._c.value = 1;

  factory _Slot.arriving(
    HomePaneView view,
    TickerProvider vsync, {
    required double dx,
    required double alignY,
  }) => _Slot._(view, vsync)
    .._dx0 = dx
    .._alignY = alignY;

  /// 40 ms beat, then [AppMotion.move] on [AppMotion.lineOut].
  void arrive({required bool reduced}) {
    _reduced = reduced;
    const beat = Duration(milliseconds: 40);
    final total = reduced
        ? const Duration(milliseconds: 120)
        : beat + AppMotion.move;
    _beat = reduced ? 0 : beat.inMicroseconds / total.inMicroseconds;
    _c
      ..duration = total
      ..forward(from: 0);
  }

  double get _e {
    if (leaving) return 0;
    final t = ((_c.value - _beat) / (1 - _beat)).clamp(0.0, 1.0);
    return AppMotion.lineOut.transform(t);
  }

  double get _k => AppMotion.lineIn.transform(_c.value);

  double get opacity =>
      leaving ? lerpDouble(_fromOpacity, 0, _k)! : (_c.value >= 1 ? 1 : _e);

  double get dx => leaving
      ? lerpDouble(_fromDx, _toDx, _k)!
      : (_reduced ? 0 : _dx0 * (1 - _e));

  double get scale => leaving
      ? lerpDouble(_fromScale, _toScale, _k)!
      : (_reduced ? 1 : 0.96 + 0.04 * _e);

  /// Leaves from its current opacity and transform over
  /// [AppMotion.navOut] on [AppMotion.lineIn].
  void leave({
    required bool reduced,
    required double toDx,
    required double toScale,
    required VoidCallback onDone,
  }) {
    _fromOpacity = opacity;
    _fromDx = dx;
    _fromScale = scale;
    _toDx = reduced ? _fromDx : toDx;
    _toScale = reduced ? _fromScale : toScale;
    leaving = true;
    _c
      ..stop()
      ..duration = AppMotion.navOut;
    _c.forward(from: 0).whenCompleteOrCancel(onDone);
  }

  Widget wrap(Widget child) {
    final animated = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: child,
        builder: (context, child) {
          final ax = _dx0 < 0
              ? -1.0
              : _dx0 > 0
              ? 1.0
              : 0.0;
          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment(ax, _alignY),
              transform: Matrix4.translationValues(dx, 0, 0)
                ..scale(scale, scale, 1.0),
              child: child,
            ),
          );
        },
      ),
    );
    if (!leaving) return animated;
    return IgnorePointer(
      child: ExcludeFocus(child: ExcludeSemantics(child: animated)),
    );
  }

  bool _disposed = false;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _c.dispose();
  }
}

/// An item's details in the pane: its title (a heading that takes focus
/// as it opens) and Close, then the sheet's own body ([HomePaneCloser]
/// makes the body's "close" come back here).
class _PaneDetail extends StatefulWidget {
  final HomePaneView view;
  final VoidCallback onClose;

  const _PaneDetail({required this.view, required this.onClose});

  @override
  State<_PaneDetail> createState() => _PaneDetailState();
}

class _PaneDetailState extends State<_PaneDetail> {
  final FocusNode _heading = FocusNode(debugLabel: 'pane details heading');

  @override
  void initState() {
    super.initState();
    if (widget.view.focus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _heading.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _heading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final title = widget.view.title ?? '';
    return Column(
      key: const Key('homePaneDetail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Expanded(
                child: Focus(
                  focusNode: _heading,
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      semanticsLabel: CurrencyFormatter.speechLabel(title),
                      style: LineType.sheetTitle.copyWith(color: ink),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const Key('homePaneClose'),
                tooltip: HomeCopy.close,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.close_rounded, size: 22),
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),
        HomePaneCloser(
          close: widget.onClose,
          child: Builder(builder: widget.view.builder!),
        ),
      ],
    );
  }
}

// ── The selected row ─────────────────────────────────────────────────────────

/// The row whose details the pane shows: a `raised` wash behind it and a
/// 3 dp bar at its start. Between picks the bar glides to the new row and
/// stretches on its leading edge (squash and stretch, 220 ms on
/// [AppMotion.lineOut]); a pick mid-glide starts from where the bar is.
/// Reduced motion: it moves at once. Painted behind [child], which keeps
/// its own layer.
class HomePickBar extends StatefulWidget {
  final HomeDetailsController controller;
  final Widget child;

  const HomePickBar({super.key, required this.controller, required this.child});

  @override
  State<HomePickBar> createState() => _HomePickBarState();
}

class _HomePickBarState extends State<HomePickBar>
    with TickerProviderStateMixin {
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final AnimationController _shown = AnimationController(
    vsync: this,
    duration: AppMotion.micro,
  );
  final GlobalKey _box = GlobalKey(debugLabel: 'pick bar');

  /// Ticks when the bar moves without a glide, to repaint it.
  final ValueNotifier<int> _moved = ValueNotifier(0);

  Rect? _from;
  Rect? _to;
  int _serial = -1;
  bool _queued = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_queue);
  }

  @override
  void didUpdateWidget(HomePickBar old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_queue);
      widget.controller.addListener(_queue);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_queue);
    _glide.dispose();
    _shown.dispose();
    _moved.dispose();
    super.dispose();
  }

  /// Measured after layout: the rows may have moved.
  void _queue() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (mounted) _measure();
    });
  }

  Rect? _target() {
    final node = widget.controller.mark;
    final context = node?.context;
    final me = _box.currentContext?.findRenderObject();
    if (context == null || !context.mounted || me is! RenderBox) return null;
    // Only a row in this list.
    if (context.findAncestorStateOfType<_HomePickBarState>() != this) {
      return null;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: me);
    return topLeft & box.size;
  }

  Rect? get _now {
    final to = _to;
    if (to == null) return null;
    final from = _from;
    if (from == null || !_glide.isAnimating) return to;
    return Rect.lerp(from, to, AppMotion.lineOut.transform(_glide.value));
  }

  void _show(bool reduced) {
    if (reduced) {
      _shown.value = 1;
    } else {
      _shown.forward();
    }
  }

  void _measure() {
    final target = _target();
    final reduced = AppMotion.isReduced(context);
    if (target == null) {
      if (reduced) {
        _shown.value = 0;
      } else {
        _shown.reverse();
      }
      return;
    }
    final serial = widget.controller.view.serial;
    final newPick = serial != _serial;
    _serial = serial;
    if (target == _to) return _show(reduced);
    final hidden = _to == null || _shown.value == 0;
    if (hidden || reduced || !newPick) {
      // First mark, or the rows moved under it: in place (a glide in
      // flight keeps going, to the row's new place).
      if (_glide.isAnimating && !hidden && !reduced) {
        _to = target;
      } else {
        _glide.stop();
        _from = null;
        _to = target;
      }
      _moved.value++;
      return _show(reduced);
    }
    // A new pick: from where the bar is now, mid-glide included.
    _from = _now;
    _to = target;
    _glide.forward(from: 0);
    _show(reduced);
  }

  @override
  Widget build(BuildContext context) {
    _queue();
    return CustomPaint(
      key: _box,
      painter: _PickBarPainter(
        state: this,
        repaint: Listenable.merge([_glide, _shown, _moved]),
        wash: context.line.raised,
        bar: Theme.of(context).colorScheme.onSurface,
        rtl: Directionality.of(context) == TextDirection.rtl,
      ),
      child: RepaintBoundary(child: widget.child),
    );
  }
}

class _PickBarPainter extends CustomPainter {
  final _HomePickBarState state;
  final Color wash;
  final Color bar;
  final bool rtl;

  _PickBarPainter({
    required this.state,
    required Listenable repaint,
    required this.wash,
    required this.bar,
    required this.rtl,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = state._now;
    final shown = state._shown.value;
    if (rect == null || shown <= 0) return;
    final row = Rect.fromLTRB(
      rect.left - 12,
      rect.top,
      rect.right + 12,
      rect.bottom,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(row, const Radius.circular(10)),
      Paint()..color = wash.withValues(alpha: wash.a * shown),
    );
    // Stretched on the leading edge mid-glide, settling at the end.
    var top = row.top;
    var height = row.height;
    final from = state._from;
    final to = state._to;
    if (from != null && to != null && state._glide.isAnimating) {
      final dy = to.top - from.top;
      final stretch = math.min(dy.abs(), 240) / math.max(to.height, 1) * 0.4;
      final m = 1 + stretch * math.sin(math.pi * state._glide.value);
      final grown = height * m;
      if (dy < 0) top = top + height - grown;
      height = grown;
    }
    const w = 3.0;
    final x = rtl ? row.right - 4 - w : row.left + 4;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, top + 8, w, math.max(0, height - 16)),
        const Radius.circular(2),
      ),
      Paint()..color = bar.withValues(alpha: bar.a * shown),
    );
  }

  @override
  bool shouldRepaint(_PickBarPainter old) =>
      old.wash != wash || old.bar != bar || old.rtl != rtl;
}

// ── Home's working, in the pane and in the band ────────────────────────────

/// The pane's default (the spec's tablet Home): Tomorrow, with its
/// condition beside it, and the forecast; then How it's worked out, its
/// "Show the budget's map" toggle on the same row, directly above its list;
/// then the notes. Over today it opens on the heading (Tomorrow is said
/// under the map), and the forecast follows the list.
class HomeWorkingColumn extends StatefulWidget {
  final SafeToSpendEntity entity;

  /// The change since yesterday, closing the notes.
  final String? changeLine;

  /// The budget's map shows from the start (the figure header opened it).
  final bool mapOpen;

  /// The heading takes focus as it opens.
  final bool focusHeading;

  /// After the notes: Home's notices and the notification offer.
  final List<Widget> after;

  const HomeWorkingColumn({
    super.key,
    required this.entity,
    this.changeLine,
    this.mapOpen = false,
    this.focusHeading = false,
    this.after = const [],
  });

  @override
  State<HomeWorkingColumn> createState() => _HomeWorkingColumnState();
}

class _HomeWorkingColumnState extends State<HomeWorkingColumn> {
  final FocusNode _heading = FocusNode(debugLabel: 'working heading');
  late bool _mapOpen = widget.mapOpen;
  bool _toggled = false;

  @override
  void initState() {
    super.initState();
    if (widget.focusHeading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _heading.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _heading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entity;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final over = e.overToday > 0;
    final sum = TheSum(entity: e, condition: true);
    final heading = Padding(
      padding: EdgeInsets.only(top: over ? 6 : 14),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        children: [
          Focus(
            key: const Key('paneWorkingHeading'),
            focusNode: _heading,
            child: Semantics(
              header: true,
              child: Text(
                HomeCopy.howWorkedOut,
                style: LineType.heading.copyWith(color: ink),
              ),
            ),
          ),
          LineTextLink(
            key: const Key('paneMapToggle'),
            label: _mapOpen ? TabletHomeCopy.hideMap : TabletHomeCopy.showMap,
            onTap: () => setState(() {
              _mapOpen = !_mapOpen;
              _toggled = true;
            }),
          ),
        ],
      ),
    );
    final map = !_mapOpen
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 14),
            child: _RiseIn(
              play: _toggled,
              child: MoneyMap(key: const Key('paneMoneyMap'), safeToSpend: e),
            ),
          );
    final card = Padding(
      padding: const EdgeInsets.only(top: 2),
      child: WorkingCard(entity: e),
    );
    final notes = Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 34 * 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              HomeCopy.workingNote,
              style: LineType.body.copyWith(color: muted),
            ),
            if (widget.changeLine case final note?)
              Padding(
                key: const Key('changeLine'),
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  note,
                  semanticsLabel: CurrencyFormatter.speechLabel(note),
                  style: LineType.body.copyWith(color: muted),
                ),
              ),
          ],
        ),
      ),
    );
    return Column(
      key: const Key('homeWorkingColumn'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!over) sum,
        heading,
        map,
        card,
        if (over) sum,
        notes,
        ...widget.after,
      ],
    );
  }
}

/// The working in a surface card, as Plan → Budget shows it.
class WorkingCard extends StatelessWidget {
  final SafeToSpendEntity entity;

  const WorkingCard({super.key, required this.entity});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(LineShapes.card),
        border: dark ? Border.all(color: context.line.hair) : null,
      ),
      child: SafeToSpendWorkingList(entity: entity, showNote: false),
    );
  }
}

/// A portrait tablet's end of Home (medium width): Tomorrow and the notes
/// beside How it's worked out and its list. Details open as sheets there.
class HomeWorkingBand extends StatelessWidget {
  final SafeToSpendEntity entity;
  final String? changeLine;

  const HomeWorkingBand({super.key, required this.entity, this.changeLine});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final note = changeLine;
    return Row(
      key: const Key('homeWorkingBand'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TheSum(entity: entity, condition: true),
              Text(
                HomeCopy.workingNote,
                style: LineType.body.copyWith(color: muted),
              ),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    note,
                    semanticsLabel: CurrencyFormatter.speechLabel(note),
                    style: LineType.body.copyWith(color: muted),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 26),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: ink, width: 2)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        HomeCopy.howWorkedOut,
                        style: LineType.heading.copyWith(color: ink),
                      ),
                    ),
                    const SizedBox(height: 8),
                    WorkingCard(entity: entity),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The budget's map opening: 6 dp down to its place and in, over
/// [AppMotion.move] on [AppMotion.lineOut]; reduced motion, a 120 ms fade.
class _RiseIn extends StatefulWidget {
  final bool play;
  final Widget child;

  const _RiseIn({required this.play, required this.child});

  @override
  State<_RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<_RiseIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.play || _c.isAnimating || _c.value > 0) {
      if (!widget.play) _c.value = 1;
      return;
    }
    final reduced = AppMotion.isReduced(context);
    _c
      ..duration = reduced ? const Duration(milliseconds: 120) : AppMotion.move
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.isReduced(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final e = AppMotion.lineOut.transform(_c.value);
          return Opacity(
            opacity: e,
            child: Transform.translate(
              offset: Offset(0, reduced ? 0 : -6 * (1 - e)),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
