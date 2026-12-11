import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/csv_import_preview.dart';
import '../../domain/services/import_today_figures.dart';
import 'data_words.dart';

/// "Import this file?": a spreadsheet read and checked before anything is
/// written. How many expenses, their days and total, the budget they go
/// into (with Change), every row that won't come in with its reason and
/// row number, and what they do to Today's Safe Spending. "Import 12
/// expenses" is the one filled action.
///
/// Pops the budget the rows that name none go into (an empty string for a
/// budget made for them), or null when closed.
class CsvImportSheet extends StatefulWidget {
  final CsvImportPreview preview;
  final ImportTodayFigures? todayFigures;

  /// Today, for the dates' years and "before today"; tests pin it.
  final DateTime Function() clock;

  const CsvImportSheet({
    super.key,
    required this.preview,
    this.todayFigures,
    this.clock = DateTime.now,
  });

  static const String title = 'Import this file?';

  static Future<String?> show(
    BuildContext context, {
    required CsvImportPreview preview,
    ImportTodayFigures? todayFigures,
    DateTime Function() clock = DateTime.now,
  }) => AppBottomSheet.show<String>(
    context: context,
    builder: (_) => CsvImportSheet(
      preview: preview,
      todayFigures: todayFigures,
      clock: clock,
    ),
  );

  /// "1 is already in Monivo (row 4). 1 has no amount (row 15)." with
  /// [otherCurrency] the rows no budget's currency takes.
  static String skipWords(
    Map<CsvSkip, List<int>> skipped, {
    List<int> otherCurrency = const [],
  }) {
    String line(List<int> rows, String one, String many) =>
        '${rows.length} ${rows.length == 1 ? one : many} '
        '(${DataWords.rows(rows)}).';
    final currency = [...?skipped[CsvSkip.otherCurrency], ...otherCurrency]
      ..sort();
    return [
      if (skipped[CsvSkip.alreadyHere] case final rows? when rows.isNotEmpty)
        line(rows, 'is already in Monivo', 'are already in Monivo'),
      if (skipped[CsvSkip.noAmount] case final rows? when rows.isNotEmpty)
        line(rows, 'has no amount', 'have no amount'),
      if (skipped[CsvSkip.unreadable] case final rows? when rows.isNotEmpty)
        line(rows, 'couldn’t be read', 'couldn’t be read'),
      if (currency.isNotEmpty)
        '${line(currency, 'is in a currency none of your budgets use', 'are in a currency none of your budgets use')} '
            'Amounts are never converted.',
    ].join(' ');
  }

  @override
  State<CsvImportSheet> createState() => _CsvImportSheetState();
}

class _CsvImportSheetState extends State<CsvImportSheet> {
  late String? _target = widget.preview.defaultTarget?.id;
  late CsvImportPlan _plan = widget.preview.plan(_target);

  /// Today's figures before and after, for the budget the rows go into.
  ({TodayFigure before, TodayFigure after})? _today;

  @override
  void initState() {
    super.initState();
    _readToday();
  }

  /// The budget whose figures the day line reads: the target, else the one
  /// most rows go into.
  String? get _dayBudget {
    if (widget.preview.hasFreeRows && _plan.target != null) {
      return _plan.target!.id;
    }
    final counts = <String, int>{};
    for (final id in _plan.into.values) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    return (counts.entries.toList()..sort((a, b) => b.value - a.value))
        .first
        .key;
  }

  Future<void> _readToday() async {
    final figures = widget.todayFigures;
    final id = _dayBudget;
    final plan = _plan;
    if (figures == null || id == null || id == CsvImportPreview.newBudget) {
      if (mounted) setState(() => _today = null);
      return;
    }
    try {
      final run = await figures.withExpenses(id, [
        for (final r in plan.rowsInto(id)) (amount: r.amount, date: r.date),
      ]);
      if (mounted && identical(plan, _plan)) setState(() => _today = run);
    } catch (e) {
      debugPrint('[error] Reading what an import does to today: $e');
    }
  }

  Future<void> _change() async {
    final picked = await AppBottomSheet.show<String>(
      context: context,
      builder: (_) => _TargetPicker(
        preview: widget.preview,
        selected: _plan.target?.id,
        clock: widget.clock,
      ),
    );
    if (picked == null || !mounted || picked == _plan.target?.id) return;
    setState(() {
      _target = picked;
      _plan = widget.preview.plan(picked);
      _today = null;
    });
    _readToday();
  }

  /// The currency every row coming in is counted in, or null when they
  /// land in budgets of different currencies.
  String? get _currency {
    final currencies = {
      for (final id in _plan.into.values)
        id == CsvImportPreview.newBudget
            ? (_plan.newBudgetCurrency ?? 'INR')
            : widget.preview.budgetById(id)?.currency,
    };
    return currencies.length == 1 ? currencies.single : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final preview = widget.preview;
    final plan = _plan;
    final count = plan.count;
    final now = widget.clock();
    final currency = _currency;
    final dates = [for (final r in plan.into.keys) r.date];

    String? total;
    if (currency != null && count > 0) {
      final money = MoneyMath.forCurrency(currency);
      total = CurrencyFormatter.format(
        money.toAmount(
          plan.into.keys.fold<int>(0, (s, r) => s + money.toUnits(r.amount)),
        ),
        code: currency,
      );
    }

    final skippedCount =
        preview.skipped.values.fold<int>(0, (s, rows) => s + rows.length) +
        plan.otherCurrencyRows.length;
    final fileName = preview.path.split(RegExp(r'[/\\]')).last;

    return SingleChildScrollView(
      key: const Key('csvImportSheet'),
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSheetHeader(title: CsvImportSheet.title),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.description_outlined, size: 18, color: muted),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        fileName,
                        style: LineType.meta.copyWith(color: muted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  count == 0
                      ? 'Nothing new to import'
                      : DataWords.count(count, 'expense'),
                  key: const Key('csvImportCount'),
                  style: AppTypography.figureAt(
                    context.appTypography.moneyTitle,
                    size: 24,
                    weight: FontWeight.w800,
                  ).copyWith(color: ink),
                ),
                if (count > 0) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    [
                      DataWords.days(dates, now: now),
                      if (total != null) '$total in all',
                    ].join(', '),
                    key: const Key('csvImportSpan'),
                    semanticsLabel: CurrencyFormatter.speechLabel(
                      [
                        DataWords.days(dates, now: now),
                        if (total != null) '$total in all',
                      ].join(', '),
                    ),
                    style: LineType.body.copyWith(color: ink),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (count > 0) ...[
                  Text('Into', style: LineType.status.copyWith(color: muted)),
                  const SizedBox(height: AppSpacing.xxs),
                  _intoRow(context, now: now),
                ],
                if (skippedCount > 0)
                  AppListRow(
                    key: const Key('csvImportSkipped'),
                    leading: Icon(Icons.info_outline_rounded, color: muted),
                    title:
                        '${DataWords.count(skippedCount, 'row')} '
                        '${count == 0 ? 'won’t come in' : 'will be skipped'}',
                    subtitleWidget: Text(
                      CsvImportSheet.skipWords(
                        preview.skipped,
                        otherCurrency: plan.otherCurrencyRows,
                      ),
                      style: LineType.body.copyWith(color: muted),
                    ),
                  ),
                if (plan.outsideRows.isNotEmpty)
                  AppListRow(
                    key: const Key('csvImportOutside'),
                    leading: Icon(Icons.event_busy_outlined, color: muted),
                    title:
                        '${DataWords.count(plan.outsideRows.length, 'row')} '
                        'outside its budget’s dates',
                    subtitleWidget: Text(
                      '${DataWords.rows(plan.outsideRows)[0].toUpperCase()}'
                      '${DataWords.rows(plan.outsideRows).substring(1)}: '
                      'kept, but no budget counts '
                      '${plan.outsideRows.length == 1 ? 'it' : 'them'}.',
                      style: LineType.body.copyWith(color: muted),
                    ),
                  ),
                if (_dayLine(dates, now) case final line?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 34 * 14),
                    child: Text.rich(
                      line,
                      key: const Key('csvImportToday'),
                      semanticsLabel: CurrencyFormatter.speechLabel(
                        line.toPlainText(),
                      ),
                      style: LineType.body.copyWith(color: ink),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (count > 0)
                  PrimaryButton(
                    buttonKey: const Key('csvImportConfirm'),
                    label: 'Import ${DataWords.count(count, 'expense')}',
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(plan.target?.id ?? CsvImportPreview.newBudget),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "December" / "₹30,000 · 1 to 30 Dec. Its dates cover every row.", with
  /// Change when the free rows have another budget to go into.
  Widget _intoRow(BuildContext context, {required DateTime now}) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final preview = widget.preview;
    final plan = _plan;
    final target = plan.target;
    final free = preview.hasFreeRows;

    // Where the rows go: the free rows' budget, then any the file names.
    final destinations = <String, int>{};
    for (final id in plan.into.values) {
      destinations[id] = (destinations[id] ?? 0) + 1;
    }
    String nameOf(String id) => id == CsvImportPreview.newBudget
        ? 'A new budget'
        : (preview.budgetById(id)?.name ?? 'A budget');

    final String title;
    final String detail;
    if (free && target != null) {
      title = target.name;
      final freeRows = plan.into.entries
          .where((e) => e.key.isFree && e.value == target.id)
          .length;
      final covered = plan.into.keys
          .where((r) => r.isFree && plan.into[r] == target.id)
          .where((r) => target.holds(r.date))
          .length;
      final why =
          !identical(target, preview.defaultTarget) &&
              target.id != preview.defaultTarget?.id
          ? ''
          : covered == freeRows
          ? ' Its dates cover every row.'
          : ' Its dates cover $covered of $freeRows rows.';
      final others = destinations.keys
          .where((id) => id != target.id)
          .map((id) => '${destinations[id]} in ${nameOf(id)}')
          .toList();
      detail =
          '${_budgetLine(target, now)}.$why'
          '${others.isEmpty ? '' : ' ${DataWords.and(others)}, as the file says.'}';
    } else {
      title = DataWords.and([for (final id in destinations.keys) nameOf(id)]);
      detail = destinations.length == 1
          ? (destinations.keys.single == CsvImportPreview.newBudget
                ? 'Made for these expenses, this month.'
                : _budgetLine(
                    preview.budgetById(destinations.keys.single)!,
                    now,
                  ))
          : DataWords.and([
              for (final MapEntry(:key, :value) in destinations.entries)
                '$value in ${nameOf(key)}',
            ]);
    }
    final canChange = free && preview.targets.length > 1;
    return AppListRow(
      key: const Key('csvImportInto'),
      leading: Icon(Icons.account_balance_wallet_outlined, color: muted),
      title: title,
      subtitleWidget: Text(
        detail,
        semanticsLabel: CurrencyFormatter.speechLabel(detail),
        style: LineType.body.copyWith(color: muted),
      ),
      semanticLabel: canChange
          ? 'Into $title. Change budget'
          : 'Into $title. $detail',
      trailing: canChange ? Icon(Icons.chevron_right, color: muted) : null,
      onTap: canChange ? _change : null,
    );
  }

  static String _budgetLine(CsvImportBudget b, DateTime now) =>
      '${CurrencyFormatter.format(b.amount, code: b.currency)} · '
      '${AppDates.span(b.startDate, b.endDate, now: now).replaceAll(' – ', ' to ')}';

  /// "They’re dated before today, so Today’s Safe Spending goes from
  /// ₹868.18 to ₹770.90, leaving ₹470.90 for today." Null when nothing
  /// moves today.
  InlineSpan? _dayLine(List<DateTime> dates, DateTime now) {
    final run = _today;
    if (run == null) return null;
    final before = run.before;
    final after = run.after;
    final code = before.currency;
    String safe(double v) => CurrencyFormatter.formatFloored(v, code: code);
    final bold = const TextStyle(
      fontWeight: FontWeight.w700,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    final today = DateTime(now.year, now.month, now.day);
    final allBefore = dates.every(
      (d) => DateTime(d.year, d.month, d.day).isBefore(today),
    );
    final dailyMoves = safe(before.daily) != safe(after.daily);
    final leftMoves =
        safe(before.leftToday) != safe(after.leftToday) ||
        safe(before.overToday) != safe(after.overToday);
    if (!dailyMoves && !leftMoves) return null;
    final rest = after.overToday > 0
        ? [
            const TextSpan(text: ', and today is '),
            TextSpan(text: safe(after.overToday), style: bold),
            const TextSpan(text: ' over.'),
          ]
        : [
            const TextSpan(text: ', leaving '),
            TextSpan(text: safe(after.leftToday), style: bold),
            const TextSpan(text: ' for today.'),
          ];
    if (!dailyMoves) {
      return TextSpan(
        children: [
          const TextSpan(text: 'Left today goes from '),
          TextSpan(text: safe(before.leftToday), style: bold),
          const TextSpan(text: ' to '),
          TextSpan(text: safe(after.leftToday), style: bold),
          const TextSpan(text: '.'),
        ],
      );
    }
    return TextSpan(
      children: [
        TextSpan(
          text: allBefore
              ? 'They’re dated before today, so Today’s Safe Spending goes '
                    'from '
              : 'Today’s Safe Spending goes from ',
        ),
        TextSpan(text: safe(before.daily), style: bold),
        const TextSpan(text: ' to '),
        TextSpan(text: safe(after.daily), style: bold),
        ...rest,
      ],
    );
  }
}

/// The budgets the free rows can go into, each with how many of them its
/// dates hold; the chosen one ticked.
class _TargetPicker extends StatelessWidget {
  final CsvImportPreview preview;
  final String? selected;
  final DateTime Function() clock;

  const _TargetPicker({
    required this.preview,
    required this.selected,
    required this.clock,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final free = preview.rows.where((r) => r.isFree).length;
    final now = clock();
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSheetHeader(
            title: 'Import into',
            subtitle: 'Amounts are never converted.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              children: [
                for (final b in preview.targets)
                  AppListRow(
                    key: Key('csvImportTarget_${b.id}'),
                    title: b.name,
                    subtitleWidget: Text(
                      '${_CsvImportSheetState._budgetLine(b, now)}. '
                      'Its dates cover ${preview.covered(b)} of $free.',
                      style: LineType.body.copyWith(color: muted),
                    ),
                    trailing: b.id == selected
                        ? Icon(
                            Icons.check_rounded,
                            color: theme.colorScheme.onSurface,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(b.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
