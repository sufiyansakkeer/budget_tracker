import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import 'paid_bill.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';

/// Contextual actions for one expense (opened by press-and-hold on a row).
enum ExpenseRowAction { edit, duplicate, move, delete }

/// Bottom sheet listing what can be done with an expense without opening
/// its details. Returns the chosen action or null.
///
/// [canMove] false leaves Move out (there is no other budget). [billTitle]
/// is the bill the expense paid, named in the move and delete hints.
abstract final class ExpenseActionsSheet {
  static Future<ExpenseRowAction?> show(
    BuildContext context, {
    required ExpenseEntity expense,
    ExpenseCategory? category,
    String? currency,
    bool canMove = true,
    String? billTitle,
  }) {
    return AppBottomSheet.show<ExpenseRowAction>(
      context: context,
      builder: (context) => _ExpenseActionsBody(
        expense: expense,
        category: category,
        currency: currency,
        canMove: canMove,
        billTitle: billTitle,
      ),
    );
  }
}

class _ExpenseActionsBody extends StatelessWidget {
  final ExpenseEntity expense;
  final ExpenseCategory? category;
  final String? currency;
  final bool canMove;
  final String? billTitle;

  const _ExpenseActionsBody({
    required this.expense,
    required this.category,
    required this.currency,
    required this.canMove,
    required this.billTitle,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final title = (expense.note?.trim().isNotEmpty ?? false)
        ? expense.note!.trim()
        : category?.name ?? t.expenseTitle;
    final subtitle = [
      CurrencyFormatter.format(expense.amount, code: currency),
      category?.name ?? t.activityUncategorised,
      AppDates.day(expense.date),
    ].join(' · ');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(title: title, subtitle: subtitle),
        const Divider(height: AppSpacing.md),
        _action(
          context,
          key: const Key('expenseAction_edit'),
          icon: Icons.edit_outlined,
          label: t.commonEdit,
          action: ExpenseRowAction.edit,
        ),
        _action(
          context,
          key: const Key('expenseAction_duplicate'),
          icon: Icons.content_copy_rounded,
          label: t.expenseDuplicate,
          hint: t.expenseDuplicateHint,
          action: ExpenseRowAction.duplicate,
        ),
        if (canMove)
          _action(
            context,
            key: const Key('expenseAction_move'),
            icon: Icons.drive_file_move_outlined,
            label: t.expenseMoveToBudget,
            hint: billTitle == null ? null : PaidBill.moveHint(billTitle!),
            action: ExpenseRowAction.move,
          ),
        _action(
          context,
          key: const Key('expenseAction_delete'),
          icon: Icons.delete_outline_rounded,
          label: t.commonDelete,
          hint: billTitle == null
              ? t.expenseUndoHint
              : PaidBill.deleteHint(billTitle!),
          action: ExpenseRowAction.delete,
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _action(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String label,
    String? hint,
    required ExpenseRowAction action,
  }) {
    // Every action in ink, Delete too (with its trash icon): crimson is kept
    // for over (spec §1.1), as on the details page.
    final ink = Theme.of(context).colorScheme.onSurface;
    return ListTile(
      key: key,
      leading: Icon(icon, color: ink),
      title: Text(label, style: TextStyle(color: ink)),
      subtitle: hint != null ? Text(hint) : null,
      onTap: () => Navigator.of(context).pop(action),
    );
  }
}
