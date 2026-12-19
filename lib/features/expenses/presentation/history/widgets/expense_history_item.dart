import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../../../../../core/category_icons/category_glyph.dart';

import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/feedback/row_undo.dart';
import '../../../../../core/theme/contrast.dart';
import '../../../../../core/theme/line_tokens.dart';
import '../../../../../core/widgets/app_money.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/expense_tag.dart';
import '../activity_copy.dart';
import '../../../../../core/dates/date_range_format.dart';

/// One expense under its day on Activity's day line (spec §3.3 item 5):
/// the category icon in ink, what it was, "Food, 1:10 PM", the tab it went
/// on ("Pay later, Ravi's canteen"), and the amount at the right. At least
/// 60 dp tall.
///
/// Tapping opens the expense; pressing and holding offers edit, duplicate,
/// move and delete.
class ExpenseHistoryItem extends StatelessWidget {
  final ExpenseEntity expense;
  final ExpenseCategory? category;
  final VoidCallback? onTap;

  /// Press-and-hold opens contextual actions (edit, duplicate, move, delete).
  final VoidCallback? onLongPress;

  /// Budget name to display in combined mode (null = single budget mode).
  final String? budgetName;

  /// Callback when the info icon is tapped (combined mode).
  final VoidCallback? onInfoTap;

  /// Currency code used to format the amount.
  final String? currency;

  /// The Pay later tab it was bought on, shown as "Pay later, Cafeteria".
  final String? tabName;

  /// Said instead of the time: the day, in a list ranked across days
  /// ("Food, Mon 7 Dec").
  final String? when;

  /// In a list beside its details pane (a wide window), whether this row
  /// is the one the pane shows: drawn with the `raised` fill and a 4 dp
  /// ink bar at its start, and announced as selected. Null where rows open
  /// a screen (a phone): no fill, no inset.
  final bool? selected;

  /// The tag a "#" search matched, as shown ("work"): drawn as "#work"
  /// beside the time, so each result says why it is there.
  final String? matchedTag;

  /// A screen reader's "Delete" action on the row: asks first, as a swipe
  /// does. Null offers none.
  final VoidCallback? onDelete;

  /// The label of the row's screen-reader Delete action.
  static String get deleteActionLabel => ActivityCopy.delete;

  const ExpenseHistoryItem({
    super.key,
    required this.expense,
    this.category,
    this.onTap,
    this.onLongPress,
    this.budgetName,
    this.onInfoTap,
    this.currency,
    this.tabName,
    this.when,
    this.selected,
    this.matchedTag,
    this.onDelete,
  });

  /// Spec §1.4: Activity rows are 60 dp at least.
  static const double minHeight = 60;

  /// "Pay later, Ravi's canteen" (spec §3.3, the same words as Home).
  static String onTab(String tab) => ActivityCopy.onTab(tab);

  // outside: P5
  /// The mark on an expense added from the tile over the lock screen.
  static String get addedWhileLocked => ActivityCopy.addedWhileLocked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final dark = theme.brightness == Brightness.dark;
    final categoryName = category?.name ?? ActivityCopy.uncategorised;
    final note = expense.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    // An expense added for an earlier day has no clock time: none is shown.
    final time =
        when ?? (expense.hasTime ? AppDates.time(context, expense.time) : null);
    final amount = AppMoney.format(expense.amount, currency: currency);
    final tab = tabName == null ? null : onTab(tabName!);
    // Without a note the title is the category, so the line under it is
    // the time alone.
    final meta = hasNote || when != null
        ? (time == null
              ? categoryName
              : ActivityCopy.categoryAndTime(categoryName, time))
        : time;
    final small = TextStyle(
      fontSize: 13,
      height: 1.35,
      color: muted,
      letterSpacing: dark ? 0.16 : null,
    );
    final hasReceipt = expense.receiptImagePath != null;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          hasNote ? note : categoryName,
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 15,
            height: 1.35,
            fontWeight: dark ? FontWeight.w700 : FontWeight.w600,
            color: ink,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            if (meta != null) Text(meta, style: small),
            if (hasReceipt)
              Icon(
                Icons.receipt_long_rounded,
                size: AppSizes.inlineIcon(context),
                color: muted,
              ),
            if (budgetName != null) _BudgetTag(name: budgetName!),
            if (matchedTag != null)
              _BudgetTag(name: ExpenseTag.label(matchedTag!)),
            // outside: P5
            if (expense.addedWhileLocked)
              _BudgetTag(
                key: const Key('addedWhileLockedMark'),
                name: addedWhileLocked,
                icon: Icons.lock_outline_rounded,
              ),
          ],
        ),
        if (tab != null) Text(tab, style: small),
      ],
    );

    final picking = selected != null;
    final picked = selected ?? false;
    Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight),
      child: Padding(
        // Rows that can be picked keep 12 dp inside the fill on each side.
        padding: EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: picking ? 12 : 0,
        ),
        // The amount may take up to 46 % of the row, then scales down, so
        // the title keeps room at large text sizes; the figure never wraps.
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              SizedBox(
                width: 24,
                child: CategoryIcon(
                  category?.icon,
                  color: ink,
                  name: categoryName,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: text),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.46),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: AppMoney(
                    amount: expense.amount,
                    currency: currency,
                    color: ink,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
              if (onInfoTap != null)
                IconButton(
                  onPressed: onInfoTap,
                  tooltip: infoActionLabel,
                  icon: Icon(Icons.info_outline_rounded, color: muted),
                ),
            ],
          ),
        ),
      ),
    );

    if (picked) {
      row = DecoratedBox(
        key: const Key('expenseRowPicked'),
        decoration: BoxDecoration(
          color: context.line.raised,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              row,
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: ColoredBox(color: ink),
              ),
            ],
          ),
        ),
      );
    }

    final label = CurrencyFormatter.forSpeech(
      ActivityCopy.rowLabel(
        note: hasNote ? note : null,
        category: categoryName,
        amount: amount,
        time: time,
        tab: tab,
        budget: budgetName,
        tag: matchedTag,
        receipt: hasReceipt,
        locked: expense.addedWhileLocked,
      ),
    );
    // One node for a screen reader; the info button's action is offered on
    // the row instead.
    final info = onInfoTap;
    final delete = onDelete;
    // While its Undo notice is up, the row offers Undo too.
    return RowUndoSemantics(
      rowId: expense.id,
      actions: info == null && delete == null
          ? null
          : {
              if (info != null)
                CustomSemanticsAction(label: infoActionLabel): info,
              if (delete != null)
                CustomSemanticsAction(label: deleteActionLabel): delete,
            },
      builder: (context, actions) => Semantics(
        button: true,
        selected: picking ? picked : null,
        label: label,
        onTap: onTap,
        onLongPress: onLongPress,
        onLongPressHint: onLongPress == null ? null : ActivityCopy.moreActions,
        customSemanticsActions: actions,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppSpacing.borderRadiusSm,
          child: row,
        ),
      ),
    );
  }

  /// The row's screen-reader action for [onInfoTap].
  static String get infoActionLabel => ActivityCopy.infoAction;
}

class _BudgetTag extends StatelessWidget {
  final String name;

  /// outside: P5 — a small icon before [name] ("Added while locked").
  final IconData? icon;

  const _BudgetTag({super.key, required this.name, this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = context.line.raised;
    final ink = Contrast.ensureContrast(theme.colorScheme.onSurface, fill);
    final label = Text(
      name,
      style: theme.textTheme.labelSmall?.copyWith(color: ink),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppSpacing.borderRadiusXs,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: icon == null
            ? label
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 12, color: ink),
                  const SizedBox(width: AppSpacing.xxs),
                  Flexible(child: label),
                ],
              ),
      ),
    );
  }
}
