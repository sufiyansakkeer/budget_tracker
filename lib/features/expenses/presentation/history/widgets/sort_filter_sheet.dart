import 'package:flutter/material.dart';

import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/currency/money_input.dart';
import '../../../../../core/dates/calendar_dates.dart';
import '../../../../../core/dates/date_range_format.dart';
import '../../../../../core/feedback/app_haptics.dart';
import '../../../../../core/theme/line_tokens.dart';
import '../../../../../core/theme/line_type.dart';
import '../../../../../core/widgets/app_amount_field.dart';
import '../../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../../core/widgets/app_fade_swap.dart';
import '../../../../../core/widgets/primary_button.dart';
import '../../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/expense_history_filter.dart';
import '../../../domain/entities/expense_history_sort.dart';
import '../../../domain/entities/expense_tag.dart';
import '../../../domain/entities/quick_date_preset.dart';
import '../../widgets/category_chooser_sheet.dart';
import '../../../../../l10n/l10n.dart';
import '../activity_copy.dart';
import 'activity_chip.dart';

/// What the Sort and filter sheet hands back when "Show N expenses" is
/// tapped.
typedef SortFilterChoice = ({
  ExpenseHistoryFilter filter,
  ExpenseSortOption sort,
});

/// Which expenses a filter leaves (search included), for the live counts.
typedef FilterMatcher = List<ExpenseEntity> Function(ExpenseHistoryFilter);

/// "When": the budget's whole period, this week, today, or chosen dates.
enum _When { budget, week, today, range }

/// Activity's one "Sort and filter" sheet (spec §3.3, A-03): Show (All ·
/// Bills · Pay later), When (This budget · This week · Today · Dates…), the
/// category, the four sorts, and amount, tags and receipt under More
/// filters. Each choice shows how many expenses it leaves, and the one
/// filled button says the result ("Show 3 expenses"). Close keeps the old
/// filters.
abstract final class SortFilterSheet {
  static Future<SortFilterChoice?> show(
    BuildContext context, {
    required ExpenseHistoryFilter filter,
    required ExpenseSortOption sort,
    required List<ExpenseCategory> categories,
    required FilterMatcher matching,
    required DateTime first,
    required DateTime today,
    List<String> tags = const [],
    String? currency,
  }) {
    return AppBottomSheet.show<SortFilterChoice>(
      context: context,
      builder: (_) => _SortFilterBody(
        filter: filter,
        sort: sort,
        categories: categories,
        matching: matching,
        first: first,
        today: today,
        tags: tags,
        currency: currency,
      ),
    );
  }

  /// How many sheet filters are on (the badge on "Sort and filter"): the
  /// kind, the dates, the amount, tags and receipt. The category is the
  /// chips'.
  static int countOn(ExpenseHistoryFilter f) => [
    f.kind != ExpenseKind.all,
    f.dateFrom != null || f.dateTo != null,
    f.minAmount != null || f.maxAmount != null,
    f.tags.isNotEmpty,
    f.receiptOnly,
  ].where((on) => on).length;
}

class _SortFilterBody extends StatefulWidget {
  final ExpenseHistoryFilter filter;
  final ExpenseSortOption sort;
  final List<ExpenseCategory> categories;
  final FilterMatcher matching;
  final DateTime first;
  final DateTime today;
  final List<String> tags;
  final String? currency;

  const _SortFilterBody({
    required this.filter,
    required this.sort,
    required this.categories,
    required this.matching,
    required this.first,
    required this.today,
    required this.tags,
    required this.currency,
  });

  @override
  State<_SortFilterBody> createState() => _SortFilterBodyState();
}

class _SortFilterBodyState extends State<_SortFilterBody> {
  late ExpenseHistoryFilter _filter = widget.filter;
  late ExpenseSortOption _sort = ActivityCopy.sorts.contains(widget.sort)
      ? widget.sort
      : ExpenseSortOption.newestFirst;
  late bool _more =
      widget.filter.minAmount != null ||
      widget.filter.maxAmount != null ||
      widget.filter.tags.isNotEmpty ||
      widget.filter.receiptOnly;
  late final _min = TextEditingController(
    text: widget.filter.minAmount == null
        ? ''
        : MoneyInput.forInput(widget.filter.minAmount!),
  );
  late final _max = TextEditingController(
    text: widget.filter.maxAmount == null
        ? ''
        : MoneyInput.forInput(widget.filter.maxAmount!),
  );

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int _count(ExpenseHistoryFilter f) => widget.matching(f).length;

  (DateTime, DateTime) get _week =>
      QuickDatePreset.thisWeek.range(now: widget.today);

  _When _whenOf(ExpenseHistoryFilter f) {
    final from = f.dateFrom?.dateOnly;
    final to = f.dateTo?.dateOnly;
    if (from == null && to == null) return _When.budget;
    final today = widget.today.dateOnly;
    final (a, b) = _week;
    // On a Monday the week is just today: say the one that was picked.
    if (f.datePreset == QuickDatePreset.thisWeek && from == a && to == b) {
      return _When.week;
    }
    if (from == today && to == today) return _When.today;
    if (from == a && to == b) return _When.week;
    return _When.range;
  }

  ExpenseHistoryFilter _withWhen(_When when) => switch (when) {
    _When.budget => _filter.copyWithDateRange(from: null, to: null),
    _When.today => _filter.copyWithDateRange(
      from: widget.today.dateOnly,
      to: widget.today.dateOnly,
      preset: QuickDatePreset.today,
    ),
    _When.week => _filter.copyWithDateRange(
      from: _week.$1,
      to: _week.$2,
      preset: QuickDatePreset.thisWeek,
    ),
    _When.range => _filter,
  };

  void _set(ExpenseHistoryFilter f) => setState(() => _filter = f);

  Future<void> _chooseDates() async {
    final range = await _DatesSheet.show(
      context,
      filter: _filter,
      matching: widget.matching,
      first: widget.first,
      today: widget.today,
    );
    if (range == null || !mounted) return;
    _set(_filter.copyWithDateRange(from: range.$1, to: range.$2));
  }

  Future<void> _chooseCategory() async {
    final id = await CategoryChooserSheet.show(
      context,
      categories: widget.categories,
      selectedId: _filter.categoryId,
    );
    if (id == null || !mounted) return;
    _set(_filter.copyWithCategory(id));
  }

  void _amountChanged() {
    final min = double.tryParse(_min.text.trim());
    final max = double.tryParse(_max.text.trim());
    _set(_filter.copyWithMinAmount(min).copyWithMaxAmount(max));
  }

  /// Clears Show, When, Category and More filters, as the empty state's
  /// Clear filters does. The sort is kept: it has its own radios.
  void _clear() {
    _min.clear();
    _max.clear();
    _set(const ExpenseHistoryFilter());
  }

  String _rangeLabel(ExpenseHistoryFilter f) {
    final from = f.dateFrom ?? widget.first;
    final to = f.dateTo ?? widget.today;
    return from.dateOnly == to.dateOnly
        ? AppDates.dayMonth(from)
        : AppDates.span(from, to);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final shown = _count(_filter);
    final when = _whenOf(_filter);
    String? categoryName;
    for (final c in widget.categories) {
      if (c.id == _filter.categoryId) categoryName = c.name;
    }

    Widget group(String label) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: LineType.meta.copyWith(
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
      ),
    );
    Widget chips(String label, List<Widget> children) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Wrap(spacing: 8, runSpacing: 8, children: children),
    );

    final t = context.l10n;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group(t.activitySheetShow),
        chips(t.activitySheetShow, [
          for (final kind in const [
            ExpenseKind.all,
            ExpenseKind.bills,
            ExpenseKind.payLater,
          ])
            ActivityChip(
              key: Key('sheetKind_${kind.name}'),
              label: ActivityCopy.kindName(kind),
              selected: _filter.kind == kind,
              count: _count(_filter.copyWithKind(kind)),
              onTap: () => _set(_filter.copyWithKind(kind)),
            ),
        ]),
        group(t.activitySheetWhen),
        chips(t.activitySheetWhen, [
          for (final (w, label) in [
            (_When.budget, t.activitySheetThisBudget),
            (_When.week, t.activityThisWeek),
            (_When.today, t.commonToday),
          ])
            ActivityChip(
              key: Key('sheetWhen_${w.name}'),
              label: label,
              selected: when == w,
              count: _count(_withWhen(w)),
              onTap: () => _set(_withWhen(w)),
            ),
          ActivityChip(
            key: const Key('sheetWhen_dates'),
            label: when == _When.range
                ? _rangeLabel(_filter)
                : t.activitySheetDates,
            semanticsLabel: when == _When.range
                ? t.activitySheetDatesChange(_rangeLabel(_filter))
                : t.activitySheetChooseDates,
            icon: Icons.calendar_today_outlined,
            selected: when == _When.range,
            onTap: _chooseDates,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        _LineButton(
          key: const Key('sheetCategory'),
          label: t.commonCategory,
          value: categoryName ?? t.activitySheetAllCategories,
          semanticsLabel: t.activitySheetCategoryChange(
            categoryName ?? t.activitySheetAllCategories,
          ),
          onTap: _chooseCategory,
          trailing: categoryName == null
              ? null
              : IconButton(
                  key: const Key('sheetCategoryClear'),
                  tooltip: t.activitySheetAllCategories,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => _set(_filter.copyWithCategory(null)),
                ),
        ),
        group(t.activitySheetSort),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: t.activitySheetSort,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final s in ActivityCopy.sorts)
                _SortRadio(
                  key: Key('sheetSort_${s.name}'),
                  title: ActivityCopy.sortName(s),
                  hint: ActivityCopy.sortHint(s),
                  selected: _sort == s,
                  onTap: () => setState(() => _sort = s),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _LineButton(
          key: const Key('sheetMoreFilters'),
          label: t.activitySheetMoreFilters,
          value: t.activitySheetMoreFiltersValue,
          quietValue: true,
          expanded: _more,
          onTap: () => setState(() => _more = !_more),
        ),
        AppFadeSwap(
          child: _more
              ? _moreFilters(ink, muted)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(title: ActivityCopy.sortAndFilter),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.md),
              child: body,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.line.hair)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  if (_filter.isActive)
                    LineTextLink(
                      key: const Key('sheetClearFilters'),
                      label: ActivityCopy.clearFilters,
                      onTap: _clear,
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: PrimaryButton(
                        buttonKey: const Key('applyFilters'),
                        label: ActivityCopy.showButton(shown),
                        onPressed: shown == 0
                            ? null
                            : () => Navigator.of(
                                context,
                              ).pop((filter: _filter, sort: _sort)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreFilters(Color ink, Color muted) {
    Widget amount(String label, TextEditingController c, Key key) => Expanded(
      child: AppAmountField(
        key: key,
        controller: c,
        currency: widget.currency,
        label: label,
        onChanged: (_) => _amountChanged(),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            context.l10n.commonAmount,
            style: LineType.meta.copyWith(
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
        ),
        Row(
          children: [
            amount(
              context.l10n.activitySheetAtLeast,
              _min,
              const Key('sheetMinAmount'),
            ),
            const SizedBox(width: AppSpacing.md),
            amount(
              context.l10n.activitySheetAtMost,
              _max,
              const Key('sheetMaxAmount'),
            ),
          ],
        ),
        if (widget.tags.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.md,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              context.l10n.activitySheetTags,
              style: LineType.meta.copyWith(
                fontWeight: FontWeight.w600,
                color: muted,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in widget.tags)
                ActivityChip(
                  key: Key('sheetTag_$tag'),
                  label: ExpenseTag.label(tag),
                  selected: _filter.tags.any((t) => ExpenseTag.same(t, tag)),
                  onTap: () {
                    final on = _filter.tags.any((t) => ExpenseTag.same(t, tag));
                    _set(
                      on
                          ? _filter.copyWithoutTag(tag)
                          : ExpenseHistoryFilter(
                              categoryId: _filter.categoryId,
                              dateFrom: _filter.dateFrom,
                              dateTo: _filter.dateTo,
                              minAmount: _filter.minAmount,
                              maxAmount: _filter.maxAmount,
                              tags: [..._filter.tags, tag],
                              receiptOnly: _filter.receiptOnly,
                              kind: _filter.kind,
                            ),
                    );
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        MergeSemantics(
          child: SwitchListTile(
            key: const Key('sheetReceiptOnly'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.l10n.activitySheetReceiptOnly,
              style: LineType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            value: _filter.receiptOnly,
            onChanged: (v) {
              AppHaptics.toggle(v);
              _set(_filter.copyWithReceiptOnly(v));
            },
          ),
        ),
      ],
    );
  }
}

/// A row that opens something: a small label, the value at the end and a
/// chevron (Category, More filters).
class _LineButton extends StatelessWidget {
  final String label;
  final String value;
  final String? semanticsLabel;
  final bool quietValue;

  /// For a fold: whether it is open (the chevron points up).
  final bool? expanded;
  final Widget? trailing;
  final VoidCallback onTap;

  const _LineButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.semanticsLabel,
    this.quietValue = false,
    this.expanded,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final row = Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            expanded: expanded,
            label:
                semanticsLabel ??
                context.l10n.activitySheetLineLabel(label, value),
            excludeSemantics: true,
            onTap: onTap,
            child: InkWell(
              onTap: onTap,
              splashFactory: NoSplash.splashFactory,
              highlightColor: line.raised,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    Text(
                      label,
                      style: LineType.meta.copyWith(
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LineType.body.copyWith(
                          fontWeight: quietValue ? null : FontWeight.w700,
                          color: quietValue ? muted : ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      expanded == null
                          ? Icons.chevron_right_rounded
                          : expanded!
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      color: muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: line.hair)),
      ),
      child: row,
    );
  }
}

/// One sort: a radio dot, its name and what it does ("Days newest first").
class _SortRadio extends StatelessWidget {
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  const _SortRadio({
    super.key,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: [title, hint].join(context.l10n.commonListSeparator),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: context.line.raised,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? ink : context.line.track,
                    width: selected ? 7 : 2,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: LineType.rowTitle.copyWith(color: ink)),
                    Text(hint, style: LineType.meta.copyWith(color: muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Choose dates": a month grid per month of the period, days after today
/// not choosable. Tap the first day, then the last; the line above says
/// how many expenses those days hold, and the button shows them.
class _DatesSheet extends StatefulWidget {
  final ExpenseHistoryFilter filter;
  final FilterMatcher matching;
  final DateTime first;
  final DateTime today;

  const _DatesSheet({
    required this.filter,
    required this.matching,
    required this.first,
    required this.today,
  });

  static Future<(DateTime, DateTime)?> show(
    BuildContext context, {
    required ExpenseHistoryFilter filter,
    required FilterMatcher matching,
    required DateTime first,
    required DateTime today,
  }) => AppBottomSheet.show<(DateTime, DateTime)>(
    context: context,
    builder: (_) => _DatesSheet(
      filter: filter,
      matching: matching,
      first: first,
      today: today,
    ),
  );

  @override
  State<_DatesSheet> createState() => _DatesSheetState();
}

class _DatesSheetState extends State<_DatesSheet> {
  DateTime? _start;
  DateTime? _end;

  void _tap(DateTime day) {
    setState(() {
      if (_start == null || _end != null || day.isBefore(_start!)) {
        _start = day;
        _end = null;
      } else {
        _end = day;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final today = widget.today.dateOnly;
    final first = widget.first.dateOnly;
    final a = _start;
    final b = _end ?? _start;
    final picked = a == null
        ? null
        : widget.matching(widget.filter.copyWithDateRange(from: a, to: b));
    final String status;
    if (a == null) {
      status = context.l10n.activityDatesTapFirst;
    } else {
      final days = a == b ? AppDates.dayMonth(a) : AppDates.span(a, b!);
      final n = picked!.length;
      status = n == 0
          ? context.l10n.activityDatesNone(days)
          : context.l10n.activityDatesCount(n, days);
    }
    final months = <DateTime>[];
    for (
      var m = DateTime(first.year, first.month);
      !m.isAfter(DateTime(today.year, today.month));
      m = DateTime(m.year, m.month + 1)
    ) {
      months.add(m);
    }
    final count = picked?.length ?? 0;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(title: context.l10n.activitySheetChooseDates),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Semantics(
              liveRegion: true,
              child: Text(
                status,
                key: const Key('datesStatus'),
                style: LineType.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              reverse: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final m in months)
                    _Month(
                      month: m,
                      first: first,
                      today: today,
                      start: a,
                      end: b,
                      onTap: _tap,
                    ),
                  Text(
                    context.l10n.activityDatesHelp,
                    style: LineType.meta.copyWith(color: muted),
                  ),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.line.hair)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  LineTextLink(
                    label: context.l10n.commonCancel,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(
                      buttonKey: const Key('applyDates'),
                      label: a == null || count == 0
                          ? context.l10n.activityDatesNoExpenses
                          : ActivityCopy.showButton(count),
                      onPressed: a == null || count == 0
                          ? null
                          : () => Navigator.of(context).pop((a, b!)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One month: its name, the weekday letters and a 7-column grid of days.
class _Month extends StatelessWidget {
  final DateTime month;
  final DateTime first;
  final DateTime today;
  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateTime> onTap;

  const _Month({
    required this.month,
    required this.first,
    required this.today,
    required this.start,
    required this.end,
    required this.onTap,
  });

  /// The narrow weekday names (Sunday first) from Monday, as the grid.
  static List<String> _mondayFirst(List<String> sundayFirst) => [
    ...sundayFirst.skip(1),
    sundayFirst.first,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final bg = theme.scaffoldBackgroundColor;
    final line = context.line;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final lead = DateTime(month.year, month.month).weekday - 1; // Monday first
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++)
        Builder(
          builder: (context) {
            final day = DateTime(month.year, month.month, d);
            final enabled = !day.isAfter(today) && !day.isBefore(first);
            final s = start;
            final e = end;
            final inRange =
                s != null && e != null && !day.isBefore(s) && !day.isAfter(e);
            final isEnd = day == s || day == e;
            final spoken = AppDates.spokenDay(day, now: today);
            final label = day == today
                ? context.l10n.activityDatesDayToday(spoken)
                : day.isAfter(today)
                ? context.l10n.activityDatesDayLater(spoken)
                : spoken;
            return Semantics(
              button: true,
              enabled: enabled,
              selected: inRange || isEnd,
              label: label,
              excludeSemantics: true,
              onTap: enabled ? () => onTap(day) : null,
              child: InkWell(
                key: Key('datesDay_${day.month}_$d'),
                onTap: enabled ? () => onTap(day) : null,
                customBorder: const CircleBorder(),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isEnd
                        ? ink
                        : inRange
                        ? line.raised
                        : null,
                    border: day == today && !isEnd
                        ? Border.all(color: ink, width: 1.5)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$d',
                    style: LineType.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isEnd
                          ? bg
                          : enabled
                          ? ink
                          : muted.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppDates.month(month, withYear: true),
            style: LineType.rowTitle.copyWith(color: ink),
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final w in _mondayFirst(
                  MaterialLocalizations.of(context).narrowWeekdays,
                ))
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: LineType.meta.copyWith(color: muted),
                    ),
                  ),
              ],
            ),
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: cells,
          ),
        ],
      ),
    );
  }
}
