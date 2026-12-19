import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/home_sheets.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/presentation/history/widgets/expense_history_item.dart';
import 'day_figures.dart';
import 'report_copy.dart';
import 'report_section.dart';

/// What "Other dates" picked.
sealed class OtherDatesChoice {
  const OtherDatesChoice();
}

/// This week or the last 30 days.
class OtherDatesStretch extends OtherDatesChoice {
  final bool week;
  const OtherDatesStretch({required this.week});
}

/// Custom dates: the range picker opens next.
class OtherDatesCustom extends OtherDatesChoice {
  const OtherDatesCustom();
}

/// One of the earlier budgets.
class OtherDatesBudget extends OtherDatesChoice {
  final BudgetEntity budget;
  const OtherDatesBudget(this.budget);
}

/// A stretch the sheet offers, with its dates and what was spent in it
/// (null until it is read, or when it can't be).
typedef OtherDatesStretchFigures = ({String dates, Future<String?> spent});

/// "Other dates" (spec §3.4): Reports follow the budgets; any other
/// stretch of days is picked here. This week, Last 30 days, Earlier
/// budgets (one at a time) and Custom dates, four rows built the same way.
abstract final class OtherDatesSheet {
  static Future<OtherDatesChoice?> show(
    BuildContext context, {
    required OtherDatesStretchFigures week,
    required OtherDatesStretchFigures last30,
    required List<BudgetEntity> earlier,
  }) => AppBottomSheet.show<OtherDatesChoice>(
    context: context,
    showDragHandle: false,
    builder: (sheetContext) => TitledSheet(
      title: ReportCopy.otherDates,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ReportSection.measure),
            child: Text(
              ReportCopy.otherDatesIntro,
              style: ReportSection.subtitleStyle(context),
            ),
          ),
          const SizedBox(height: 8),
          _StretchRow(
            key: const ValueKey('otherDates_week'),
            title: ReportCopy.thisWeek,
            figures: week,
            onTap: () => Navigator.of(
              sheetContext,
            ).pop(const OtherDatesStretch(week: true)),
          ),
          _StretchRow(
            key: const ValueKey('otherDates_last30'),
            title: ReportCopy.last30Days,
            figures: last30,
            onTap: () => Navigator.of(
              sheetContext,
            ).pop(const OtherDatesStretch(week: false)),
          ),
          if (earlier.isNotEmpty)
            _SheetRow(
              key: const ValueKey('otherDates_earlier'),
              title: ReportCopy.earlierBudgets,
              sub: ReportCopy.earlierBudgetsSub(earlier.first.name),
              onTap: () async {
                final budget = await _pickEarlier(context, earlier);
                if (budget != null && sheetContext.mounted) {
                  Navigator.of(sheetContext).pop(OtherDatesBudget(budget));
                }
              },
            ),
          _SheetRow(
            key: const ValueKey('otherDates_custom'),
            title: ReportCopy.customDates,
            sub: ReportCopy.customDatesSub,
            onTap: () =>
                Navigator.of(sheetContext).pop(const OtherDatesCustom()),
          ),
        ],
      ),
    ),
  );

  /// The earlier budgets, most recent first, one to pick.
  static Future<BudgetEntity?> _pickEarlier(
    BuildContext context,
    List<BudgetEntity> earlier,
  ) => AppBottomSheet.show<BudgetEntity>(
    context: context,
    showDragHandle: false,
    builder: (sheetContext) => TitledSheet(
      title: ReportCopy.earlierBudgets,
      // TitledSheet scrolls its body.
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final b in earlier)
            _SheetRow(
              key: ValueKey('earlierBudget_${b.id}'),
              title: b.name,
              sub:
                  '${AppDates.span(b.startDate, b.endDate, withYear: true)}'
                  ' · ${AppMoney.format(b.monthlyAmount, currency: b.currency)}',
              onTap: () => Navigator.of(sheetContext).pop(b),
            ),
        ],
      ),
    ),
  );
}

class _StretchRow extends StatelessWidget {
  final String title;
  final OtherDatesStretchFigures figures;
  final VoidCallback onTap;

  const _StretchRow({
    super.key,
    required this.title,
    required this.figures,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: figures.spent,
    builder: (context, snapshot) => _SheetRow(
      title: title,
      sub: ReportCopy.stretchSub(figures.dates, snapshot.data),
      onTap: onTap,
    ),
  );
}

/// A 60 dp row: title over a muted line, a chevron at the end, a hairline
/// under it.
class _SheetRow extends StatelessWidget {
  final String title;
  final String sub;
  final VoidCallback onTap;

  const _SheetRow({
    super.key,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: CurrencyFormatter.forSpeech(
        [title, sub].join(L10n.current.commonListSeparator),
      ),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: context.line.raised,
        splashFactory: NoSplash.splashFactory,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.line.hair)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: LineType.rowTitle.copyWith(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(sub, style: LineType.meta.copyWith(color: muted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.chevron_right_rounded, size: 20, color: muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A day opened from its row (spec §3.4, "Tap a day to see its
/// expenses"): the day's figures, then what was bought, in Activity's
/// rows. Tapping one closes the sheet and opens it.
abstract final class ReportDaySheet {
  static Future<ExpenseEntity?> show(
    BuildContext context, {
    required DateTime day,
    required DayFigures? figures,
    required List<ExpenseEntity> expenses,
    required List<ExpenseCategory> categories,
    required String currency,
  }) {
    final own = [
      for (final e in expenses)
        if (e.date.year == day.year &&
            e.date.month == day.month &&
            e.date.day == day.day)
          e,
    ]..sort((a, b) => b.time.compareTo(a.time));
    ExpenseCategory? category(String id) {
      for (final c in categories) {
        if (c.id == id) return c;
      }
      return null;
    }

    final f = figures;
    final sub = f == null
        ? null
        : ReportCopy.daySub(
            AppMoney.format(f.spent, currency: currency),
            AppMoney.format(f.shownTarget, currency: currency, floored: true),
            ReportCopy.result(
              f.over
                  ? AppMoney.format(-f.difference, currency: currency)
                  : AppMoney.format(
                      f.difference,
                      currency: currency,
                      floored: true,
                    ),
              over: f.over,
              today: f.isToday,
            ),
          );
    return AppBottomSheet.show<ExpenseEntity>(
      context: context,
      showDragHandle: false,
      builder: (sheetContext) => TitledSheet(
        title: ReportCopy.dayTitle(day),
        builder: (context) {
          final muted = Theme.of(context).colorScheme.onSurfaceVariant;
          // TitledSheet scrolls its body.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (sub != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    sub,
                    semanticsLabel: CurrencyFormatter.speechLabel(sub),
                    style: LineType.body.copyWith(color: muted),
                  ),
                ),
              if (own.isEmpty)
                Text(
                  ReportCopy.nothingThatDay,
                  style: LineType.body.copyWith(color: muted),
                ),
              for (final e in own)
                ExpenseHistoryItem(
                  key: ValueKey('dayExpense_${e.id}'),
                  expense: e,
                  category: category(e.categoryId),
                  currency: currency,
                  onTap: () => Navigator.of(sheetContext).pop(e),
                ),
            ],
          );
        },
      ),
    );
  }
}
