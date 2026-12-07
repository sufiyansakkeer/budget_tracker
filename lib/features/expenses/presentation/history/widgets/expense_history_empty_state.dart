import 'package:flutter/material.dart';

import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/widgets/line_outline_button.dart';
import '../activity_copy.dart';
import 'day_marker.dart';
import 'expense_group_header.dart';

/// Activity's empty states.
///
/// * No expenses at all: on the day line, "No expenses yet" and an outline
///   "Add your first expense".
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

  /// Replaces the generated heading ("Nothing matches “chai” with these
  /// filters").
  final String? title;

  final VoidCallback? onAddFirst;
  final VoidCallback? onClearFilters;

  const ExpenseHistoryEmptyState({
    super.key,
    required this.hasAnyExpenses,
    required this.hasSearchQuery,
    required this.hasActiveFilters,
    this.filterCount,
    this.message,
    this.title,
    this.onAddFirst,
    this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasAnyExpenses) {
      return _DayLineEmpty(
        title: 'No expenses yet',
        message:
            'Record what you spend and it will show up here, grouped '
            'by day.',
        action: onAddFirst == null
            ? null
            : LineOutlineButton(
                key: const Key('emptyAddFirst'),
                label: 'Add your first expense',
                icon: Icons.add_rounded,
                onPressed: onAddFirst,
              ),
      );
    }
    if (!hasSearchQuery && !hasActiveFilters) {
      return const _DayLineEmpty(
        title: 'Nothing to show',
        message: 'Your expenses will appear here.',
      );
    }

    final filters = filterCount ?? (hasActiveFilters ? 2 : 0);
    final searchOnly = filters == 0;
    return _DayLineEmpty(
      title:
          title ??
          ActivityCopy.emptyTitle(filters: filters, search: hasSearchQuery),
      message: message,
      action: LineOutlineButton(
        key: const Key('emptyClearFilters'),
        label: searchOnly
            ? ActivityCopy.clearSearch
            : ActivityCopy.clearFilters,
        icon: Icons.close_rounded,
        onPressed: onClearFilters,
      ),
    );
  }
}

/// An empty Activity on its day line (spec §3.3): a dashed ring in the
/// markers' column, a 20/700 title, a `muted` sentence capped at 34 em,
/// and at most one outline button. No tinted disc, no filled action (the
/// dock's + is the screen's one).
class _DayLineEmpty extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? action;

  const _DayLineEmpty({required this.title, this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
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
                        title,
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
                    if (action != null) ...[
                      const SizedBox(height: 14),
                      action!,
                    ],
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
