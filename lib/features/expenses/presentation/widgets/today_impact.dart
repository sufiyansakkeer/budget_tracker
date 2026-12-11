import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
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
/// stays ₹868.18 until midnight.", which gains "The overspend is shared by
/// the next 21 days." once the draft goes over.
///
/// Every figure is the engine's: [before] with nothing added, [after] with
/// this expense counted (both from `SafeToSpendCalculator.preview`).
/// [spentToday] is today's expenses, oldest first, for the platform's
/// pieces; when they don't add up to what the engine counted today (they
/// couldn't all be read), today's spending is drawn as one piece.
///
/// The change that takes the draft past today's amount is the moment (the
/// spec): one `AppHaptics.threshold()` tap; the stop comes in, the overrun
/// grows out of it and swells once ([OverrunMotion.crossing]); the words,
/// Tomorrow and the note cross-fade; the form scrolls so the note is in
/// view. Going back under plays it the other way, with no tap. A change
/// mid-move carries on from the marks as drawn. Reduced motion: each change
/// shows at once, no swell; the tap still fires.
///
/// Named "What this expense does". Only its words line can be a live
/// region ([liveRegion]); the caller then passes the figures as they were
/// when typing paused ([spoken]), so it is not read out after every key.
/// With [announceCrossing] the crossing is also said once as it happens.
class TodayImpact extends StatefulWidget {
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;

  /// The amount being added; by default what [after] counts over [before].
  final double? draft;

  final List<LineExpense> spentToday;

  /// The figures the words line says; [after] when null.
  final SafeToSpendEntity? spoken;

  /// Whether the words line is a polite live region (spec §3.2.6), read
  /// out when its label changes. Off by default: a caller that turns it on
  /// passes [spoken] figures that change only when typing pauses.
  final bool liveRegion;

  /// Says "Past today’s amount. …" (or "Back within today’s amount.") as
  /// the draft crosses, for a caller that doesn't say it itself.
  final bool announceCrossing;

  const TodayImpact({
    super.key,
    required this.before,
    required this.after,
    this.draft,
    this.spentToday = const [],
    this.spoken,
    this.liveRegion = false,
    this.announceCrossing = false,
  });

  /// Whether going from [old] to [now] took today past its amount (true),
  /// back within it (false), or neither (null): the same budget and day,
  /// only the draft changed.
  static bool? crossing(TodayImpact old, TodayImpact now) {
    if (old.before.budgetId != now.before.budgetId ||
        !DateUtils.isSameDay(old.before.today, now.before.today) ||
        old._draft == now._draft) {
      return null;
    }
    final wasOver = old.after.overToday > 0;
    final isOver = now.after.overToday > 0;
    return wasOver == isOver ? null : isOver;
  }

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
  State<TodayImpact> createState() => _TodayImpactState();
}

class _TodayImpactState extends State<TodayImpact> {
  final GlobalKey _mapKey = GlobalKey(debugLabel: 'todayImpact map');
  final GlobalKey _noteKey = GlobalKey(debugLabel: 'todayImpact note');
  Timer? _toNote;

  @override
  void didUpdateWidget(TodayImpact old) {
    super.didUpdateWidget(old);
    final crossed = TodayImpact.crossing(old, widget);
    if (crossed == true) AppHaptics.threshold();
    if (crossed != null &&
        widget.announceCrossing &&
        MediaQuery.accessibleNavigationOf(context)) {
      SemanticsService.announce(
        crossed ? AddCopy.crossed(widget.after) : AddCopy.backUnder,
        Directionality.of(context),
      );
    }
    if (old._draft != widget._draft) _keepInView(flipped: crossed != null);
  }

  /// With large text the preview can sit below the form's view: each
  /// change brings the map into view, so the crossing is seen; when the
  /// note gains or loses its sentence, the form scrolls on to the note's
  /// end once the crossing has played (200 ms lineOut; at once with reduced
  /// motion). Nothing moves when they are already in view.
  void _keepInView({required bool flipped}) {
    final reduced = AppMotion.isReduced(context);
    final duration = reduced ? Duration.zero : AppMotion.standard;
    void show(GlobalKey key) {
      final target = key.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: duration,
        curve: AppMotion.lineOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }

    _toNote?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      show(_mapKey);
      if (!flipped) return;
      if (reduced) {
        show(_noteKey);
      } else {
        _toNote = Timer(
          OverrunMotion.crossing.length + const Duration(milliseconds: 20),
          () {
            if (mounted) show(_noteKey);
          },
        );
      }
    });
  }

  @override
  void dispose() {
    _toNote?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final draft = w._draft;
    final spokenAfter = w.spoken ?? w.after;
    final spokenDraft = w.spoken == null
        ? draft > 0
        : spokenAfter.todayDiscretionary != w.before.todayDiscretionary;
    return Semantics(
      key: const Key('todayImpact'),
      container: true,
      explicitChildNodes: true,
      label: AddCopy.previewLabel,
      child: LayoutBuilder(
        builder: (context, constraints) => _Preview(
          width: constraints.maxWidth,
          before: w.before,
          after: w.after,
          draft: draft,
          pieces: w._pieces,
          spokenWords: AddCopy.spokenWords(
            w.before,
            spokenAfter,
            hasDraft: spokenDraft,
          ),
          liveRegion: w.liveRegion,
          mapKey: _mapKey,
          noteKey: _noteKey,
        ),
      ),
    );
  }
}

class _Preview extends StatefulWidget {
  final double width;
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;
  final double draft;
  final List<LineExpense> pieces;
  final String spokenWords;
  final bool liveRegion;
  final Key mapKey;
  final Key noteKey;

  const _Preview({
    required this.width,
    required this.before,
    required this.after,
    required this.draft,
    required this.pieces,
    required this.spokenWords,
    required this.liveRegion,
    required this.mapKey,
    required this.noteKey,
  });

  LineGeometry get geometry => LineGeometry.map(
    rowWidth: width,
    safe: before.dailySafeToSpend,
    spentInOrder: [for (final p in pieces) (p.id, p.amount)],
    draft: draft,
    daysAfterToday: 0,
    today: before.today,
  );

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: LineMotion.move,
    value: 1,
  );
  late final AnimationController _close = AnimationController(vsync: this);
  late final LinePlayback _playback = LinePlayback(move: _move, close: _close);
  late LineGeometry _g = widget.geometry;

  @override
  void didUpdateWidget(_Preview old) {
    super.didUpdateWidget(old);
    final to = widget.geometry;
    if (to == _g) return;
    final from = _g;
    _g = to;
    if (AppMotion.isReduced(context) || from.rowWidth != to.rowWidth) {
      _playback.transition = null;
      _move.value = 1;
      return;
    }
    // From the marks as drawn, so a key pressed mid-move never jumps.
    final marks = _playback.running
        ? _playback.transition!.marksAt(_playback.ms)
        : LineMotion.marksOf(from);
    final t = LineTransition.between(
      marks,
      to,
      overrun: OverrunMotion.crossing,
    );
    _playback.transition = t;
    _move.duration = t.length;
    _move.forward(from: 0);
  }

  @override
  void dispose() {
    _move.dispose();
    _close.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final before = widget.before;
    final after = widget.after;
    final draft = widget.draft;
    final width = widget.width;
    final code = after.currency;
    final g = _g;

    final copy = LineCopy.preview(
      after,
      g,
      currencyCode: code,
      expenses: widget.pieces,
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

    final figureText = AddCopy.figure(after);
    final wordsText = AddCopy.words(after);
    final wasText = draft > 0 ? AddCopy.was(before) : null;
    final span = TextSpan(
      children: [
        TextSpan(text: figureText, style: figure),
        TextSpan(text: ' $wordsText', style: words),
        if (wasText != null) ...[
          TextSpan(text: '  ', style: small),
          TextSpan(text: wasText, style: small),
        ],
      ],
    );
    final bracket = Text.rich(span);

    // As on Home's map, the words start where the bracket starts, moved in
    // so they end at the row's end (and from the row's start when they
    // wrap), and follow the bracket as it moves. The over shape beside
    // them takes 22 dp.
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
    double indent() {
      final frame = _playback.frameFor(g);
      final start = frame.bracket?.x ?? g.overrun?.start ?? g.restStart;
      return start.clamp(0.0, math.max(0.0, width - 2 - wordsWidth));
    }

    final tomorrow = AddCopy.tomorrowFigure(after);
    final spokenTomorrow = AddCopy.spokenTomorrow(after);
    final note = AddCopy.note(before, after: after);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        KeyedSubtree(
          key: widget.mapKey,
          child: LineRow.preview(
            geometry: g,
            copy: copy,
            playback: _playback,
          ),
        ),
        // The words line: the only part that may be a live region.
        Semantics(
          key: const Key('todayImpactWords'),
          container: true,
          liveRegion: widget.liveRegion,
          label: widget.spokenWords,
          excludeSemantics: true,
          child: PaintShift(
            animation: _move,
            offset: (_) => Offset(indent(), 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              // The words cross-fade (160 ms) as they change.
              child: FadeSwap(
                swapKey: (figureText, wordsText, wasText),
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
        ),
        if (tomorrow != null)
          Semantics(
            container: true,
            label: spokenTomorrow,
            excludeSemantics: true,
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
            key: widget.noteKey,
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
                  // The sentence about the overspend comes and goes with
                  // a cross-fade (160 ms).
                  child: FadeSwap(
                    swapKey: note,
                    child: Text(
                      note,
                      semanticsLabel: CurrencyFormatter.speechLabel(note),
                      style: small.copyWith(
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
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
        // The figure fades up from 0.25 as it changes (160 ms).
        final figureText = FadeOnChange(
          changeKey: figure,
          from: 0.25,
          child: Text(figure, style: figureStyle, softWrap: false),
        );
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
