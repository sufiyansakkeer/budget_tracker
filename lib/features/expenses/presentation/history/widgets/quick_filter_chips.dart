import 'package:flutter/material.dart';

import '../../../../../core/feedback/app_haptics.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_history_filter.dart';
import '../activity_copy.dart';
import 'activity_chip.dart';

export '../../../domain/entities/quick_date_preset.dart';

/// Activity's chips (spec §3.3 item 3): "All" and the top five categories
/// by spend, one group "Filter by category" and nothing else; the kind, the
/// dates and the rest live in the Sort and filter sheet. A chip changes
/// only the category, so it never wipes what the sheet set.
class QuickFilterChips extends StatelessWidget {
  final ExpenseHistoryFilter current;
  final ValueChanged<ExpenseHistoryFilter> onSelected;

  /// Categories to offer as shortcuts.
  final List<ExpenseCategory> categories;

  /// What was spent in each category (by id), to rank the shortcuts; empty
  /// keeps the categories' own order.
  final Map<String, double> spentByCategory;

  const QuickFilterChips({
    super.key,
    required this.current,
    required this.onSelected,
    this.categories = const [],
    this.spentByCategory = const {},
  });

  static const int maxCategoryChips = 5;

  /// The shortcuts: the top [maxCategoryChips] categories by spend (ties
  /// keep the categories' order), plus the chosen one if it isn't among
  /// them, so a choice never disappears.
  List<ExpenseCategory> _shortcuts() {
    final live = categories.where((c) => !c.isArchived).toList();
    final order = {for (var i = 0; i < live.length; i++) live[i].id: i};
    if (spentByCategory.isNotEmpty) {
      live.sort((a, b) {
        final bySpend = (spentByCategory[b.id] ?? 0).compareTo(
          spentByCategory[a.id] ?? 0,
        );
        return bySpend != 0 ? bySpend : order[a.id]!.compareTo(order[b.id]!);
      });
    }
    final top = live.take(maxCategoryChips).toList();
    final chosen = current.categoryId;
    if (chosen != null && !top.any((c) => c.id == chosen)) {
      final match = categories.where((c) => c.id == chosen);
      if (match.isNotEmpty) top.add(match.first);
    }
    return top;
  }

  @override
  Widget build(BuildContext context) {
    final allOn = current.categoryId == null;
    Widget gap(Widget chip) =>
        Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: chip);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: ActivityCopy.filterByCategory,
        child: Row(
          children: [
            gap(
              ActivityChip(
                key: const Key('kindFilter_All'),
                label: ActivityCopy.all,
                selected: allOn,
                onTap: () {
                  if (allOn) return;
                  AppHaptics.selection();
                  onSelected(current.copyWithCategory(null));
                },
              ),
            ),
            for (final category in _shortcuts())
              gap(
                ActivityChip(
                  key: Key('quickFilter_${category.name}'),
                  label: category.name,
                  selected: current.categoryId == category.id,
                  onTap: () {
                    AppHaptics.selection();
                    onSelected(
                      current.copyWithCategory(
                        current.categoryId == category.id ? null : category.id,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
