import 'package:flutter/material.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/theme/line_type.dart';
import '../../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../../../../l10n/l10n.dart';
import '../activity_copy.dart';
import 'activity_chip.dart';

/// A filter the Sort and filter sheet set, shown under the status line as
/// a chip that removes it ("Pay later ×").
typedef SheetFilterChip = ({String key, String label, VoidCallback onRemove});

/// Under the chips (spec §3.3, A-02, A-09): what is shown, always said, and
/// in what order. "3 of 21 expenses, ₹670" over "Newest first", with Clear
/// filters when something narrows the list; then the sheet's filters as
/// removable chips (never a repeat of a category chip). A polite live
/// region, so a search says what it found.
class ActivityStatus extends StatelessWidget {
  final String count;
  final String sort;
  final List<SheetFilterChip> sheetFilters;

  /// Null hides Clear filters (nothing narrows the list).
  final VoidCallback? onClear;

  const ActivityStatus({
    super.key,
    required this.count,
    required this.sort,
    this.sheetFilters = const [],
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final clear = onClear;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Semantics(
                  key: const Key('activityStatus'),
                  liveRegion: true,
                  container: true,
                  label: CurrencyFormatter.speechLabel(
                    context.l10n.activityStatusLabel(count, sort),
                  ),
                  excludeSemantics: true,
                  child: AnimatedSwitcher(
                    duration: AppMotion.respectReducedMotion(
                      context,
                      AppMotion.crossFade,
                    ),
                    switchInCurve: AppMotion.lineOut,
                    switchOutCurve: AppMotion.lineIn,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: AlignmentDirectional.topStart,
                      children: [...previous, ?current],
                    ),
                    child: Column(
                      key: ValueKey('$count|$sort'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          count,
                          style: LineType.body.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: ink,
                          ),
                        ),
                        Text(
                          sort,
                          key: const Key('activitySortLine'),
                          style: LineType.meta.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (clear != null)
                LineTextLink(
                  key: const Key('statusClearFilters'),
                  label: ActivityCopy.clearFilters,
                  onTap: clear,
                ),
            ],
          ),
          if (sheetFilters.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: ActivityCopy.filtersSet,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in sheetFilters)
                      ActivityChip(
                        key: Key('sheetFilterChip_${f.key}'),
                        label: f.label,
                        removable: true,
                        semanticsLabel: ActivityCopy.removeFilter(f.label),
                        onTap: f.onRemove,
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
