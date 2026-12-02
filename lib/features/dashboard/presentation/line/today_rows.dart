import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../domain/entities/today_expense.dart';
import 'home_copy.dart';
import 'line_copy.dart';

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
        alignment: Alignment.centerLeft,
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: hair)),
        ),
        child: Text(
          HomeCopy.nothingYet,
          style: TextStyle(fontSize: 15, height: 1.45, color: muted),
        ),
      );
    }
    final newest = expenses.reversed.toList();
    final keep = newest.length > 3 ? 2 : 3;
    final shown = newest.take(keep).toList();
    final earlier = newest.skip(keep).toList();
    final rows = <Widget>[
      for (final t in shown)
        _Row(
          key: ValueKey('recent_${t.expense.id}'),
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
            LineCopy.amount(_sum(earlier), currency),
          ),
          leading: const _Stack(),
          title: HomeCopy.earlierTitle(earlier.length),
          meta: HomeCopy.earlierFrom(
            AppDates.time(context, earlier.last.expense.date),
          ),
          amount: LineCopy.amount(_sum(earlier), currency),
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

  static double _sum(List<TodayExpense> xs) =>
      xs.fold(0.0, (s, t) => s + t.expense.amount);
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

  const _Row({
    super.key,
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
  void dispose() {
    _node.dispose();
    super.dispose();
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
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.3,
                            fontWeight: dark
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        Text(
                          widget.meta,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: muted,
                          ),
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
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: muted,
                          ),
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
