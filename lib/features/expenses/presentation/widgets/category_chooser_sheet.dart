import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../categories/presentation/widgets/category_ink_row.dart';
import '../../domain/entities/expense_category.dart';

/// "Choose a category": every category in use, as Activity draws them (a
/// 22 dp ink icon, no colour tile), in the order given (most used first);
/// the chosen one ticked. Picking one closes the sheet with its id. The
/// Add sheet's More and the full form's More open it.
abstract final class CategoryChooserSheet {
  static Future<String?> show(
    BuildContext context, {
    required List<ExpenseCategory> categories,
    String? selectedId,
  }) {
    return AppBottomSheet.show<String>(
      context: context,
      builder: (context) =>
          _Chooser(categories: categories, selectedId: selectedId),
    );
  }
}

class _Chooser extends StatelessWidget {
  final List<ExpenseCategory> categories;
  final String? selectedId;

  const _Chooser({required this.categories, required this.selectedId});

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final c in categories)
        if (!c.isArchived) c,
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSheetHeader(title: 'Choose a category'),
          Flexible(
            child: Semantics(
              label: 'Category',
              explicitChildNodes: true,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                children: [
                  for (final (i, c) in shown.indexed)
                    CategoryInkRow(
                      key: Key('allCategory_${c.id}'),
                      category: c,
                      first: i == 0,
                      selected: c.id == selectedId,
                      trailing: c.id == selectedId
                          ? Icon(
                              Icons.check_rounded,
                              color: Theme.of(context).colorScheme.onSurface,
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(c.id),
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
