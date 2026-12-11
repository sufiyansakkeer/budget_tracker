import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_content.dart';
import '../../../../core/widgets/info_icon.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../../expenses/domain/entities/expense_category.dart';
import '../bloc/category_bloc.dart';
import '../bloc/category_event.dart';
import '../bloc/category_state.dart';
import '../widgets/category_form_sheet.dart';
import '../widgets/category_ink_row.dart';

/// Settings → Categories (spec: categories are ink, as Activity draws
/// them; colour is kept for money). A to Z: Available, then Archived with
/// Restore. Each available row opens its sheet (Name, Icon, and the one way
/// out it allows); archiving offers Undo. "New category" is an outline
/// button; the only filled button is Save, in the sheet.
class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  static const _info = InfoContent(
    title: 'Categories',
    whatIsThis:
        'Every expense has one category. Activity’s chips, the Add sheet '
        'and Reports’ Where it went all use them.',
    howIsItCalculated:
        'Built-in categories come with the app: rename them or change '
        'their icon, but they can’t be deleted. A category you add can be '
        'deleted while no expense uses it.',
    additionalNotes:
        '• Archiving hides a category when adding. Its expenses keep it '
        'and still count in Reports\n'
        '• Unarchive an archived category at any time\n'
        '• At least one category always stays available',
  );

  /// The category being archived from its sheet, so its notice offers Undo.
  ExpenseCategory? _archiving;

  @override
  void initState() {
    super.initState();
    context.read<CategoryBloc>().add(const CategoryLoad());
  }

  Future<void> _open(BuildContext context, {ExpenseCategory? category}) async {
    final bloc = context.read<CategoryBloc>();
    final result = await CategoryFormSheet.show(
      context,
      category: category,
      existing: bloc.state.categories,
      usage: category == null ? null : bloc.state.usage[category.id],
    );
    if (result == null || !context.mounted) return;
    switch (result) {
      case CategoryDraft(:final id, :final name, :final icon, :final colorHex):
        bloc.add(
          CategorySave(id: id, name: name, icon: icon, colorHex: colorHex),
        );
      case CategoryArchiveRequest(category: final c):
        _archiving = c;
        bloc.add(CategorySetArchived(c.id, archived: true));
      case CategoryDeleteRequest(category: final c, :final discardsChanges):
        final confirmed = await ConfirmationDialog.show(
          context: context,
          title: 'Delete ${c.name}?',
          message:
              'No expense uses it. This can’t be undone.'
              '${discardsChanges ? ' Your unsaved changes go with it.' : ''}',
          confirmLabel: 'Delete',
        );
        if (confirmed && context.mounted) bloc.add(CategoryDelete(c.id));
    }
  }

  void _onMessage(BuildContext context, CategoryState state) {
    final archived = _archiving;
    _archiving = null;
    final bloc = context.read<CategoryBloc>();
    // "Coffee archived" with Undo for 4 s and its countdown; the sheet
    // already said its expenses keep it.
    if (archived != null && state.message != null) {
      AppSnack.presentUndo(
        ScaffoldMessenger.of(context),
        key: const Key('categoryArchivedSnack'),
        message: TextSpan(text: '${archived.name} archived'),
        onUndo: () =>
            bloc.add(CategorySetArchived(archived.id, archived: false)),
      );
    } else {
      AppSnack.show(context, state.message ?? state.errorMessage!);
    }
    bloc.add(const CategoryClearMessage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: const [InfoIcon(content: _info)],
      ),
      body: BlocConsumer<CategoryBloc, CategoryState>(
        listenWhen: (prev, curr) =>
            curr.message != null && curr.message != prev.message ||
            curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
        listener: (context, state) {
          if (state.message == null && state.errorMessage == null) return;
          // A failed first load is the error view's to show.
          if (state.status == CategoryBlocStatus.error &&
              state.categories.isEmpty) {
            return;
          }
          _onMessage(context, state);
        },
        builder: (context, state) {
          final Widget child;
          if (state.status == CategoryBlocStatus.loading ||
              state.status == CategoryBlocStatus.initial) {
            child = const Padding(
              key: ValueKey('loading'),
              padding: AppSpacing.pagePadding,
              child: Shimmer(
                semanticsLabel: 'Loading categories',
                child: Column(
                  children: [
                    SkeletonListTile(),
                    SkeletonListTile(),
                    SkeletonListTile(),
                    SkeletonListTile(),
                  ],
                ),
              ),
            );
          } else if (state.status == CategoryBlocStatus.error &&
              state.categories.isEmpty) {
            child = ErrorState(
              key: const ValueKey('error'),
              title: "Couldn't load your categories",
              message: 'They are still on this device. Try again in a moment.',
              onRetry: () =>
                  context.read<CategoryBloc>().add(const CategoryLoad()),
            );
          } else {
            child = _CategoryList(
              key: const ValueKey('loaded'),
              state: state,
              onNew: () => _open(context),
              onEdit: (c) => _open(context, category: c),
              onRestore: (c) => context.read<CategoryBloc>().add(
                CategorySetArchived(c.id, archived: false),
              ),
            );
          }
          return AppStateSwitcher(child: child);
        },
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  final CategoryState state;
  final VoidCallback onNew;
  final ValueChanged<ExpenseCategory> onEdit;
  final ValueChanged<ExpenseCategory> onRestore;

  const _CategoryList({
    super.key,
    required this.state,
    required this.onNew,
    required this.onEdit,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final active = state.active;
    final archived = state.archived;
    return AppPageBody(
      // The list ends with room for the Undo notice, so nothing sits under it.
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 34 * 15),
            child: Text(
              'Every expense has one. Tap a category to rename it or change '
              'its icon.',
              style: LineType.bodyLarge.copyWith(color: muted),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              key: const Key('newCategoryButton'),
              label: 'New category',
              icon: Icons.add_rounded,
              onPressed: onNew,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(title: 'Available', count: active.length),
          const SizedBox(height: AppSpacing.xs),
          for (final (i, c) in active.indexed)
            CategoryInkRow(
              key: Key('category_row_${c.id}'),
              category: c,
              first: i == 0,
              sub: CategoryInkRow.usedBy(state.usage[c.id]),
              hint: 'Edit',
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => onEdit(c),
            ),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            _Heading(title: 'Archived', count: archived.length),
            Text(
              'Hidden when adding. Past expenses keep them.',
              style: LineType.body.copyWith(color: muted),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final (i, c) in archived.indexed)
              Row(
                key: Key('category_row_${c.id}'),
                children: [
                  Expanded(
                    child: CategoryInkRow(
                      category: c,
                      first: i == 0,
                      quiet: true,
                      sub: CategoryInkRow.usedBy(state.usage[c.id]),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Semantics(
                    label: 'Unarchive ${c.name}',
                    excludeSemantics: true,
                    button: true,
                    onTap: () => onRestore(c),
                    child: LineTextLink(
                      key: Key('restore_${c.id}'),
                      label: 'Unarchive',
                      onTap: () => onRestore(c),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// A section's h2 with its count at the end ("Available 14").
class _Heading extends StatelessWidget {
  final String title;
  final int count;

  const _Heading({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      label: '$title, $count',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              title,
              style: LineType.heading.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            '$count',
            style: LineType.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
