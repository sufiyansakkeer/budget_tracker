import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/database/default_categories.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/presentation/widgets/category_visuals.dart';
import '../../domain/entities/category_catalog.dart';
import '../../domain/validators/category_validator.dart';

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

/// The icons a category can have, by theme, for "Show all 43 icons".
/// Every catalogue icon is in exactly one group (a test checks).
abstract final class CategoryIconGroups {
  static const List<(String, List<String>)> groups = [
    (
      'Food and shopping',
      [
        'restaurant',
        'fastfood',
        'local_cafe',
        'local_grocery_store',
        'shopping_cart',
        'shopping_bag',
        'checkroom',
      ],
    ),
    (
      'Getting around',
      [
        'local_gas_station',
        'directions_car',
        'directions_bus',
        'train',
        'flight',
        'hotel',
      ],
    ),
    (
      'Home and bills',
      [
        'home',
        'electric_bolt',
        'water_drop',
        'wifi',
        'phone_android',
        'laptop',
        'subscriptions',
        'construction',
        'cleaning_services',
      ],
    ),
    (
      'Fun and health',
      [
        'movie',
        'music_note',
        'sports_esports',
        'fitness_center',
        'spa',
        'favorite',
        'local_hospital',
        'medication',
      ],
    ),
    (
      'People',
      [
        'school',
        'child_care',
        'pets',
        'card_giftcard',
        'celebration',
        'volunteer_activism',
      ],
    ),
    (
      'Money',
      ['payments', 'receipt_long', 'account_balance_wallet', 'savings', 'work'],
    ),
    ('Other', ['help_outline', 'category']),
  ];

  /// The twelve shown first; the category's own icon always among them.
  static const List<String> common = [
    'local_cafe',
    'restaurant',
    'local_grocery_store',
    'shopping_bag',
    'local_gas_station',
    'flight',
    'home',
    'favorite',
    'card_giftcard',
    'directions_bus',
    'phone_android',
    'fitness_center',
  ];

  static List<String> commonWith(String current) => common.contains(current)
      ? common
      : [current, ...common.take(common.length - 1)];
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
      widget.category?.icon ?? CategoryIconGroups.common.first;
  late String _icon = _initialIcon;
  String? _nameError;
  bool _allIcons = false;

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
      title: _isEdit ? 'Discard changes?' : 'Discard this category?',
      message: _isEdit
          ? "Your changes haven't been saved."
          : "What you entered hasn't been saved.",
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      isDestructive: true,
    );
  }

  @override
  void dispose() {
    _name.dispose();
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
      if (clash) error = 'A category with this name already exists';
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
      final old = renamed && reiconed
          ? 'old name and icon'
          : renamed
          ? 'old name'
          : 'old icon';
      final box = buttonContext.findRenderObject() as RenderBox?;
      final archive = await ConfirmationDialog.show(
        context: context,
        title: 'Archive without saving?',
        message: '${c.name} will be archived under its $old.',
        confirmLabel: 'Archive',
        cancelLabel: 'Keep editing',
        isDestructive: true,
        origin: box == null || !box.attached
            ? null
            : box.localToGlobal(box.size.center(Offset.zero)),
      );
      if (!archive || !mounted) return;
    }
    navigator.pop(CategoryArchiveRequest(c));
  }

  /// The one way out, said once: what it is, then the outline button.
  Widget? _wayOut(BuildContext context) {
    final c = widget.category;
    if (c == null || c.isArchived) return null;
    final used = widget.usage ?? 0;
    final deletable = !c.isSystem && widget.usage == 0;
    final String note;
    if (deletable) {
      note = 'No expense uses ${c.name}, so it can be deleted.';
    } else if (c.isSystem) {
      note =
          'Built-in categories can’t be deleted. Archive hides ${c.name} '
          'when adding; its expenses keep it.';
    } else {
      note =
          '${c.name} has $used ${used == 1 ? 'expense' : 'expenses'}, so it '
          'can’t be deleted. Archive hides it when adding; its expenses '
          'keep it.';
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
                label: deletable ? 'Delete ${c.name}' : 'Archive ${c.name}',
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
            title: _isEdit ? 'Edit category' : 'New category',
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
                    labelText: 'Name',
                    errorText: _nameError,
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() => _nameError = null),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    'Icon',
                    style: LineType.status.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // The whole grid opens in place with a 160 ms fade.
                AppFadeSwap(
                  child: _allIcons
                      ? Column(
                          key: const ValueKey('allIcons'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (title, names)
                                in CategoryIconGroups.groups) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.sm,
                                  bottom: 2,
                                ),
                                child: Text(
                                  title,
                                  style: LineType.meta.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              _IconGrid(
                                names: names,
                                selected: _icon,
                                onPick: (n) => setState(() => _icon = n),
                              ),
                            ],
                          ],
                        )
                      : Column(
                          key: const ValueKey('commonIcons'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _IconGrid(
                              names: CategoryIconGroups.commonWith(_icon),
                              selected: _icon,
                              onPick: (n) => setState(() => _icon = n),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            LineTextLink(
                              key: const Key('showAllIcons'),
                              label:
                                  'Show all '
                                  '${CategoryCatalog.iconNames.length} icons',
                              onTap: () => setState(() => _allIcons = true),
                            ),
                          ],
                        ),
                ),
                if (wayOut != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  wayOut,
                ],
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  key: const Key('saveCategoryButton'),
                  label: _isEdit ? 'Save changes' : 'Add category',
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

/// Icons as 48 dp choices, six to a row; the chosen one is filled in `fg`
/// with the icon in `bg` (the chip grammar). Each is announced by name.
class _IconGrid extends StatelessWidget {
  final List<String> names;
  final String selected;
  final ValueChanged<String> onPick;

  const _IconGrid({
    required this.names,
    required this.selected,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const size = AppSizes.touchTarget;
        final perRow = (box.maxWidth / size).floor().clamp(1, 6);
        final gap = perRow > 1
            ? (box.maxWidth - perRow * size) / (perRow - 1)
            : 0.0;
        return Wrap(
          spacing: gap,
          runSpacing: 4,
          children: [
            for (final name in names)
              _IconChoice(
                key: Key('categoryIcon_$name'),
                name: name,
                selected: name == selected,
                onTap: () => onPick(name),
              ),
          ],
        );
      },
    );
  }
}

class _IconChoice extends StatefulWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;

  const _IconChoice({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_IconChoice> createState() => _IconChoiceState();
}

class _IconChoiceState extends State<_IconChoice> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final reduced = AppMotion.isReduced(context);
    return Semantics(
      button: true,
      selected: widget.selected,
      label: CategoryVisuals.iconLabel(widget.name),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed && !reduced ? AppMotion.buttonPressedScale : 1,
          duration: reduced ? Duration.zero : AppMotion.micro,
          curve: AppMotion.lineOut,
          // The fill changes at once (colours never animate).
          child: Container(
            width: AppSizes.touchTarget,
            height: AppSizes.touchTarget,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.selected ? ink : null,
            ),
            child: Icon(
              CategoryVisuals.iconFor(widget.name),
              size: 22,
              color: widget.selected ? theme.colorScheme.surface : ink,
            ),
          ),
        ),
      ),
    );
  }
}
