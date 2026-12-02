import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import 'line_copy.dart';
import 'line_geometry.dart';
import 'line_labels.dart';
import 'line_row.dart';
import 'line_stop.dart';

/// Every stop listed under the row (spec §2.10): at 200 % text, or when
/// the labels on the row would collide. One entry per day, a 48 dp button
/// named by the stop's sentence; "Bills unavailable" (not a button) comes
/// before the end.
class StopList extends StatelessWidget {
  final LineCopy copy;
  final LineStyles styles;
  final ValueChanged<StopMark>? onStops;

  const StopList({
    super.key,
    required this.copy,
    required this.styles,
    this.onStops,
  });

  @override
  Widget build(BuildContext context) {
    final entries = <Widget>[];
    var naShown = false;
    Widget na() => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: MergeSemantics(
        child: StopListLineView(
          shape: ExcludeSemantics(
            child: Icon(Icons.warning_rounded, size: 14, color: styles.ink),
          ),
          date: copy.billsUnavailableTitle!,
          text: copy.billsUnavailableSub!,
          styles: styles,
        ),
      ),
    );
    for (final stop in copy.stops) {
      final hasEnd = stop.mark.stops.any((s) => s.kind == LineStopKind.end);
      if (hasEnd && copy.billsUnavailableTitle != null && !naShown) {
        entries.add(na());
        naShown = true;
      }
      entries.add(
        _Entry(
          key: LineRow.stopKey(stop.day),
          stop: stop,
          styles: styles,
          onTap: onStops == null ? null : () => onStops!(stop.mark),
        ),
      );
    }
    if (copy.billsUnavailableTitle != null && !naShown) entries.add(na());
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: entries,
        ),
      ),
    );
  }
}

class _Entry extends StatefulWidget {
  final StopCopy stop;
  final LineStyles styles;
  final VoidCallback? onTap;

  const _Entry({
    super.key,
    required this.stop,
    required this.styles,
    required this.onTap,
  });

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  final FocusNode _node = FocusNode(debugLabel: 'stop list entry');
  bool _pressed = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _tap() {
    _node.requestFocus();
    widget.onTap?.call();
  }

  Widget _shape(LineStopKind kind) => kind == LineStopKind.end
      ? Center(
          child: Container(
            width: 4,
            height: 14,
            decoration: BoxDecoration(
              color: widget.styles.ink,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        )
      : MoneyShape(kind: BelowGroup.shapeOf(kind), size: 14);

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.isReduced(context);
    return Semantics(
      button: true,
      label: widget.stop.semantics,
      excludeSemantics: true,
      onTap: widget.onTap == null ? null : _tap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          focusNode: _node,
          onTap: widget.onTap == null ? null : _tap,
          onHighlightChanged: (v) => setState(() => _pressed = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: context.line.raised,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedScale(
            scale: _pressed && !reduced ? 0.98 : 1,
            duration: reduced ? Duration.zero : AppMotion.micro,
            curve: AppMotion.lineOut,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, l) in widget.stop.listLines.indexed) ...[
                      if (i > 0) const SizedBox(height: 4),
                      StopListLineView(
                        shape: _shape(l.kind),
                        date: l.date,
                        text: l.text,
                        styles: widget.styles,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
