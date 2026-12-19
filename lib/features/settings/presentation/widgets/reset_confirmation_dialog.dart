import 'package:flutter/material.dart';

import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../l10n/l10n.dart';

/// Confirmation dialog shown before budget resets, imports and restores.
///
/// Thin wrapper over the shared [ConfirmationDialog] so every confirmation in
/// the app looks the same.
class ResetConfirmationDialog {
  ResetConfirmationDialog._();

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String? confirmLabel,
    bool isDestructive = true,
  }) {
    return ConfirmationDialog.show(
      context: context,
      title: title,
      message: message,
      confirmLabel: confirmLabel ?? context.l10n.commonConfirm,
      isDestructive: isDestructive,
    );
  }
}
