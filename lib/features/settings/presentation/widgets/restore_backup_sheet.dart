import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/services/backup_service.dart';
import 'data_words.dart';

/// Backs this phone up before a restore: null when the person closed the
/// destination question, else what the backup did.
typedef RestoreBackUp =
    Future<SettingsResult<FileDeliveryOutcome>?> Function(BuildContext context);

/// "Restore this backup?": what this phone holds beside what the backup
/// holds, what a restore would lose, and the safe step first.
///
/// When the phone has records the backup lacks and hasn't been backed up
/// since, a caution names them and "Back up this phone first" is the one
/// filled action, with "Restore without a backup" under it. Once that backup
/// reaches somewhere, the sheet says so and Restore becomes the ink button
/// beside Cancel, which takes the focus. With nothing to lose, Restore is
/// the ink button from the start. Pops true to restore.
class RestoreBackupSheet extends StatefulWidget {
  final RestorePreview preview;

  /// Runs Back up; null where there is nothing to back up from.
  final RestoreBackUp? backUp;

  /// When a backup of this phone last reached the person.
  final DateTime? lastBackupAt;

  /// Today, for "Today" in the table; tests pin it.
  final DateTime Function() clock;

  const RestoreBackupSheet({
    super.key,
    required this.preview,
    this.backUp,
    this.lastBackupAt,
    this.clock = DateTime.now,
  });

  static const String title = 'Restore this backup?';
  static const String backUpFirst = 'Back up this phone first';
  static const String withoutBackup = 'Restore without a backup';
  static const String replaces =
      'It replaces everything, settings too, except App lock.';
  static const String notSaved =
      'Backup not saved. Your data on this phone hasn’t changed.';

  static Future<bool> show(
    BuildContext context, {
    required RestorePreview preview,
    RestoreBackUp? backUp,
    DateTime? lastBackupAt,
    DateTime Function() clock = DateTime.now,
  }) async =>
      await AppBottomSheet.show<bool>(
        context: context,
        builder: (_) => RestoreBackupSheet(
          preview: preview,
          backUp: backUp,
          lastBackupAt: lastBackupAt,
          clock: clock,
        ),
      ) ??
      false;

  /// Whether the phone holds records the backup lacks, with no backup of
  /// the phone made since its newest expense was written.
  static bool cautions(RestorePreview preview, DateTime? lastBackupAt) {
    if (!preview.losesAnything) return false;
    final lastWrite = preview.phoneLastWrite;
    return lastBackupAt == null ||
        lastWrite == null ||
        lastBackupAt.isBefore(lastWrite);
  }

  /// "181 expenses, 1 bill, 2 Pay later tabs and 3 budgets."
  static String lostWords(RestorePreview p) =>
      '${DataWords.and([if (p.lostExpenses > 0) DataWords.count(p.lostExpenses, 'expense'), if (p.lostBills > 0) DataWords.count(p.lostBills, 'bill'), if (p.lostPayLaterTabs > 0) DataWords.count(p.lostPayLaterTabs, 'Pay later tab'), if (p.lostBudgets > 0) DataWords.count(p.lostBudgets, 'budget')])}.';

  @override
  State<RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends State<RestoreBackupSheet> {
  final _caution = GlobalKey();
  final _cancel = FocusNode();
  late final bool _cautions = RestoreBackupSheet.cautions(
    widget.preview,
    widget.lastBackupAt,
  );

  bool _backingUp = false;

  /// The line under the caution after a backup that didn't reach anywhere.
  String? _status;

  /// What the backup did, once it reached somewhere.
  FileDeliveryOutcome? _backedUp;

  @override
  void dispose() {
    _cancel.dispose();
    super.dispose();
  }

  Future<void> _backUp() async {
    final backUp = widget.backUp;
    if (backUp == null || _backingUp) return;
    setState(() => _backingUp = true);
    final result = await backUp(context);
    if (!mounted) return;
    setState(() {
      _backingUp = false;
      switch (result) {
        case null:
          break;
        case SettingsSuccess(data: FileDeliveryOutcome.cancelled):
          _status = RestoreBackupSheet.notSaved;
        case SettingsSuccess(:final data):
          _status = null;
          _backedUp = data;
        case SettingsError():
          _status = 'Couldn’t create the backup. Try again.';
      }
    });
    if (_backedUp != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _cancel.requestFocus();
      });
    } else if (_status != null) {
      // The answer is in the caution: bring it into view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _caution.currentContext;
        if (target == null || !mounted) return;
        Scrollable.ensureVisible(
          target,
          duration: AppMotion.respectReducedMotion(context, AppMotion.move),
          curve: AppMotion.lineOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    }
  }

  String _newest(DateTime? date) {
    if (date == null) return 'None';
    final today = widget.clock();
    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day) {
      return 'Today';
    }
    return AppDates.weekday(date, now: today);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final p = widget.preview;
    final createdAt = p.backup.createdAt;
    final asking = _cautions && widget.backUp != null && _backedUp == null;

    return SingleChildScrollView(
      key: const Key('restoreSheet'),
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHeader(
            title: RestoreBackupSheet.title,
            // With nothing to lose, Cancel takes the focus instead.
            autofocusClose: asking,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (createdAt != null) ...[
                  Text(
                    'From ${AppDates.fullDay(createdAt)}, '
                    '${AppDates.time(context, createdAt)}.',
                    style: LineType.body.copyWith(color: muted),
                  ),
                  const SizedBox(height: AppSpacing.smd),
                ],
                _CompareTable(
                  rows: [
                    ('Budgets', '${p.phone.budgets}', '${p.backup.budgets}'),
                    ('Expenses', '${p.phone.expenses}', '${p.backup.expenses}'),
                    ('Bills', '${p.phone.bills}', '${p.backup.bills}'),
                    (
                      'Pay later tabs',
                      '${p.phone.payLaterTabs}',
                      '${p.backup.payLaterTabs}',
                    ),
                    (
                      'Newest expense',
                      _newest(p.phone.newestExpense),
                      _newest(p.backup.newestExpense),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.smd),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 34 * 14),
                  child: Text(
                    RestoreBackupSheet.replaces,
                    style: LineType.body.copyWith(color: ink),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppFadeSwap(
                  child: asking
                      ? _asking(context, createdAt)
                      : _ready(context, createdAt),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The caution and Back up first.
  Widget _asking(BuildContext context, DateTime? createdAt) {
    final status = _status;
    return Column(
      key: const ValueKey('asking'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cautionNotice(context, createdAt, status: status),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          buttonKey: const Key('restoreBackUpFirst'),
          label: RestoreBackupSheet.backUpFirst,
          isLoading: _backingUp,
          onPressed: _backUp,
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: LineOutlineButton(
            key: const Key('restoreWithoutBackup'),
            label: RestoreBackupSheet.withoutBackup,
            onPressed: _backingUp
                ? null
                : () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }

  Widget _cautionNotice(
    BuildContext context,
    DateTime? createdAt, {
    String? status,
  }) {
    final theme = Theme.of(context);
    return KeyedSubtree(
      key: _caution,
      child: AppNotice(
        key: const Key('restoreCaution'),
        tone: AppTone.caution,
        icon: Icons.warning_amber_rounded,
        title: createdAt == null
            ? 'What is only on this phone would be lost'
            : 'Everything added after '
                  '${AppDates.weekday(createdAt, now: widget.clock())} '
                  'would be lost',
        message: RestoreBackupSheet.lostWords(widget.preview),
        action: status == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: AppSpacing.sm,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          status,
                          key: const Key('restoreBackupStatus'),
                          style: LineType.body.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  /// Cancel and the ink Restore, after a backup or with nothing to lose.
  Widget _ready(BuildContext context, DateTime? createdAt) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final done = _backedUp;
    return Column(
      key: const ValueKey('ready'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (done != null) ...[
          Semantics(
            liveRegion: true,
            child: AppNotice(
              key: const Key('restoreBackedUp'),
              tone: AppTone.positive,
              icon: Icons.check_circle_outline_rounded,
              title: switch (done) {
                FileDeliveryOutcome.saved => 'Backup saved.',
                FileDeliveryOutcome.handedOff =>
                  'Backup sent to the share sheet.',
                _ => 'Backup shared.',
              },
              message: switch (done) {
                FileDeliveryOutcome.saved =>
                  'Restore can open it from where you saved it.',
                FileDeliveryOutcome.handedOff =>
                  'Check it arrived where you sent it.',
                _ => 'Today’s data can come back from that file.',
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ] else if (_cautions) ...[
          _cautionNotice(context, createdAt),
          const SizedBox(height: AppSpacing.md),
        ],
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            TextButton(
              key: const Key('restoreCancel'),
              focusNode: _cancel,
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('restoreConfirm'),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: theme.scaffoldBackgroundColor,
                minimumSize: const Size(
                  AppSizes.touchTarget,
                  AppSizes.touchTarget,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Restore'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Two columns of counts, the phone's and the backup's, end-aligned under
/// their headings; each row is read as one sentence.
class _CompareTable extends StatelessWidget {
  final List<(String, String, String)> rows;

  const _CompareTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final head = LineType.meta.copyWith(
      color: muted,
      fontWeight: FontWeight.w600,
    );
    final figure = LineType.body.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget line(String a, String b, String c, TextStyle label, TextStyle v) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: Text(a, style: label)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 4,
                child: Text(b, style: v, textAlign: TextAlign.end),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 4,
                child: Text(c, style: v, textAlign: TextAlign.end),
              ),
            ],
          ),
        );
    return Column(
      key: const Key('restoreCompare'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: line('', 'On this phone', 'In the backup', head, head),
        ),
        Divider(height: 1, color: theme.dividerColor),
        for (final (label, phone, backup) in rows)
          Semantics(
            container: true,
            label: '$label: $phone on this phone, $backup in the backup',
            child: ExcludeSemantics(
              child: line(
                label,
                phone,
                backup,
                LineType.body.copyWith(color: ink),
                figure,
              ),
            ),
          ),
      ],
    );
  }
}
