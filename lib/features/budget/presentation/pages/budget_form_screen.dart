import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_copy.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_color_swatch.dart';
import '../../../../core/widgets/app_disclosure.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_form_action_bar.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/focus_after_transition.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../bills/domain/repository/bill_repository.dart';
import '../../../loans/domain/services/loan_ledger.dart';
import '../../../loans/domain/usecases/carry_loans_usecase.dart';
import '../../../loans/presentation/loan_access.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../bills/domain/entities/bill_failure.dart';
import '../../../bills/domain/usecases/get_bills_usecase.dart';
import '../../../dashboard/presentation/line/home_ending.dart';
import '../../../dashboard/presentation/line/new_period_handover.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../../../expenses/domain/usecases/get_expenses_usecase.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/services/budget_names.dart';
import '../../domain/usecases/manage_budget_usecase.dart';
import '../budget_form/budget_draft_preview.dart';
import '../budget_form/budget_form_copy.dart';
import '../budget_form/budget_form_parts.dart';
import '../budget_form/budget_form_preview.dart';
import '../start_next_period.dart';
import '../widgets/budget_visuals.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/not_running_copy.dart';

/// Create or edit a budget (the spec: one short form, a live line).
///
/// The bill and expense forms' grammar: name, the total amount with its
/// currency ("Work it out from a daily amount" under it), the dates, then
/// what the budget gives, drawn with Plan → Budget's track and worked out
/// by the engine on the draft as it is typed ([BudgetFormPreview]), then
/// kept aside and savings goal side by side, and "Look and notes" folded.
/// Each notice sits under the field it is about. The save action is pinned
/// to the bottom, above the keyboard, with a line saying whether a new
/// budget will be the active one. Leaving with unsaved input asks first.
///
/// A new budget becomes the active one when it runs today, or when the
/// active budget doesn't; otherwise the confirmation offers "Make active".
///
/// Kept aside and the savings goal are each 0 to the budget amount;
/// together they may reach it (a warning, not an error, since nothing is
/// then free to spend). An empty field means "not set".
class BudgetFormScreen extends StatefulWidget {
  /// When [budgetId] is provided, this screen edits that budget; otherwise it
  /// creates a new one.
  final String? budgetId;

  /// Creates the period after this budget's ("Start new budget period"): its
  /// amount, currency, set-asides and look, with the next dates.
  final String? nextAfterId;

  const BudgetFormScreen({super.key, this.budgetId, this.nextAfterId});

  /// "Today", for which budget a new one makes active; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  late final ManageBudgetUseCase _manageBudget = getIt<ManageBudgetUseCase>();
  final _formKey = GlobalKey<FormState>();
  final _dateKey = GlobalKey();

  /// The amount and currency row, where a currency that can't be saved
  /// says why.
  final _amountRowKey = GlobalKey();

  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final _reserveController = TextEditingController();
  final _savingsController = TextEditingController();

  BudgetEntity? _budget;
  late DateTime _startDate;
  late DateTime _endDate;

  /// "Work it out from a daily amount": the amount field is the amount a
  /// day and the budget amount follows (× days + set-asides). Every budget
  /// opens on the total, the amount people know (a salary, a monthly
  /// limit).
  bool _byDay = false;
  String _currency = 'INR';
  String? _color;
  String? _icon;
  bool _saving = false;
  bool _loading = false;
  bool _notFound = false;

  /// The budget couldn't be read (as opposed to no longer existing).
  bool _loadFailed = false;
  String? _dateError;

  /// Unpaid bills linked to the budget being edited, for the currency
  /// warning.
  List<BillEntity> get _linkedBills {
    final id = _budget?.id;
    final bills = _bills;
    if (id == null || bills == null) return const [];
    return [
      for (final b in bills)
        if (b.budgetId == id && !b.isPaid) b,
    ];
  }

  /// Every bill, for the preview; null until read, or when they can't be.
  List<BillEntity>? _bills;

  /// Every budget, for whether a bill is set aside elsewhere.
  List<BudgetEntity> _allBudgets = const [];

  /// The expenses of the budget being edited, whatever their date; null
  /// until read, or when they cannot be read.
  List<ExpenseEntity>? _expenses;

  /// Whether the preview's reads have finished (bills, budgets, expenses).
  bool _sourcesRead = false;

  /// The budget a next period is copied from.
  BudgetEntity? _source;

  /// A next period whose own dates had passed: those dates, and the ones
  /// the form opened on instead (from today, the same length).
  ({DateTime start, DateTime end})? _passed;
  ({DateTime start, DateTime end})? _restarted;

  /// The active budget, read before saving a new one (null: none); only
  /// said once [_activeRead].
  BudgetEntity? _active;
  bool _activeRead = false;

  /// The amount and set-asides the preview shows: the fields as they were
  /// 150 ms after the last key, so the line moves once typing pauses.
  ({String amount, String reserve, String savings})? _shown;
  Timer? _settle;

  /// The draft's figures for [_previewKey], kept until a field changes.
  String? _previewKey;
  BudgetDraftResult? _preview;
  SafeToSpendEntity? _before;

  /// How many expenses the budget being edited holds, whatever their date;
  /// null until read, or when it cannot be read. Expenses carry no currency
  /// of their own, so a currency change relabels every one of them.
  int? get _expenseCount => _expenses?.length;

  /// Whether the budget being edited is the active one (Home's budget).
  bool _isActiveBudget = false;

  /// How many purchases on Pay later tabs the budget being edited holds;
  /// null until read, or when it cannot be read (saving still checks).
  int? _tabPurchaseCount;

  /// Loan movements in the edited budget, and loans it keeps money aside
  /// for: they keep its currency too. Null until known.
  int? _loanCount;
  List<LoanLedger>? _loans = const [];

  final FocusNode _nameFocus = FocusNode();

  /// The form as opened (or as loaded), to tell whether leaving loses
  /// anything; null while a budget is still loading.
  String? _baseline;
  bool _lastDirty = false;
  bool _justSaved = false;

  bool get _isEditing => _budget != null;

  @override
  void initState() {
    super.initState();
    _startDate = BudgetFormScreen.clock().dateOnly;
    _endDate = _startDate.addDays(30);
    _currency = getIt<CurrencyProvider>().currencyCode;
    for (final controller in [
      _nameController,
      _amountController,
      _notesController,
      _reserveController,
      _savingsController,
    ]) {
      controller.addListener(_onTextChanged);
    }
    for (final controller in [
      _amountController,
      _reserveController,
      _savingsController,
    ]) {
      controller.addListener(_onFigureTyped);
    }
    if (widget.budgetId != null) {
      _loadBudget();
    } else {
      _loadSources(null);
      _loadActive();
      if (widget.nextAfterId != null) {
        _prefillNextPeriod(widget.nextAfterId!);
      } else {
        _baseline = _signature();
        // Keyboard after the page has settled, not during the transition.
        requestFocusAfterTransition(context, _nameFocus);
      }
    }
  }

  void _onTextChanged() {
    final dirty = _isDirty;
    if (dirty != _lastDirty && mounted) setState(() => _lastDirty = dirty);
  }

  /// The fields the preview follows, as they are now.
  ({String amount, String reserve, String savings}) get _typed => (
    amount: _amountController.text.trim(),
    reserve: _reserveController.text.trim(),
    savings: _savingsController.text.trim(),
  );

  /// The line answers 150 ms after the last key, not on every one.
  void _onFigureTyped() {
    if (_shown == _typed) return;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _shown = _typed);
    });
  }

  /// The preview follows the fields at once (a picked date or currency).
  void _showNow() {
    _settle?.cancel();
    _shown = _typed;
  }

  String _signature() => [
    _nameController.text.trim(),
    _amountController.text.trim(),
    _currency,
    _startDate.toIso8601String(),
    _endDate.toIso8601String(),
    _color,
    _icon,
    _notesController.text.trim(),
    _reserveController.text.trim(),
    _savingsController.text.trim(),
  ].join('|');

  /// Whether leaving now would lose something the person entered.
  bool get _isDirty {
    if (_justSaved) return false;
    final baseline = _baseline;
    return baseline != null && _signature() != baseline;
  }

  Future<void> _requestClose() async {
    if (!_isDirty) return context.pop();
    FocusManager.instance.primaryFocus?.unfocus();
    final discard = await ConfirmationDialog.show(
      context: context,
      title: _isEditing
          ? context.l10n.budgetFormDiscardChanges
          : context.l10n.budgetFormDiscardNew,
      message: _isEditing
          ? context.l10n.budgetFormChangesNotSaved
          : context.l10n.budgetFormEntryNotSaved,
      confirmLabel: context.l10n.commonDiscard,
      cancelLabel: context.l10n.commonKeepEditing,
      isDestructive: true,
    );
    if (discard && mounted) context.pop();
  }

  /// The form's fields from [budget].
  void _fill(BudgetEntity budget) {
    _nameController.text = budget.name;
    _amountController.text = _formatAmount(budget.monthlyAmount);
    _notesController.text = budget.notes ?? '';
    _reserveController.text = budget.reservedAmount == null
        ? ''
        : _formatAmount(budget.reservedAmount!);
    _savingsController.text = budget.savingsTarget == null
        ? ''
        : _formatAmount(budget.savingsTarget!);
    _startDate = budget.startDate;
    _endDate = budget.endDate;
    _currency = budget.currency;
    _color = BudgetVisuals.canonical(budget.color);
    _icon = budget.icon;
  }

  /// Best effort: when the budget can't be read, the form starts blank.
  Future<void> _prefillNextPeriod(String sourceId) async {
    setState(() => _loading = true);
    try {
      final source = await _manageBudget.getById(sourceId);
      if (!mounted) return;
      if (source != null) {
        // Never past dates: a next period already over starts today.
        final next = StartNextPeriod.datesFor(source, BudgetFormScreen.clock());
        _source = source;
        _fill(source);
        _startDate = next.start;
        _endDate = next.end;
        _passed = next.passed;
        if (next.passed != null) {
          _restarted = (start: next.start, end: next.end);
        }
        // November's next period is December, never a second November.
        _nameController.text = BudgetNames.next(source, next.start, next.end);
      }
    } catch (e) {
      debugPrint('[error] Loading budget $sourceId for its next period: $e');
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _baseline = _signature();
      _showNow();
    });
  }

  Future<void> _loadBudget() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final budget = await _manageBudget.getById(widget.budgetId!);
      if (!mounted) return;
      if (budget == null) {
        setState(() {
          _loading = false;
          _notFound = true;
        });
        return;
      }
      setState(() {
        _fill(budget);
        _budget = budget;
        _loading = false;
        _baseline = _signature();
        _showNow();
      });
      _loadSources(budget.id);
      _loadTabPurchaseCount(budget.id);
      _loadIsActive(budget.id);
    } catch (e) {
      debugPrint('[error] Loading budget ${widget.budgetId}: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  /// What the preview reads once: every bill and budget, and the edited
  /// budget's expenses. Best effort: without bills the engine says they
  /// are unavailable and the currency warning is not shown; without the
  /// expenses an edit's figures aren't shown (they would leave out its
  /// spending) and the currency warning is worded without a count.
  Future<void> _loadSources(String? budgetId) async {
    List<BillEntity>? bills;
    var budgets = const <BudgetEntity>[];
    List<ExpenseEntity>? expenses;
    try {
      if (getIt.isRegistered<GetBillsUseCase>()) {
        final result = await getIt<GetBillsUseCase>()();
        if (result case BillSuccess(:final data)) bills = data;
      }
    } catch (e) {
      debugPrint('[error] Reading bills for the budget form: $e');
    }
    try {
      budgets = await _manageBudget.getAll();
    } catch (e) {
      debugPrint('[error] Reading budgets for the budget form: $e');
    }
    if (budgetId != null) {
      try {
        if (getIt.isRegistered<GetExpensesUseCase>()) {
          final result = await getIt<GetExpensesUseCase>()(budgetId: budgetId);
          if (result case ExpenseSuccess(:final data)) expenses = data;
        }
      } catch (e) {
        debugPrint('[error] Reading a budget\'s expenses: $e');
      }
    }
    final loans = await LoanAccess.read();
    if (!mounted) return;
    setState(() {
      _loans = loans;
      _bills = bills;
      _allBudgets = budgets;
      _expenses = expenses;
      _sourcesRead = true;
      _previewKey = null;
    });
  }

  /// Which budget is active, so the form can say before saving whether a
  /// new one takes its place. Best effort: unknown, nothing is said.
  Future<void> _loadActive() async {
    try {
      final id = await _manageBudget.activeBudgetId();
      final active = id == null ? null : await _manageBudget.getById(id);
      if (!mounted) return;
      setState(() {
        _active = active;
        _activeRead = true;
      });
    } catch (e) {
      debugPrint('[error] Reading the active budget: $e');
    }
  }

  /// Best effort: unknown, the "won't run today" warning is not shown.
  Future<void> _loadIsActive(String budgetId) async {
    try {
      final activeId = await _manageBudget.activeBudgetId();
      if (!mounted) return;
      setState(() => _isActiveBudget = activeId == budgetId);
    } catch (e) {
      debugPrint('[error] Reading the active budget: $e');
    }
  }

  /// Best effort: without a count the reason shows when saving is refused.
  Future<void> _loadTabPurchaseCount(String budgetId) async {
    try {
      final count = await _manageBudget.tabPurchasesIn(budgetId);
      if (!mounted) return;
      setState(() => _tabPurchaseCount = count);
      final held = await _manageBudget.loansIn(budgetId);
      if (!mounted) return;
      setState(() => _loanCount = held.movements + held.setAside);
    } catch (e) {
      debugPrint('[error] Counting a budget\'s Pay later purchases: $e');
    }
  }

  /// Why the new currency can't be saved: the budget holds purchases on
  /// Pay later tabs in its current currency. Null when it can.
  String? get _tabCurrencyBlock {
    final budget = _budget;
    final count = _tabPurchaseCount ?? 0;
    final loans = _loanCount ?? 0;
    if (budget == null || _currency == budget.currency || count + loans <= 0) {
      return null;
    }
    return BudgetCurrencyLockedException(
      tabPurchases: count,
      loanMovements: loans,
      currency: budget.currency,
    ).message;
  }

  /// Whether the edit changes the currency of a budget that may hold
  /// expenses (none known to be absent).
  bool get _relabelsExpenses {
    final budget = _budget;
    if (budget == null || _currency == budget.currency) return false;
    return (_expenseCount ?? 1) > 0;
  }

  /// "Your 12 expenses keep their amounts and will be shown in OMR". The
  /// same numbers in another currency: nothing is converted.
  String get _relabelSentence {
    final count = _expenseCount;
    return count == null
        ? L10n.current.budgetFormRelabelAll(_currency)
        : L10n.current.budgetFormRelabel(count, _currency);
  }

  /// Asked before saving a currency change that relabels expenses. Never
  /// silent: the user confirms that, say, ₹500 will read as 500 in the new
  /// currency, or keeps the old one.
  Future<bool> _confirmCurrencyChange() async {
    if (!_relabelsExpenses) return true;
    final from = _budget!.currency;
    final example = CurrencyFormatter.format(500, code: from);
    final after = CurrencyFormatter.format(500, code: _currency);
    return ConfirmationDialog.show(
      context: context,
      title: context.l10n.budgetFormChangeCurrencyTitle(_currency),
      message: context.l10n.budgetFormChangeCurrencyMessage(
        _relabelSentence,
        example,
        after,
        from,
        _currency,
      ),
      confirmLabel: context.l10n.budgetFormChangeCurrency,
      cancelLabel: context.l10n.budgetFormKeepCurrency(from),
    );
  }

  /// The budget amount the form saves: typed, or by day the daily amount
  /// over the days plus what is set aside.
  double get _budgetAmountValue => _amountFrom(_typed);

  /// The budget amount [fields] give (see [_budgetAmountValue]).
  double _amountFrom(({String amount, String reserve, String savings}) f) {
    final typed = double.tryParse(f.amount) ?? 0;
    if (!_byDay) return typed;
    if (!MoneyMath.isWithinLimit(typed)) return typed;
    final money = MoneyMath.forCurrency(_currency);
    final kept = _parseOptional(f.reserve) ?? 0;
    final savings = _parseOptional(f.savings) ?? 0;
    if (!MoneyMath.isWithinLimit(kept) || !MoneyMath.isWithinLimit(savings)) {
      return typed;
    }
    final units =
        money.toUnits(typed) * _dayCount +
        money.toUnits(kept) +
        money.toUnits(savings);
    return money.toAmount(units);
  }

  /// Switches by day ↔ by total, carrying the figure over.
  void _setByDay(bool byDay) {
    if (byDay == _byDay) return;
    final typed = double.tryParse(_amountController.text.trim());
    String? text;
    if (typed != null && typed > 0) {
      if (byDay) {
        final money = MoneyMath.forCurrency(_currency);
        final setAside =
            money.toUnits(_parseOptional(_reserveController.text) ?? 0) +
            money.toUnits(_parseOptional(_savingsController.text) ?? 0);
        final free = money.toUnits(typed) - setAside;
        text = free <= 0
            ? ''
            : MoneyInput.forInput(
                CurrencyFormatter.floorForDisplay(
                  money.toAmount(free) / _dayCount,
                  code: _currency,
                ).amount,
              );
      } else {
        text = MoneyInput.forInput(_budgetAmountValue);
      }
    }
    setState(() {
      _byDay = byDay;
      if (text != null) _amountController.text = text;
      _showNow();
    });
  }

  /// By day: the sum written out, ending at the budget amount it saves.
  Widget? _byDaySum(BuildContext context) {
    final daily = double.tryParse(_amountController.text.trim()) ?? 0;
    if (!_byDay || daily <= 0 || !MoneyMath.isWithinLimit(daily)) return null;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final kept = _parseOptional(_reserveController.text) ?? 0;
    final savings = _parseOptional(_savingsController.text) ?? 0;
    String m(double v) => AppMoney.format(v, currency: _currency);
    final sum = [
      context.l10n.budgetFormSumDaily(_dayCount, m(daily)),
      if (kept > 0) context.l10n.budgetFormSumKept(m(kept)),
      if (savings > 0) context.l10n.budgetFormSumSavings(m(savings)),
    ].join(' + ');
    return Padding(
      key: const ValueKey('budgetByDaySum'),
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sum,
            semanticsLabel: CurrencyFormatter.speechLabel(sum),
            style: LineType.meta.copyWith(color: muted),
          ),
          const SizedBox(height: 2),
          AppMoney(
            amount: _budgetAmountValue,
            currency: _currency,
            role: MoneyRole.display,
          ),
          Text(
            BudgetFormCopy.savedAsTotal,
            style: LineType.meta.copyWith(color: muted),
          ),
        ],
      ),
    );
  }

  static double? _parseOptional(String text) =>
      text.trim().isEmpty ? null : double.tryParse(text.trim());

  String? _validateSetAside(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final amount = double.tryParse(text);
    if (amount == null) return ValidationCopy.amountInvalid;
    return ManageBudgetUseCase.validateSetAside(amount, _budgetAmountValue) ??
        MoneyInput.decimalsError(text, _currency);
  }

  /// How many of the budget's expenses, and payments for money lent or
  /// borrowed, the edited dates leave out: they stay
  /// in the budget but stop counting toward Spent, Remaining and Today's
  /// Safe Spending. Null when none (or not known).
  String? get _excludedWarning {
    final expenses = _expenses;
    if (!_isEditing || expenses == null) return null;
    final start = _startDate.dateOnly;
    final end = _endDate.dateOnly;
    int outside(Iterable<DateTime> dates) => dates.where((d) {
      final day = d.dateOnly;
      return day.isBefore(start) || day.isAfter(end);
    }).length;
    final count = outside([for (final e in expenses) e.date]);
    final loans = outside([
      for (final l in _loans ?? const <LoanLedger>[])
        if (!l.loan.isCancelled)
          for (final e in l.entries)
            if (e.budgetId == _budget?.id) e.date,
    ]);
    if (count == 0 && loans == 0) return null;
    return [
      if (count > 0) L10n.current.budgetFormOutsideDates(count),
      if (loans > 0) L10n.current.budgetFormOutsideLoans(loans),
    ].join('. ');
  }

  /// Whether the edit stops the active budget running today.
  bool get _stopsRunningToday {
    final budget = _budget;
    if (budget == null || budget.isArchived || !_isActiveBudget) return false;
    final today = BudgetFormScreen.clock();
    final edited = budget.copyWith(startDate: _startDate, endDate: _endDate);
    return budget.isActiveOn(today) && !edited.isActiveOn(today);
  }

  /// Inline warning when the kept-aside amount and savings goal together
  /// take the whole budget. Not a blocker.
  String? get _setAsideWarning {
    final budgetAmount = _budgetAmountValue;
    if (budgetAmount <= 0) return null;
    final reserve = _parseOptional(_reserveController.text) ?? 0;
    final savings = _parseOptional(_savingsController.text) ?? 0;
    // Each field reports its own range error.
    if (ManageBudgetUseCase.validateSetAside(reserve, budgetAmount) != null ||
        ManageBudgetUseCase.validateSetAside(savings, budgetAmount) != null) {
      return null;
    }
    if (!ManageBudgetUseCase.setAsideTakesAll(
      budgetAmount: budgetAmount,
      reserve: reserve,
      savings: savings,
      currency: _currency,
    )) {
      return null;
    }
    final sum = MoneyMath.forCurrency(
      _currency,
    ).toAmount(MoneyMath.forCurrency(_currency).sumUnits([reserve, savings]));
    final total = CurrencyFormatter.format(sum, code: _currency);
    final of = CurrencyFormatter.format(budgetAmount, code: _currency);
    return L10n.current.budgetFormSetAsideAll(total, of);
  }

  /// Warning when the currency changes while bills in the old currency are
  /// linked: they are left out until updated.
  String? get _currencyWarning {
    final budget = _budget;
    if (budget == null || _currency == budget.currency) return null;
    final affected = _linkedBills.where((b) => b.currency != _currency);
    if (affected.isEmpty) return null;
    final count = affected.length;
    final codes = NotRunningCopy.andList(
      affected.map((b) => b.currency).toSet().toList(),
    );
    return L10n.current.budgetFormBillsOtherCurrency(count, codes);
  }

  /// Every saved decimal, so an OMR amount keeps its fils when edited.
  String _formatAmount(double amount) => MoneyInput.forInput(amount);

  @override
  void dispose() {
    _settle?.cancel();
    _nameFocus.dispose();
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _reserveController.dispose();
    _savingsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _startDate : _endDate;
    // A period ends at least a day after it starts (saving refuses less).
    // An older budget that ends on its start day keeps that date in range.
    final earliestEnd = _startDate.addDays(1);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: isStart
          ? DateTime(2000)
          : (current.isBefore(earliestEnd) ? current : earliestEnd),
      lastDate: DateTime(2100),
      helpText: isStart
          ? context.l10n.budgetFormStartDateHelp
          : context.l10n.budgetFormEndDateHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateError = null;
      _showNow();
      if (isStart) {
        final length = calendarDaysBetween(_startDate, _endDate);
        _startDate = picked;
        // Keep the same number of days when the start moves.
        _endDate = picked.addDays(length);
      } else {
        _endDate = picked;
      }
    });
  }

  int get _dayCount => calendarDaysBetween(_startDate, _endDate) + 1;

  List<CurrencyEntity> get _currencies {
    final byCode = <String, CurrencyEntity>{};
    for (final currency in availableCurrencies) {
      byCode.putIfAbsent(currency.code, () => currency);
    }
    return byCode.values.toList();
  }

  String? get _selectedCurrencyCode =>
      _currencies.where((c) => c.code == _currency).length == 1
      ? _currency
      : null;

  void _scrollTo(BuildContext? target) {
    if (target == null || !target.mounted) return;
    Scrollable.ensureVisible(
      target,
      duration: AppMotion.respectReducedMotion(target, AppMotion.medium),
      curve: AppMotion.standardCurve,
      alignment: 0.1,
    );
  }

  /// The invalid field highest on the screen, so Save brings it into view.
  static BuildContext? _topmost(Set<FormFieldState<Object?>> fields) {
    BuildContext? first;
    double? top;
    for (final field in fields) {
      final box = field.context.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (top == null || y < top) {
        top = y;
        first = field.context;
      }
    }
    return first;
  }

  /// Why saving didn't happen, wherever the form is scrolled to.
  void _showSaveError(String message) {
    AppSnack.show(context, message);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _dateError = null);
    final invalid = _formKey.currentState!.validateGranularly();
    final fieldsOk = invalid.isEmpty;

    final amount = _budgetAmountValue;
    final error = _manageBudget.validate(
      _nameController.text,
      amount,
      _startDate,
      _endDate,
      reservedAmount: _parseOptional(_reserveController.text),
      savingsTarget: _parseOptional(_savingsController.text),
    );
    if (!fieldsOk) return _scrollTo(_topmost(invalid));
    if (error != null) {
      // Name/amount are already handled by field validators, so a remaining
      // error concerns the dates.
      setState(() => _dateError = error);
      return _scrollTo(_dateKey.currentContext);
    }

    if (_tabCurrencyBlock != null) {
      _scrollTo(_amountRowKey.currentContext);
      return _showSaveError(
        context.l10n.budgetFormKeepCurrencyToSave(_budget!.currency),
      );
    }
    if (_isEditing && !await _confirmCurrencyChange()) return;
    if (!mounted) return;

    setState(() => _saving = true);
    final notes = _notesController.text.trim().isEmpty
        ? null
        : _notesController.text.trim();
    final reserve = _parseOptional(_reserveController.text);
    final savings = _parseOptional(_savingsController.text);

    try {
      Object result = true;
      var activated = false;
      BudgetEntity? handover;
      if (_isEditing) {
        // Built in full rather than with copyWith, whose nulls mean
        // "unchanged": a cleared colour, icon or note must save as cleared.
        final stored = _budget!;
        final updated = BudgetEntity(
          id: stored.id,
          name: _nameController.text.trim(),
          monthlyAmount: amount,
          remainingAmount: stored.remainingAmount,
          currency: _currency,
          startDate: _startDate,
          endDate: _endDate,
          isArchived: stored.isArchived,
          color: _color,
          icon: _icon,
          notes: notes,
          createdAt: stored.createdAt,
          updatedAt: DateTime.now(),
          reservedAmount: reserve,
          savingsTarget: savings,
        );
        await _manageBudget.update(updated);
      } else {
        // Read before creating, so the new budget can't stand in for a
        // missing active one.
        final today = BudgetFormScreen.clock();
        final activeId = await _manageBudget.activeBudgetId();
        final active = activeId == null
            ? null
            : await _manageBudget.getById(activeId);
        final activeRunning =
            active != null && !active.isArchived && active.isActiveOn(today);
        final now = DateTime.now();
        final created = await _create(
          BudgetEntity(
            id: 'budget_${now.microsecondsSinceEpoch}',
            name: _nameController.text.trim(),
            monthlyAmount: amount,
            remainingAmount: amount,
            currency: _currency,
            startDate: _startDate,
            endDate: _endDate,
            color: _color,
            icon: _icon,
            notes: notes,
            reservedAmount: reserve,
            savingsTarget: savings,
            createdAt: now,
            updatedAt: now,
          ),
        );
        // Planning ahead or backfilling keeps today's budget on Home.
        activated = created.isActiveOn(today) || !activeRunning;
        if (activated) await _manageBudget.setActive(created.id);
        result = created.id;
        // Opened from Home's ending and starting today: Home hands the
        // ended period over to it, and lands the confirmation and the
        // notice as its platform settles (the spec's "one line, handed
        // over").
        final ended = _source;
        if (activated &&
            created.isActiveOn(today) &&
            ended != null &&
            StartNextPeriod.returnsHome(widget.nextAfterId)) {
          handover = ended;
          EndingStore.fold(ended.id, today);
        }
      }
      RefreshBuses.budgets.notifyChanged();
      if (!mounted) return;
      setState(() => _justSaved = true);
      final messenger = ScaffoldMessenger.of(context);
      if (handover != null) {
        final id = result as String;
        StartNextPeriod.handedOver(id);
        NewPeriodHandover.request(
          budgetId: id,
          endedName: handover.name,
          endedStart: handover.startDate,
          endedEnd: handover.endDate,
          start: _startDate,
          today: BudgetFormScreen.clock(),
          onConfirm: AppHaptics.confirm,
          onNotice: () => AppSnack.present(
            messenger,
            AppSnack.bar(L10n.current.budgetFormCreatedActive),
          ),
        );
        context.pop(result);
        return;
      }
      AppHaptics.confirm();
      AppSnack.present(
        messenger,
        _isEditing
            ? AppSnack.bar(context.l10n.budgetFormUpdated)
            : activated
            ? AppSnack.bar(context.l10n.budgetFormCreatedActive)
            : _makeActiveSnackBar(
                messenger,
                id: result as String,
                name: _nameController.text.trim(),
              ),
      );
      context.pop(result);
    } on BudgetCurrencyLockedException catch (e) {
      // The count wasn't known on screen; the use case refused.
      debugPrint('[error] Saving budget: $e');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _tabPurchaseCount = e.tabPurchases;
        _loanCount = e.loanMovements;
      });
      _scrollTo(_amountRowKey.currentContext);
      _showSaveError(context.l10n.budgetFormKeepCurrencyToSave(e.currency));
    } catch (e) {
      debugPrint('[error] Saving budget: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _showSaveError(
        _isEditing
            ? context.l10n.budgetFormSaveFailed
            : context.l10n.budgetFormCreateFailed,
      );
    }
  }

  /// Creates [budget], with the borrowed money it keeps aside from now
  /// ([LoanAccess.carry]) in the same transaction.
  Future<BudgetEntity> _create(BudgetEntity budget) async {
    var carried = CarriedLoans.none;
    Future<BudgetEntity> write() async {
      final created = await _manageBudget.create(budget);
      carried = await LoanAccess.carry(
        created,
        after: _source,
        today: BudgetFormScreen.clock(),
      );
      return created;
    }

    final created = getIt.isRegistered<BillRepository>()
        ? await getIt<BillRepository>().transaction(write)
        : await write();
    if (!carried.isEmpty) RefreshBuses.loans.notifyChanged();
    return created;
  }

  /// "Budget created", with "Make active" for a budget that didn't become
  /// the active one. Outlives the form, so it holds what it needs.
  SnackBar _makeActiveSnackBar(
    ScaffoldMessengerState messenger, {
    required String id,
    required String name,
  }) {
    final manageBudget = _manageBudget;
    return AppSnack.bar(
      L10n.current.budgetFormCreated,
      actionLabel: AppTerms.makeActive,
      onAction: () async {
        String message;
        try {
          await manageBudget.setActive(id);
          RefreshBuses.budgets.notifyChanged();
          AppHaptics.confirm();
          message = L10n.current.budgetNowActive(name);
        } catch (e) {
          debugPrint('[error] Making a new budget active: $e');
          message = L10n.current.budgetFormActivateFailed(name);
        }
        AppSnack.showOn(messenger, message);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final title = _isEditing
        ? BudgetFormCopy.editTitle
        : widget.nextAfterId != null
        ? BudgetFormCopy.nextTitle
        : BudgetFormCopy.newTitle;

    if (_loadFailed) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorState(
          title: context.l10n.budgetFormOpenFailed,
          message: context.l10n.budgetStillOnDevice,
          onRetry: _loadBudget,
        ),
      );
    }

    if (_notFound) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyState(
          icon: Icons.search_off_rounded,
          title: context.l10n.budgetNotFound,
          message: context.l10n.budgetNotFoundMessage,
          actionLabel: context.l10n.budgetBackToBudgets,
          actionIcon: Icons.arrow_back_rounded,
          onAction: () =>
              context.canPop() ? context.pop() : context.go('/app/budgets'),
        ),
      );
    }

    final large = AppSizes.isLargeText(context);
    final activeNote = _activeNote;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          tooltip: context.l10n.commonClose,
          icon: const Icon(Icons.close_rounded),
          onPressed: _requestClose,
        ),
      ),
      body: _loading
          ? const FormSkeleton(rows: 5)
          : AbsorbPointer(
              absorbing: _saving,
              child: Form(
                key: _formKey,
                child: AppPageBody(
                  builder: (context, padding) => ListView(
                    padding: padding,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      if (_source case final source?)
                        BudgetFormLead(
                          key: const Key('budgetCopiedFrom'),
                          icon: Icons.restore_rounded,
                          text: BudgetFormCopy.copiedFrom(
                            source.name,
                            fromToday: _passed != null,
                          ),
                        ),
                      _nameField(),
                      const SizedBox(height: AppSpacing.md),
                      _amountRow(),
                      ..._currencyNotices(),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: LineTextLink(
                          key: const Key('budgetByDayLink'),
                          label: _byDay
                              ? BudgetFormCopy.byTotal
                              : BudgetFormCopy.byDay,
                          onTap: () => _setByDay(!_byDay),
                        ),
                      ),
                      AppFadeSwap(
                        alignment: AlignmentDirectional.topStart,
                        child:
                            _byDaySum(context) ??
                            const SizedBox(width: double.infinity),
                      ),
                      // An edit shows its change to today first; a new
                      // budget what its dates give, after them.
                      if (_isEditing) ...[
                        const SizedBox(height: 12),
                        _previewCard(),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      KeyedSubtree(
                        key: _dateKey,
                        child: BudgetDatesField(
                          start: _startDate,
                          end: _endDate,
                          today: BudgetFormScreen.clock(),
                          hint:
                              _restartedHint ??
                              (_dayCount > 1
                                  ? BudgetFormCopy.days(
                                      _dayCount,
                                      like: _sameLengthAs,
                                    )
                                  : ValidationCopy.endBeforeStart),
                          errorText: _dateError,
                          onPickStart: () => _pickDate(isStart: true),
                          onPickEnd: () => _pickDate(isStart: false),
                        ),
                      ),
                      ..._dateNotices(),
                      if (!_isEditing) ...[
                        const SizedBox(height: 20),
                        _previewCard(),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      _setAside(context),
                      const SizedBox(height: AppSpacing.md),
                      _look(context),
                      if (large && activeNote != null)
                        BudgetHint(
                          activeNote,
                          key: const Key('budgetActiveNote'),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
      bottomNavigationBar: _loading
          ? null
          : AppFormActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!large && activeNote != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        activeNote,
                        key: const Key('budgetActiveNote'),
                        style: LineType.meta.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  PrimaryButton(
                    onPressed: _saving ? null : _save,
                    isLoading: _saving,
                    icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
                    label: widget.nextAfterId != null && !_isEditing
                        ? (_nameController.text.trim().isEmpty
                              ? context.l10n.budgetFormStartBudget
                              : context.l10n.budgetFormStartNamed(
                                  _nameController.text.trim(),
                                ))
                        : _isEditing
                        ? BudgetFormCopy.save
                        : BudgetFormCopy.create,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _nameField() => TextFormField(
    key: const Key('budgetNameField'),
    controller: _nameController,
    focusNode: _nameFocus,
    textInputAction: TextInputAction.next,
    textCapitalization: TextCapitalization.words,
    decoration: InputDecoration(
      labelText: BudgetFormCopy.name,
      hintText: BudgetFormCopy.nameHint,
    ),
    // "Start …" and the active-budget note say the name as it is typed.
    onChanged: (_) => setState(() {}),
    validator: (value) {
      if (value == null || value.trim().isEmpty) {
        return ValidationCopy.budgetNameEmpty;
      }
      return null;
    },
  );

  /// The amount and its currency, the currency under it at large text so
  /// its label isn't cut.
  Widget _amountRow() {
    final amount = AppAmountField(
      key: const Key('budgetAmountField'),
      controller: _amountController,
      currency: _currency,
      // A budget never holds more than was given.
      roundsDown: true,
      label: _byDay ? BudgetFormCopy.daily : BudgetFormCopy.total,
      // The set-aside checks depend on the amount.
      onChanged: (_) => setState(() {}),
      validator: (value) {
        final amount = double.tryParse(value ?? '');
        if (amount == null || amount <= 0) {
          return ValidationCopy.amountNotPositive;
        }
        if (!MoneyMath.isWithinLimit(amount)) {
          return ValidationCopy.amountTooLarge;
        }
        // E.g. after switching from OMR to INR.
        return MoneyInput.decimalsError(value ?? '', _currency);
      },
    );
    final currency = CurrencyPickerField(
      value: _selectedCurrencyCode,
      currencies: _currencies,
      sheetSubtitle: context.l10n.budgetFormCurrencySheet,
      onChanged: (code) => setState(() {
        _currency = code;
        _showNow();
      }),
    );
    if (AppSizes.isLargeText(context)) {
      return Column(
        key: _amountRowKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          amount,
          const SizedBox(height: AppSpacing.sm),
          currency,
        ],
      );
    }
    return Row(
      key: _amountRowKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: amount),
        const SizedBox(width: AppSpacing.smd),
        currency,
      ],
    );
  }

  /// Under the amount: why the currency can't change, what a change does
  /// to the expenses, and the bills it leaves out.
  List<Widget> _currencyNotices() => [
    if (_tabCurrencyBlock case final block?)
      _noticeSlot(
        BudgetFormNotice(
          key: const ValueKey('budgetCurrencyTabsBlock'),
          icon: Icons.lock_outline_rounded,
          title: BudgetFormCopy.currencyLocked,
          message: block,
          critical: true,
        ),
      ),
    if (_relabelsExpenses && _tabCurrencyBlock == null)
      _noticeSlot(
        BudgetFormNotice(
          key: const ValueKey('budgetCurrencyExpensesWarning'),
          icon: Icons.currency_exchange_rounded,
          title: BudgetFormCopy.relabelTitle,
          message: _relabelSentence,
        ),
      ),
    if (_currencyWarning case final warning?)
      _noticeSlot(
        BudgetFormNotice(
          key: const ValueKey('budgetCurrencyBillsWarning'),
          icon: Icons.receipt_long_outlined,
          title: BudgetFormCopy.billsLeftOut,
          message: warning,
        ),
      ),
  ];

  /// Under the dates: the expenses they leave out, and an active budget
  /// that would stop running today.
  List<Widget> _dateNotices() => [
    if (_excludedWarning case final excluded?)
      _noticeSlot(
        BudgetFormNotice(
          key: const ValueKey('budgetDatesExcludeWarning'),
          icon: Icons.event_busy_outlined,
          title: excluded,
          message: BudgetFormCopy.excludedBody,
        ),
      ),
    if (_stopsRunningToday)
      _noticeSlot(
        BudgetFormNotice(
          key: const ValueKey('budgetDatesNotToday'),
          icon: Icons.wb_sunny_outlined,
          title: BudgetFormCopy.notTodayTitle,
          message: BudgetFormCopy.notTodayBody,
        ),
      ),
  ];

  Widget _noticeSlot(Widget notice) =>
      Padding(padding: const EdgeInsets.only(top: 10), child: notice);

  /// Why a next period opens from today: "From today, as long as Summer
  /// 2026: 92 days. Its next dates, 1 Sep – 1 Dec, have passed." Only
  /// while the dates are still the ones the form chose.
  String? get _restartedHint {
    final source = _source;
    final passed = _passed;
    final restarted = _restarted;
    if (source == null || passed == null || restarted == null) return null;
    if (_startDate != restarted.start || _endDate != restarted.end) {
      return null;
    }
    return BudgetFormCopy.restarted(
      name: source.name,
      days: _dayCount,
      sameLength:
          calendarDaysBetween(source.startDate, source.endDate) + 1 ==
          _dayCount,
      passed: AppDates.span(
        passed.start,
        passed.end,
        now: BudgetFormScreen.clock(),
      ),
    );
  }

  /// "like December" when a next period keeps its length.
  String? get _sameLengthAs {
    final source = _source;
    if (source == null || _isEditing) return null;
    final days = calendarDaysBetween(source.startDate, source.endDate) + 1;
    return days == _dayCount ? source.name : null;
  }

  /// The draft as saving would store it, from the fields the preview
  /// follows ([_shown]); null while the amount isn't a budget amount.
  BudgetEntity? _draft() {
    final f = _shown ?? _typed;
    final amount = _amountFrom(f);
    if (amount <= 0 || !MoneyMath.isWithinLimit(amount)) return null;
    final reserve = _parseOptional(f.reserve);
    final savings = _parseOptional(f.savings);
    for (final v in [reserve, savings]) {
      if (v != null && (v < 0 || !MoneyMath.isWithinLimit(v))) return null;
    }
    final now = BudgetFormScreen.clock();
    final stored = _budget;
    return BudgetEntity(
      id: stored?.id ?? '_draft',
      name: _nameController.text.trim(),
      monthlyAmount: amount,
      remainingAmount: amount,
      currency: _currency,
      startDate: _startDate.dateOnly,
      endDate: _endDate.dateOnly,
      reservedAmount: reserve,
      savingsTarget: savings,
      // An archived budget sets nothing aside (CALCULATION_RULES).
      isArchived: stored?.isArchived ?? false,
      createdAt: stored?.createdAt ?? now,
      updatedAt: now,
    );
  }

  /// What the budget gives, worked out by the engine on the draft.
  Widget _previewCard() {
    final today = BudgetFormScreen.clock();
    final draft = _draft();
    String waiting = BudgetFormCopy.waitAmount;
    if (_budget?.isArchived ?? false) {
      // As its page: an archived budget has no engine figures.
      waiting = BudgetFormCopy.archived;
      _preview = null;
      _previewKey = null;
    } else if (_tabCurrencyBlock != null) {
      waiting = BudgetFormCopy.waitCurrency;
      _preview = null;
      _previewKey = null;
    } else if (_dayCount < 2) {
      waiting = BudgetFormCopy.waitDates;
      _preview = null;
      _previewKey = null;
    } else if (draft != null && _sourcesRead) {
      final sources = BudgetDraftSources(
        bills: _bills,
        budgets: _allBudgets,
        expenses: _expenses,
        loans: _loans,
        after: _source,
      );
      final key = [
        draft.monthlyAmount,
        draft.reservedAmount,
        draft.savingsTarget,
        draft.currency,
        draft.startDate,
        draft.endDate,
        today.dateOnly,
      ].join('|');
      if (key != _previewKey) {
        _previewKey = key;
        _preview = BudgetDraftPreview.of(
          draft,
          sources: sources,
          today: today,
          editing: _isEditing,
        );
        final stored = _budget;
        _before = stored == null
            ? null
            : BudgetDraftPreview.of(
                stored,
                sources: sources,
                today: today,
                editing: true,
              )?.e;
      }
      if (_preview == null) waiting = BudgetFormCopy.cantWorkOut;
    } else {
      _preview = null;
      _previewKey = null;
    }
    return Semantics(
      container: true,
      label: BudgetFormCopy.regionLabel,
      child: BudgetFormPreview(
        after: _preview,
        before: _before,
        editing: _isEditing,
        waiting: waiting,
      ),
    );
  }

  /// Whether a new budget will be the active one, said before saving.
  String? get _activeNote {
    if (_isEditing || !_activeRead) return null;
    final today = BudgetFormScreen.clock().dateOnly;
    final start = _startDate.dateOnly;
    final end = _endDate.dateOnly;
    final runs = !today.isBefore(start) && !today.isAfter(end);
    final active = _active;
    final activeRunning =
        active != null && !active.isArchived && active.isActiveOn(today);
    if (runs) return BudgetFormCopy.becomesActive(startsToday: start == today);
    if (!activeRunning) return BudgetFormCopy.becomesActiveNoneRuns;
    return BudgetFormCopy.staysActive(
      start: start,
      future: start.isAfter(today),
      active: active.name,
      name: _nameController.text,
      next: widget.nextAfterId != null,
    );
  }

  /// Kept aside and the savings goal side by side (stacked at large text),
  /// the hint they share and the warning when they take everything.
  Widget _setAside(BuildContext context) {
    Widget field({
      required Key key,
      required TextEditingController controller,
      required String label,
    }) => AppAmountField(
      key: key,
      controller: controller,
      currency: _currency,
      textInputAction: TextInputAction.next,
      label: label,
      hintText: BudgetFormCopy.notSet,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: _validateSetAside,
      onChanged: (_) => setState(() {}),
    );

    final kept = field(
      key: const ValueKey('budgetReserveField'),
      controller: _reserveController,
      label: BudgetFormCopy.keptAside,
    );
    final savings = field(
      key: const ValueKey('budgetSavingsField'),
      controller: _savingsController,
      label: BudgetFormCopy.savingsGoal,
    );
    final warning = _setAsideWarning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (AppSizes.isLargeText(context)) ...[
          kept,
          const SizedBox(height: AppSpacing.md),
          savings,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: kept),
              const SizedBox(width: 20),
              Expanded(child: savings),
            ],
          ),
        BudgetHint(BudgetFormCopy.setAsideHint),
        AppFadeSwap(
          child: warning == null
              ? const SizedBox(width: double.infinity)
              : _noticeSlot(
                  BudgetFormNotice(
                    key: const ValueKey('budgetSetAsideWarning'),
                    icon: Icons.info_outline_rounded,
                    title: context.l10n.budgetFormNothingFree,
                    message: warning,
                  ),
                ),
        ),
      ],
    );
  }

  /// "Look and notes", folded: the icon, colour and note.
  Widget _look(BuildContext context) {
    final theme = Theme.of(context);
    String? iconName;
    for (final (id, _, _) in BudgetVisuals.iconOptions) {
      if (id == _icon) {
        iconName = BudgetFormCopy.iconName(BudgetVisuals.iconLabel(id));
      }
    }
    String? colourName;
    for (final (hex, _) in BudgetVisuals.colorOptions) {
      if (hex == _color) {
        colourName = BudgetFormCopy.colourName(BudgetVisuals.colorName(hex));
      }
    }
    final source = _source;
    final note = _notesController.text.trim();
    final same =
        source != null &&
        _icon == source.icon &&
        _color == BudgetVisuals.canonical(source.color) &&
        note == (source.notes ?? '').trim();
    return AppDisclosure(
      key: const ValueKey('budgetMoreOptions'),
      title: BudgetFormCopy.look,
      summary: BudgetFormCopy.lookSummary(
        icon: iconName?.toLowerCase(),
        colour: colourName?.toLowerCase(),
        note: note.isNotEmpty,
        sameAs: same ? source.name : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            BudgetFormCopy.lookHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _IconAndColorPicker(
            selectedIcon: _icon,
            selectedColor: _color,
            onIconSelected: (icon) =>
                setState(() => _icon = _icon == icon ? null : icon),
            onColorSelected: (color) =>
                setState(() => _color = _color == color ? null : color),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _notesController,
            maxLines: 3,
            minLines: 1,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: BudgetFormCopy.notes,
              hintText: BudgetFormCopy.notesHint,
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconAndColorPicker extends StatelessWidget {
  final String? selectedIcon;
  final String? selectedColor;
  final ValueChanged<String> onIconSelected;
  final ValueChanged<String> onColorSelected;

  const _IconAndColorPicker({
    required this.selectedIcon,
    required this.selectedColor,
    required this.onIconSelected,
    required this.onColorSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (id, _, icon) in BudgetVisuals.iconOptions)
              ChoiceChip(
                avatar: Icon(
                  icon,
                  size: AppSizes.iconSm + 2,
                  color: AppTheme.chipInk(
                    context,
                    selected: selectedIcon == id,
                  ),
                ),
                label: Text(BudgetVisuals.iconLabel(id)),
                selected: selectedIcon == id,
                onSelected: (_) => onIconSelected(id),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.smd),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (hex, _) in BudgetVisuals.colorOptions)
              AppColorSwatch(
                color: BudgetVisuals.rawColor(hex),
                name: BudgetVisuals.colorName(hex),
                selected: selectedColor == hex,
                onTap: () => onColorSelected(hex),
              ),
          ],
        ),
      ],
    );
  }
}
