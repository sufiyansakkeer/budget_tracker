import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../dashboard/presentation/line/today_block.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';

/// Plan → Budget's title row (C4 spec §3.5 item 2): the budget's name
/// (22/700), which switches the active budget, its status chip, and the
/// [actions] (the overflow menu).
///
/// The name takes all the room the chip and the actions leave, and never
/// breaks inside a word to make room for them: when name, chip and actions
/// don't fit on one line (a long name, "Over today’s amount", large text),
/// the chip moves under the name, as the mockup's wrapping heading does.
class BudgetTabTitle extends StatelessWidget {
  final String name;

  /// The engine's figures; the chip shows only while the budget runs.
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
    final label = e != null && e.isRunning ? PlanCopy.status(e.status) : null;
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
            message: 'Switch budget',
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
            : LineStatusChip(
                key: const Key('budgetTabStatus'),
                label: label,
                status: e!.status,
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
