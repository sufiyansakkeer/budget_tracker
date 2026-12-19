import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';
import '../../data/services/receipt_storage_service.dart';
import 'receipt_photo.dart';

/// Receipt attachment widget supporting camera capture, gallery pick,
/// preview, replace, and remove.
class ReceiptPicker extends StatefulWidget {
  final String? receiptPath;
  final ValueChanged<String?> onChanged;

  const ReceiptPicker({
    super.key,
    required this.receiptPath,
    required this.onChanged,
  });

  @override
  State<ReceiptPicker> createState() => _ReceiptPickerState();
}

class _ReceiptPickerState extends State<ReceiptPicker> {
  bool _exists = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkFile();
  }

  @override
  void didUpdateWidget(covariant ReceiptPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.receiptPath != widget.receiptPath) _checkFile();
  }

  void _checkFile() {
    final path = widget.receiptPath;
    setState(() {
      _exists =
          path != null && ReceiptStorageService.instance.receiptExists(path);
      _checking = false;
    });
  }

  Future<void> _pick(ImageSourceOption option) async {
    final service = ReceiptStorageService.instance;
    final messenger = ScaffoldMessenger.of(context);
    final t = context.l10n;
    try {
      final path = switch (option) {
        ImageSourceOption.camera => await service.captureReceipt(),
        ImageSourceOption.gallery => await service.pickReceiptFromGallery(),
      };
      if (path != null) widget.onChanged(path);
    } catch (e) {
      // Camera access denied, no camera, a full disk.
      debugPrint('[error] Attaching a receipt: $e');
      AppSnack.showOn(
        messenger,
        option == ImageSourceOption.camera
            ? t.expenseCameraFailed
            : t.expenseImageFailed,
      );
    }
  }

  Future<void> _showPicker() async {
    final option = await AppBottomSheet.show<ImageSourceOption>(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSheetHeader(title: context.l10n.expenseAttachReceipt),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(context.l10n.expenseTakePhoto),
            onTap: () => Navigator.pop(context, ImageSourceOption.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(context.l10n.expenseFromGallery),
            onTap: () => Navigator.pop(context, ImageSourceOption.gallery),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
    if (option != null) await _pick(option);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasReceipt = widget.receiptPath != null && _exists;

    final Widget content;
    if (_checking) {
      content = const SizedBox(
        key: ValueKey('checking'),
        height: AppSizes.touchTarget,
        child: Center(
          child: SizedBox(
            width: AppSizes.iconMd,
            height: AppSizes.iconMd,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (hasReceipt) {
      content = _buildPreview(theme, key: const ValueKey('preview'));
    } else if (widget.receiptPath != null) {
      content = _buildMissing(theme, key: const ValueKey('missing'));
    } else {
      content = _buildEmpty(theme, key: const ValueKey('empty'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.expenseReceipt,
            style: LineType.meta.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AnimatedSwitcher(
          duration: AppMotion.respectReducedMotion(context, AppMotion.standard),
          child: content,
        ),
      ],
    );
  }

  /// The outline "Add photo" and where the photo is kept (spec: one
  /// filled button per screen, so attaching is an outline action).
  Widget _buildEmpty(ThemeData theme, {Key? key}) {
    return Wrap(
      key: key,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        LineOutlineButton(
          key: const Key('receiptPicker'),
          label: context.l10n.expenseAddPhoto,
          icon: Icons.photo_camera_outlined,
          onPressed: _showPicker,
        ),
        Text(
          context.l10n.expenseKeptOnPhone,
          style: LineType.meta.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildPreview(ThemeData theme, {Key? key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppSpacing.borderRadiusMd,
          child: ReceiptPhoto(
            path: widget.receiptPath!,
            height: 180,
            errorBuilder: (_, __, ___) => _buildMissing(theme),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: _showPicker,
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(context.l10n.expenseReplace),
            ),
            TextButton.icon(
              onPressed: () => widget.onChanged(null),
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(context.l10n.commonRemove),
            ),
          ],
        ),
      ],
    );
  }

  /// The photo's file is gone: the app's plain notice in ink (not an
  /// error), with Choose another and Remove receipt.
  Widget _buildMissing(ThemeData theme, {Key? key}) {
    return MissingReceiptNotice(
      key: key,
      onChooseAnother: _showPicker,
      onRemove: _removeMissing,
    );
  }

  /// Clears a missing receipt at once, with "Receipt removed · Undo".
  void _removeMissing() {
    final old = widget.receiptPath;
    final messenger = ScaffoldMessenger.of(context);
    widget.onChanged(null);
    if (old == null) return;
    AppSnack.presentUndo(
      messenger,
      key: const Key('receiptRemovedSnackBar'),
      actionKey: const Key('undoReceiptRemoved'),
      message: TextSpan(text: MissingReceiptNotice.removed),
      onUndo: () {
        if (mounted) widget.onChanged(old);
      },
    );
  }
}

/// "This photo isn’t on this phone": a receipt whose file is gone (deleted,
/// or the expense came from another phone's backup), as the app's plain
/// notice in ink, with Remove receipt (and Choose another where a photo
/// can be picked).
class MissingReceiptNotice extends StatelessWidget {
  static String get title => L10n.current.expenseReceiptMissingTitle;
  static String get message => L10n.current.expenseReceiptMissingMessage;
  static String get remove => L10n.current.expenseRemoveReceipt;
  static String get chooseAnother => L10n.current.expenseChooseAnother;
  static String get removed => L10n.current.expenseReceiptRemoved;

  final VoidCallback? onChooseAnother;
  final VoidCallback onRemove;

  const MissingReceiptNotice({
    super.key,
    this.onChooseAnother,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final removeButton = TextButton(
      key: const Key('removeMissingReceipt'),
      onPressed: onRemove,
      child: Text(remove),
    );
    final choose = onChooseAnother;
    return AppNotice(
      tone: AppTone.neutral,
      icon: Icons.hide_image_outlined,
      title: title,
      message: message,
      action: choose == null
          ? removeButton
          : Wrap(
              spacing: AppSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LineOutlineButton(
                  key: const Key('chooseAnotherReceipt'),
                  label: chooseAnother,
                  onPressed: choose,
                ),
                removeButton,
              ],
            ),
    );
  }
}

enum ImageSourceOption { camera, gallery }
