import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/widgets/app_bottom_sheet.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_history_filter.dart';
import '../../../domain/entities/expense_tag.dart';
import '../../../domain/entities/quick_date_preset.dart';
import '../../widgets/category_visuals.dart';
import '../../../../../core/currency/money_input.dart';
import '../../../../../core/widgets/app_amount_field.dart';
import '../../../../../core/dates/date_range_format.dart';
import '../../../../../core/feedback/app_haptics.dart';

/// Bottom sheet for applying expense filters.
///
/// Returns the resulting [ExpenseHistoryFilter] when the user taps Apply, or
/// null if the sheet is dismissed/cancelled.
class FilterBottomSheet extends StatefulWidget {
  final ExpenseHistoryFilter current;
  final List<ExpenseCategory> categories;

  /// False where the screen chooses dates itself (Reports' period), so the
  /// sheet never offers a second, conflicting date range.
  final bool showDates;

  const FilterBottomSheet({
    super.key,
    required this.current,
    required this.categories,
    this.showDates = true,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late String? _categoryId;
  late DateTime? _dateFrom;
  late DateTime? _dateTo;
  late final TextEditingController _minAmount;
  late final TextEditingController _maxAmount;
  late final TextEditingController _tagController;
  late List<String> _tags;
  late bool _receiptOnly;

  /// Every decimal the filter was saved with: rounding here was saved back
  /// on Apply (12.5 became 13).
  static String? _amountText(double? amount) =>
      amount == null ? null : MoneyInput.forInput(amount);

  @override
  void initState() {
    super.initState();
    _categoryId = widget.current.categoryId;
    _dateFrom = widget.current.dateFrom;
    _dateTo = widget.current.dateTo;
    _minAmount = TextEditingController(
      text: _amountText(widget.current.minAmount),
    );
    _maxAmount = TextEditingController(
      text: _amountText(widget.current.maxAmount),
    );
    _tagController = TextEditingController();
    _tags = List.of(widget.current.tags);
    _receiptOnly = widget.current.receiptOnly;
  }

  @override
  void dispose() {
    _minAmount.dispose();
    _maxAmount.dispose();
    _tagController.dispose();
    super.dispose();
  }

  bool get _hasAnyFilter =>
      _categoryId != null ||
      _dateFrom != null ||
      _dateTo != null ||
      _minAmount.text.isNotEmpty ||
      _maxAmount.text.isNotEmpty ||
      _tags.isNotEmpty ||
      _receiptOnly;

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (_dateFrom ?? now) : (_dateTo ?? now),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: isFrom ? 'From date' : 'To date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _dateFrom = picked;
        if (_dateTo != null && _dateTo!.isBefore(picked)) _dateTo = picked;
      } else {
        _dateTo = picked;
        if (_dateFrom != null && _dateFrom!.isAfter(picked)) _dateFrom = picked;
      }
    });
  }

  void _addTag() {
    final tag = ExpenseTag.shown(_tagController.text);
    if (tag.isEmpty) return;
    setState(() {
      if (!_tags.any((t) => ExpenseTag.same(t, tag))) _tags.add(tag);
      _tagController.clear();
    });
  }

  bool _presetSelected(QuickDatePreset preset) {
    if (_dateFrom == null || _dateTo == null) return false;
    return preset.matches(
      ExpenseHistoryFilter(dateFrom: _dateFrom, dateTo: _dateTo),
    );
  }

  /// Tapping the selected preset again clears the range.
  void _applyPreset(QuickDatePreset preset) {
    setState(() {
      if (_presetSelected(preset)) {
        _dateFrom = null;
        _dateTo = null;
      } else {
        final r = preset.range();
        _dateFrom = r.$1;
        _dateTo = r.$2;
      }
    });
  }

  void _reset() {
    setState(() {
      _categoryId = null;
      _dateFrom = null;
      _dateTo = null;
      _minAmount.clear();
      _maxAmount.clear();
      _tags = [];
      _receiptOnly = false;
    });
  }

  void _apply() {
    final min = double.tryParse(_minAmount.text);
    final max = double.tryParse(_maxAmount.text);
    // The sheet doesn't show the kind, so it keeps the one already chosen:
    // building the filter without it dropped Bills or Pay later on Apply.
    final filter = ExpenseHistoryFilter(
      kind: widget.current.kind,
      categoryId: _categoryId,
      dateFrom: _dateFrom,
      dateTo: _dateTo,
      minAmount: min,
      maxAmount: (min != null && max != null && max < min) ? min : max,
      tags: _tags,
      receiptOnly: _receiptOnly,
    );
    Navigator.pop(context, filter);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: 'Filters',
            trailing: TextButton(
              onPressed: _hasAnyFilter ? _reset : null,
              child: const Text('Reset'),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Category'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _categoryId == null,
                        onSelected: (_) => setState(() => _categoryId = null),
                      ),
                      for (final category in widget.categories)
                        ChoiceChip(
                          key: Key('filter_category_${category.id}'),
                          avatar: Icon(
                            CategoryVisuals.iconFor(category.icon),
                            size: AppSizes.iconSm,
                            color: AppTheme.chipInk(
                              context,
                              selected: _categoryId == category.id,
                            ),
                          ),
                          label: Text(category.name),
                          selected: _categoryId == category.id,
                          onSelected: (_) =>
                              setState(() => _categoryId = category.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (widget.showDates) ...[
                    _SectionLabel('Date range'),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final preset in QuickDatePreset.values)
                          ChoiceChip(
                            key: Key('filter_preset_${preset.name}'),
                            label: Text(preset.label),
                            selected: _presetSelected(preset),
                            onSelected: (_) => _applyPreset(preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: _DateButton(
                            label: _dateFrom == null
                                ? 'From'
                                : AppDates.dayWithYear(_dateFrom!),
                            isSet: _dateFrom != null,
                            onTap: () => _pickDate(isFrom: true),
                            clearTooltip: 'Clear start date',
                            onClear: _dateFrom == null
                                ? null
                                : () => setState(() => _dateFrom = null),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _DateButton(
                            label: _dateTo == null
                                ? 'To'
                                : AppDates.dayWithYear(_dateTo!),
                            isSet: _dateTo != null,
                            onTap: () => _pickDate(isFrom: false),
                            clearTooltip: 'Clear end date',
                            onClear: _dateTo == null
                                ? null
                                : () => setState(() => _dateTo = null),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  _SectionLabel('Amount range'),
                  Row(
                    children: [
                      Expanded(
                        child: AppAmountField(
                          controller: _minAmount,
                          // Budgets in several currencies may be in view:
                          // no one symbol, and the most decimals one takes
                          // (OMR's three).
                          currency: null,
                          decimals: MoneyInput.anyCurrencyDecimals,
                          label: 'Min',
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppAmountField(
                          controller: _maxAmount,
                          // Budgets in several currencies may be in view:
                          // no one symbol, and the most decimals one takes
                          // (OMR's three).
                          currency: null,
                          decimals: MoneyInput.anyCurrencyDecimals,
                          label: 'Max',
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _SectionLabel('Tags'),
                  TextField(
                    controller: _tagController,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: 'Add a tag, e.g. lunch',
                      isDense: true,
                      suffixIcon: IconButton(
                        key: const Key('filterAddTag'),
                        tooltip: 'Add tag',
                        icon: const Icon(Icons.add_rounded),
                        onPressed: _addTag,
                      ),
                    ),
                    onSubmitted: (_) => _addTag(),
                  ),
                  if (_tags.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final tag in _tags)
                          InputChip(
                            label: Text(ExpenseTag.label(tag)),
                            onDeleted: () => setState(() => _tags.remove(tag)),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),

                  SwitchListTile(
                    key: const Key('filterReceiptOnly'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Only expenses with a receipt'),
                    value: _receiptOnly,
                    onChanged: (value) {
                      AppHaptics.toggle(value);
                      setState(() => _receiptOnly = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.smd),
                Expanded(
                  child: FilledButton(
                    key: const Key('applyFilters'),
                    onPressed: _apply,
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      // A header, so a screen reader can jump between the sections.
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      ),
    );
  }
}

/// A date of the range, and beside it a full-size clear button once set: a
/// clear icon inside the date button was a 20 dp target with no label.
class _DateButton extends StatelessWidget {
  final String label;
  final bool isSet;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  /// What the clear button says ("Clear start date").
  final String clearTooltip;

  const _DateButton({
    required this.label,
    required this.isSet,
    required this.onTap,
    required this.clearTooltip,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onTap,
            // Room at the end for the clear button over it.
            style: onClear == null
                ? null
                : OutlinedButton.styleFrom(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.md,
                      end: AppSizes.touchTarget - AppSpacing.xs,
                    ),
                  ),
            icon: Icon(
              isSet ? Icons.event_rounded : Icons.calendar_today_outlined,
              size: AppSizes.iconSm + 2,
            ),
            label: Text(label, overflow: TextOverflow.ellipsis),
          ),
        ),
        if (onClear != null)
          IconButton(
            tooltip: clearTooltip,
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded, size: AppSizes.iconSm + 2),
          ),
      ],
    );
  }
}

/// Helper to show the filter bottom sheet and return the result.
Future<ExpenseHistoryFilter?> showFilterBottomSheet(
  BuildContext context, {
  required ExpenseHistoryFilter current,
  required List<ExpenseCategory> categories,
  bool showDates = true,
}) {
  return AppBottomSheet.show<ExpenseHistoryFilter>(
    context: context,
    builder: (context) => FilterBottomSheet(
      current: current,
      categories: categories,
      showDates: showDates,
    ),
  );
}
