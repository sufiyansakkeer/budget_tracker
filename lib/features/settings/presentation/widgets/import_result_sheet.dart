import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../domain/entities/import_report.dart';
import '../../domain/services/import_today_figures.dart';
import 'data_words.dart';

/// A data file's import, said once it is done: a sheet titled with the
/// result ("14 expenses imported", "1 budget, 2 bills and 1 tab added")
/// that stays until Done. One row per outcome, each with its count and what
/// it means, and what the import did to Today's Safe Spending.
///
/// "Undo this import" shows only when the file only added expenses; pops
/// true when it is tapped.
class ImportResultSheet extends StatelessWidget {
  final ImportReport report;
  final String fileName;
  final TodayFigure? todayBefore;
  final TodayFigure? todayAfter;
  final DateTime Function() clock;

  const ImportResultSheet({
    super.key,
    required this.report,
    required this.fileName,
    this.todayBefore,
    this.todayAfter,
    this.clock = DateTime.now,
  });

  static const String nothingNew = 'Nothing new to import.';
  static const String newerKept =
      'Where both had a copy, the newer one was kept.';

  static Future<bool> show(
    BuildContext context, {
    required ImportReport report,
    required String fileName,
    TodayFigure? todayBefore,
    TodayFigure? todayAfter,
    DateTime Function() clock = DateTime.now,
  }) async =>
      await AppBottomSheet.show<bool>(
        context: context,
        builder: (_) => ImportResultSheet(
          report: report,
          fileName: fileName,
          todayBefore: todayBefore,
          todayAfter: todayAfter,
          clock: clock,
        ),
      ) ??
      false;

  /// Whether the import wrote nothing at all.
  static bool isNothing(ImportReport r) =>
      r.imported == 0 && r.updated == 0 && !r.changedOtherKinds;

  /// A spreadsheet's ending: "12 expenses ₹2,140 imported", the total
  /// left out when they went into budgets of different currencies.
  static String csvNotice(ImportReport r) {
    final count = DataWords.count(r.imported, 'expense');
    final currencies = {for (final g in r.groups) g.currency};
    if (currencies.length != 1) return '$count imported';
    final code = currencies.single;
    final money = MoneyMath.forCurrency(code);
    final total = money.toAmount(
      r.groups.fold<int>(0, (s, g) => s + money.toUnits(g.total)),
    );
    return '$count ${CurrencyFormatter.format(total, code: code)} imported';
  }

  /// "14 expenses imported", "1 budget, 2 bills and 1 tab added", "1
  /// budget updated", or [nothingNew].
  static String title(ImportReport r) {
    if (isNothing(r)) return nothingNew;
    if (!r.changedOtherKinds) {
      return r.imported > 0
          ? '${DataWords.count(r.imported, 'expense')} imported'
          : '${DataWords.count(r.updated, 'expense')} updated';
    }
    List<String> parts(
      List<String> Function(ImportedKind) names,
      int expenses,
    ) => [
      if (names(r.budgets).isNotEmpty)
        DataWords.count(names(r.budgets).length, 'budget'),
      if (names(r.bills).isNotEmpty)
        DataWords.count(names(r.bills).length, 'bill'),
      if (names(r.payLaterTabs).isNotEmpty)
        DataWords.count(names(r.payLaterTabs).length, 'tab'),
      if (expenses > 0) DataWords.count(expenses, 'expense'),
    ];
    final added = parts((k) => k.added, r.imported);
    if (added.isNotEmpty) return '${DataWords.and(added)} added';
    final updated = parts((k) => k.updated, r.updated);
    if (updated.isNotEmpty) return '${DataWords.and(updated)} updated';
    // Only categories changed.
    final c = r.categories;
    return c.added.isNotEmpty
        ? '${DataWords.count(c.added.length, 'category', 'categories')} added'
        : '${DataWords.count(c.updated.length, 'category', 'categories')} '
              'updated';
  }

  /// "1 added, Goa trip. 1 updated to a newer copy, Personal."
  static String kindWords(ImportedKind k) => [
    if (k.added.isNotEmpty) '${k.added.length} added, ${_names(k.added)}.',
    if (k.updated.isNotEmpty)
      '${k.updated.length} updated to a newer copy, ${_names(k.updated)}.',
  ].join(' ');

  /// Up to three names, then how many more.
  static String _names(List<String> names) => names.length <= 3
      ? DataWords.and(names)
      : '${names.take(3).join(', ')} and ${names.length - 3} more';

  /// "Wed 2 to Tue 8 Dec, ₹2,140".
  static String groupWords(ImportedGroup g, DateTime now) =>
      '${DataWords.days(g.dates, now: now)}, '
      '${CurrencyFormatter.format(g.total, code: g.currency)}';

  /// "41 already in Monivo", with "none new" when nothing came in.
  static String _already(ImportReport r) =>
      '${r.duplicates} already in Monivo${r.imported == 0 && r.updated == 0 ? ', none new' : ''}';

  /// The rows a file had that weren't written, by reason.
  static String? _notWritten(ImportReport r) {
    final parts = [
      if (r.unreadable > 0) '${r.unreadable} couldn’t be read',
      if (r.otherCurrency > 0)
        '${r.otherCurrency} ${r.otherCurrency == 1 ? 'is' : 'are'} in a '
            'currency their budget doesn’t use',
    ];
    return parts.isEmpty ? null : '${DataWords.and(parts)}.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final r = report;
    final now = clock();
    final anyUpdate =
        r.updated > 0 ||
        [
          r.budgets,
          r.bills,
          r.payLaterTabs,
          r.categories,
        ].any((k) => k.updated.isNotEmpty);
    final today = _todayRow(context);
    final todayBudget = todayBefore?.budgetId;

    Widget row(
      String key,
      IconData icon,
      String title,
      String detail, {
      String? speech,
    }) => AppListRow(
      key: Key('importResult_$key'),
      leading: Icon(icon, color: muted),
      title: title,
      subtitleWidget: Text(
        detail,
        semanticsLabel: CurrencyFormatter.speechLabel(detail),
        style: LineType.body.copyWith(color: muted),
      ),
      semanticLabel: speech,
    );

    final notWritten = _notWritten(r);
    final rows = <Widget>[];
    if (!r.changedOtherKinds) {
      // A file of expenses: one row per budget they went into, today's
      // amount after the budget it moved.
      var todayPlaced = false;
      for (final g in r.groups) {
        rows.add(
          row(
            'group_${g.budgetId}',
            Icons.check_rounded,
            '${g.count} in ${g.budgetName}',
            groupWords(g, now),
          ),
        );
        if (today != null && g.budgetId == todayBudget) {
          rows.add(today);
          todayPlaced = true;
        }
      }
      if (today != null && !todayPlaced) rows.add(today);
      if (r.updated > 0) {
        rows.add(
          row(
            'updated',
            Icons.update_rounded,
            '${r.updated} updated to a newer copy',
            'The file’s copy was newer than yours.',
          ),
        );
      }
      if (r.duplicates > 0) {
        rows.add(
          row(
            'duplicates',
            Icons.repeat_rounded,
            '${r.duplicates} already in Monivo',
            'The same as yours, so they were left as they were.',
          ),
        );
      }
    } else {
      if (!r.budgets.isEmpty) {
        rows.add(
          row(
            'budgets',
            Icons.account_balance_wallet_outlined,
            'Budgets',
            kindWords(r.budgets),
          ),
        );
      }
      if (!r.bills.isEmpty || r.setAside.isNotEmpty) {
        final setAside = [
          for (final s in r.setAside)
            '${s.bill} ${CurrencyFormatter.format(s.amount, code: s.currency)} '
                'is set aside from ${s.budget}.',
        ];
        rows.add(
          row(
            'bills',
            Icons.receipt_long_outlined,
            'Bills',
            [
              kindWords(r.bills),
              ...setAside,
            ].where((s) => s.isNotEmpty).join(' '),
          ),
        );
      }
      if (today != null) rows.add(today);
      if (!r.payLaterTabs.isEmpty) {
        rows.add(
          row(
            'tabs',
            Icons.link_rounded,
            'Pay later tabs',
            kindWords(r.payLaterTabs),
          ),
        );
      }
      final expenses = [
        if (r.imported > 0)
          '${r.imported} added'
              '${r.groups.isEmpty ? '' : ', ${DataWords.and([for (final g in r.groups) '${g.count} in ${g.budgetName}'])}'}.',
        if (r.updated > 0) '${r.updated} updated to a newer copy.',
        if (r.duplicates > 0) '${_already(r)}.',
      ];
      if (expenses.isNotEmpty) {
        rows.add(
          row('expenses', Icons.list_rounded, 'Expenses', expenses.join(' ')),
        );
      }
      if (!r.categories.isEmpty) {
        rows.add(
          row(
            'categories',
            Icons.sell_outlined,
            'Categories',
            'Replaced by the file’s list. ${kindWords(r.categories)}',
          ),
        );
      }
    }
    if (notWritten != null) {
      rows.add(
        row(
          'notWritten',
          Icons.info_outline_rounded,
          '${r.unreadable + r.otherCurrency} not imported',
          notWritten,
        ),
      );
    }

    final undo = r.undoable && r.addedExpenseIds.isNotEmpty;
    return SingleChildScrollView(
      key: const Key('importResultSheet'),
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: title(r),
            subtitle: anyUpdate || r.changedOtherKinds
                ? 'From $fileName. $newerKept'
                : 'From $fileName',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...rows,
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (undo)
                      TextButton(
                        key: const Key('importResultUndo'),
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Undo this import'),
                      ),
                    LineOutlineButton(
                      key: const Key('importResultDone'),
                      label: 'Done',
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "Today’s Safe Spending ₹868.18 → ₹770.90" / "The 12 are dated before
  /// today, so it changed at once. ₹470.90 is left today." Null when the
  /// import didn't move today.
  Widget? _todayRow(BuildContext context) {
    final before = todayBefore;
    final after = todayAfter;
    if (before == null || after == null) return null;
    if (before.budgetId != after.budgetId) return null;
    final code = after.currency;
    String safe(double v) => CurrencyFormatter.formatFloored(v, code: code);
    final moved =
        safe(before.daily) != safe(after.daily) ||
        safe(before.leftToday) != safe(after.leftToday) ||
        safe(before.overToday) != safe(after.overToday);
    if (!moved) return null;

    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final group = report.groups
        .where((g) => g.budgetId == after.budgetId)
        .firstOrNull;
    final bill = report.setAside
        .where((s) => s.budget == after.budgetName)
        .firstOrNull;
    final why = switch ((group, bill)) {
      (final g?, _)
          when !report.changedOtherKinds &&
              g.dates.every((d) => d.isBefore(today)) =>
        g.count == 1
            ? 'It is dated before today, so it changed at once.'
            : 'The ${g.count} are dated before today, so it changed at once.',
      (_, final b?) => '${b.bill} is now set aside, so it changed at once.',
      _ => 'The file changed it at once.',
    };
    final left = after.overToday > 0
        ? 'Today is ${safe(after.overToday)} over.'
        : '${safe(after.leftToday)} is left today.';
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final figures = '${safe(before.daily)} → ${safe(after.daily)}';
    final detail = '$why $left';
    return AppListRow(
      key: const Key('importResult_today'),
      leading: Icon(Icons.show_chart_rounded, color: muted),
      title: 'Today’s Safe Spending $figures',
      subtitleWidget: Text(
        detail,
        semanticsLabel: CurrencyFormatter.speechLabel(detail),
        style: LineType.body.copyWith(color: muted),
      ),
      semanticLabel: CurrencyFormatter.speechLabel(
        'Today’s Safe Spending went from ${safe(before.daily)} to '
        '${safe(after.daily)}. $detail',
      ),
    );
  }
}
