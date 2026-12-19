import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../dashboard/presentation/line/today_block.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../../l10n/l10n.dart';

/// Plan → Budget's title row (spec §3.5 item 2): the budget's name
/// (22/700), which switches the active budget, its status chip, and the
/// [actions] (the overflow menu).
///
/// The name takes all the room the chip and the actions leave, and never
/// breaks inside a word to make room for them: when name, chip and actions
/// don't fit on one line (a long name, "Over today’s amount", large text),
/// the chip moves under the name, as the mockup's wrapping heading does.
class BudgetTabTitle extends StatelessWidget {
  final String name;

  /// The engine's figures: the status while the budget runs, "Ended" or
  /// "Starts Thu 31 Dec" when it doesn't.
  final SafeToSpendEntity? figures;
  final VoidCallback? onSwitch;

  /// Icon buttons, each [AppSizes.touchTarget] wide.
  final List<Widget> actions;

  const BudgetTabTitle({
    super.key,
    required this.name,
    this.figures,
    this.onSwitch,
    this.actions = const [],
  });

  /// The name's style.
  static TextStyle nameStyle(Color color) => TextStyle(
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.44,
    color: color,
  );

  /// The switch icon after the name, and the gap before it.
  static const double _switchIcon = AppSpacing.xs + 18;

  /// Between the name and the chip.
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = figures;
    final label = e == null
        ? null
        : e.isRunning
        ? PlanCopy.status(e.status)
        : BudgetPhaseChip.labelFor(e);
    final nameStyle = BudgetTabTitle.nameStyle(theme.colorScheme.onSurface);

    return LayoutBuilder(
      builder: (context, c) {
        final base = DefaultTextStyle.of(context).style;
        final scaler = MediaQuery.textScalerOf(context);
        double width(String text, TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: base.merge(style)),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final w = painter.width;
          painter.dispose();
          return w;
        }

        final actionsWidth = actions.length * AppSizes.touchTarget;
        final nameWidth = width(name, nameStyle) + _switchIcon;
        final chipWidth = label == null
            ? 0.0
            : LineStatusChip.iconWidth + width(label, LineStatusChip.textStyle);
        final oneLine =
            label == null ||
            nameWidth + _gap + chipWidth + actionsWidth <= c.maxWidth;

        final switcher = Align(
          alignment: AlignmentDirectional.centerStart,
          child: Tooltip(
            message: context.l10n.budgetSwitchTitle,
            child: InkWell(
              onTap: onSwitch,
              borderRadius: AppSpacing.borderRadiusSm,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.touchTarget,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: nameStyle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.unfold_more_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final chip = label == null
            ? null
            : e!.isRunning
            ? LineStatusChip(
                key: const Key('budgetTabStatus'),
                label: label,
                status: e.status,
                wrap: !oneLine,
              )
            : BudgetPhaseChip(
                key: const Key('budgetTabStatus'),
                figures: e,
                wrap: !oneLine,
              );

        if (oneLine) {
          return Row(
            children: [
              Expanded(child: switcher),
              if (chip != null) ...[const SizedBox(width: _gap), chip],
              ...actions,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: switcher),
                ...actions,
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: chip,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The status of a budget that isn't running (the spec, Plan → Budget):
/// "Ended" beside the closed shape (a `spent` dot in an ink ring), or
/// "Starts Thu 31 Dec" beside a dashed ring, as wide as the running
/// status's icon and word.
class BudgetPhaseChip extends StatelessWidget {
  final SafeToSpendEntity figures;
  final bool wrap;

  const BudgetPhaseChip({super.key, required this.figures, this.wrap = false});

  /// "Ended", or "Starts Thu 31 Dec".
  static String labelFor(SafeToSpendEntity e) => e.daysUntilStart > 0
      ? L10n.current.budgetStartsDay(AppDates.weekdayMonth(e.startDate))
      : L10n.current.budgetListEnded;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final word = Text(
      labelFor(figures),
      style: LineStatusChip.textStyle.copyWith(color: ink),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size.square(16),
            painter: _PhasePainter(
              ended: figures.daysUntilStart <= 0,
              ink: ink,
              spent: context.line.spent,
              muted: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (wrap) Flexible(child: word) else word,
      ],
    );
  }
}

class _PhasePainter extends CustomPainter {
  final bool ended;
  final Color ink;
  final Color spent;
  final Color muted;

  const _PhasePainter({
    required this.ended,
    required this.ink,
    required this.spent,
    required this.muted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    if (ended) {
      canvas.drawCircle(
        c,
        r - 1,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(c, r - 4.5, Paint()..color = spent);
      return;
    }
    // A dashed ring: 8 dashes.
    final paint = Paint()
      ..color = muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Rect.fromCircle(center: c, radius: r - 1);
    const dashes = 8;
    const sweep = 2 * 3.141592653589793 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_PhasePainter old) =>
      old.ended != ended ||
      old.ink != ink ||
      old.spent != spent ||
      old.muted != muted;
}
