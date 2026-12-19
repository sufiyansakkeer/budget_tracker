import 'package:flutter/material.dart';

import '../../../../core/category_icons/category_glyph.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/database/default_categories.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../domain/entities/category_catalog.dart';
import '../../domain/validators/category_validator.dart';
import 'category_icon_picker.dart';
import '../../../../l10n/l10n.dart';

/// What the person chose in [CategoryFormSheet].
sealed class CategorySheetResult {
  const CategorySheetResult();
}

/// Save: the name and icon entered. [colorHex] is the stored colour, kept
/// as it was (a new category gets the neutral one): colour is never asked
/// for or drawn, but stays in the database for backups and import.
class CategoryDraft extends CategorySheetResult {
  final String? id;
  final String name;
  final String icon;
  final String colorHex;

  const CategoryDraft({
    this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
  });
}

/// Archive this category (it is used, or built-in).
class CategoryArchiveRequest extends CategorySheetResult {
  final ExpenseCategory category;
  const CategoryArchiveRequest(this.category);
}

/// Delete this category (one the person made that no expense uses).
class CategoryDeleteRequest extends CategorySheetResult {
  final ExpenseCategory category;

  /// The sheet had unsaved edits, which the delete drops too.
  final bool discardsChanges;
  const CategoryDeleteRequest(this.category, {this.discardsChanges = false});
}

/// The category sheet (spec: a TitledSheet): Name and Icon, then the one
/// way out the category allows, said once (Archive, or Delete for a
/// category the person made that no expense uses; built-ins are never
/// deleted), and one filled Save. No colour: categories are ink
/// everywhere, colour is kept for money. Validation is inline; uniqueness
/// is checked against [existing] so the clash shows before saving.
/// Closing with unsaved input asks first.
class CategoryFormSheet extends StatefulWidget {
  final ExpenseCategory? category;
  final List<ExpenseCategory> existing;

  /// How many expenses use [category], when known.
  final int? usage;

  const CategoryFormSheet({
    super.key,
    this.category,
    required this.existing,
    this.usage,
  });

  static Future<CategorySheetResult?> show(
    BuildContext context, {
    ExpenseCategory? category,
    required List<ExpenseCategory> existing,
    int? usage,
  }) {
    final key = GlobalKey<_CategoryFormSheetState>();
    return AppBottomSheet.show<CategorySheetResult>(
      context: context,
      confirmClose: () =>
          key.currentState?._confirmClose() ?? Future.value(true),
      builder: (_) => CategoryFormSheet(
        key: key,
        category: category,
        existing: existing,
        usage: usage,
      ),
    );
  }

  @override
  State<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<CategoryFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.category?.name ?? '',
  );
  late final String _initialIcon =
      widget.category?.icon ?? CategoryCatalog.noIcon;
  late String _icon = _initialIcon;
  String? _nameError;

  /// The Find field over the icons.
  final TextEditingController _find = TextEditingController();

  bool get _isEdit => widget.category != null;

  /// Whether closing now would lose something the person entered.
  bool get _isDirty =>
      _name.text != (widget.category?.name ?? '') || _icon != _initialIcon;

  /// Whether the sheet may close without saving: at once when nothing
  /// changed, else after the person agrees to discard.
  Future<bool> _confirmClose() {
    if (!_isDirty) return Future.value(true);
    FocusManager.instance.primaryFocus?.unfocus();
    return ConfirmationDialog.show(
      context: context,
      title: _isEdit
          ? context.l10n.categoryDiscardChangesTitle
          : context.l10n.categoryDiscardTitle,
      message: _isEdit
          ? context.l10n.categoryChangesNotSaved
          : context.l10n.categoryEntryNotSaved,
      confirmLabel: context.l10n.commonDiscard,
      cancelLabel: context.l10n.commonKeepEditing,
      isDestructive: true,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _find.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text;
    var error = CategoryValidator.validateName(name);
    if (error == null) {
      final clash = widget.existing.any(
        (c) =>
            c.id != widget.category?.id &&
            CategoryValidator.sameName(c.name, name),
      );
      if (clash) error = context.l10n.categoryNameTaken;
    }
    if (error != null) {
      setState(() => _nameError = error);
      return;
    }
    AppHaptics.confirm();
    Navigator.of(context).pop(
      CategoryDraft(
        id: widget.category?.id,
        name: name.trim(),
        icon: _icon,
        colorHex: widget.category?.colorHex ?? fallbackCategoryColorHex,
      ),
    );
  }

  /// Archives [c]; with unsaved edits, asks first, from the button, which
  /// of them the archive leaves behind. Archive never saves them: one
  /// button would change two things.
  Future<void> _archive(BuildContext buttonContext, ExpenseCategory c) async {
    final navigator = Navigator.of(context);
    if (_isDirty) {
      FocusManager.instance.primaryFocus?.unfocus();
      final renamed = _name.text != c.name;
      final reiconed = _icon != _initialIcon;
      final message = renamed && reiconed
          ? context.l10n.categoryArchiveUnderOldNameIcon(c.name)
          : renamed
          ? context.l10n.categoryArchiveUnderOldName(c.name)
          : context.l10n.categoryArchiveUnderOldIcon(c.name);
      final box = buttonContext.findRenderObject() as RenderBox?;
      final archive = await ConfirmationDialog.show(
        context: context,
        title: context.l10n.categoryArchiveWithoutSaving,
        message: message,
        confirmLabel: context.l10n.categoryArchive,
        cancelLabel: context.l10n.commonKeepEditing,
        isDestructive: true,
        origin: box == null || !box.attached
            ? null
            : box.localToGlobal(box.size.center(Offset.zero)),
      );
      if (!archive || !mounted) return;
    }
    navigator.pop(CategoryArchiveRequest(c));
  }

  /// What the preview shows: the icon chosen, or the letter standing in
  /// until one is, or how to start.
  String _hint(BuildContext context) {
    final t = context.l10n;
    if (CategoryIcon.has(_icon)) {
      return t.categoryIconChosen(CategoryIconPicker.labelOf(_icon));
    }
    if (_name.text.trim().isNotEmpty) return t.categoryIconLetterHint;
    return t.categoryIconTypeHint;
  }

  /// The one way out, said once: what it is, then the outline button.
  Widget? _wayOut(BuildContext context) {
    final c = widget.category;
    if (c == null || c.isArchived) return null;
    final used = widget.usage ?? 0;
    final deletable = !c.isSystem && widget.usage == 0;
    final String note;
    final t = context.l10n;
    if (deletable) {
      note = t.categoryCanDelete(c.name);
    } else if (c.isSystem) {
      note = t.categoryBuiltInArchive(c.name);
    } else {
      note = t.categoryUsedArchive(used, c.name);
    }
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.line.hair)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 34 * 14),
              child: Text(
                note,
                style: LineType.body.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.smd),
            Builder(
              builder: (buttonContext) => LineOutlineButton(
                key: Key(
                  deletable ? 'deleteCategoryButton' : 'archiveCategory',
                ),
                label: deletable
                    ? t.categoryDeleteNamed(c.name)
                    : t.categoryArchiveNamed(c.name),
                icon: deletable
                    ? Icons.delete_outline_rounded
                    : Icons.archive_outlined,
                onPressed: () => deletable
                    ? Navigator.of(
                        context,
                      ).pop(CategoryDeleteRequest(c, discardsChanges: _isDirty))
                    : _archive(buttonContext, c),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wayOut = _wayOut(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSheetHeader(
            title: _isEdit
                ? context.l10n.categoryEdit
                : context.l10n.categoriesNew,
            // A new category's name field takes focus instead.
            autofocusClose: _isEdit,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('categoryNameField'),
                  controller: _name,
                  autofocus: !_isEdit,
                  textCapitalization: TextCapitalization.words,
                  maxLength: CategoryValidator.maxNameLength,
                  decoration: InputDecoration(
                    // Says whose name it is aloud: "Name of Food".
                    label: Text(
                      context.l10n.categoryName,
                      semanticsLabel: switch (widget.category) {
                        final c? => context.l10n.categoryNameOf(c.name),
                        null => null,
                      },
                    ),
                    errorText: _nameError,
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() => _nameError = null),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.l10n.categoryIconPreview,
                  style: LineType.meta.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                _Preview(icon: _icon, name: _name.text),
                const SizedBox(height: AppSpacing.sm),
                // Says what the preview shows, once, as it changes.
                Semantics(
                  liveRegion: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 34 * 13),
                    child: Text(
                      _hint(context),
                      key: const Key('categoryIconHint'),
                      style: LineType.meta.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Semantics(
                  header: true,
                  child: Text(
                    context.l10n.categoryIcon,
                    style: LineType.status.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('categoryIconFind'),
                  controller: _find,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: context.l10n.categoryIconFind,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _find.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: context.l10n.categoryIconClearFind,
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(_find.clear),
                          ),
                  ),
                ),
                CategoryIconPicker(
                  name: _name.text,
                  query: _find.text,
                  selected: _icon,
                  onPick: (key) => setState(() => _icon = key),
                ),
                if (wayOut != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  wayOut,
                ],
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  key: const Key('saveCategoryButton'),
                  label: _isEdit
                      ? context.l10n.categorySaveChanges
                      : context.l10n.categoryAdd,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How the category will look in a Spending row: its icon at 22 dp in the
/// row's 36 dp column (or the name's first letter until an icon is
/// chosen), then its name.
class _Preview extends StatelessWidget {
  final String icon;
  final String name;

  const _Preview({required this.icon, required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final shown = name.trim().isEmpty
        ? context.l10n.categoryIconYourCategory
        : name.trim();
    return Container(
      key: const Key('categoryIconPreview'),
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 12, 8),
      decoration: BoxDecoration(
        color: context.line.raised,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Center(
              child: CategoryIcon(icon, color: ink, name: name),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              shown,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LineType.rowTitle.copyWith(
                color: name.trim().isEmpty
                    ? theme.colorScheme.onSurfaceVariant
                    : ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
