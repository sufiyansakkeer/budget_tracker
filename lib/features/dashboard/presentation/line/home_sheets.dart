import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/entities/today_expense.dart';
import 'coming_up.dart';
import 'home_copy.dart';
import 'line_copy.dart';
import 'line_stop.dart';
import 'today_rows.dart';
import '../../../../core/theme/line_type.dart';

/// Home's sheets (spec §3.1): a stop's, an expense's and the earlier
/// expenses'. Each is a modal dialog named by its title, with a 48 dp Close
/// that takes focus when it opens; closing returns focus to the opener.
abstract final class HomeSheets {
  /// One Coming up row: what it is, its date and amount, why today's
  /// amount does (or doesn't) allow for it, and where to act on it: the
  /// bill (to pay it), the tab (to settle it) or Link bills.
  static Future<void> comingUp(
    BuildContext context, {
    required ComingUpItem item,
    required SafeToSpendEntity entity,
    VoidCallback? onOpenBill,
    VoidCallback? onOpenTab,
    VoidCallback? onLinkBills,
  }) {
    final today = entity.today.dateOnly;
    final sub = switch (item.kind) {
      LineStopKind.bill when item.overdue => HomeCopy.overdueSub,
      LineStopKind.bill when item.day == today => HomeCopy.dueTodaySub,
      LineStopKind.bill => HomeCopy.billSub,
      LineStopKind.tab when item.overdue => HomeCopy.tabOverdueSub,
      LineStopKind.tab => HomeCopy.tabSub,
      _ => HomeCopy.notLinkedSub,
    };
    final (IconData, String, VoidCallback?)? action = switch (item.kind) {
      LineStopKind.bill => (
        Icons.receipt_long_rounded,
        HomeCopy.openBill,
        onOpenBill,
      ),
      LineStopKind.tab => (
        Icons.storefront_rounded,
        HomeCopy.openTab,
        onOpenTab,
      ),
      LineStopKind.notLinked => (
        Icons.link_rounded,
        HomeCopy.linkBills,
        onLinkBills,
      ),
      LineStopKind.end => null,
    };
    return TitledSheet.show(
      context,
      title: item.kind == LineStopKind.tab
          ? HomeCopy.settleUp(item.title)
          : item.title,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetRow(
            shape: ComingUpRow.shapeOf(item.kind),
            title: ComingUpRow.when(item, today),
            sub: sub,
            trailing: item.amount == null
                ? null
                : LineCopy.amount(
                    item.amount!,
                    item.currency ?? entity.currency,
                  ),
          ),
          if (action != null && action.$3 != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SheetAction(
                icon: action.$1,
                label: action.$2,
                onPressed: () {
                  Navigator.of(context).pop();
                  action.$3!();
                },
              ),
            ),
        ],
      ),
    );
  }

  /// One expense: its amount, category and time, and how it was paid.
  static Future<void> expense(
    BuildContext context, {
    required TodayExpense expense,
    required String currency,
    VoidCallback? onEdit,
  }) {
    final e = expense.expense;
    final tab = expense.tabName;
    return TitledSheet.show(
      context,
      title: TodayRows.titleOf(expense),
      builder: (context) {
        final type = context.appTypography;
        final theme = Theme.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              LineCopy.amount(e.amount, currency),
              semanticsLabel: CurrencyFormatter.speechLabel(
                LineCopy.amount(e.amount, currency),
              ),
              style: type.sheetFigure.copyWith(
                color: theme.colorScheme.onSurface,
                letterSpacing: -0.64,
              ),
            ),
            const SizedBox(height: 4),
            SheetRow(
              shape: MoneyShapeKind.spent,
              title: e.categoryName,
              sub: HomeCopy.expenseWhen(AppDates.time(context, e.date)),
              boldTitle: true,
            ),
            SheetRow(
              shape: tab == null ? MoneyShapeKind.day : MoneyShapeKind.tab,
              title: tab == null ? HomeCopy.paidNow : HomeCopy.onTab(tab),
              sub: tab == null ? HomeCopy.paidNowSub : HomeCopy.onTabSub,
              boldTitle: true,
            ),
            if (onEdit != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SheetAction(
                  icon: Icons.edit_outlined,
                  label: HomeCopy.editExpense,
                  onPressed: () {
                    Navigator.of(context).pop();
                    onEdit();
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  /// The earlier expenses behind "N earlier today", newest first. Each row
  /// opens that expense's sheet, like the rows above it on Home. The total
  /// is the row's own sum ([TodayRows.sumOf]), so the two never differ.
  static Future<void> earlier(
    BuildContext context, {
    required List<TodayExpense> expenses,
    required String currency,
    ValueChanged<TodayExpense>? onExpense,
  }) {
    final sum = TodayRows.sumOf(expenses, currency);
    return TitledSheet.show(
      context,
      title: HomeCopy.earlierSheetTitle(
        expenses.length,
        LineCopy.amount(sum, currency),
      ),
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final t in expenses)
            SheetRow(
              key: ValueKey('earlier_${t.expense.id}'),
              shape: MoneyShapeKind.spent,
              title: TodayRows.titleOf(t),
              sub: AppDates.time(context, t.expense.date),
              trailing: LineCopy.amount(t.expense.amount, currency),
              onTap: onExpense == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      onExpense(t);
                    },
            ),
        ],
      ),
    );
  }
}

/// A sheet (spec §3.1): `surface`, top radius 20, padding 6/20/28, a
/// 56 dp header with the title (20/700) and a 48 dp Close that takes
/// focus. Named by its title for screen readers.
class TitledSheet extends StatelessWidget {
  final String title;
  final WidgetBuilder builder;

  const TitledSheet({super.key, required this.title, required this.builder});

  static Future<void> show(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
  }) => AppBottomSheet.show<void>(
    context: context,
    showDragHandle: false,
    builder: (_) => TitledSheet(title: title, builder: builder),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: CurrencyFormatter.forSpeech(title),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        semanticsLabel: CurrencyFormatter.speechLabel(title),
                        style: LineType.sheetTitle.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Transform.translate(
                    offset: const Offset(12, 0),
                    child: IconButton(
                      autofocus: true,
                      tooltip: HomeCopy.close,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 22),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(child: SingleChildScrollView(child: builder(context))),
          ],
        ),
      ),
    );
  }
}

/// A row in a sheet: a shape, a title and a sub-line, and an amount; at
/// least 52 dp tall. With [onTap] the whole row is one button.
class SheetRow extends StatelessWidget {
  final MoneyShapeKind shape;
  final String title;
  final String sub;
  final String? trailing;
  final bool quietTrailing;
  final bool boldTitle;
  final VoidCallback? onTap;

  const SheetRow({
    super.key,
    required this.shape,
    required this.title,
    required this.sub,
    this.trailing,
    this.quietTrailing = false,
    this.boldTitle = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final row = MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              MoneyShape(
                kind: shape,
                size: shape == MoneyShapeKind.day ? 20 : 16,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: LineType.rowTitle.copyWith(
                        fontWeight: boldTitle ? FontWeight.w700 : null,
                        color: ink,
                      ),
                    ),
                    Text(sub, style: LineType.meta.copyWith(color: muted)),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                Text(
                  trailing!,
                  semanticsLabel: CurrencyFormatter.speechLabel(trailing!),
                  style: AppTypography.figureAt(
                    type.moneyBody,
                    weight: quietTrailing ? FontWeight.w600 : FontWeight.w700,
                  ).copyWith(color: quietTrailing ? muted : ink),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        overlayColor: WidgetStatePropertyAll(context.line.raised),
        child: row,
      ),
    );
  }
}

/// The outline button in a sheet ("Edit expense", "Link bills"): 48 dp,
/// fully round, 1.5 dp `fg` border.
class SheetAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const SheetAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: ink,
          side: BorderSide(color: ink, width: 1.5),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: LineType.action,
          overlayColor: context.line.raised,
        ),
      ),
    );
  }
}
