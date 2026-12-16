import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/services/database_integrity_service.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../domain/entities/settings_failure.dart';
import 'restore_backup_sheet.dart';

/// Moves an expense whose budget is gone into another one (the Move
/// sheet); true once it moved.
typedef MoveOrphanExpense =
    Future<bool> Function(BuildContext context, IntegrityIssue issue);

/// "Records check": the outcome of a check for broken links, with each
/// record named the way the rest of the app names it, what the break means
/// and one way to fix it. "Back up now" sits in the notice that advises a
/// backup first.
abstract final class IntegrityResultSheet {
  static const String title = 'Records check';

  /// [fallbackCurrency] is shown on an expense whose budget (and so its
  /// currency) is gone. [backUp], [moveExpense] and [open] are the fixes;
  /// [open] defaults to pushing the route after the sheet closes.
  static Future<void> show(
    BuildContext context,
    IntegrityCheckResult result, {
    String? fallbackCurrency,
    RestoreBackUp? backUp,
    MoveOrphanExpense? moveExpense,
    void Function(String location)? open,
  }) {
    final router = GoRouter.maybeOf(context);
    return AppBottomSheet.show<void>(
      context: context,
      builder: (context) => _IntegrityResultBody(
        result: result,
        fallbackCurrency: fallbackCurrency,
        backUp: backUp,
        moveExpense: moveExpense,
        open: open ?? (router == null ? null : (path) => router.push(path)),
      ),
    );
  }

  /// "Taxi ₹240, Sat 17 Oct", "Broadband ₹799, bill", "December, budget".
  static String recordName(
    IntegrityIssue issue, {
    String? fallbackCurrency,
    DateTime? now,
  }) {
    final amount = issue.amount;
    final money = amount == null || !amount.isFinite || amount <= 0
        ? null
        : CurrencyFormatter.format(
            amount,
            code: issue.currency ?? fallbackCurrency,
          );
    final date = issue.date == null
        ? null
        : AppDates.weekday(issue.date!, now: now);
    String named(String fallback) => [issue.name ?? fallback, ?money].join(' ');
    return switch (issue.table) {
      'expenses' => [named('An expense'), ?date].join(', '),
      'bills' => '${named('A bill')}, bill',
      'budgets' => '${issue.name ?? 'A budget'}, budget',
      'billPayments' => [named('A bill payment'), ?date].join(', '),
      'recurringExpenses' => '${issue.name ?? 'A repeat'}, repeating expense',
      _ => issue.name ?? 'A record',
    };
  }

  /// What the break means, in plain words.
  static String meaning(IntegrityIssue issue) => switch (issue.problem) {
    IntegrityProblem.expenseBudgetGone =>
      'Its budget was deleted, so no budget counts it.',
    IntegrityProblem.expenseCategoryGone =>
      'Its category was deleted. Choose another in the expense.',
    IntegrityProblem.expenseAmount =>
      'Its amount isn’t above zero, so totals can’t count it.',
    IntegrityProblem.budgetDates => 'It ends before it starts.',
    IntegrityProblem.budgetAmount => 'Its amount can’t be read.',
    IntegrityProblem.budgetSetAside =>
      'Its set-aside or savings goal is below zero.',
    IntegrityProblem.billAmount => 'Its amount isn’t above zero.',
    IntegrityProblem.billBudgetGone =>
      'Linked to a budget that was deleted, so it isn’t set aside.',
    IntegrityProblem.billCurrency =>
      'Its currency isn’t its budget’s, so it can’t be set aside.',
    IntegrityProblem.billPaymentLeft =>
      'It’s marked unpaid, but its payment is still recorded.',
    IntegrityProblem.paymentBillGone =>
      'Its bill was deleted. The payment stays in your history.',
    IntegrityProblem.repeatingCategoryGone => 'Its category was deleted.',
    null => 'Something in it doesn’t match the rest of your records.',
  };
}

/// The one fix a record offers, if any.
enum _Fix { move, openExpense, openBudget, openBill }

class _IntegrityResultBody extends StatefulWidget {
  final IntegrityCheckResult result;
  final String? fallbackCurrency;
  final RestoreBackUp? backUp;
  final MoveOrphanExpense? moveExpense;
  final void Function(String location)? open;

  const _IntegrityResultBody({
    required this.result,
    this.fallbackCurrency,
    this.backUp,
    this.moveExpense,
    this.open,
  });

  @override
  State<_IntegrityResultBody> createState() => _IntegrityResultBodyState();
}

class _IntegrityResultBodyState extends State<_IntegrityResultBody> {
  static const int _maxListed = 25;

  bool _backingUp = false;

  /// "Backed up just now", or why it wasn't.
  String? _backupLine;
  bool _backedUp = false;

  /// Expenses moved from here, by id.
  final Set<String> _moved = {};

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
          _backupLine = 'Backup not saved. Nothing has changed.';
        case SettingsSuccess(data: FileDeliveryOutcome.handedOff):
          _backedUp = true;
          _backupLine =
              'Backup sent to the share sheet. Check it arrived where you '
              'sent it.';
        case SettingsSuccess():
          _backedUp = true;
          _backupLine = 'Backed up just now';
        case SettingsError():
          _backupLine = 'Couldn’t create the backup. Try again.';
      }
    });
  }

  _Fix? _fixFor(IntegrityIssue issue) => switch (issue.problem) {
    IntegrityProblem.expenseBudgetGone =>
      widget.moveExpense == null ? null : _Fix.move,
    IntegrityProblem.expenseCategoryGone ||
    IntegrityProblem.expenseAmount => _Fix.openExpense,
    IntegrityProblem.budgetDates ||
    IntegrityProblem.budgetAmount ||
    IntegrityProblem.budgetSetAside => _Fix.openBudget,
    IntegrityProblem.billAmount ||
    IntegrityProblem.billBudgetGone ||
    IntegrityProblem.billCurrency ||
    IntegrityProblem.billPaymentLeft => _Fix.openBill,
    _ => null,
  };

  Future<void> _apply(_Fix fix, IntegrityIssue issue) async {
    if (fix == _Fix.move) {
      final moved = await widget.moveExpense!(context, issue);
      if (moved && mounted) setState(() => _moved.add(issue.entityId));
      return;
    }
    final open = widget.open;
    if (open == null) return;
    final location = switch (fix) {
      _Fix.openExpense => '/app/expenses/${issue.entityId}',
      _Fix.openBudget => '/app/budgets/${issue.entityId}',
      _ => '/app/bills/${issue.entityId}',
    };
    Navigator.of(context).pop();
    open(location);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final issues = widget.result.issues;
    final count = issues.length;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSheetHeader(
            title: IntegrityResultSheet.title,
            subtitle: 'Checked just now',
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              children: [
                if (widget.result.passed)
                  const AppNotice(
                    key: Key('integrityPassed'),
                    tone: AppTone.positive,
                    icon: Icons.verified_rounded,
                    title: 'Everything looks good',
                    message:
                        'Budgets, expenses, bills and their links are all '
                        'consistent.',
                  )
                else ...[
                  AppNotice(
                    key: const Key('integrityIssues'),
                    tone: AppTone.caution,
                    icon: Icons.report_problem_rounded,
                    title:
                        '$count ${count == 1 ? 'record needs' : 'records need'} '
                        'a look',
                    message: 'Back up before you fix them, so nothing is lost.',
                    action: _backupAction(context),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final issue in issues.take(_maxListed))
                    _issueRow(context, issue, ink: ink, muted: muted),
                  if (count > _maxListed)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        '…and ${count - _maxListed} more',
                        style: LineType.body.copyWith(color: muted),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _backupAction(BuildContext context) {
    final line = _backupLine;
    final ink = Theme.of(context).colorScheme.onSurface;
    final words = line == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(
                    _backedUp
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: ink,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      line,
                      key: const Key('integrityBackupLine'),
                      style: LineType.body.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
            ),
          );
    if (_backedUp || widget.backUp == null) return words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?words,
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: LineOutlineButton(
            key: const Key('integrityBackUpNow'),
            label: _backingUp ? 'Backing up…' : 'Back up now',
            onPressed: _backingUp ? null : _backUp,
          ),
        ),
      ],
    );
  }

  Widget _issueRow(
    BuildContext context,
    IntegrityIssue issue, {
    required Color ink,
    required Color muted,
  }) {
    final fix = _fixFor(issue);
    final moved = _moved.contains(issue.entityId);
    final name = IntegrityResultSheet.recordName(
      issue,
      fallbackCurrency: widget.fallbackCurrency,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            semanticsLabel: CurrencyFormatter.speechLabel(name),
            style: LineType.rowTitle.copyWith(color: ink),
          ),
          const SizedBox(height: AppSpacing.xxs),
          // Once moved, the line cross-fades to say so (160 ms) as the
          // button fades out and the row closes up under it.
          FadeSwap(
            swapKey: moved,
            child: Text(
              moved
                  ? 'Moved. A budget counts it now.'
                  : IntegrityResultSheet.meaning(issue),
              style: LineType.body.copyWith(color: muted),
            ),
          ),
          if (fix != null) _fixButton(fix, issue, gone: moved),
        ],
      ),
    );
  }

  /// The row's fix. Gone (the expense moved), it fades out (160 ms,
  /// ease-in) while its room closes (160 ms), out of reach as it goes. At
  /// once with reduced motion.
  Widget _fixButton(_Fix fix, IntegrityIssue issue, {required bool gone}) {
    const fade = AppMotion.crossFade;
    return AppAnimatedSize(
      duration: fade,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: AppMotion.respectReducedMotion(context, fade),
        switchOutCurve: AppMotion.lineIn,
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        // The leaving button is drawn over the closing room, not laid out
        // in it, so the room closes as it fades.
        layoutBuilder: (current, previous) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final child in previous)
              PositionedDirectional(
                top: 0,
                start: 0,
                child: IgnorePointer(child: ExcludeSemantics(child: child)),
              ),
            ?current,
          ],
        ),
        child: gone
            ? const SizedBox(key: ValueKey('fixGone'), width: double.infinity)
            : Align(
                key: ValueKey('fix_${issue.entityId}'),
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: Key('integrityFix_${issue.entityId}'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(
                      AppSizes.touchTarget,
                      AppSizes.touchTarget,
                    ),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  onPressed: () => _apply(fix, issue),
                  child: Text(switch (fix) {
                    _Fix.move => 'Move to a budget',
                    _Fix.openExpense => 'Open expense',
                    _Fix.openBudget => 'Open budget',
                    _Fix.openBill => 'Open bill',
                  }),
                ),
              ),
      ),
    );
  }
}
