import 'package:flutter/material.dart';

import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/currency/money_input.dart';
import '../../../../../core/widgets/app_money.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_history_filter.dart';
import '../../../domain/entities/expense_tag.dart';
import '../activity_copy.dart';
import 'activity_chip.dart';
import 'quick_filter_chips.dart';
import '../../../../../core/dates/date_range_format.dart';

/// One active filter: its chip's key suffix, its words and the filter
/// without it. A kind's key is prefixed (`kind_Bills`), so it never clashes
/// with a category of the same name.
typedef ActiveFilter = ({
  String key,
  String label,
  ExpenseHistoryFilter without,
});

/// The active filters as removable chips, "Fuel ×", each read as
/// "Remove filter: Fuel" (spec §3.3 empty state, §6), in one scrolling row.
class ActiveFilterChips extends StatelessWidget {
  final ExpenseHistoryFilter filter;
  final List<ExpenseCategory> categories;
  final ValueChanged<ExpenseHistoryFilter> onChanged;

  /// The currency the amount bounds are in; null when the view mixes
  /// currencies, where they are plain numbers.
  final String? currency;

  const ActiveFilterChips({
    super.key,
    required this.filter,
    required this.categories,
    required this.onChanged,
    this.currency,
  });

  /// [amount] as a chip says it: in [currency], or a plain number.
  static String amountLabel(double amount, String? currency) => currency == null
      ? MoneyInput.forInput(amount)
      : AppMoney.format(amount, currency: currency);

  /// The name a category filter shows: the category's, or its id.
  static String categoryName(String id, List<ExpenseCategory> categories) {
    final match = categories.where((c) => c.id == id);
    return match.isNotEmpty ? match.first.name : id;
  }

  /// Every active part of [filter], in the order the chips show them.
  static List<ActiveFilter> entries(
    ExpenseHistoryFilter filter, {
    required List<ExpenseCategory> categories,
    String? currency,
  }) {
    final list = <ActiveFilter>[];
    final category = filter.categoryId;
    if (category != null) {
      list.add((
        key: categoryName(category, categories),
        label: categoryName(category, categories),
        without: filter.copyWithCategory(null),
      ));
    }
    if (filter.kind != ExpenseKind.all) {
      list.add((
        key: 'kind_${filter.kind.label}',
        label: ActivityCopy.kindName(filter.kind),
        without: filter.copyWithKind(ExpenseKind.all),
      ));
    }
    final preset = QuickDatePreset.of(filter);
    if (preset != null) {
      list.add((
        key: preset.label,
        label: ActivityCopy.presetName(preset),
        without: filter.copyWithDateFrom(null).copyWithDateTo(null),
      ));
    } else if (filter.dateFrom != null && filter.dateTo != null) {
      // A custom range reads as one chip: "12 – 15 Mar".
      list.add((
        key: AppDates.span(filter.dateFrom!, filter.dateTo!),
        label: AppDates.span(filter.dateFrom!, filter.dateTo!),
        without: filter.copyWithDateRange(from: null, to: null),
      ));
    } else {
      if (filter.dateFrom != null) {
        list.add((
          key: 'From ${AppDates.day(filter.dateFrom!)}',
          label: ActivityCopy.from(AppDates.day(filter.dateFrom!)),
          without: filter.copyWithDateFrom(null),
        ));
      }
      if (filter.dateTo != null) {
        list.add((
          key: 'To ${AppDates.day(filter.dateTo!)}',
          label: ActivityCopy.to(AppDates.day(filter.dateTo!)),
          without: filter.copyWithDateTo(null),
        ));
      }
    }
    if (filter.minAmount != null) {
      list.add((
        key: 'Min ${amountLabel(filter.minAmount!, currency)}',
        label: ActivityCopy.min(amountLabel(filter.minAmount!, currency)),
        without: filter.copyWithMinAmount(null),
      ));
    }
    if (filter.maxAmount != null) {
      list.add((
        key: 'Max ${amountLabel(filter.maxAmount!, currency)}',
        label: ActivityCopy.max(amountLabel(filter.maxAmount!, currency)),
        without: filter.copyWithMaxAmount(null),
      ));
    }
    for (final tag in filter.tags) {
      list.add((
        key: ExpenseTag.label(tag),
        label: ExpenseTag.label(tag),
        without: filter.copyWithoutTag(tag),
      ));
    }
    if (filter.receiptOnly) {
      list.add((
        key: 'Has receipt',
        label: ActivityCopy.hasReceipt,
        without: filter.copyWithReceiptOnly(false),
      ));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final list = entries(filter, categories: categories, currency: currency);
    if (list.isEmpty) return const SizedBox.shrink();
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: ActivityCopy.activeFilters,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        child: Row(
          children: [
            for (final f in list)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ActivityChip(
                  key: ValueKey('activeFilter_${f.key}'),
                  label: f.label,
                  removable: true,
                  semanticsLabel: CurrencyFormatter.forSpeech(
                    ActivityCopy.removeFilter(f.label),
                  ),
                  onTap: () => onChanged(f.without),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
