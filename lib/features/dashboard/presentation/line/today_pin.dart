import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'line_copy.dart';
import '../../../../l10n/l10n.dart';
import 'line_direction.dart';

/// Once today's figure has scrolled away, the answer stays: "₹568.18 left
/// today", "of ₹868.18", and today's platform at 6 dp (spent, the rest in
/// tangerine, the buffer stop; over runs past the stop), pinned to the top
/// of Home. It slides down in 160 ms and back up in 160 ms; with reduced
/// motion it just appears. It repeats the figure above, so a screen reader
/// skips it, and it is only built while it shows or slides away.
class TodayPin extends StatefulWidget {
  final SafeToSpendEntity entity;
  final bool shown;

  const TodayPin({super.key, required this.entity, required this.shown});

  @override
  State<TodayPin> createState() => _TodayPinState();
}

class _TodayPinState extends State<TodayPin> {
  /// Built: shown, or still sliding away.
  late bool _built = widget.shown;

  /// Its first frame once built again: drawn hidden, so it slides in.
  bool _entering = false;

  @override
  void didUpdateWidget(TodayPin old) {
    super.didUpdateWidget(old);
    if (widget.shown && !_built) {
      _built = true;
      _entering = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _entering = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_built) return const SizedBox.shrink();
    final shown = widget.shown && !_entering;
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    final e = widget.entity;
    final over = e.overToday > 0;
    final code = e.currency;
    final figure = over
        ? LineCopy.amount(e.overToday, code)
        : LineCopy.safeFull(e.remainingToday, code);
    final spent = e.dailySafeToSpend <= 0
        ? 1.0
        : (e.todayDiscretionary / e.dailySafeToSpend).clamp(0.0, 1.0);
    final duration = reduced ? Duration.zero : AppMotion.crossFade;

    return ExcludeSemantics(
      child: IgnorePointer(
        ignoring: !shown,
        child: AnimatedSlide(
          offset: shown ? Offset.zero : const Offset(0, -1.1),
          duration: duration,
          curve: shown ? AppMotion.lineOut : Curves.easeIn,
          child: AnimatedOpacity(
            key: const Key('todayPin'),
            opacity: shown ? 1 : 0,
            duration: duration,
            onEnd: () {
              if (!widget.shown && mounted) setState(() => _built = false);
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: Border(bottom: BorderSide(color: line.hair)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: figure,
                                  style: AppTypography.figureAt(
                                    type.moneyBody,
                                    size: 19,
                                    weight: FontWeight.w800,
                                  ).copyWith(color: over ? line.over : ink),
                                ),
                                TextSpan(
                                  text:
                                      ' ${over ? context.l10n.lineOverToday : context.l10n.lineLeftToday}',
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LineType.rowTitle.copyWith(color: ink),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          context.l10n.lineOfAmount(
                            LineCopy.safeFull(e.dailySafeToSpend, code),
                          ),
                          style: AppTypography.figureAt(
                            type.moneyBody,
                            size: 13,
                            weight: FontWeight.w600,
                          ).copyWith(color: muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 14,
                      child: CustomPaint(
                        painter: _MiniPlatform(
                          spent: spent,
                          over: over,
                          spentColor: line.spent,
                          restColor: line.brand,
                          overColor: line.over,
                          stopColor: ink,
                          gap: theme.scaffoldBackgroundColor,
                          direction: Directionality.of(context),
                        ),
                      ),
                    ),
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

/// Today's platform at 6 dp: [spent] of it in the spent colour, the rest
/// tangerine, a 3 × 14 dp buffer stop at its end, and (over) a short run
/// past the stop.
class _MiniPlatform extends CustomPainter {
  final double spent;
  final bool over;
  final Color spentColor;
  final Color restColor;
  final Color overColor;
  final Color stopColor;
  final Color gap;

  /// Right to left, the drawing is mirrored (paintInDirection).
  final TextDirection direction;
  const _MiniPlatform({
    required this.spent,
    required this.over,
    required this.spentColor,
    required this.restColor,
    required this.overColor,
    required this.stopColor,
    required this.gap,
    this.direction = TextDirection.ltr,
  });

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    const bar = 6.0;
    const stopW = 3.0;
    const overRun = 10.0;
    final end = size.width - (over ? overRun + 4 : 0) - stopW;
    final top = (size.height - bar) / 2;
    final x = end * spent;
    final r = const Radius.circular(3);
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(0, top, x, top + bar, topLeft: r, bottomLeft: r),
      Paint()..color = spentColor,
    );
    if (x < end) {
      canvas.drawRect(
        Rect.fromLTRB(x, top, end, top + bar),
        Paint()..color = restColor,
      );
      if (x > 0) {
        canvas.drawRect(
          Rect.fromLTRB(x - 1, top, x + 1, top + bar),
          Paint()..color = gap,
        );
      }
    }
    canvas.drawRRect(
      RRect.fromLTRBR(
        end,
        0,
        end + stopW,
        size.height,
        const Radius.circular(1.5),
      ),
      Paint()..color = stopColor,
    );
    if (over) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          end + stopW + 1,
          top,
          end + stopW + 1 + overRun,
          top + bar,
          topRight: r,
          bottomRight: r,
        ),
        Paint()..color = overColor,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniPlatform old) =>
      old.spent != spent ||
      old.over != over ||
      old.spentColor != spentColor ||
      old.restColor != restColor ||
      old.overColor != overColor ||
      old.stopColor != stopColor ||
      old.gap != gap ||
      old.direction != direction;
}
