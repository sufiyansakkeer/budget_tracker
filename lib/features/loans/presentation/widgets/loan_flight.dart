import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';
import 'loan_mark.dart';
import 'loan_row.dart';
import 'loan_stop.dart';

/// Where a loan added from a list comes down. The list owns one, holds it
/// [open] while its form is up, and keeps the new row's place empty while
/// the loan is [away].
class LoanLanding extends ChangeNotifier {
  /// The list the form on screen was opened from; null when it was opened
  /// from elsewhere, and then nothing flies.
  static LoanLanding? open;

  /// How wide the list's rows are, to set the flying one the same.
  double width = 0;

  GlobalKey _target = GlobalKey();
  String? _id;
  bool _away = false;
  bool _fades = false;
  bool _rowLate = false;
  bool _disposed = false;

  /// On the new row's stop.
  GlobalKey get target => _target;

  /// The loan that flies, or flew last.
  String? get id => _id;
  bool get away => _away;

  /// It never got here: its row fades in instead.
  bool get fades => _fades;

  /// The same, and the list has no row for it yet: that arrives when it
  /// comes.
  bool get rowLate => _rowLate;

  /// The late row is there.
  void arrived() => _rowLate = false;

  void depart(String id) {
    _target = GlobalKey();
    _id = id;
    _away = true;
    _fades = _rowLate = false;
    notifyListeners();
  }

  void land({bool fades = false}) {
    if (!_away || _disposed) return;
    _away = false;
    _fades = fades;
    _rowLate = fades && _target.currentContext == null;
    notifyListeners();
  }

  /// The row's place on screen while it can be landed on: laid out and
  /// wholly in view.
  Rect? get place {
    final context = _disposed ? null : _target.currentContext;
    final box = context?.findRenderObject();
    if (context == null || box is! RenderBox) return null;
    if (!box.attached || !box.hasSize) return null;
    final view = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (view is! RenderBox || !view.hasSize) return null;
    final row = box.localToGlobal(Offset.zero) & box.size;
    final top = view.localToGlobal(Offset.zero).dy;
    // A keyboard on its way down still shortens the page.
    final keyboard = MediaQueryData.fromView(View.of(context));
    final bottom =
        top +
        view.size.height -
        MediaQuery.paddingOf(context).bottom +
        keyboard.viewInsets.bottom;
    return row.top < top - 1 || row.bottom > bottom + 1 ? null : row;
  }

  @override
  void dispose() {
    _disposed = true;
    if (identical(open, this)) open = null;
    super.dispose();
  }
}

/// Where the parts of a new loan are on its form, on screen.
class LoanLift {
  final Rect ring;

  /// The typed name and amount, and the size each is set in.
  final (Rect, double)? name;
  final (Rect, double)? amount;

  const LoanLift({required this.ring, this.name, this.amount});
}

/// A new loan on its way from the form to its place in the list: the due
/// ring lifts off as a card, the name and amount typed gather on it, and it
/// comes down on its row as the form closes behind it.
///
/// It is drawn over the pages and only drawn: taps go through, and the row
/// itself is what a screen reader hears. A touch, a row that isn't in view
/// or a list that is gone ends it: the card fades and the row fades in.
class LoanFlight extends StatefulWidget {
  final LoanLanding landing;
  final LoanLedger loan;
  final LoanLift from;

  /// The card is on screen in the ring's place: the form lets go of its own.
  final VoidCallback onLifted;
  final VoidCallback onDone;

  const LoanFlight._({
    required this.landing,
    required this.loan,
    required this.from,
    required this.onLifted,
    required this.onDone,
  });

  static const int _liftMs = 60;
  static const int _travelMs = 235;
  static const int _landMs = _liftMs + _travelMs;
  static const int _totalMs = _landMs + 160;

  /// How long the card waits for its row before it gives up.
  static const Duration _patience = Duration(milliseconds: 250);

  /// When a notice may come up: once the card is down.
  static const Duration beforeNotice = Duration(milliseconds: 460);

  static void launch(
    OverlayState overlay, {
    required LoanLanding landing,
    required LoanLedger loan,
    required LoanLift from,
    required VoidCallback onLifted,
  }) {
    landing.depart(loan.loan.id);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => LoanFlight._(
        landing: landing,
        loan: loan,
        from: from,
        onLifted: onLifted,
        onDone: () {
          entry.remove();
          entry.dispose();
        },
      ),
    );
    overlay.insert(entry);
  }

  @override
  State<LoanFlight> createState() => _LoanFlightState();
}

class _LoanFlightState extends State<LoanFlight> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: LoanFlight._totalMs),
  );

  /// The card giving up.
  late final AnimationController _gone = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
  );

  final GlobalKey _name = GlobalKey();
  final GlobalKey _figure = GlobalKey();
  late double _width = widget.landing.width;

  /// How far each part starts from its place on the card, how much larger,
  /// and the point it grows from.
  (Offset, double, Offset)? _nameFrom;
  (Offset, double, Offset)? _figureFrom;

  /// Measured, and so on screen.
  bool _shown = false;
  bool _landed = false;
  bool _over = false;

  /// The row's place when last seen.
  Rect? _place;
  Duration? _waitingSince;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(_onTick)
      ..addStatusListener((status) {
        // The lift completes too.
        if (status == AnimationStatus.completed && _landed) _end();
      });
    _gone.addStatusListener((status) {
      if (status == AnimationStatus.completed) _end();
    });
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    SchedulerBinding.instance.addPostFrameCallback((_) => _lift());
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _c.dispose();
    _gone.dispose();
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) _giveUp();
  }

  double get _ms => _c.value * LoanFlight._totalMs;

  /// The part of the flight that begins at [delay] and takes [length] ms.
  double _part(int delay, int length, [Curve curve = Curves.linear]) =>
      curve.transform(((_ms - delay) / length).clamp(0, 1).toDouble());

  Animation<double> _on(double Function() value) =>
      _c.drive(Animatable.fromCallback((_) => value()));

  // ── The flight ─────────────────────────────────────────────────────────

  /// Laid out once unseen, to know where each part starts; then it takes
  /// the ring's place.
  void _lift() {
    if (!mounted || _over) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (widget.from.name case (final rect, final size)) {
      final box = _name.currentContext!.findRenderObject()! as RenderBox;
      final at = Offset(rtl ? box.size.width : 0, box.size.height / 2);
      _nameFrom = (
        (rtl ? rect.centerRight : rect.centerLeft) - box.localToGlobal(at),
        size / 15,
        at,
      );
    }
    if (widget.from.amount case (final rect, final size)) {
      final box = _figure.currentContext!.findRenderObject()!;
      if (box is RenderParagraph) {
        final loud = LoanCopy.standing(widget.loan).loud!;
        final start = box.text.toPlainText().indexOf(loud);
        final boxes = box.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + loud.length),
        );
        if (boxes.isNotEmpty) {
          final at = boxes
              .map((b) => b.toRect())
              .reduce((a, b) => a.expandToInclude(b))
              .center;
          _figureFrom = (rect.center - box.localToGlobal(at), size / 15, at);
        }
      }
    }
    setState(() => _shown = true);
    widget.onLifted();
    _c
        .animateTo(
          LoanFlight._liftMs / LoanFlight._totalMs,
          duration: const Duration(milliseconds: LoanFlight._liftMs),
        )
        .whenComplete(_go);
  }

  /// Off to its row, once the list has made one.
  void _go() {
    if (!mounted || _over) return;
    final place = widget.landing.place;
    if (place == null) {
      SchedulerBinding.instance.scheduleFrameCallback((now) {
        final since = _waitingSince ??= now;
        now - since > LoanFlight._patience ? _giveUp() : _go();
      });
      return;
    }
    _place = place;
    if ((place.width - _width).abs() > 0.5) {
      setState(() => _width = place.width);
    }
    _c.animateTo(
      1,
      duration: const Duration(
        milliseconds: LoanFlight._totalMs - LoanFlight._liftMs,
      ),
    );
  }

  void _onTick() {
    if (_over || _landed || _place == null) return;
    if (_ms >= LoanFlight._landMs) {
      _landed = true;
      widget.landing.land();
    } else if (widget.landing.place == null) {
      _giveUp();
    }
  }

  /// The card fades where it is and the row fades in at its place.
  void _giveUp() {
    if (_over || !mounted) return;
    _over = true;
    _c.stop();
    widget.landing.land(fades: true);
    _shown ? _gone.forward() : _end();
  }

  bool _ended = false;
  void _end() {
    if (_ended) return;
    _ended = _over = true;
    widget.landing.land();
    widget.onDone();
  }

  // ── Drawing ────────────────────────────────────────────────────────────

  /// The card's top start corner before it moves: its ring on the form's.
  Offset _start(bool rtl) => Offset(
    rtl ? widget.from.ring.right - _width : widget.from.ring.left,
    widget.from.ring.top - LoanRow.markTop,
  );

  /// Read as it paints, so the card follows a page still sliding in.
  Offset _travel(Offset start) {
    final up = Offset(0, -9 * _part(0, LoanFlight._liftMs, AppMotion.lineOut));
    final place = _place;
    if (place == null) return up;
    final now = _over ? place : widget.landing.place ?? place;
    _place = now;
    return Offset.lerp(
      up,
      now.topLeft - start,
      _part(LoanFlight._liftMs, LoanFlight._travelMs, AppMotion.lineInOut),
    )!;
  }

  static const Curve _gathers = Cubic(0.3, 0.7, 0.2, 1);

  Widget _gather((Offset, double, Offset)? from, Widget child) {
    if (from == null) return child;
    final (offset, scale, at) = from;
    return MatrixTransition(
      animation: _c,
      alignment: Alignment.topLeft,
      onTransform: (_) {
        final left = 1 - _part(0, 130, _gathers);
        final size = 1 + (scale - 1) * left;
        return Matrix4.translationValues(
          offset.dx * left + at.dx * (1 - size),
          offset.dy * left + at.dy * (1 - size),
          0,
        )..multiply(Matrix4.diagonal3Values(size, size, 1));
      },
      child: child,
    );
  }

  Widget _around(LoanRowPart part, Widget child) => switch (part) {
    LoanRowPart.name => _gather(
      _nameFrom,
      KeyedSubtree(key: _name, child: child),
    ),
    LoanRowPart.amount => Stack(
      alignment: AlignmentDirectional.topEnd,
      children: [
        FadeTransition(
          opacity: _on(() => _part(120, 100)),
          child: LoanRow.standing(context, widget.loan, figure: false),
        ),
        _gather(
          _figureFrom,
          KeyedSubtree(
            key: _figure,
            child: LoanRow.standing(context, widget.loan, words: false),
          ),
        ),
      ],
    ),
    LoanRowPart.rest => FadeTransition(
      opacity: _on(() => _part(105, 90)),
      child: child,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final start = _start(rtl);
    const land = LoanFlight._landMs;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ExcludeFocus(
          child: Visibility.maintain(
            visible: _shown,
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                children: [
                  Positioned(
                    left: start.dx,
                    top: start.dy,
                    width: _width,
                    child: FadeTransition(
                      opacity: ReverseAnimation(_gone),
                      child: PaintShift(
                        animation: _c,
                        offset: (_) => _travel(start),
                        child: RepaintBoundary(
                          child: ScaleTransition(
                            scale: _on(
                              () =>
                                  1 +
                                  0.015 *
                                      (_part(
                                            0,
                                            LoanFlight._liftMs,
                                            AppMotion.lineOut,
                                          ) -
                                          _part(land, 120, AppMotion.lineOut)),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                PositionedDirectional(
                                  start: -8,
                                  end: -8,
                                  top: 0,
                                  bottom: 2,
                                  child: FadeTransition(
                                    opacity: _on(
                                      () => _part(0, 50) - _part(land + 60, 90),
                                    ),
                                    child: DecoratedBox(
                                      key: const Key('loanFlightCard'),
                                      decoration: BoxDecoration(
                                        color: dark
                                            ? line.raised
                                            : theme.colorScheme.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: line.track,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                LoanStop(
                                  markTop: LoanRow.markTop,
                                  before: null,
                                  after: null,
                                  mark: ScaleTransition(
                                    scale: _on(() {
                                      final pop = _part(land, 160);
                                      return 1 + 0.14 * 4 * pop * (1 - pop);
                                    }),
                                    child: LoanMark(
                                      LoanMarkKind.of(widget.loan),
                                    ),
                                  ),
                                  child: LoanRow(
                                    ledger: widget.loan,
                                    marked: false,
                                    onOpen: () {},
                                    onRecord: () {},
                                    around: _around,
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}
