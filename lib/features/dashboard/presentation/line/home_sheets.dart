import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/entities/today_expense.dart';
import 'home_copy.dart';
import 'line_copy.dart';
import 'line_stop.dart';
import 'today_rows.dart';

/// Home's sheets (spec §3.1): a stop's, an expense's and the earlier
/// expenses'. Each is a modal dialog named by its title, with a 48 dp Close
/// that takes focus when it opens; closing returns focus to the opener.
abstract final class HomeSheets {
  /// The sheet for one stop mark: its bills, settle-ups, a not-linked bill
  /// (with "Link bills"), or the end of the period.
  static Future<void> stop(
    BuildContext context, {
    required StopCopy stop,
    required SafeToSpendEntity entity,
    Map<String, double> tabOwed = const {},
    VoidCallback? onLinkBills,
  }) {
    final code = entity.currency;
    return C4Sheet.show(
      context,
      title: stop.sheetTitle,
      builder: (context) {
        final rows = <Widget>[];
        var linkBills = false;
        for (final s in stop.mark.stops) {
          switch (s.kind) {
            case LineStopKind.bill:
              rows.add(
                SheetRow(
                  shape: MoneyShapeKind.bill,
                  title: s.title,
                  sub: HomeCopy.billSub,
                  trailing: LineCopy.amount(s.amount ?? 0, code),
                ),
              );
            case LineStopKind.tab:
              final owed = s.id == null ? null : tabOwed[s.id];
              rows.add(
                SheetRow(
                  shape: MoneyShapeKind.tab,
                  title: HomeCopy.settleUp(s.title),
                  sub: HomeCopy.tabSub,
                  trailing: owed == null ? null : LineCopy.amount(owed, code),
                  quietTrailing: true,
                ),
              );
            case LineStopKind.notLinked:
              linkBills = true;
              rows.add(
                SheetRow(
                  shape: MoneyShapeKind.branch,
                  title: s.title,
                  sub: HomeCopy.notLinkedSub,
                  trailing: LineCopy.amount(s.amount ?? 0, code),
                ),
              );
            case LineStopKind.end:
              break;
          }
        }
        final theme = Theme.of(context);
        final hasEnd = stop.mark.stops.any((s) => s.kind == LineStopKind.end);
        final forecast = HomeCopy.endForecast(entity);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ...rows,
            if (hasEnd) ...[
              Text(
                HomeCopy.endFree(entity),
                semanticsLabel: CurrencyFormatter.speechLabel(
                  HomeCopy.endFree(entity),
                ),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              if (forecast != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    forecast,
                    semanticsLabel: CurrencyFormatter.speechLabel(forecast),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
            if (linkBills && onLinkBills != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SheetAction(
                  icon: Icons.link_rounded,
                  label: HomeCopy.linkBills,
                  onPressed: () {
                    Navigator.of(context).pop();
                    onLinkBills();
                  },
                ),
              ),
          ],
        );
      },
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
    return C4Sheet.show(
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

  /// The earlier expenses behind "N earlier today", newest first.
  static Future<void> earlier(
    BuildContext context, {
    required List<TodayExpense> expenses,
    required String currency,
  }) {
    final sum = expenses.fold<double>(0, (s, t) => s + t.expense.amount);
    return C4Sheet.show(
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
              shape: MoneyShapeKind.spent,
              title: TodayRows.titleOf(t),
              sub: AppDates.time(context, t.expense.date),
              trailing: LineCopy.amount(t.expense.amount, currency),
            ),
        ],
      ),
    );
  }
}

/// A C4 sheet (spec §3.1): `surface`, top radius 20, padding 6/20/28, a
/// 56 dp header with the title (20/700) and a 48 dp Close that takes
/// focus. Named by its title for screen readers.
class C4Sheet extends StatelessWidget {
  final String title;
  final WidgetBuilder builder;

  const C4Sheet({super.key, required this.title, required this.builder});

  static Future<void> show(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
  }) => AppBottomSheet.show<void>(
    context: context,
    showDragHandle: false,
    builder: (_) => C4Sheet(title: title, builder: builder),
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
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          height: 1.25,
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
/// least 52 dp tall.
class SheetRow extends StatelessWidget {
  final MoneyShapeKind shape;
  final String title;
  final String sub;
  final String? trailing;
  final bool quietTrailing;
  final bool boldTitle;

  const SheetRow({
    super.key,
    required this.shape,
    required this.title,
    required this.sub,
    this.trailing,
    this.quietTrailing = false,
    this.boldTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    return MergeSemantics(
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
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: boldTitle
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    Text(
                      sub,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: muted,
                      ),
                    ),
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
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          overlayColor: context.line.raised,
        ),
      ),
    );
  }
}
