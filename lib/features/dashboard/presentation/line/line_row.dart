import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/line_tokens.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_labels.dart';
import 'line_row_layout.dart';
import 'line_stop.dart';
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

  final bool _preview;

  const LineRow({
    super.key,
    required this.geometry,
    required this.copy,
    this.onExpense,
    this.onStops,
  }) : _preview = false;

  /// The platform alone, as a picture with the row's words as its label
  /// (Add's preview, spec §2.11).
  const LineRow.preview({super.key, required this.geometry, required this.copy})
    : onExpense = null,
      onStops = null,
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

    PlatformPainter painter({Set<int> poles = const {}}) => PlatformPainter(
      geometry: g,
      line: line,
      ground: theme.scaffoldBackgroundColor,
      ink: theme.colorScheme.onSurface,
      muted: theme.colorScheme.onSurfaceVariant,
      dark: dark,
      poles: poles,
      branches: {
        for (final s in copy.stops)
          if (s.placement == StopPlacement.above &&
              s.mark.stops.single.kind == LineStopKind.notLinked)
            s.dayIndex,
      },
    );

    if (_preview) {
      return Semantics(
        key: const Key('linePreview'),
        image: true,
        label: copy.groupLabel,
        child: SizedBox(
          width: g.rowWidth,
          height: PlatformPainter.heightFor(g),
          child: CustomPaint(painter: painter()),
        ),
      );
    }

    final styles = LineStyles.of(context);
    final layout = RowLayout.compute(
      g,
      copy,
      styles,
      LineMeasure(
        MediaQuery.textScalerOf(context),
        Directionality.of(context),
        DefaultTextStyle.of(context).style,
      ),
    );
    final rowTop = layout.aboveH;
    final hasOptions = g.pieces.any((p) => !p.isDraft && p.expenseId != null);

    var order = 0;
    Widget sorted(Widget child) => Semantics(
      container: true,
      sortKey: OrdinalSortKey((order++).toDouble()),
      child: child,
    );

    final children = <Widget>[
      Positioned(
        left: 0,
        top: rowTop - 4 - layout.thenSize.height,
        child: sorted(ThenBlock(copy: copy, styles: styles)),
      ),
      for (final a in layout.above) ...[
        Positioned.fromRect(
          rect: a.label,
          child: ExcludeSemantics(
            child: Align(
              alignment: Alignment.bottomRight,
              child: AboveLabel(stop: a.stop, styles: styles),
            ),
          ),
        ),
        if (a.stop.mark.stops.single.kind == LineStopKind.notLinked)
          Positioned(
            left: a.stop.mark.x - 1,
            top: a.label.top + 16,
            width: 2,
            height: math.max(0, rowTop - a.label.top - 16),
            child: DashedConnector(color: styles.muted),
          ),
      ],
      if (layout.billsNa != null)
        Positioned.fromRect(
          rect: layout.billsNa!,
          child: sorted(BillsUnavailableLabel(copy: copy, styles: styles)),
        ),
      for (final a in layout.above)
        Positioned.fromRect(
          rect: a.target!,
          child: sorted(
            _StopTarget(
              key: LineRow.stopKey(a.stop.day),
              label: a.stop.semantics,
              onTap: onStops == null ? null : () => onStops!(a.stop.mark),
            ),
          ),
        ),
      Positioned(
        left: 0,
        top: rowTop,
        width: g.rowWidth,
        height: PlatformPainter.height,
        child: sorted(
          Semantics(
            key: const Key('lineRow'),
            container: true,
            label: copy.groupLabel,
            child: CustomPaint(
              painter: painter(
                poles: {for (final b in layout.below) b.stop.dayIndex},
              ),
            ),
          ),
        ),
      ),
      if (hasOptions)
        Positioned(
          left: 0,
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
      Positioned(
        left: 0,
        top: layout.underTop,
        width: layout.bracketRight,
        child: sorted(
          Align(
            alignment: Alignment.topRight,
            child: BracketWords(copy: copy, styles: styles),
          ),
        ),
      ),
      for (final b in layout.below)
        Positioned(
          left: b.label.left,
          top: b.label.top,
          width: b.label.width + 1,
          child: ExcludeSemantics(
            child: BelowGroup(
              stop: b.stop,
              styles: styles,
              dateOnly: layout.listMode,
            ),
          ),
        ),
      for (final b in layout.below)
        if (b.target != null)
          Positioned.fromRect(
            rect: b.target!,
            child: sorted(
              _StopTarget(
                key: LineRow.stopKey(b.stop.day),
                label: b.stop.semantics,
                onTap: onStops == null ? null : () => onStops!(b.stop.mark),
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
          SizedBox(
            width: g.rowWidth,
            height: layout.height,
            child: Stack(clipBehavior: Clip.none, children: children),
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
