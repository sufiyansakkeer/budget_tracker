import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/line_outline_button.dart';

/// What the person chose in [DeleteBudgetDialog].
enum DeleteBudgetChoice { archive, delete }

/// "Delete November and its 148 expenses?": the size of the loss in the
/// question, the money and dates once, then the lines about bills, Pay
/// later purchases and which budget becomes active. Archive, which keeps
/// every expense and has Undo, is set apart above Keep (focused) and the
/// ink Delete.
abstract final class DeleteBudgetDialog {
  static const String keep = 'Keep';
  static const String delete = 'Delete';
  static const String archiveInstead = 'Archive instead';
  static const String archiveWhy = 'Archive keeps every expense and has Undo.';

  /// "Delete November and its 148 expenses?", "… and its 1 expense?", or
  /// "Delete November?" with none.
  static String title(String name, int expenses) => switch (expenses) {
    0 => 'Delete $name?',
    1 => 'Delete $name and its 1 expense?',
    _ => 'Delete $name and its $expenses expenses?',
  };

  /// "₹27,400 spent from 1 to 30 Nov. Reports lose this period. This can't
  /// be undone." The money is [spent], already formatted.
  static ({String spent, String rest}) money(
    String spent,
    DateTime start,
    DateTime end, {
    DateTime? now,
  }) => (
    spent: spent,
    rest:
        ' spent from ${AppDates.span(start, end, now: now).replaceAll(' – ', ' to ')}. '
        "Reports lose this period. This can't be undone.",
  );

  /// Asks; null when the person kept the budget. [lines] are the short
  /// sentences under the first (linked bills, Pay later purchases, the
  /// next active budget). [canArchive] false leaves Archive out (the
  /// budget is archived already).
  static Future<DeleteBudgetChoice?> show(
    BuildContext context, {
    required String name,
    required int expenses,
    required String spent,
    required DateTime start,
    required DateTime end,
    List<String> lines = const [],
    bool canArchive = true,
    DateTime? now,
  }) {
    final words = money(spent, start, end, now: now);
    return AppDialog.show<DeleteBudgetChoice>(
      context: context,
      builder: (dc) {
        final theme = Theme.of(dc);
        final ink = theme.colorScheme.onSurface;
        final muted = theme.colorScheme.onSurfaceVariant;
        final body = TextStyle(fontSize: 15, height: 1.45, color: ink);
        final figure = AppTypography.figureAt(
          dc.appTypography.moneyBody,
          size: 15,
          weight: FontWeight.w700,
        ).copyWith(color: ink);
        return AlertDialog(
          key: const Key('deleteBudgetDialog'),
          title: Text(title(name, expenses)),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: words.spent, style: figure),
                    TextSpan(text: words.rest),
                  ],
                ),
                style: body,
                semanticsLabel: CurrencyFormatter.speechLabel(
                  '${words.spent}${words.rest}',
                ),
              ),
              for (final line in lines) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  line,
                  style: body.copyWith(color: muted),
                  semanticsLabel: CurrencyFormatter.speechLabel(line),
                ),
              ],
              if (canArchive) ...[
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, thickness: 1, color: dc.line.hair),
                const SizedBox(height: AppSpacing.smd),
                Text(archiveWhy, style: body.copyWith(color: muted)),
                const SizedBox(height: AppSpacing.sm),
                LineOutlineButton(
                  key: const Key('deleteBudgetArchive'),
                  label: archiveInstead,
                  icon: Icons.archive_outlined,
                  onPressed: () =>
                      Navigator.of(dc).pop(DeleteBudgetChoice.archive),
                ),
              ],
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          actions: [
            TextButton(
              key: const Key('deleteBudgetKeep'),
              autofocus: true,
              onPressed: () => Navigator.of(dc).pop(),
              child: const Text(keep),
            ),
            FilledButton(
              key: const Key('deleteBudgetConfirm'),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: theme.scaffoldBackgroundColor,
              ),
              onPressed: () => Navigator.of(dc).pop(DeleteBudgetChoice.delete),
              child: const Text(delete),
            ),
          ],
        );
      },
    );
  }
}
