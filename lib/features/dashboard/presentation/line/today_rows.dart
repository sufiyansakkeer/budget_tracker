import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/feedback/row_undo.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/entities/today_expense.dart';
import 'coming_up.dart' show RollingText;
import 'home_copy.dart';
import 'line_copy.dart';
import '../../../../core/theme/line_type.dart';

/// Today's expenses under the platform, in its order, newest first (spec
/// §3.1 item 5). More than three: the newest two and one "N earlier today"
/// row. Each row is a 48 dp button. What is left today is not repeated
/// here: the bracket says it once.
class TodayRows extends StatelessWidget {
  /// Oldest first, as the platform draws them.
  final List<TodayExpense> expenses;
  final String currency;
  final ValueChanged<TodayExpense>? onExpense;

  /// The earlier ones, newest first.
  final ValueChanged<List<TodayExpense>>? onEarlier;

  const TodayRows({
    super.key,
    required this.expenses,
    required this.currency,
    this.onExpense,
    this.onEarlier,
  });

  /// What a row calls an expense: its note, else its category.
  static String titleOf(TodayExpense t) {
    final note = t.expense.note?.trim();
    return note == null || note.isEmpty ? t.expense.categoryName : note;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hair = context.line.hair;
    final muted = theme.colorScheme.onSurfaceVariant;
    if (expenses.isEmpty) {
      return Container(
        constraints: const BoxConstraints(minHeight: 30),
        alignment: AlignmentDirectional.centerStart,
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: hair)),
        ),
        child: Text(
          HomeCopy.nothingYet,
          style: LineType.bodyLarge.copyWith(color: muted),
        ),
      );
    }
    final newest = expenses.reversed.toList();
    final keep = newest.length > 3 ? 2 : 3;
    final shown = newest.take(keep).toList();
    final earlier = newest.skip(keep).toList();
    final earlierTotal = earlier.isEmpty ? 0.0 : sumOf(earlier, currency);
    final rows = <Widget>[
      for (final t in shown)
        _Row(
          key: ValueKey('recent_${t.expense.id}'),
          undoId: t.expense.id,
          semantics: HomeCopy.rowSemantics(
            titleOf(t),
            AppDates.time(context, t.expense.date),
            LineCopy.amount(t.expense.amount, currency),
          ),
          leading: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 1),
            child: MoneyShape(kind: MoneyShapeKind.spent, size: 12),
          ),
          title: titleOf(t),
          meta: AppDates.time(context, t.expense.date),
          amount: LineCopy.amount(t.expense.amount, currency),
          onTap: onExpense == null ? null : () => onExpense!(t),
        ),
      if (earlier.isNotEmpty)
        _Row(
          key: const Key('todayEarlier'),
          semantics: HomeCopy.earlierSemantics(
            earlier.length,
            LineCopy.amount(earlierTotal, currency),
          ),
          leading: const _Stack(),
          title: HomeCopy.earlierTitle(earlier.length),
          meta: HomeCopy.earlierFrom(
            AppDates.time(context, earlier.last.expense.date),
          ),
          amount: LineCopy.amount(earlierTotal, currency),
          amountSub: HomeCopy.inAll,
          onTap: onEarlier == null ? null : () => onEarlier!(earlier),
        ),
    ];
    return Semantics(
      label: HomeCopy.rowsLabel,
      explicitChildNodes: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in rows)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: hair)),
                ),
                child: r,
              ),
          ],
        ),
      ),
    );
  }

  /// Summed in integer units so the shown total never drifts (0.1 + 0.2).
  /// The "N earlier today" row and its sheet both use this one sum.
  static double sumOf(List<TodayExpense> xs, String currency) {
    final money = MoneyMath.forCurrency(currency);
    return money.toAmount(
      money.sumUnits([for (final t in xs) t.expense.amount]),
    );
  }
}

/// Two stacked pieces: the earlier expenses, grouped.
class _Stack extends StatelessWidget {
  const _Stack();

  @override
  Widget build(BuildContext context) {
    final spent = context.line.spent;
    Widget bar() => Container(
      width: 12,
      height: 5,
      decoration: BoxDecoration(
        color: spent,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return SizedBox.square(
      dimension: 14,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [bar(), const SizedBox(height: 2), bar()],
      ),
    );
  }
}

/// One row: a 48 dp button, pressed at 0.98 (120 ms).
class _Row extends StatefulWidget {
  final String semantics;
  final Widget leading;
  final String title;
  final String meta;
  final String amount;
  final String? amountSub;
  final VoidCallback? onTap;

  /// The expense the row shows: while its Undo notice is up, the row
  /// offers Undo to screen readers too.
  final String? undoId;

  const _Row({
    super.key,
    this.undoId,
    required this.semantics,
    required this.leading,
    required this.title,
    required this.meta,
    required this.amount,
    this.amountSub,
    this.onTap,
  });

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  final FocusNode _node = FocusNode(debugLabel: 'today row');
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    RowUndo.current.addListener(_undoChanged);
  }

  @override
  void dispose() {
    RowUndo.current.removeListener(_undoChanged);
    _node.dispose();
    super.dispose();
  }

  /// While this row's Undo notice is up, it offers Undo too.
  void _undoChanged() {
    if (mounted && widget.undoId != null) setState(() {});
  }

  void _tap() {
    _node.requestFocus();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: widget.semantics,
      excludeSemantics: true,
      onTap: widget.onTap == null ? null : _tap,
      customSemanticsActions: widget.undoId == null
          ? null
          : RowUndo.actionsFor(widget.undoId!),
      child: InkWell(
        focusNode: _node,
        onTap: widget.onTap == null ? null : _tap,
        onHighlightChanged: (v) => setState(() => _pressed = v),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: AnimatedScale(
          scale: _pressed && !reduced ? AppMotion.pressedScale : 1,
          duration: reduced ? Duration.zero : AppMotion.micro,
          curve: AppMotion.lineOut,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  widget.leading,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: LineType.rowTitle.copyWith(
                            fontWeight: dark ? FontWeight.w700 : null,
                            color: ink,
                          ),
                        ),
                        Text(
                          widget.meta,
                          style: LineType.meta.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.amount,
                        style: AppTypography.figureAt(
                          type.moneyBody,
                          weight: FontWeight.w700,
                        ).copyWith(color: ink),
                      ),
                      if (widget.amountSub != null)
                        Text(
                          widget.amountSub!,
                          style: LineType.caption.copyWith(color: muted),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The heading of the map's key on Home (spec §3.1): "Spent today" and, at
/// its end, the amount ("Nothing yet" before anything is spent). Smaller
/// than a section's heading: the key belongs to the hero above it.
class SpentTodayHeading extends StatelessWidget {
  /// What was spent today, bills left out.
  final double spentToday;
  final String currency;

  SpentTodayHeading({super.key, required SafeToSpendEntity entity})
    : spentToday = entity.todaySpent,
      currency = entity.currency;

  /// Without the engine's figures: what the bloc says was spent today
  /// (`DashboardLoaded.spentToday`).
  const SpentTodayHeading.amount({
    super.key,
    required this.spentToday,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spent = spentToday > 0;
    final aside = spent
        ? LineCopy.amount(spentToday, currency)
        : HomeCopy.nothingYetShort;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 12,
        children: [
          Semantics(
            header: true,
            child: Text(
              HomeCopy.spentTodayTitle,
              style: LineType.rowTitle.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          // Rolls to each new amount, from "Nothing yet" too.
          RollingText(
            aside,
            key: const Key('spentTodayAside'),
            rollsWords: true,
            atEnd: true,
            style: (spent ? LineType.rowTitle : LineType.body).copyWith(
              fontWeight: FontWeight.w600,
              color: spent
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
