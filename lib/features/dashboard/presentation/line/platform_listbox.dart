import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/line_tokens.dart';
import 'line_copy.dart';
import 'line_direction.dart';
import 'line_geometry.dart';

/// The keyboard route over the platform (spec §2.6): one focusable listbox,
/// [platformWidth] × 48, whose options are today's pieces. Focusing it
/// selects the first; Right/Down and Left/Up move (clamped; right to left,
/// Left moves on and Right back, as the pieces run), Home and End
/// jump, Enter or Space opens the active one. Semantics announce the active
/// option as the value. Pointer taps on a piece open it too (a shortcut;
/// the rows are the main accessible path).
class PlatformListbox extends StatefulWidget {
  static const double height = 48;

  /// How far the listbox reaches above the row.
  static const double reach = 11;

  final LineGeometry geometry;
  final LineCopy copy;
  final ValueChanged<String>? onExpense;

  const PlatformListbox({
    super.key,
    required this.geometry,
    required this.copy,
    this.onExpense,
  });

  @override
  State<PlatformListbox> createState() => _PlatformListboxState();
}

class _MoveIntent extends Intent {
  final int by;
  const _MoveIntent(this.by);
}

class _EdgeIntent extends Intent {
  final bool last;
  const _EdgeIntent({required this.last});
}

class _OpenIntent extends Intent {
  const _OpenIntent();
}

class _PlatformListboxState extends State<PlatformListbox> {
  final FocusNode _node = FocusNode(debugLabel: 'platform listbox');
  int _active = 0;
  bool _focused = false;
  bool _highlight = false;

  List<PlatformPiece> get _options => [
    for (final p in widget.geometry.pieces)
      if (!p.isDraft && p.expenseId != null) p,
  ];

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _move(int to) {
    final n = _options.length;
    if (n == 0) return;
    setState(() => _active = to.clamp(0, n - 1));
  }

  void _open([String? id]) {
    final options = _options;
    if (options.isEmpty) return;
    final target =
        id ?? options[_active.clamp(0, options.length - 1)].expenseId;
    if (target != null) widget.onExpense?.call(target);
  }

  static const _shortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowRight): _MoveIntent(1),
    SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(1),
    SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(-1),
    SingleActivator(LogicalKeyboardKey.home): _EdgeIntent(last: false),
    SingleActivator(LogicalKeyboardKey.end): _EdgeIntent(last: true),
    SingleActivator(LogicalKeyboardKey.enter): _OpenIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): _OpenIntent(),
    SingleActivator(LogicalKeyboardKey.space): _OpenIntent(),
  };

  /// Right to left the pieces run leftwards, so Left moves on.
  static const _shortcutsRtl = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveIntent(1),
    SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(1),
    SingleActivator(LogicalKeyboardKey.arrowRight): _MoveIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(-1),
    SingleActivator(LogicalKeyboardKey.home): _EdgeIntent(last: false),
    SingleActivator(LogicalKeyboardKey.end): _EdgeIntent(last: true),
    SingleActivator(LogicalKeyboardKey.enter): _OpenIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): _OpenIntent(),
    SingleActivator(LogicalKeyboardKey.space): _OpenIntent(),
  };

  @override
  Widget build(BuildContext context) {
    final g = widget.geometry;
    final options = _options;
    final active = options.isEmpty
        ? null
        : options[_active.clamp(0, options.length - 1)];
    final i = options.isEmpty ? 0 : _active.clamp(0, options.length - 1);
    String? labelAt(int k) => options.isEmpty
        ? null
        : widget.copy.optionLabel(
            options[k.clamp(0, options.length - 1)].expenseId!,
          );
    final line = context.line;
    final ground = Theme.of(context).scaffoldBackgroundColor;
    final direction = Directionality.of(context);
    return Semantics(
      container: true,
      focusable: true,
      focused: _focused,
      label: widget.copy.listboxLabel,
      value: labelAt(i),
      increasedValue: labelAt(i + 1),
      decreasedValue: labelAt(i - 1),
      onIncrease: () => _move(_active + 1),
      onDecrease: () => _move(_active - 1),
      onTap: _open,
      child: SizedBox(
        width: g.platformWidth,
        height: PlatformListbox.height,
        child: FocusableActionDetector(
          focusNode: _node,
          shortcuts: direction == TextDirection.ltr
              ? _shortcuts
              : _shortcutsRtl,
          actions: {
            _MoveIntent: CallbackAction<_MoveIntent>(
              onInvoke: (i) => _move(_active + i.by),
            ),
            _EdgeIntent: CallbackAction<_EdgeIntent>(
              onInvoke: (i) => _move(i.last ? options.length - 1 : 0),
            ),
            _OpenIntent: CallbackAction<_OpenIntent>(onInvoke: (_) => _open()),
          },
          onFocusChange: (focused) => setState(() {
            _focused = focused;
            if (focused) _active = 0;
          }),
          onShowFocusHighlight: (on) => setState(() => _highlight = on),
          child: ExcludeSemantics(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final p in options)
                  PositionedDirectional(
                    start: p.x,
                    top: 15,
                    width: p.width,
                    height: 18,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _open(p.expenseId),
                    ),
                  ),
                if (_focused && _highlight)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _FocusPainter(
                          active: active,
                          focus: line.focus,
                          ground: ground,
                          direction: direction,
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
}

/// A 3 dp focus box around the platform, and a ring with a ground gap
/// around the active piece.
class _FocusPainter extends CustomPainter {
  final PlatformPiece? active;
  final Color focus;
  final Color ground;
  final TextDirection direction;

  const _FocusPainter({
    required this.active,
    required this.focus,
    required this.ground,
    required this.direction,
  });

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paint(canvas, size));

  void _paint(Canvas canvas, Size size) {
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-5, 9, size.width + 5, size.height - 9).inflate(1.5),
        const Radius.circular(10),
      ),
      stroke(focus, 3),
    );
    final a = active;
    if (a != null) {
      final r = Rect.fromLTWH(a.x, 15, a.width, 18);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(1), const Radius.circular(3)),
        stroke(ground, 2),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(3.5), const Radius.circular(4)),
        stroke(focus, 3),
      );
    }
  }

  @override
  bool shouldRepaint(_FocusPainter old) =>
      old.active != active ||
      old.focus != focus ||
      old.ground != ground ||
      old.direction != direction;
}
