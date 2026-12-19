import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import 'line_copy.dart';
import 'line_direction.dart';
import 'line_geometry.dart';
import 'line_labels.dart';
import 'line_motion.dart';
import 'line_row_layout.dart';
import 'line_stop.dart';
import 'new_period_handover.dart';
import 'platform_listbox.dart';
import 'platform_painter.dart';
import 'stop_list.dart';

/// Home's row (spec §2): the stop labels above, the platform and the line
/// ([PlatformPainter]), the bracket's words and the dated groups below.
///
/// The stop **label groups** are the buttons (ruling R2): each is its own
/// rect, at least 48 × 48, reaching to the line's centre so it covers its
/// mark. Above and below targets meet at the line's centre, and targets in
/// a tier never overlap (their shared edge is moved, each keeping 48 dp),
/// so no tap lands on two stops. When labels would collide, a target can't
/// keep 48 dp, or text is scaled 1.5× or more, the row drops its labels
/// (keeping "Then N days" and the dates under the row) and lists every
/// stop under it instead ([StopList]); each list entry is then the button.
class LineRow extends StatelessWidget {
  final LineGeometry geometry;
  final LineCopy copy;

  /// A piece was tapped or opened from the listbox: its expense id.
  final ValueChanged<String>? onExpense;

  /// A stop's label group (or its list entry) was tapped.
  final ValueChanged<StopMark>? onStops;

  /// The motion in flight ([AnimatedLineRow]); null draws at rest.
  final LinePlayback? playback;

  /// The day has closed: the bracket's words say "Closed ₹568.18 under".
  final bool closing;

  /// Home: the stops' shapes only, no labels and no stop
  /// buttons around the row; Home's Coming up list names each stop.
  final bool shapesOnly;

  final bool _preview;

  const LineRow({
    super.key,
    required this.geometry,
    required this.copy,
    this.onExpense,
    this.onStops,
    this.playback,
    this.closing = false,
    this.shapesOnly = false,
  }) : _preview = false;

  /// The map alone ([LineGeometry.map] with a draft), as a picture with
  /// the row's words as its label: the Add sheet's preview (spec §2.11).
  /// [playback] moves its marks as the draft changes.
  const LineRow.preview({
    super.key,
    required this.geometry,
    required this.copy,
    this.playback,
  }) : onExpense = null,
       onStops = null,
       closing = false,
       shapesOnly = false,
       _preview = true;

  /// Key of a stop's button: `lineStop_2026-12-15`.
  static Key stopKey(DateTime day) => Key(
    'lineStop_${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    final g = geometry;
    final direction = Directionality.of(context);

    PlatformPainter painter({Set<int> poles = const {}}) => PlatformPainter(
      geometry: g,
      line: line,
      ground: theme.scaffoldBackgroundColor,
      ink: theme.colorScheme.onSurface,
      muted: theme.colorScheme.onSurfaceVariant,
      dark: dark,
      poles: poles,
      playback: playback,
      branches: {
        for (final s in copy.stops)
          if (shapesOnly
              ? s.mark.stops.every((x) => x.kind == LineStopKind.notLinked)
              : s.placement == StopPlacement.above &&
                    s.mark.stops.single.kind == LineStopKind.notLinked)
            s.dayIndex,
      },
      branchSquares: shapesOnly,
      direction: direction,
    );

    if (_preview) {
      return Semantics(
        key: const Key('linePreview'),
        image: true,
        label: copy.groupLabel,
        child: SizedBox(
          width: g.rowWidth,
          height: PlatformPainter.height,
          child: CustomPaint(painter: painter()),
        ),
      );
    }

    final styles = LineStyles.of(context);
    final measure = LineMeasure(
      MediaQuery.textScalerOf(context),
      Directionality.of(context),
      DefaultTextStyle.of(context).style,
    );
    if (g.isMap) return _map(context, styles.forMap, measure, painter);
    final layout = RowLayout.compute(
      g,
      copy,
      styles,
      measure,
      shapesOnly: shapesOnly,
    );
    final rowTop = layout.aboveH;
    final hasOptions = g.pieces.any((p) => !p.isDraft && p.expenseId != null);

    // Labels move with their day in the midnight step.
    Widget shifted(double x, Widget child) =>
        DayShifted(playback: playback, x: x, child: child);

    var order = 0;
    Widget sorted(Widget child) => Semantics(
      container: true,
      sortKey: OrdinalSortKey((order++).toDouble()),
      child: child,
    );

    // The layout is worked out left to right; each box is placed from the
    // row's start, so right to left the row mirrors and its words don't.
    Widget at(Rect r, Widget child) => PositionedDirectional(
      start: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: child,
    );

    final children = <Widget>[
      if (!shapesOnly)
        PositionedDirectional(
          start: 0,
          top: rowTop - 4 - layout.thenSize.height,
          child: sorted(ThenBlock(copy: copy, styles: styles)),
        ),
      for (final a in layout.above) ...[
        at(
          a.label,
          shifted(
            a.stop.mark.x,
            ExcludeSemantics(
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: AboveLabel(stop: a.stop, styles: styles),
              ),
            ),
          ),
        ),
        if (a.stop.mark.stops.single.kind == LineStopKind.notLinked)
          PositionedDirectional(
            start: a.stop.mark.x - 1,
            top: a.label.top + 16,
            width: 2,
            height: math.max(0, rowTop - a.label.top - 16),
            child: shifted(a.stop.mark.x, DashedConnector(color: styles.muted)),
          ),
      ],
      if (layout.billsNa != null)
        at(
          layout.billsNa!,
          sorted(BillsUnavailableLabel(copy: copy, styles: styles)),
        ),
      for (final a in layout.above)
        at(
          a.target!,
          shifted(
            a.stop.mark.x,
            sorted(
              _StopTarget(
                key: LineRow.stopKey(a.stop.day),
                label: a.stop.semantics,
                onTap: onStops == null ? null : () => onStops!(a.stop.mark),
              ),
            ),
          ),
        ),
      PositionedDirectional(
        start: 0,
        top: rowTop,
        width: g.rowWidth,
        height: PlatformPainter.height,
        child: sorted(
          Semantics(
            key: const Key('lineRow'),
            container: true,
            label: copy.rowLabel,
            child: CustomPaint(
              painter: painter(
                poles: {for (final b in layout.below) b.stop.dayIndex},
              ),
            ),
          ),
        ),
      ),
      if (hasOptions)
        PositionedDirectional(
          start: 0,
          top: rowTop - PlatformListbox.reach,
          child: sorted(
            PlatformListbox(
              key: const Key('lineListbox'),
              geometry: g,
              copy: copy,
              onExpense: onExpense,
            ),
          ),
        ),
      PositionedDirectional(
        start: 0,
        top: layout.underTop,
        width: layout.bracketRight,
        child: sorted(
          Align(
            alignment: AlignmentDirectional.topEnd,
            // The words cross-fade (160 ms); only the new copy is said.
            child: FadeSwap(
              swapKey: (
                closing && copy.closedFigure != null,
                copy.bracketFigure,
                copy.bracketWords,
              ),
              alignment: AlignmentDirectional.topEnd,
              child: BracketWords(copy: copy, styles: styles, closed: closing),
            ),
          ),
        ),
      ),
      for (final b in layout.below)
        PositionedDirectional(
          start: b.label.left,
          top: b.label.top,
          width: b.label.width + 1,
          child: shifted(
            b.stop.mark.x,
            ExcludeSemantics(
              child: BelowGroup(
                stop: b.stop,
                styles: styles,
                dateOnly: layout.listMode,
              ),
            ),
          ),
        ),
      for (final b in layout.below)
        if (b.target != null)
          at(
            b.target!,
            shifted(
              b.stop.mark.x,
              sorted(
                _StopTarget(
                  key: LineRow.stopKey(b.stop.day),
                  label: b.stop.semantics,
                  onTap: onStops == null ? null : () => onStops!(b.stop.mark),
                ),
              ),
            ),
          ),
    ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // The row repaints on its own layer while it moves, so a motion
          // frame never re-records the rest of Home.
          RepaintBoundary(
            child: SizedBox(
              width: g.rowWidth,
              height: layout.height,
              child: Stack(clipBehavior: Clip.none, children: children),
            ),
          ),
          if (layout.listMode)
            sorted(
              StopList(
                key: const Key('lineStopList'),
                copy: copy,
                styles: styles,
                onStops: onStops,
              ),
            ),
        ],
      ),
    );
  }
}

extension on LineRow {
  /// Home's map (spec §3.1), top to bottom: the platform as the whole row
  /// with the bracket under it, then the bracket's words, starting where
  /// the bracket starts (moved in so they end at the row's end, and from
  /// the row's start at 1.5× text). The words follow the bracket as it
  /// moves. No days are drawn: Coming up names what's ahead.
  Widget _map(
    BuildContext context,
    LineStyles styles,
    LineMeasure measure,
    PlatformPainter Function({Set<int> poles}) painter,
  ) {
    final g = geometry;
    final w = g.rowWidth;
    final direction = measure.direction;
    final hasOptions = g.pieces.any((p) => !p.isDraft && p.expenseId != null);
    final big = measure.scaler.scale(1) >= 1.5;
    final words = BracketWords.measure(copy, styles, measure, w);
    const rowTop = RowLayout.mapAbove;
    const wordsTop = rowTop + PlatformPainter.height + 1;
    final height = wordsTop + words.height;

    // Where the words start: under the bracket's start as drawn now.
    double wordsX() {
      if (big) return 0;
      final frame = playback?.frameFor(g) ?? LineFrame.of(g);
      final start = frame.bracket?.x ?? g.overrun?.start ?? g.restStart;
      return start.clamp(0.0, math.max(0.0, w - 2 - words.width));
    }

    var order = 0;
    Widget sorted(Widget child) => Semantics(
      container: true,
      sortKey: OrdinalSortKey((order++).toDouble()),
      child: child,
    );

    final bracketWords = FadeSwap(
      swapKey: (
        closing && copy.closedFigure != null,
        copy.bracketFigure,
        copy.bracketWords,
      ),
      alignment: AlignmentDirectional.topStart,
      child: BracketWords(
        copy: copy,
        styles: styles,
        closed: closing,
        align: TextAlign.start,
      ),
    );
    final p = playback;
    // The words move in from the row's start: rightwards left to right,
    // leftwards right to left.
    Offset shift() => Offset(directionalDx(wordsX(), direction), 0);

    final children = <Widget>[
      PositionedDirectional(
        start: 0,
        top: rowTop,
        width: w,
        height: PlatformPainter.height,
        child: sorted(
          Semantics(
            key: const Key('lineRow'),
            container: true,
            label: copy.rowLabel,
            child: CustomPaint(painter: painter()),
          ),
        ),
      ),
      if (hasOptions)
        PositionedDirectional(
          start: 0,
          top: rowTop - PlatformListbox.reach,
          child: sorted(
            PlatformListbox(
              key: const Key('lineListbox'),
              geometry: g,
              copy: copy,
              onExpense: onExpense,
            ),
          ),
        ),
      PositionedDirectional(
        start: 0,
        top: wordsTop,
        width: w,
        child: sorted(
          Align(
            alignment: AlignmentDirectional.topStart,
            // A new period's words arrive as its platform settles
            // ([NewPeriodHandoverHost]).
            child: FadeTransition(
              opacity:
                  HandoverScope.of(context)?.words ?? kAlwaysCompleteAnimation,
              child: p == null
                  ? Transform.translate(offset: shift(), child: bracketWords)
                  : PaintShift(
                      animation: p.move,
                      offset: (_) => shift(),
                      child: bracketWords,
                    ),
            ),
          ),
        ),
      ),
    ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      // The row repaints on its own layer while it moves, so a motion frame
      // never re-records the rest of Home.
      child: RepaintBoundary(
        child: SizedBox(
          width: w,
          height: height,
          child: Stack(clipBehavior: Clip.none, children: children),
        ),
      ),
    );
  }
}

/// A stop's button: transparent over its label group, with the stop's
/// full sentence as its label. Pressed: an inset ring and 0.94 scale,
/// 120 ms (spec §5).
class _StopTarget extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;

  const _StopTarget({super.key, required this.label, required this.onTap});

  @override
  State<_StopTarget> createState() => _StopTargetState();
}

class _StopTargetState extends State<_StopTarget> {
  final FocusNode _node = FocusNode(debugLabel: 'line stop');
  bool _pressed = false;
  bool _focused = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _tap() {
    // Focus stays with the stop, so it comes back here when the sheet
    // closes.
    _node.requestFocus();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final reduced = AppMotion.isReduced(context);
    final keyboard =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap == null ? null : _tap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          focusNode: _node,
          onTap: widget.onTap == null ? null : _tap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          onFocusChange: (v) => setState(() => _focused = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedScale(
            scale: _pressed && !reduced ? 0.94 : 1,
            duration: reduced ? Duration.zero : AppMotion.micro,
            curve: AppMotion.lineOut,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: keyboard
                    ? Border.all(color: line.focus, width: 3)
                    : _pressed
                    ? Border.all(color: line.track, width: 2)
                    : null,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}
