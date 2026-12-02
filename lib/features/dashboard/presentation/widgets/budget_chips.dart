import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../domain/entities/budget_daily_limit_entity.dart';
import '../line/home_copy.dart';
import 'safe_to_spend_copy.dart';

/// Every budget running today as a chip (a group named "Budgets"): its mark,
/// its name and, for the others, its amount a day. The active one is
/// selected and opens the budget menu (switch, create, manage:
/// [onOpenActive]); tapping another makes it active ([onSelect]). They are
/// Today's title: one chip for a single budget. Budgets are never pooled.
class BudgetChips extends StatelessWidget {
  final List<BudgetDailyLimitEntity> limits;
  final String? activeBudgetId;
  final ValueChanged<String> onSelect;
  final VoidCallback onOpenActive;

  const BudgetChips({
    super.key,
    required this.limits,
    required this.activeBudgetId,
    required this.onSelect,
    required this.onOpenActive,
  });

  @override
  Widget build(BuildContext context) {
    if (limits.isEmpty) return const SizedBox.shrink();
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: HomeCopy.budgetsLabel,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final limit in limits) ...[
              if (limit != limits.first) const SizedBox(width: AppSpacing.sm),
              _BudgetChip(
                key: Key('budget_chip_${limit.budgetId}'),
                limit: limit,
                selected: limit.budgetId == activeBudgetId,
                onTap: limit.budgetId == activeBudgetId
                    ? onOpenActive
                    : () => onSelect(limit.budgetId),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BudgetChip extends StatefulWidget {
  final BudgetDailyLimitEntity limit;
  final bool selected;
  final VoidCallback onTap;

  const _BudgetChip({
    super.key,
    required this.limit,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_BudgetChip> createState() => _BudgetChipState();
}

/// C4 (spec §3.1 item 1, §1.4): the selected chip is `raised` with a 2 dp
/// `fg` border and a tangerine mark; the others are outlined in `track`
/// (1.5 dp) with an outlined mark and their amount a day. Pressed: 0.96.
class _BudgetChipState extends State<_BudgetChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final limit = widget.limit;
    final selected = widget.selected;
    final reduced = AppMotion.isReduced(context);
    final perDay =
        '${SafeToSpendCopy.safeAmount(limit.dailyLimit, limit.currency)} a day';
    final shape = StadiumBorder(
      side: selected
          ? BorderSide(color: ink, width: 2)
          : BorderSide(color: line.track, width: 1.5),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: CurrencyFormatter.forSpeech('${limit.budgetName}, $perDay'),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed && !reduced ? 0.96 : 1,
        duration: reduced ? Duration.zero : AppMotion.micro,
        curve: AppMotion.lineOut,
        child: Material(
          color: selected ? line.raised : Colors.transparent,
          shape: shape,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            customBorder: shape,
            splashFactory: NoSplash.splashFactory,
            highlightColor: line.raised,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 18,
                      decoration: BoxDecoration(
                        color: selected ? line.brand : Colors.transparent,
                        borderRadius: BorderRadius.circular(3),
                        border: selected
                            ? null
                            : Border.all(color: muted, width: 2),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      limit.budgetName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    if (!selected) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        perDay,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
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
