import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../bills/presentation/bloc/bill_state.dart';
import '../../../bills/presentation/pages/bill_payment_dialogs.dart';
import '../../../bills/presentation/pay/bill_pay_sheet.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../pay_later/domain/entities/tab_ledger.dart';
import '../../domain/entities/today_expense.dart';
import 'coming_up.dart';
import 'coming_up_pay.dart';
import 'coming_up_sheet.dart';
import 'home_details_pane.dart';
import 'home_copy.dart';
import 'line_copy.dart';
import 'line_direction.dart';
import 'line_stop.dart';
import 'today_rows.dart';
import '../../../../core/theme/line_type.dart';

/// Home's sheets (spec §3.1): a stop's, an expense's and the earlier
/// expenses'. Each is a modal dialog named by its title, with a 48 dp Close
/// that takes focus when it opens; closing returns focus to the opener.
abstract final class HomeSheets {
  static bool _opening = false;

  /// One Coming up row: what it is, its date and amount, why today's
  /// amount does (or doesn't) allow for it, and what to do about it.
  ///
  /// With [pay], a bill the budget can pay today and a tab that owes get
  /// [ComingUpPaySheet]: the one filled action pays it (the spec), with
  /// the built pay sheet, the bill or the tab one link away. Anything
  /// else, or Home without [pay], keeps one outline action: "Open bill",
  /// "Open tab" or "Link bills".
  static Future<void> comingUp(
    BuildContext context, {
    required ComingUpItem item,
    required SafeToSpendEntity entity,
    VoidCallback? onOpenBill,
    VoidCallback? onOpenTab,
    VoidCallback? onOpenLoan,
    VoidCallback? onLinkBills,
    ComingUpPay? pay,
  }) async {
    // A bill not linked, with its own id, is linked on its own: "Link
    // Netflix to December", with what it does to today said first.
    final linkOne =
        item.kind == LineStopKind.notLinked &&
        item.id != null &&
        onLinkBills != null;
    if ((pay == null && !linkOne) || item.kind == LineStopKind.loan) {
      return _linksOnly(
        context,
        item: item,
        entity: entity,
        onOpenBill: onOpenBill,
        onOpenTab: onOpenTab,
        onOpenLoan: onOpenLoan,
        onLinkBills: onLinkBills,
      );
    }
    // The bill is read before the sheet rises, so it opens at its height.
    if (_opening) return;
    _opening = true;
    TabLedger? ledger;
    ComingUpBill? bill;
    ({String before, String after})? link;
    try {
      if (pay != null) {
        ledger = pay.ledger(context, item);
        bill = ledger == null ? await pay.bill(item, entity) : null;
      }
      if (linkOne) {
        link = await (pay ?? ComingUpPay.instance).linkPreview(item, entity);
      }
    } finally {
      _opening = false;
    }
    if (!context.mounted) return;
    final linkLabel = linkOne
        ? HomeCopy.linkBill(item.title, entity.budgetName)
        : HomeCopy.linkBills;
    if (pay != null && (bill != null || ledger != null)) {
      return _pays(
        context,
        item: item,
        entity: entity,
        pay: pay,
        bill: bill,
        ledger: ledger,
        onOpenBill: onOpenBill,
        onOpenTab: onOpenTab,
        onLinkBills: onLinkBills,
        linkLabel: linkLabel,
        link: link,
      );
    }
    return _linksOnly(
      context,
      item: item,
      entity: entity,
      onOpenBill: onOpenBill,
      onOpenTab: onOpenTab,
      onLinkBills: onLinkBills,
      linkLabel: linkLabel,
      link: link,
    );
  }

  static Future<void> _pays(
    BuildContext context, {
    required ComingUpItem item,
    required SafeToSpendEntity entity,
    required ComingUpPay pay,
    required ComingUpBill? bill,
    required TabLedger? ledger,
    VoidCallback? onOpenBill,
    VoidCallback? onOpenTab,
    VoidCallback? onLinkBills,
    String? linkLabel,
    ({String before, String after})? link,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final reduced = AppMotion.isReduced(context);
    VoidCallback? thenClose(BuildContext sheet, VoidCallback? run) =>
        run == null
        ? null
        : () {
            TitledSheet.close(sheet);
            run();
          };

    Future<bool> payBill(ComingUpBill bill, DateTime day) async {
      final result = await pay.pay(bill, day);
      final undo = result.undo;
      final bloc = result.bloc;
      if (!result.ok) return false;
      if (undo == null || bloc == null) return true;
      final today = entity.today.dateOnly;
      final end = ComingUpPaySheet.noticeEnd(bill, day);
      final text = HomeCopy.billPaid(
        bill.bill.title,
        LineCopy.amount(bill.bill.amount, bill.bill.currency),
        dated: day == today ? null : day,
      );
      Timer(ComingUpPaySheet.noticeAfter(reduced), () {
        if (!messenger.mounted) return;
        BillPaymentDialogs.presentUndo(
          message: end == null ? text : '$text ',
          bloc: bloc,
          undo: BillUndo(
            before: undo.before,
            recordedExpenseId: undo.recordedExpenseId,
            notice: BillPaidNotice(
              figure: end?.figure ?? '',
              words: end?.words ?? '',
            ),
          ),
          messenger: messenger,
        );
      });
      return true;
    }

    return TitledSheet.show(
      context,
      title: ledger != null ? HomeCopy.settleUp(item.title) : item.title,
      pick: HomePick.comingUp(item),
      builder: (sheet) => ComingUpPaySheet(
        item: item,
        entity: entity,
        bill: bill,
        ledger: ledger,
        onPay: bill == null ? null : (day) => payBill(bill, day),
        onSettle: ledger == null
            ? null
            : () => pay.settle(
                messenger: messenger,
                ledger: ledger,
                today: entity.today,
                reduced: reduced,
                noticeAfter: ComingUpPaySheet.noticeAfter(reduced),
              ),
        onChange: bill == null
            ? null
            : thenClose(sheet, () => _change(context, pay, bill, messenger)),
        onOpenBill: thenClose(sheet, onOpenBill),
        onOpenTab: thenClose(sheet, onOpenTab),
        onLinkBills: thenClose(sheet, onLinkBills),
        linkLabel: linkLabel,
        link: link,
      ),
    );
  }

  /// "Change amount or date": the built pay sheet, on a [BillBloc] of
  /// Home's own whose payment Home confirms with Undo, as the Bills list
  /// does.
  static Future<void> _change(
    BuildContext context,
    ComingUpPay pay,
    ComingUpBill bill,
    ScaffoldMessengerState messenger,
  ) async {
    if (!context.mounted) return;
    final bloc = pay.newBillBloc();
    final listening = bloc.stream.listen((s) {
      final undo = s.undo;
      final message = s.message;
      if (s.status != BillBlocStatus.success || message == null) return;
      unawaited(AppHaptics.confirm());
      if (undo == null) {
        AppSnack.showOn(messenger, message);
      } else {
        BillPaymentDialogs.presentUndo(
          message: message,
          bloc: bloc,
          undo: undo,
          messenger: messenger,
        );
      }
    });
    try {
      await BillPaySheet.show(context, bill.bill, bloc: bloc);
    } finally {
      await listening.cancel();
      await bloc.close();
    }
  }

  static Future<void> _linksOnly(
    BuildContext context, {
    required ComingUpItem item,
    required SafeToSpendEntity entity,
    VoidCallback? onOpenBill,
    VoidCallback? onOpenTab,
    VoidCallback? onOpenLoan,
    VoidCallback? onLinkBills,
    String? linkLabel,
    ({String before, String after})? link,
  }) {
    final today = entity.today.dateOnly;
    final sub = switch (item.kind) {
      LineStopKind.bill when item.overdue => HomeCopy.overdueSub,
      LineStopKind.bill when item.day == today => HomeCopy.dueTodaySub,
      LineStopKind.bill => HomeCopy.billSub,
      LineStopKind.loan => HomeCopy.loanSub,
      LineStopKind.tab when item.overdue => HomeCopy.tabOverdueSub,
      LineStopKind.tab => HomeCopy.tabSub,
      _ when item.overdue => HomeCopy.notLinkedOverdueSub,
      _ => HomeCopy.notLinkedSub,
    };
    final (IconData, String, VoidCallback?)? action = switch (item.kind) {
      LineStopKind.bill => (
        Icons.receipt_long_rounded,
        HomeCopy.openBill,
        onOpenBill,
      ),
      LineStopKind.loan => (
        Icons.handshake_outlined,
        HomeCopy.openLoan,
        onOpenLoan,
      ),
      LineStopKind.tab => (
        Icons.storefront_rounded,
        HomeCopy.openTab,
        onOpenTab,
      ),
      LineStopKind.notLinked => (
        Icons.link_rounded,
        linkLabel ?? HomeCopy.linkBills,
        onLinkBills,
      ),
      LineStopKind.end => null,
    };
    return TitledSheet.show(
      context,
      title: item.kind == LineStopKind.tab
          ? HomeCopy.settleUp(item.title)
          : item.title,
      pick: HomePick.comingUp(item),
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetRow(
            shape: ComingUpRow.shapeOf(item.kind),
            title: ComingUpRow.when(item, today),
            sub: sub,
            trailing: item.amount == null
                ? null
                : LineCopy.amount(
                    item.amount!,
                    item.currency ?? entity.currency,
                  ),
          ),
          if (link != null && action != null && action.$3 != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 28, top: 2),
              child: LinkEffect(before: link.before, after: link.after),
            ),
          if (action != null && action.$3 != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SheetAction(
                icon: action.$1,
                label: action.$2,
                onPressed: () {
                  TitledSheet.close(context);
                  action.$3!();
                },
              ),
            ),
        ],
      ),
    );
  }

  /// One expense: its amount, category and time, and how it was paid.
  ///
  /// [fromMap]: opened from a piece of today's map, so no row in the list
  /// is marked as picked on a tablet.
  static Future<void> expense(
    BuildContext context, {
    required TodayExpense expense,
    required String currency,
    VoidCallback? onEdit,
    bool fromMap = false,
  }) {
    final e = expense.expense;
    final tab = expense.tabName;
    return TitledSheet.show(
      context,
      title: TodayRows.titleOf(expense),
      pick: HomePick.expense(e.id),
      mark: !fromMap,
      builder: (context) {
        final type = context.appTypography;
        final theme = Theme.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              LineCopy.amount(e.amount, currency),
              semanticsLabel: CurrencyFormatter.speechLabel(
                LineCopy.amount(e.amount, currency),
              ),
              style: type.sheetFigure.copyWith(
                color: theme.colorScheme.onSurface,
                letterSpacing: -0.64,
              ),
            ),
            const SizedBox(height: 4),
            SheetRow(
              shape: MoneyShapeKind.spent,
              title: e.categoryName,
              sub: HomeCopy.expenseWhen(AppDates.time(context, e.date)),
              boldTitle: true,
            ),
            SheetRow(
              shape: tab == null ? MoneyShapeKind.day : MoneyShapeKind.tab,
              title: tab == null ? HomeCopy.paidNow : HomeCopy.onTab(tab),
              sub: tab == null ? HomeCopy.paidNowSub : HomeCopy.onTabSub,
              boldTitle: true,
            ),
            if (onEdit != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SheetAction(
                  icon: Icons.edit_outlined,
                  label: HomeCopy.editExpense,
                  onPressed: () {
                    TitledSheet.close(context);
                    onEdit();
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  /// The earlier expenses behind "N earlier today", newest first. Each row
  /// opens that expense's sheet, like the rows above it on Home. The total
  /// is the row's own sum ([TodayRows.sumOf]), so the two never differ.
  static Future<void> earlier(
    BuildContext context, {
    required List<TodayExpense> expenses,
    required String currency,
    ValueChanged<TodayExpense>? onExpense,
  }) {
    final sum = TodayRows.sumOf(expenses, currency);
    return TitledSheet.show(
      context,
      title: HomeCopy.earlierSheetTitle(
        expenses.length,
        LineCopy.amount(sum, currency),
      ),
      pick: HomePick.earlier(expenses),
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final t in expenses)
            SheetRow(
              key: ValueKey('earlier_${t.expense.id}'),
              shape: MoneyShapeKind.spent,
              title: TodayRows.titleOf(t),
              sub: AppDates.time(context, t.expense.date),
              trailing: LineCopy.amount(t.expense.amount, currency),
              onTap: onExpense == null
                  ? null
                  : () {
                      TitledSheet.close(context);
                      onExpense(t);
                    },
            ),
        ],
      ),
    );
  }
}

/// A sheet (spec §3.1): `surface`, top radius 20, padding 6/20/28, a
/// 56 dp header with the title (20/700) and a 48 dp Close that takes
/// focus. Named by its title for screen readers.
class TitledSheet extends StatelessWidget {
  final String title;
  final WidgetBuilder builder;

  const TitledSheet({super.key, required this.title, required this.builder});

  ///
  /// With [pick], and Home's details pane on screen (a tablet, the spec's
  /// tablet Home), the same body opens in the pane instead, beside
  /// Home's working; [mark] marks the row that opened it.
  static Future<void> show(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
    Object? pick,
    bool mark = true,
  }) {
    final pane = pick == null ? null : HomeDetailsController.paneOf(context);
    if (pane != null) {
      return pane.show(pick: pick!, title: title, builder: builder, mark: mark);
    }
    return AppBottomSheet.show<void>(
      context: context,
      showDragHandle: false,
      builder: (_) => TitledSheet(title: title, builder: builder),
    );
  }

  /// Closes the sheet [context] is in, or, in Home's details pane, goes
  /// back to Home's working.
  static void close(BuildContext context) {
    final pane = HomePaneCloser.maybeOf(context);
    if (pane != null) {
      pane();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: CurrencyFormatter.forSpeech(title),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        semanticsLabel: CurrencyFormatter.speechLabel(title),
                        style: LineType.sheetTitle.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Transform.translate(
                    // Into the end gutter, whichever side that is.
                    offset: Offset(
                      directionalDx(12, Directionality.of(context)),
                      0,
                    ),
                    child: IconButton(
                      autofocus: true,
                      tooltip: HomeCopy.close,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 22),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(child: SingleChildScrollView(child: builder(context))),
          ],
        ),
      ),
    );
  }
}

/// A row in a sheet: a shape, a title and a sub-line, and an amount; at
/// least 52 dp tall. With [onTap] the whole row is one button.
class SheetRow extends StatelessWidget {
  final MoneyShapeKind shape;
  final String title;
  final String sub;
  final String? trailing;
  final bool quietTrailing;
  final bool boldTitle;
  final VoidCallback? onTap;

  const SheetRow({
    super.key,
    required this.shape,
    required this.title,
    required this.sub,
    this.trailing,
    this.quietTrailing = false,
    this.boldTitle = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final row = MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              MoneyShape(
                kind: shape,
                size: shape == MoneyShapeKind.day ? 20 : 16,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: LineType.rowTitle.copyWith(
                        fontWeight: boldTitle ? FontWeight.w700 : null,
                        color: ink,
                      ),
                    ),
                    Text(sub, style: LineType.meta.copyWith(color: muted)),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                Text(
                  trailing!,
                  semanticsLabel: CurrencyFormatter.speechLabel(trailing!),
                  style: AppTypography.figureAt(
                    type.moneyBody,
                    weight: quietTrailing ? FontWeight.w600 : FontWeight.w700,
                  ).copyWith(color: quietTrailing ? muted : ink),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        overlayColor: WidgetStatePropertyAll(context.line.raised),
        child: row,
      ),
    );
  }
}

/// The outline button in a sheet ("Edit expense", "Link bills"): 48 dp,
/// fully round, 1.5 dp `fg` border.
class SheetAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const SheetAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: ink,
          side: BorderSide(color: ink, width: 1.5),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: LineType.action,
          overlayColor: context.line.raised,
        ),
      ),
    );
  }
}
