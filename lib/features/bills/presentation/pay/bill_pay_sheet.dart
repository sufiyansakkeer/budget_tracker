import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/category_icons/category_glyph.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_amount_pad.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/refused_key_note.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/line_geometry.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../../../dashboard/presentation/line/line_row.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../../../expenses/domain/usecases/get_categories_usecase.dart';
import '../../../expenses/domain/usecases/get_expenses_usecase.dart';
import '../../../expenses/domain/usecases/rank_categories_by_use_usecase.dart';
import '../../../expenses/presentation/quick_add/add_copy.dart';
import '../../../expenses/presentation/quick_add/amount_entry.dart';
import '../../domain/entities/bill_entity.dart';
import '../../domain/entities/bill_failure.dart';
import '../../domain/usecases/pay_bill_usecase.dart';
import '../bloc/bill_bloc.dart';
import '../bloc/bill_event.dart';
import '../bloc/bill_state.dart';
import '../pages/bill_payment_dialogs.dart';
import '../widgets/bill_parts.dart';
import 'bill_pay_preview.dart';
import '../../../../l10n/l10n.dart';

/// Mark paid (spec: paying is adding an expense). The New expense sheet's
/// grammar, titled "Pay Electricity" and filled in: the amount (the bill's,
/// tap to change it on the pad), the bill it pays with "Record as a plain
/// expense instead", where it comes from (with Change), today's platform
/// with what the payment does to today, and the category chips with Bills
/// chosen. The date chip in the bar changes the day it was paid. One filled
/// button records it: "Mark paid ₹1,850".
///
/// Every figure is the engine's ([BillPayPreview]): a payment from the
/// budget that set the bill aside leaves today's amount as it was unless
/// the amount differs; any other payment is plain spending.
///
/// When no budget can take the payment (none running in the bill's
/// currency), it is marked paid without an expense instead, after asking.
class BillPaySheet extends StatefulWidget {
  final BillEntity bill;

  /// The budgets that can take the payment today, and the default one.
  final List<BudgetEntity> budgets;
  final String budgetId;

  /// Once recorded, the button shows its tick and "Paid" for [dwell] before
  /// the sheet drops (the bill's page); otherwise the sheet drops at once
  /// and the screen under it plays the ending (the Bills list).
  final bool endsWithTick;

  const BillPaySheet({
    super.key,
    required this.bill,
    required this.budgets,
    required this.budgetId,
    this.endsWithTick = false,
  });

  /// How long the tick is held before the sheet drops ([endsWithTick]).
  static const Duration dwell = Duration(milliseconds: 560);
  static const Duration dwellReduced = Duration(milliseconds: 400);

  /// The most the screen underneath waits for a payment to be written
  /// before it moves anyway (MotionHold).
  static const Duration saveHold = Duration(seconds: 10);

  /// "Now"; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  static bool _open = false;

  /// Opens the sheet for [bill] over [context], whose [BillBloc] records
  /// the payment (and whose screen shows the Undo notice). A screen with no
  /// [BillBloc] of its own (Home) passes [bloc] and listens to it.
  static Future<void> show(
    BuildContext context,
    BillEntity bill, {
    BillBloc? bloc,
    bool endsWithTick = false,
  }) async {
    if (_open) return;
    _open = true;
    try {
      final billBloc = bloc ?? context.read<BillBloc>();
      final pay = getIt<PayBillUseCase>();
      final now = clock();
      var budgets = const <BudgetEntity>[];
      String? target;
      try {
        budgets = await pay.budgetsFor(bill, now);
        final result = await pay.targetBudgetFor(bill.id);
        if (result case BillSuccess(:final data)) target = data.id;
      } catch (e) {
        debugPrint('[error] Finding the budgets a bill can be paid from: $e');
      }
      if (!context.mounted) return;
      if (budgets.isEmpty) {
        // A [bloc] passed in is the caller's own, closed once this returns:
        // its answer is awaited, or closing would cut it (and Undo) off.
        final answer = bloc?.stream.firstWhere(
          (s) =>
              s.status == BillBlocStatus.success ||
              s.status == BillBlocStatus.error,
        );
        final confirmed = await BillPaymentDialogs.markPaid(
          context,
          bill,
          bloc: billBloc,
          reason: L10n.current.billPayNoBudgetReason(bill.currency),
        );
        if (answer == null) return;
        if (!confirmed) {
          answer.ignore();
          return;
        }
        try {
          await answer.timeout(const Duration(seconds: 10));
        } catch (e) {
          debugPrint('[error] Waiting for a bill to be marked paid: $e');
        }
        return;
      }
      final budgetId = budgets.any((b) => b.id == target)
          ? target!
          : budgets.first.id;
      await AppBottomSheet.show<void>(
        context: context,
        showDragHandle: false,
        enter: AppMotion.addSheet,
        exit: AppMotion.addSheetExit,
        builder: (_) => BlocProvider.value(
          value: billBloc,
          child: BillPaySheet(
            bill: bill,
            budgets: budgets,
            budgetId: budgetId,
            endsWithTick: endsWithTick,
          ),
        ),
      );
    } finally {
      _open = false;
    }
  }

  @override
  State<BillPaySheet> createState() => _BillPaySheetState();
}

class _BillPaySheetState extends State<BillPaySheet>
    with SingleTickerProviderStateMixin {
  late final DateTime _now = BillPaySheet.clock();

  /// Times the tick's dwell on frames, so it ends with the sheet.
  late final AnimationController _dwell;
  late DateTime _date = _today;
  late AmountEntry _entry = AmountEntry.of(widget.bill.amount, _currency);

  /// Says why a pad key did nothing.
  final RefusedKeyController _refused = RefusedKeyController();

  @override
  void dispose() {
    _dwell.dispose();
    _refused.dispose();
    super.dispose();
  }

  late List<BudgetEntity> _budgets = widget.budgets;
  late String _budgetId = widget.budgetId;

  /// The pad is folded until the amount is tapped; the first key then
  /// replaces the bill's amount.
  bool _padOpen = false;
  bool _replaceOnType = false;

  /// "Record as a plain expense instead": the bill stays unpaid.
  bool _asExpense = false;

  final Map<String, SafeToSpendInput?> _inputs = {};
  BudgetEntity? _linked;

  List<ExpenseCategory> _frequent = const [];
  List<ExpenseCategory> _categories = const [];
  String _categoryId = PayBillUseCase.categoryId;

  bool _saving = false;

  /// Recorded: the button shows its tick ([BillPaySheet.endsWithTick]).
  bool _done = false;
  String? _error;

  BillEntity get _bill => widget.bill;
  String get _currency => _bill.currency;
  DateTime get _today => DateTime(_now.year, _now.month, _now.day);
  BudgetEntity get _budget => _budgets.firstWhere(
    (b) => b.id == _budgetId,
    orElse: () => _budgets.first,
  );
  bool get _paidToday => _date == _today;

  /// The payment settles what [_budget] set aside for this occurrence.
  bool get _committed =>
      !_asExpense && PayBillUseCase.settlesSetAside(_bill, _budget);

  /// The bill's own budget sets this occurrence aside today.
  bool get _setAside => BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
    _bill,
    _linked,
    _today,
  );

  @override
  void initState() {
    super.initState();
    _dwell = AnimationController(vsync: this);
    unawaited(_loadInput(_budgetId));
    unawaited(_loadLinked());
    unawaited(_loadCategories());
  }

  Future<void> _loadInput(String budgetId) async {
    if (_inputs.containsKey(budgetId)) return;
    if (!getIt.isRegistered<GetSafeToSpendUseCase>()) return;
    try {
      final input = await getIt<GetSafeToSpendUseCase>().inputFor(
        budgetId: budgetId,
        referenceDate: _now,
      );
      if (mounted) setState(() => _inputs[budgetId] = input);
    } catch (e) {
      debugPrint('[error] Reading today for a bill payment: $e');
      if (mounted) setState(() => _inputs[budgetId] = null);
    }
  }

  Future<void> _loadLinked() async {
    final id = _bill.budgetId;
    if (id == null) return;
    final known = widget.budgets.where((b) => b.id == id);
    if (known.isNotEmpty) {
      setState(() => _linked = known.first);
      return;
    }
    try {
      final budget = await getIt<ManageBudgetUseCase>().getById(id);
      if (mounted) setState(() => _linked = budget);
    } catch (e) {
      debugPrint('[error] Reading the budget a bill is linked to: $e');
    }
  }

  Future<void> _loadCategories() async {
    if (!getIt.isRegistered<GetCategoriesUseCase>()) return;
    try {
      final result = await getIt<GetCategoriesUseCase>()();
      final categories = switch (result) {
        ExpenseSuccess(:final data) => data,
        ExpenseError() => const <ExpenseCategory>[],
      };
      var recent = const <ExpenseEntity>[];
      if (getIt.isRegistered<GetExpensesUseCase>()) {
        final expenses = await getIt<GetExpensesUseCase>()(
          from: _today.addDays(-90),
          to: _now,
        );
        if (expenses case ExpenseSuccess(:final data)) recent = data;
      }
      if (!mounted) return;
      final ranked = const RankCategoriesByUseUseCase()(
        categories: categories,
        expenses: recent,
        limit: 5,
      );
      setState(() {
        _categories = [
          for (final c in categories)
            if (!c.isArchived) c,
        ];
        _frequent = ranked;
      });
    } catch (e) {
      // The chips only offer other categories; Bills stays chosen.
      debugPrint('[error] Loading categories for a bill payment: $e');
    }
  }

  // --- Figures ---------------------------------------------------------

  /// Today before and after, for the chosen budget, or null while unknown
  /// or when it isn't running today.
  (SafeToSpendEntity, SafeToSpendEntity)? get _preview {
    final input = _inputs[_budgetId];
    if (input == null) return null;
    final before = BillPayPreview.before(input);
    if (!before.isRunning) return null;
    final after = BillPayPreview.after(
      input,
      bill: _bill,
      amount: _entry.value,
      date: _date,
      committed: _committed,
    );
    return (before, after);
  }

  /// The same payment as a plain expense: what the link under the bill
  /// says it would do.
  SafeToSpendEntity? get _plainAfter {
    final input = _inputs[_budgetId];
    if (input == null) return null;
    final before = BillPayPreview.before(input);
    if (!before.isRunning) return null;
    return BillPayPreview.after(
      input,
      bill: _bill,
      amount: _entry.value,
      date: _date,
      committed: false,
    );
  }

  String _money(double v) => AppMoney.format(v, currency: _currency);

  /// "₹568.18 left" / "₹1,281.82 over".
  String _todayWords(SafeToSpendEntity after) => after.overToday > 0
      ? L10n.current.billPayTodayOver(AddCopy.figure(after))
      : L10n.current.billPayTodayLeft(AddCopy.figure(after));

  // --- Actions ---------------------------------------------------------

  void _openPad() {
    setState(() {
      _padOpen = true;
      _replaceOnType = true;
    });
  }

  void _onKey(AmountPadKey key) {
    final from = _replaceOnType && key is! BackspaceKey
        ? _entry.clear()
        : _entry;
    if (from.refusal(key) case final why?) return _refused.refuse(why);
    setState(() {
      var entry = from;
      _replaceOnType = false;
      entry = switch (key) {
        DigitKey(:final digit) => entry.digit(digit),
        DecimalKey() => entry.decimal(),
        BackspaceKey() => entry.backspace(),
      };
      _entry = entry;
      _error = null;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _today.addDays(-365),
      lastDate: _today,
      helpText: context.l10n.billPaidOnHelp,
    );
    if (picked == null || !mounted) return;
    final day = picked.dateOnly;
    if (day == _date) return;
    List<BudgetEntity> budgets;
    try {
      budgets = await getIt<PayBillUseCase>().budgetsFor(_bill, day);
    } catch (e) {
      debugPrint('[error] Finding budgets for a payment date: $e');
      budgets = const [];
    }
    if (!mounted) return;
    if (budgets.isEmpty) {
      setState(
        () => _error = L10n.current.billPayNoBudgetCovers(
          _currency,
          AppDates.weekday(day),
        ),
      );
      return;
    }
    final keep = budgets.any((b) => b.id == _budgetId);
    final linked = budgets.where((b) => b.id == _bill.budgetId);
    setState(() {
      _date = day;
      _budgets = budgets;
      _error = null;
      if (!keep) {
        _budgetId = linked.isNotEmpty ? linked.first.id : budgets.first.id;
      }
    });
    unawaited(_loadInput(_budgetId));
  }

  Future<void> _pickBudget() async {
    final picked = await AppBottomSheet.show<String>(
      context: context,
      builder: (context) => _BudgetChoiceSheet(
        bill: _bill,
        budgets: _budgets,
        selectedId: _budgetId,
        asExpense: _asExpense,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _budgetId = picked);
    unawaited(_loadInput(picked));
  }

  Future<void> _pickCategory() async {
    final picked = await AppBottomSheet.show<String>(
      context: context,
      builder: (context) =>
          _CategorySheet(categories: _categories, selectedId: _categoryId),
    );
    if (picked != null && mounted) setState(() => _categoryId = picked);
  }

  Future<void> _save() async {
    final amount = _entry.value;
    if (amount <= 0) {
      setState(() => _error = L10n.current.billPayEnterAmount);
      return;
    }
    if (!MoneyMath.isWithinLimit(amount)) {
      setState(() => _error = L10n.current.billPayTooLarge);
      return;
    }
    final preview = _preview;
    final bloc = context.read<BillBloc>();
    final navigator = Navigator.of(context);
    final reduced = AppMotion.isReduced(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    // The screen underneath holds its ending until this sheet has dropped;
    // every way out of here lets go of it.
    MotionHold.hold(BillPaySheet.saveHold);
    Future<BillState>? done;
    final BillState outcome;
    try {
      // Added first: a closed bloc throws here, before anything waits on
      // it. Its answer comes after this returns (events run later).
      bloc.add(
        BillPayWithExpense(
          _bill.id,
          amount: amount,
          date: _date,
          budgetId: _budgetId,
          categoryId: _categoryId,
          asExpense: _asExpense,
          notice: preview == null ? null : _noticeOf(preview),
        ),
      );
      done = bloc.stream
          .firstWhere(
            (s) =>
                s.status == BillBlocStatus.success ||
                s.status == BillBlocStatus.error,
          )
          .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
      outcome = await done;
    } catch (e) {
      // The bloc closed under the sheet (the screen it belongs to went).
      debugPrint('[error] Waiting for a bill payment: $e');
      done?.ignore();
      MotionHold.hold(Duration.zero);
      if (mounted) {
        setState(() {
          _saving = false;
          _error = L10n.current.billPayRecordFailed;
        });
      }
      return;
    }
    if (!mounted) {
      MotionHold.hold(Duration.zero);
      return;
    }
    if (outcome.status == BillBlocStatus.success) {
      if (widget.endsWithTick && !_asExpense) {
        // The paid moment in the sheet: its tick and "Paid", held so they
        // are read, then the drop.
        setState(() => _done = true);
        _dwell.duration = reduced
            ? BillPaySheet.dwellReduced
            : BillPaySheet.dwell;
        try {
          await _dwell.forward(from: 0).orCancel;
        } on TickerCanceled {
          MotionHold.hold(Duration.zero);
          return;
        }
        if (!mounted) {
          MotionHold.hold(Duration.zero);
          return;
        }
      }
      MotionHold.hold(reduced ? Duration.zero : AppMotion.addSheetExit);
      navigator.pop();
    } else {
      MotionHold.hold(Duration.zero);
      setState(() {
        _saving = false;
        _error = outcome.message ?? L10n.current.billPayRecordFailed;
      });
    }
  }

  /// What the notice says the payment did to today. Today's amount is
  /// named only when it is the same before and after.
  static BillPaidNotice _noticeOf(
    (SafeToSpendEntity, SafeToSpendEntity) preview,
  ) {
    final (before, after) = preview;
    final today = LineCopy.safeFull(after.dailySafeToSpend, after.currency);
    return BillPaidNotice(
      figure: AddCopy.figure(after),
      words: ' ${L10n.current.billPaidNoticeWords(AddCopy.words(after))}',
      changesToday:
          AddCopy.figure(before) != AddCopy.figure(after) ||
          AddCopy.words(before) != AddCopy.words(after),
      todayAmount:
          LineCopy.safeFull(before.dailySafeToSpend, before.currency) == today
          ? today
          : null,
    );
  }

  // --- Build -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final large = AppSizes.isLargeText(context);
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AmountButton(
          entry: _entry,
          currency: _currency,
          open: _padOpen,
          onTap: _openPad,
          refused: _refused,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: _billRow(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: _fromRow(context),
        ),
        if (preview != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: BillPayPlatform(
              key: const Key('billPayPlatform'),
              before: preview.$1,
              after: preview.$2,
              draft: _committed || !_paidToday ? 0 : _entry.value,
              note: _note(preview.$1, preview.$2),
              noteShape: _committed ? MoneyShapeKind.bill : null,
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(
              _error!,
              key: const Key('billPayError'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.line.over,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        _categoryChips(context),
        const SizedBox(height: 12),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bar(context),
        Flexible(child: SingleChildScrollView(child: form)),
        _dock(context, preview, large),
      ],
    );
  }

  Widget _bar(BuildContext context) {
    final theme = Theme.of(context);
    final title = _asExpense
        ? context.l10n.billPayAddExpenseTitle
        : context.l10n.billPayTitle(_bill.title);
    final close = IconButton(
      key: const Key('billPayClose'),
      tooltip: context.l10n.commonClose,
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.close_rounded, size: 22),
    );
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        key: const Key('billPayTitle'),
        style: (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.27,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
    final date = Semantics(
      button: true,
      label: AddCopy.dateChipLabel(_date, _today),
      excludeSemantics: true,
      child: ActionChip(
        key: const Key('billPayDate'),
        avatar: Icon(
          Icons.calendar_today_outlined,
          size: 18,
          color: AppTheme.chipInk(context, selected: false),
        ),
        label: Text(AddCopy.dateChip(_date, _today)),
        onPressed: _saving ? null : _pickDate,
      ),
    );
    // At large text the date drops under the title, so a long bill name
    // wraps between words instead of breaking inside one.
    final large = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 16, 2),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      close,
                      const SizedBox(width: 4),
                      Expanded(child: heading),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 52),
                    child: date,
                  ),
                ],
              )
            : Row(
                children: [
                  close,
                  const SizedBox(width: 4),
                  Expanded(child: heading),
                  const SizedBox(width: 8),
                  date,
                ],
              ),
      ),
    );
  }

  /// The bill it pays: its shape and words, "Record as a plain expense
  /// instead" and what that would do; in expense mode, the way back.
  Widget _billRow(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final overdue = calendarDaysBetween(_today, _bill.dueDate) < 0;
    final due = AppDates.weekday(_bill.dueDate, now: _today);
    final shape = _asExpense
        ? MoneyShapeKind.spent
        : _setAside
        ? MoneyShapeKind.bill
        : MoneyShapeKind.branch;

    final String title;
    final String meta;
    final String link;
    final String? hint;
    final t = context.l10n;
    final stays = _setAside
        ? t.billStaysUnpaidSetAside(_bill.title)
        : overdue
        ? t.billStaysUnpaidOverdue(_bill.title)
        : t.billStaysUnpaid(_bill.title);
    if (_asExpense) {
      title = t.billPayRecordsAsExpense(_money(_entry.value));
      meta = stays;
      link = t.billPayInstead(_bill.title);
      hint = null;
    } else {
      title = overdue
          ? t.billPaysOverdueSince(_bill.title, due)
          : t.billPaysDue(_bill.title, due);
      final linked = _linked;
      meta = _setAside
          ? t.billSetAsideIn(linked!.name, _money(_bill.amount))
          : _bill.budgetId == null
          ? t.billNotLinkedToBudget
          : linked == null
          ? t.billNotSetAside
          : t.billLinkedNotSetAside(linked.name);
      link = t.billRecordPlainInstead;
      final plain = _plainAfter;
      hint = plain == null || !_paidToday
          ? t.billThenPlainSpending(_money(_entry.value), stays)
          : t.billThenOutOfToday(
              _money(_entry.value),
              _todayWords(plain),
              stays,
            );
    }

    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      height: 1.4,
      color: muted,
    );
    return Row(
      key: const Key('billPayBill'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: MoneyShape(kind: shape, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                semanticsLabel: CurrencyFormatter.speechLabel(title),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              Text(
                meta,
                semanticsLabel: CurrencyFormatter.speechLabel(meta),
                style: small,
              ),
              BillTextLink(
                key: const Key('billPayAsExpense'),
                label: link,
                onPressed: _saving
                    ? null
                    : () => setState(() => _asExpense = !_asExpense),
              ),
              if (hint != null)
                Text(
                  hint,
                  key: const Key('billPayAsExpenseHint'),
                  semanticsLabel: CurrencyFormatter.speechLabel(hint),
                  style: small,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fromRow(BuildContext context) {
    final budget = _budget;
    final t = context.l10n;
    final sub = _asExpense
        ? t.billFromPlain
        : _committed
        ? t.billFromWhereSetAside
        : _bill.budgetId == null
        ? t.billFromNotLinked
        : t.billFromNotSetAsideThere;
    return FactRows(
      key: const Key('billPayFrom'),
      rows: [
        FactRow(
          label: t.billFrom,
          value: budget.name,
          sub: sub,
          trailing: _budgets.length < 2
              ? null
              : BillTextLink(
                  key: const Key('billPayChangeBudget'),
                  label: t.commonChange,
                  semanticLabel: t.billChangeBudget,
                  onPressed: _saving ? null : _pickBudget,
                ),
        ),
      ],
    );
  }

  /// The note under the platform: why today moves as it does.
  String _note(SafeToSpendEntity before, SafeToSpendEntity after) {
    final t = L10n.current;
    final name = _budget.name;
    final amount = _entry.value;
    if (_committed) {
      final money = MoneyMath.forCurrency(_currency);
      final diff = money.subtract(amount, _bill.amount);
      final today = LineCopy.safeFull(after.dailySafeToSpend, _currency);
      final was = LineCopy.safeFull(before.dailySafeToSpend, _currency);
      if (diff == 0) return t.billNoteSetAsideSame(name, today);
      if (diff > 0) {
        return t.billNoteMore(_money(amount), name, _money(diff), today, was);
      }
      return t.billNoteLess(_money(amount), name, _money(-diff), today, was);
    }
    if (!_paidToday) {
      return t.billNotePastDay(
        AppDates.weekday(_date, now: _today),
        name,
        LineCopy.safeFull(after.dailySafeToSpend, _currency),
      );
    }
    return _asExpense
        ? t.billNoteOutlinedPlain
        : _bill.budgetId == null
        ? t.billNoteOutlinedNotLinked(_bill.title)
        : t.billNoteOutlinedNotSetAside(name);
  }

  /// One line above the button at large text, so the effect is never out
  /// of sight: "₹62 more than set aside · ₹565.36 left today".
  InlineSpan? _effectLine(SafeToSpendEntity before, SafeToSpendEntity after) {
    final figure = TextSpan(
      text: AddCopy.figure(after),
      style: const TextStyle(fontWeight: FontWeight.w800),
    );
    final t = L10n.current;
    final words = AddCopy.words(after);
    if (_committed) {
      final money = MoneyMath.forCurrency(_currency);
      final diff = money.subtract(_entry.value, _bill.amount);
      if (diff == 0) {
        return TextSpan(
          children: [
            figure,
            TextSpan(text: ' ${t.billEffectUnchangedTail(words)}'),
          ],
        );
      }
      return TextSpan(
        children: [
          TextSpan(
            text: diff > 0
                ? t.billEffectMore(_money(diff.abs()))
                : t.billEffectLess(_money(diff.abs())),
          ),
          figure,
          TextSpan(text: ' $words'),
        ],
      );
    }
    final why = _asExpense
        ? t.billEffectWhyPlain(words)
        : _bill.budgetId == null
        ? t.billEffectWhyNotLinked(words, _bill.title)
        : t.billEffectWhyNotSetAside(words, _budget.name);
    return TextSpan(
      children: [
        figure,
        TextSpan(text: ' $why'),
      ],
    );
  }

  Widget _categoryChips(BuildContext context) {
    final shown = <ExpenseCategory>[
      ..._categories.where((c) => c.id == PayBillUseCase.categoryId),
      ..._frequent.where((c) => c.id != PayBillUseCase.categoryId).take(4),
    ];
    if (!shown.any((c) => c.id == _categoryId)) {
      shown.addAll(_categories.where((c) => c.id == _categoryId));
    }
    if (shown.isEmpty) return const SizedBox.shrink();
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AddCopy.categories,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
        child: Row(
          children: [
            for (final c in shown) ...[
              ChoiceChip(
                key: Key('billPayCategory_${c.id}'),
                avatar: CategoryIcon(
                  c.icon,
                  size: CategoryIcon.chip,
                  name: c.name,
                  selected: c.id == _categoryId,
                  color: AppTheme.chipInk(
                    context,
                    selected: c.id == _categoryId,
                  ),
                ),
                label: Text(c.name),
                selected: c.id == _categoryId,
                onSelected: (_) => setState(() => _categoryId = c.id),
              ),
              const SizedBox(width: 8),
            ],
            if (_categories.length > shown.length)
              ActionChip(
                key: const Key('billPayCategory_all'),
                avatar: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: AppTheme.chipInk(context, selected: false),
                ),
                label: Text(AddCopy.more),
                tooltip: AddCopy.allCategories,
                onPressed: _pickCategory,
              ),
          ],
        ),
      ),
    );
  }

  Widget _dock(
    BuildContext context,
    (SafeToSpendEntity, SafeToSpendEntity)? preview,
    bool large,
  ) {
    final theme = Theme.of(context);
    final line = context.line;
    final effect = preview == null ? null : _effectLine(preview.$1, preview.$2);
    final label = _asExpense
        ? context.l10n.billPayAddAmount(_money(_entry.value))
        : context.l10n.billPayMarkPaidAmount(_money(_entry.value));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: line.navBg,
        border: Border(top: BorderSide(color: line.hair)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (large && effect != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ExcludeSemantics(
                  child: Text.rich(
                    effect,
                    key: const Key('billPayEffectLine'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            AppFadeSwap(
              child: _padOpen
                  ? Padding(
                      key: const ValueKey('pad'),
                      padding: const EdgeInsets.only(bottom: 6),
                      child: AppAmountPad(
                        showDecimal: _entry.allowsDecimal,
                        onKey: _onKey,
                        onClear: () => setState(() {
                          _entry = _entry.clear();
                          _replaceOnType = false;
                        }),
                      ),
                    )
                  : const SizedBox(key: ValueKey('noPad'), width: 1),
            ),
            PrimaryButton(
              key: const Key('billPaySave'),
              label: label,
              isLoading: _saving && !_done,
              isDone: _done,
              doneLabel: context.l10n.commonPaid,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// The amount (spec §3.2.2's figure), a button that opens the pad, with
/// "tap to change" under it while the pad is folded.
class _AmountButton extends StatelessWidget {
  final AmountEntry entry;
  final String currency;
  final bool open;
  final VoidCallback onTap;
  final RefusedKeyController refused;

  const _AmountButton({
    required this.entry,
    required this.currency,
    required this.open,
    required this.onTap,
    required this.refused,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typography = context.appTypography;
    final color = entry.isEmpty
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurface;
    final figure = typography.addAmount.copyWith(
      color: color,
      letterSpacing: -1.56,
    );
    return Semantics(
      key: const Key('billPayAmount'),
      button: !open,
      label: open
          ? AddCopy.amount(entry.value, currency, empty: entry.isEmpty)
          : context.l10n.billPayAmountChange(
              AddCopy.amount(entry.value, currency, empty: entry.isEmpty),
            ),
      excludeSemantics: true,
      onTap: open ? null : onTap,
      child: InkWell(
        onTap: open ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        splashFactory: NoSplash.splashFactory,
        highlightColor: context.line.raised,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Column(
            children: [
              // Why a pad key did nothing shows in the line under the
              // figure; "tap to change" while the pad is folded.
              RefusedKeyNote(
                controller: refused,
                figure: SizedBox(
                  height: 64,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      // The figure reads left to right in every language,
                      // so its sign stays before the digits.
                      child: Row(
                        textDirection: TextDirection.ltr,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 8, right: 4),
                            child: Text(
                              CurrencyFormatter.symbolFor(currency),
                              style: AppTypography.figureAt(
                                typography.addAmount,
                                size: 26,
                              ).copyWith(color: color),
                            ),
                          ),
                          Text(
                            entry.isEmpty ? '0' : entry.display,
                            style: figure,
                          ),
                          if (open)
                            Padding(
                              padding: const EdgeInsets.only(left: 4, top: 9),
                              child: SizedBox(
                                width: 3,
                                height: 43,
                                child: ColoredBox(color: context.line.brand),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                idle: open
                    ? null
                    : Text(
                        context.l10n.billPayTapToChange,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's platform for a payment (spec §2.11, the Add preview): the bar
/// drawn at today's amount once it's paid, this payment outlined when it
/// comes out of today, the bracket's words ("₹565.36 left today", small
/// "was ₹568.18", or "unchanged"), tomorrow's amount and a note that says
/// why. Named "What this payment does" with the figures. Home's Coming up
/// sheet draws the same preview before "Mark paid".
class BillPayPlatform extends StatelessWidget {
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;
  final double draft;
  final String note;

  /// The note's key: the bill square for a set-aside payment; null for
  /// the dashed outline of the piece drawn on today.
  final MoneyShapeKind? noteShape;

  const BillPayPlatform({
    super.key,
    required this.before,
    required this.after,
    required this.draft,
    required this.note,
    required this.noteShape,
  });

  bool get _unchanged =>
      AddCopy.figure(before) == AddCopy.figure(after) &&
      (before.overToday > 0) == (after.overToday > 0);

  @override
  Widget build(BuildContext context) {
    final next = AddCopy.tomorrowFigure(after);
    final t = context.l10n;
    final spoken = StringBuffer(
      _unchanged
          ? t.billPreviewSpokenUnchanged(
              AddCopy.figure(after),
              AddCopy.words(after),
            )
          : t.billPreviewSpokenWas(
              AddCopy.figure(after),
              AddCopy.words(after),
              AddCopy.was(before),
            ),
    );
    if (next != null) {
      spoken.write(' ${t.billPreviewSpokenTomorrow(next.toLowerCase())}');
    }
    spoken.write(' $note');
    return Semantics(
      container: true,
      liveRegion: true,
      label: CurrencyFormatter.forSpeech(spoken.toString()),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) => _body(context, constraints.maxWidth),
      ),
    );
  }

  Widget _body(BuildContext context, double width) {
    final theme = Theme.of(context);
    final line = context.line;
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final code = after.currency;
    final spentToday = before.todayDiscretionary;
    final pieces = [
      if (spentToday > 0) (id: 'today', title: '', amount: spentToday),
    ];

    final g = LineGeometry.map(
      rowWidth: width,
      safe: after.dailySafeToSpend,
      spentInOrder: [for (final p in pieces) (p.id, p.amount)],
      draft: draft,
      daysAfterToday: 0,
      today: after.today,
    );
    final copy = LineCopy.preview(
      after,
      g,
      currencyCode: code,
      expenses: pieces,
      draft: draft,
    );

    final over = after.overToday > 0;
    final words = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      fontSize: 15,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: ink,
    );
    final figure = AppTypography.figureAt(
      type.bracketFigure,
      size: 20,
    ).copyWith(color: over ? line.over : ink, letterSpacing: -0.4);
    final small = words.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: muted,
    );
    final span = TextSpan(
      children: [
        TextSpan(text: AddCopy.figure(after), style: figure),
        TextSpan(text: ' ${AddCopy.words(after)}', style: words),
        TextSpan(text: '  ', style: small),
        TextSpan(
          text: _unchanged ? context.l10n.billUnchanged : AddCopy.was(before),
          style: small,
        ),
      ],
    );

    // The words start where the bracket starts, moved in so they end at
    // the row's end (as on Home's map and Add's preview).
    final measure = TextPainter(
      text: TextSpan(
        children: [span],
        style: DefaultTextStyle.of(context).style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(0, width - (over ? 22 : 0)));
    final wordsWidth = measure.width + (over ? 22 : 0);
    measure.dispose();
    final start = LineFrame.of(g).bracket?.x ?? g.overrun?.start ?? g.restStart;
    final indent = start
        .clamp(0.0, math.max(0.0, width - 2 - wordsWidth))
        .toDouble();

    final tomorrow = AddCopy.tomorrowFigure(after);
    final bracket = Text.rich(span);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LineRow.preview(geometry: g, copy: copy),
        Padding(
          padding: EdgeInsetsDirectional.only(start: indent),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: over
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsetsDirectional.only(top: 4, end: 6),
                        child: MoneyShape(kind: MoneyShapeKind.over),
                      ),
                      Flexible(child: bracket),
                    ],
                  )
                : bracket,
          ),
        ),
        if (tomorrow != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  AddCopy.tomorrow,
                  style: words.copyWith(fontWeight: FontWeight.w400),
                ),
                const SizedBox(width: 12),
                Text(
                  tomorrow,
                  style: AppTypography.figureAt(
                    type.bracketFigure,
                    size: 17,
                  ).copyWith(color: ink, letterSpacing: 0),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: noteShape == null
                    ? _DashedKey(color: line.spent)
                    : MoneyShape(kind: noteShape!, size: 14),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppFadeSwap(
                  child: Text(
                    note,
                    key: ValueKey(note),
                    style: small.copyWith(
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The note's key for a payment drawn on today: an 18 × 10 dashed
/// outline, radius 3, like the piece itself.
class _DashedKey extends StatelessWidget {
  final Color color;

  const _DashedKey({required this.color});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(18, 10), painter: _DashedKeyPainter(color));
}

class _DashedKeyPainter extends CustomPainter {
  final Color color;

  _DashedKeyPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3),
    );
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 3), paint);
        d += 5;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedKeyPainter old) => old.color != color;
}

/// "Pay from": the budgets that can take the payment, each saying what
/// paying from it means.
class _BudgetChoiceSheet extends StatelessWidget {
  final BillEntity bill;
  final List<BudgetEntity> budgets;
  final String selectedId;
  final bool asExpense;

  const _BudgetChoiceSheet({
    required this.bill,
    required this.budgets,
    required this.selectedId,
    required this.asExpense,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(title: context.l10n.billPayFrom),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            children: [
              for (final b in budgets)
                Semantics(
                  inMutuallyExclusiveGroup: true,
                  selected: b.id == selectedId,
                  child: ListTile(
                    key: Key('billPayFrom_${b.id}'),
                    minVerticalPadding: 12,
                    leading: MoneyShape(
                      kind:
                          !asExpense && PayBillUseCase.settlesSetAside(bill, b)
                          ? MoneyShapeKind.bill
                          : MoneyShapeKind.branch,
                    ),
                    title: Text(
                      b.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      !asExpense && PayBillUseCase.settlesSetAside(bill, b)
                          ? context.l10n.billPayFromSetAside
                          : context.l10n.billPayFromNotSetAside(b.name),
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    trailing: b.id == selectedId
                        ? Icon(
                            Icons.check_rounded,
                            color: theme.colorScheme.onSurface,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(b.id),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Every category, for the chips' More.
class _CategorySheet extends StatelessWidget {
  final List<ExpenseCategory> categories;
  final String selectedId;

  const _CategorySheet({required this.categories, required this.selectedId});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(title: AddCopy.allCategories),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    avatar: CategoryIcon(
                      c.icon,
                      size: CategoryIcon.chip,
                      name: c.name,
                      selected: c.id == selectedId,
                      color: AppTheme.chipInk(
                        context,
                        selected: c.id == selectedId,
                      ),
                    ),
                    label: Text(c.name),
                    selected: c.id == selectedId,
                    onSelected: (_) => Navigator.of(context).pop(c.id),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
