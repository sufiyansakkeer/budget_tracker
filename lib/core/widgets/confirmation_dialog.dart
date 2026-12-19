import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import 'app_dialog.dart';
import '../../l10n/l10n.dart';

/// A consistent confirmation dialog.
class ConfirmationDialog {
  ConfirmationDialog._();

  /// Shows a confirmation dialog; returns true if confirmed.
  ///
  /// The spec dialog: no icon, title and words on one start edge, [cancelLabel]
  /// as a text button that holds the focus, and the confirm as a filled
  /// button. A destructive confirm is the ink button (navy in light, white in
  /// dark): crimson is kept for "over", so a Delete never reads as a warning
  /// about money.
  ///
  /// With an [origin] (a point in global coordinates) the dialog grows out
  /// of it and shrinks back into it ([AppDialog.show]).
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
    Offset? origin,
  }) async {
    final result = await AppDialog.show<bool>(
      context: context,
      origin: origin,
      builder: (dialogContext) {
        final dc = dialogContext;
        final theme = Theme.of(dc);
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actionsPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(dc).pop(false),
              child: Text(cancelLabel ?? dc.l10n.commonCancel),
            ),
            FilledButton(
              style: isDestructive
                  ? FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.onSurface,
                      foregroundColor: theme.scaffoldBackgroundColor,
                    )
                  : null,
              onPressed: () => Navigator.of(dc).pop(true),
              child: Text(confirmLabel ?? dc.l10n.commonConfirm),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}
