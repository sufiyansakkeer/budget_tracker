import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/line_geometry.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../../../dashboard/presentation/line/line_row.dart';
import '../quick_add/add_copy.dart';

/// What an expense not yet saved does to today (spec §2.11, §3.2): Home's
/// map (the bar runs to the row's end until it overflows, then the stop
/// comes in), with this expense as an outlined piece; the bracket's words,
/// starting where the bracket starts ("₹318.18 left today", small "was
/// ₹568.18"; over: "₹381.82 over today", "was ₹131.82 over"); "Tomorrow …
/// About ₹883.33"; and the note "Outlined: this expense. Today’s amount
/// stays ₹868.18 until midnight."
///
/// Every figure is the engine's: [before] with nothing added, [after] with
/// this expense counted (both from `SafeToSpendCalculator.preview`).
/// [spentToday] is today's expenses, oldest first, for the platform's
/// pieces; when they don't add up to what the engine counted today (they
/// couldn't all be read), today's spending is drawn as one piece.
///
/// Named "What this expense does" with the figures it shows ([spoken], by
/// default [after]). With [liveRegion] it is a polite live region; the
/// caller then passes the figures as they were when typing paused, so it
/// is not read out after every key.
class TodayImpact extends StatelessWidget {
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;

  /// The amount being added; by default what [after] counts over [before].
  final double? draft;

  final List<LineExpense> spentToday;

  /// The figures the region's label says; [after] when null.
  final SafeToSpendEntity? spoken;

  /// Whether the region is a polite live region (spec §3.2.6), read out
  /// when its label changes. Off by default: a caller that turns it on
  /// passes [spoken] figures that change only when typing pauses, so the
  /// sentence is not read after every key.
  final bool liveRegion;

  const TodayImpact({
    super.key,
    required this.before,
    required this.after,
    this.draft,
    this.spentToday = const [],
    this.spoken,
    this.liveRegion = false,
  });

  double get _draft {
    final d = draft;
    if (d != null) return d > 0 ? d : 0;
    final money = MoneyMath.forCurrency(after.currency);
    final added = money.subtract(
      after.todayDiscretionary,
      before.todayDiscretionary,
    );
    return added > 0 ? added : 0;
  }

  /// Today's pieces, or one piece for all of today when the list and the
  /// engine disagree.
  List<LineExpense> get _pieces {
    final money = MoneyMath.forCurrency(before.currency);
    final listed = money.sumUnits([for (final e in spentToday) e.amount]);
    if (listed == money.toUnits(before.todayDiscretionary)) return spentToday;
    if (before.todayDiscretionary <= 0) return const [];
    return [(id: 'today', title: '', amount: before.todayDiscretionary)];
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final spokenAfter = spoken ?? after;
    final spokenDraft = spoken == null
        ? draft > 0
        : spokenAfter.todayDiscretionary != before.todayDiscretionary;
    return Semantics(
      key: const Key('todayImpact'),
      container: true,
      liveRegion: liveRegion,
      explicitChildNodes: true,
      label: AddCopy.spokenPreview(before, spokenAfter, hasDraft: spokenDraft),
      child: LayoutBuilder(
        builder: (context, constraints) => _Preview(
          width: constraints.maxWidth,
          before: before,
          after: after,
          draft: draft,
          pieces: _pieces,
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  final double width;
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;
  final double draft;
  final List<LineExpense> pieces;

  const _Preview({
    required this.width,
    required this.before,
    required this.after,
    required this.draft,
    required this.pieces,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final code = after.currency;

    final g = LineGeometry.map(
      rowWidth: width,
      safe: before.dailySafeToSpend,
      spentInOrder: [for (final p in pieces) (p.id, p.amount)],
      draft: draft,
      daysAfterToday: 0,
      today: before.today,
    );
    final copy = LineCopy.preview(
      after,
      g,
      currencyCode: code,
      expenses: pieces,
      draft: draft,
    );

    final over = after.overToday > 0;
    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 15,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: ink,
    );
    final figure = AppTypography.figureAt(
      type.bracketFigure,
      size: 20,
    ).copyWith(color: over ? line.over : ink, letterSpacing: -0.4);
    final small = words.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: muted,
    );

    final span = TextSpan(
      children: [
        TextSpan(text: AddCopy.figure(after), style: figure),
        TextSpan(text: ' ${AddCopy.words(after)}', style: words),
        if (draft > 0) ...[
          TextSpan(text: '  ', style: small),
          TextSpan(text: AddCopy.was(before), style: small),
        ],
      ],
    );
    final bracket = Text.rich(span);

    // As on Home's map, the words start where the bracket starts, moved in
    // so they end at the row's end (and from the row's start when they
    // wrap). The over shape beside them takes 22 dp.
    final measure = TextPainter(
      text: TextSpan(
        children: [span],
        style: DefaultTextStyle.of(context).style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(0, width - (over ? 22 : 0)));
    final wordsWidth = measure.width + (over ? 22 : 0);
    measure.dispose();
    final start = LineFrame.of(g).bracket?.x ?? g.overrun?.start ?? g.restStart;
    final indent = start
        .clamp(0.0, math.max(0.0, width - 2 - wordsWidth))
        .toDouble();

    final tomorrow = AddCopy.tomorrowFigure(after);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LineRow.preview(geometry: g, copy: copy),
        ExcludeSemantics(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: indent),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: over
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 4, right: 6),
                          child: MoneyShape(kind: MoneyShapeKind.over),
                        ),
                        Flexible(child: bracket),
                      ],
                    )
                  : bracket,
            ),
          ),
        ),
        if (tomorrow != null)
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: _TomorrowRow(
                label: AddCopy.tomorrow,
                figure: tomorrow,
                labelStyle: words.copyWith(fontWeight: FontWeight.w400),
                figureStyle: AppTypography.figureAt(
                  type.bracketFigure,
                  size: 17,
                ).copyWith(color: ink, letterSpacing: 0),
              ),
            ),
          ),
        // Space kept while there's nothing outlined, so the form doesn't
        // jump when the first digit is typed.
        Visibility(
          visible: draft > 0,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _DashedKey(color: line.spent),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AddCopy.note(before),
                    semanticsLabel: CurrencyFormatter.speechLabel(
                      AddCopy.note(before),
                    ),
                    style: small.copyWith(
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Tomorrow … About ₹883.33" on one line, or the figure on its own line,
/// right-aligned, when they don't fit side by side (large text).
class _TomorrowRow extends StatelessWidget {
  final String label;
  final String figure;
  final TextStyle labelStyle;
  final TextStyle figureStyle;

  const _TomorrowRow({
    required this.label,
    required this.figure,
    required this.labelStyle,
    required this.figureStyle,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final base = DefaultTextStyle.of(context).style;
        final scaler = MediaQuery.textScalerOf(context);
        double widthOf(String s, TextStyle style) {
          final p = TextPainter(
            text: TextSpan(text: s, style: base.merge(style)),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final w = p.width;
          p.dispose();
          return w;
        }

        final fits =
            widthOf(label, labelStyle) + 12 + widthOf(figure, figureStyle) <=
            constraints.maxWidth;
        final figureText = Text(figure, style: figureStyle, softWrap: false);
        if (fits) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(label, style: labelStyle)),
              figureText,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: labelStyle),
            Align(
              alignment: Alignment.centerRight,
              child: FittedBox(fit: BoxFit.scaleDown, child: figureText),
            ),
          ],
        );
      },
    );
  }
}

/// The note's key: an 18 × 10 dashed outline, radius 3, like the draft
/// piece.
class _DashedKey extends StatelessWidget {
  final Color color;

  const _DashedKey({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 10,
      child: CustomPaint(painter: _DashedKeyPainter(color)),
    );
  }
}

class _DashedKeyPainter extends CustomPainter {
  final Color color;

  const _DashedKeyPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(3),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final e = math.min(d + 3, metric.length);
        canvas.drawPath(metric.extractPath(d, e), paint);
        d = e + 3;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedKeyPainter old) => old.color != color;
}
