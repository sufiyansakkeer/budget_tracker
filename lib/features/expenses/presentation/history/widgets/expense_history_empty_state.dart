import 'package:flutter/material.dart';

import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../activity_copy.dart';
import 'day_marker.dart';
import 'expense_group_header.dart';

/// Activity's empty states.
///
/// * No expenses at all: encourages adding the first one.
/// * A search or filters that match nothing (spec §3.3 empty state): on the
///   day line, a dashed ring, "Nothing matches these filters", a sentence
///   naming them and what they hide, and "Clear filters".
class ExpenseHistoryEmptyState extends StatelessWidget {
  /// Whether there are any expenses at all in the current scope.
  final bool hasAnyExpenses;

  /// Whether there is an active search query.
  final bool hasSearchQuery;

  /// Whether there is an active filter set.
  final bool hasActiveFilters;

  /// How many filters are active (the chips shown); null counts several.
  final int? filterCount;

  /// The sentence under the title, naming the filters ("No Fuel expense
  /// was paid later this week. These filters hide …").
  final String? message;

  final VoidCallback? onAddFirst;
  final VoidCallback? onClearFilters;

  const ExpenseHistoryEmptyState({
    super.key,
    required this.hasAnyExpenses,
    required this.hasSearchQuery,
    required this.hasActiveFilters,
    this.filterCount,
    this.message,
    this.onAddFirst,
    this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasAnyExpenses) {
      return EmptyState(
        icon: Icons.receipt_long_rounded,
        title: 'No expenses yet',
        message:
            'Record what you spend and it will show up here, grouped '
            'by day.',
        actionLabel: 'Add your first expense',
        actionIcon: Icons.add_rounded,
        onAction: onAddFirst,
      );
    }
    if (!hasSearchQuery && !hasActiveFilters) {
      return const EmptyState(
        icon: Icons.receipt_long_rounded,
        title: 'Nothing to show',
        message: 'Your expenses will appear here.',
      );
    }

    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final filters = filterCount ?? (hasActiveFilters ? 2 : 0);
    final searchOnly = filters == 0;
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 20, bottom: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              width: ExpenseGroupHeader.markerColumn,
              child: Padding(
                padding: EdgeInsets.only(top: 4),
                // Beside the title's first line, not the free space below.
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1,
                  child: DayMarker(kind: DayMarkerKind.none),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        ActivityCopy.emptyTitle(
                          filters: filters,
                          search: hasSearchQuery,
                        ),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 20,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: ink,
                        ),
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 6),
                      ConstrainedBox(
                        // Descriptions stop at 34 em (spec §1.3).
                        constraints: const BoxConstraints(maxWidth: 34 * 15),
                        child: Text(
                          message!,
                          semanticsLabel: CurrencyFormatter.speechLabel(
                            message!,
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textWidthBasis: TextWidthBasis.longestLine,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      key: const Key('emptyClearFilters'),
                      onPressed: onClearFilters,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(
                        searchOnly
                            ? ActivityCopy.clearSearch
                            : ActivityCopy.clearFilters,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        minimumSize: const Size(0, AppSizes.touchTarget),
                        side: BorderSide(color: ink, width: 1.5),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
