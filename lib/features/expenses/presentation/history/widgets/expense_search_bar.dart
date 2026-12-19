import 'package:flutter/material.dart';

import '../../../../../core/constants/app_motion.dart';
import '../activity_copy.dart';

/// Search on Activity (spec §3.3, A-09): it replaces the title row, Back
/// then an underline field. Back closes the search; × empties the field.
/// What the search found is said by the status line under the chips.
///
/// Debounces input via the bloc; this widget only reports raw changes.
class ExpenseSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// The field was emptied with ×.
  final VoidCallback onClear;

  /// Back: the search closes.
  final VoidCallback onBack;

  /// Focus the field when it appears (opened from the search button).
  final bool autofocus;

  const ExpenseSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.onBack,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 20, 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('expenseSearchBack'),
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: ActivityCopy.closeSearch,
            onPressed: onBack,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              autofocus: autofocus,
              key: const Key('expenseSearchBar'),
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: ActivityCopy.searchHint,
                filled: false,
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) => AnimatedSwitcher(
                    duration: AppMotion.respectReducedMotion(
                      context,
                      AppMotion.micro,
                    ),
                    switchInCurve: AppMotion.lineOut,
                    switchOutCurve: AppMotion.lineIn,
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: value.text.isEmpty
                        ? const SizedBox.shrink(key: ValueKey('noClear'))
                        : IconButton(
                            key: const Key('expenseSearchClear'),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: ActivityCopy.clearSearch,
                            onPressed: () {
                              controller.clear();
                              onClear();
                            },
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
