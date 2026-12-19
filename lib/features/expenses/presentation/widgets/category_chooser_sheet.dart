import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../categories/presentation/widgets/category_ink_row.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/expense_category.dart';

/// "Choose a category": every category that can be picked, as Activity
/// draws them (a 22 dp ink icon, no colour tile), in the order given. The
/// first [used] were used lately, most used first; the rest sit under "Not
/// used yet". A line under the title says how many there are, and "Find a
/// category" narrows the list as you type. The chosen one is ticked and
/// scrolled into view, even when archived. Picking one closes the sheet
/// with its id. The Add sheet's More, the full form's More and Sort and
/// filter open it.
abstract final class CategoryChooserSheet {
  static AppLocalizations get _t => L10n.current;

  static String get title => _t.expenseChooseCategory;
  static String get findHint => _t.expenseFindCategory;
  static String get notUsedYet => _t.expenseNotUsedYet;

  /// "13 categories, most used first" (or without the order when nothing
  /// has been used).
  static String count(int n, {required bool ranked}) =>
      ranked ? _t.expenseCategoryCountRanked(n) : _t.expenseCategoryCount(n);

  /// Nothing matches what was typed.
  static String noMatch(String query) => _t.expenseNoCategoryMatch(query);

  static Future<String?> show(
    BuildContext context, {
    required List<ExpenseCategory> categories,
    int used = 0,
    String? selectedId,
  }) {
    return AppBottomSheet.show<String>(
      context: context,
      builder: (context) =>
          _Chooser(categories: categories, used: used, selectedId: selectedId),
    );
  }
}

class _Chooser extends StatefulWidget {
  final List<ExpenseCategory> categories;
  final int used;
  final String? selectedId;

  const _Chooser({
    required this.categories,
    required this.used,
    required this.selectedId,
  });

  @override
  State<_Chooser> createState() => _ChooserState();
}

class _ChooserState extends State<_Chooser> {
  final TextEditingController _find = TextEditingController();
  final GlobalKey _selectedKey = GlobalKey();
  String _query = '';

  @override
  void initState() {
    super.initState();
    // The chosen one in view, at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _selectedKey.currentContext;
      if (!mounted || row == null) return;
      Scrollable.ensureVisible(row, alignment: 0.5);
    });
  }

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  bool _shows(ExpenseCategory c) => !c.isArchived || c.id == widget.selectedId;

  bool _matches(ExpenseCategory c) {
    final q = _query.trim().toLowerCase();
    return q.isEmpty || c.name.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final used = <ExpenseCategory>[];
    final rest = <ExpenseCategory>[];
    for (final (i, c) in widget.categories.indexed) {
      if (!_shows(c)) continue;
      (i < widget.used ? used : rest).add(c);
    }
    final total = used.length + rest.length;
    final usedShown = used.where(_matches).toList();
    final restShown = rest.where(_matches).toList();

    Widget row(ExpenseCategory c, bool first) {
      final selected = c.id == widget.selectedId;
      final inkRow = CategoryInkRow(
        key: Key('allCategory_${c.id}'),
        category: c,
        first: first,
        selected: selected,
        trailing: selected
            ? Icon(Icons.check_rounded, color: theme.colorScheme.onSurface)
            : null,
        onTap: () => Navigator.of(context).pop(c.id),
      );
      return selected ? KeyedSubtree(key: _selectedKey, child: inkRow) : inkRow;
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: CategoryChooserSheet.title,
            subtitle: CategoryChooserSheet.count(
              total,
              ranked: used.isNotEmpty,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: TextField(
              key: const Key('categoryFind'),
              controller: _find,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: CategoryChooserSheet.findHint,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Flexible(
            child: Semantics(
              label: context.l10n.commonCategory,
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
                  for (final (i, c) in usedShown.indexed) row(c, i == 0),
                  if (restShown.isNotEmpty && usedShown.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.md,
                        bottom: AppSpacing.xs,
                      ),
                      child: Semantics(
                        header: true,
                        child: Text(
                          CategoryChooserSheet.notUsedYet,
                          key: const Key('categoryNotUsedYet'),
                          style: LineType.status.copyWith(color: muted),
                        ),
                      ),
                    ),
                  for (final (i, c) in restShown.indexed) row(c, i == 0),
                  if (usedShown.isEmpty && restShown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          CategoryChooserSheet.noMatch(_query.trim()),
                          style: LineType.body.copyWith(color: muted),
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
}
