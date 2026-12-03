import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_form_action_bar.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/focus_after_transition.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/router/app_router.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../pay_later/domain/entities/pay_later_failure.dart';
import '../../../pay_later/domain/entities/pay_later_tab.dart';
import '../../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../../pay_later/domain/usecases/get_tabs_usecase.dart';
import '../../../pay_later/domain/usecases/tab_purchase_usecase.dart';
import '../../../pay_later/presentation/widgets/purchase_impact_dialog.dart';
import '../../../pay_later/presentation/widgets/tab_selector.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/validators/expense_validator.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../widgets/today_impact.dart';
import '../widgets/category_picker.dart';
import '../widgets/expense_date_picker.dart';
import '../widgets/expense_date_rules.dart';
import '../widgets/expense_note_field.dart';
import '../widgets/expense_time_picker.dart';
import '../widgets/expense_undo.dart';
import '../widgets/form_field_error.dart';
import '../widgets/receipt_picker.dart';
import '../widgets/tag_input_field.dart';
import '../../../../core/navigation/push_unique.dart';

/// What quick add hands to the full form ("More details"): the values
/// entered so far, read from the route's query.
class ExpensePrefill {
  final String? amount;

  /// What it was ("Dinner"), typed on quick add.
  final String? note;
  final String? categoryId;
  final DateTime? date;
  final String? budgetId;

  /// The Pay later tab to add to ("Add to tab" on a tab's screen): Pay
  /// later is chosen with this tab, and the tab's default category.
  final String? tabId;

  /// "On a tab" from the add sheet: Pay later is chosen, the tab still to
  /// pick.
  final bool payLater;

  const ExpensePrefill({
    this.amount,
    this.note,
    this.categoryId,
    this.date,
    this.budgetId,
    this.tabId,
    this.payLater = false,
  });

  /// From `?amount=250&note=Dinner&category=food&date=2026-10-08&budget=…&tab=…`;
  /// anything malformed is ignored.
  factory ExpensePrefill.fromQuery(Map<String, String> query) {
    final amount = query['amount'];
    final date = DateTime.tryParse(query['date'] ?? '');
    return ExpensePrefill(
      amount: amount != null && (double.tryParse(amount) ?? 0) > 0
          ? amount
          : null,
      note: (query['note'] ?? '').trim().isEmpty ? null : query['note']!.trim(),
      categoryId: query['category'],
      date: date == null ? null : DateTime(date.year, date.month, date.day),
      budgetId: query['budget'],
      tabId: query['tab'],
      payLater: query['payLater'] == '1',
    );
  }

  bool get isEmpty =>
      amount == null &&
      note == null &&
      categoryId == null &&
      date == null &&
      budgetId == null &&
      tabId == null &&
      !payLater;
}

/// Add/Edit expense form. Pass [expenseId] to edit an existing expense, or
/// [copyFromId] to start a new expense pre-filled from another one (its
/// amount, category, note, tags and budget; the date is today and no receipt
/// is copied). [prefill] carries what quick add already has.
///
/// Fields are checked when Add is tapped, not on every keystroke. Leaving
/// with unsaved input asks first. A save closes the form at once with a
/// short confirmation.
///
/// Priority order on screen: amount → paid (now or pay later) → category →
/// date & time → budget, then the optional details (note, tags, receipt).
/// Date and time are pre-filled by the BLoC for new expenses and stay
/// editable. The budget picker defaults to the active budget (a duplicate
/// keeps its source's unless that one doesn't cover today), drives the
/// currency symbol, and the expense date must fall inside the selected
/// budget's period; the date picker offers only that period's days.
///
/// "Paid: Now" (the default) saves exactly as before Pay later existed.
/// "Pay later" puts the purchase on a tab in the budget's currency; an edit
/// that would take payment money off it asks first.
class ExpenseFormScreen extends StatefulWidget {
  final String? expenseId;
  final String? copyFromId;
  final ExpensePrefill? prefill;

  const ExpenseFormScreen({
    super.key,
    this.expenseId,
    this.copyFromId,
    this.prefill,
  }) : assert(
         expenseId == null || copyFromId == null,
         'Edit or duplicate, not both',
       );

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  late final ManageBudgetUseCase _manageBudget = getIt<ManageBudgetUseCase>();
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  // Anchors for scroll-to-first-error.
  final _amountKey = GlobalKey();
  final _categoryKey = GlobalKey();
  final _dateKey = GlobalKey();
  final _budgetKey = GlobalKey();
  final _paidKey = GlobalKey();

  /// The tag field, so a save adds the tag still being typed. Replaced
  /// when an edit or a duplicate fills the form, so the field starts over
  /// with those tags.
  var _tagsKey = GlobalKey<TagInputFieldState>();

  List<String> _tags = [];
  String? _selectedCategoryId;
  String? _amountError;
  String? _categoryError;
  String? _dateError;
  DateTime? _date;
  TimeOfDay? _time;
  String? _receiptPath;

  List<BudgetEntity> _allBudgets = [];
  String? _selectedBudgetId;

  /// The budget the expense being edited is saved in. Expenses carry no
  /// currency of their own, so moving one to a budget in another currency
  /// changes what its amount means.
  String? _originalBudgetId;
  String? _budgetError;

  /// The active budget, which a new expense starts in.
  String? _activeBudgetId;

  /// A duplicate's budget has been checked against today (see
  /// [_settleDuplicateBudget]).
  bool _duplicateBudgetSettled = false;
  bool _loadingBudgets = true;
  bool _budgetsFailed = false;
  bool _populated = false;
  bool _justSaved = false;

  /// Purchases on tabs: the same use case the bloc saves through.
  late final TabPurchaseUseCase _tabPurchases = context
      .read<ExpenseBloc>()
      .tabPurchases;

  /// "Paid: Pay later" is chosen.
  bool _payLater = false;
  String? _tabId;
  String? _tabError;

  /// The tab the edited expense was on when the form opened; null when it
  /// was on none (or when adding).
  String? _originalTabId;

  /// Whether [_originalTabId] has been read; false until then for an edit.
  /// For a duplicate: false until the source's tab has been decided.
  bool _tabLinkKnown = true;

  /// An edit's tab link couldn't be read on open. The unsaved-changes
  /// baseline is still taken (saving reads the link again).
  bool _tabLinkReadFailed = false;

  /// A duplicate's source purchase was on this tab; chosen once the tabs
  /// and budgets show it is still usable.
  String? _sourceTabId;

  /// A bill payment can't go on a tab.
  bool _isBillPayment = false;

  /// Every tab, archived included; null until loaded.
  List<PayLaterTab>? _tabs;
  bool _loadingTabs = false;
  bool _tabsFailed = false;

  /// Opened from a tab ("Add to tab"): its default category is chosen once
  /// the tabs and categories are known.
  bool _applyTabDefaults = false;
  String? _pendingTabCategoryId;

  /// What an edit or a duplicate started from, to tell whether anything
  /// changed; null for a new expense, which compares against blank fields
  /// and the date, time and budget it started with.
  String? _baseline;
  DateTime? _startDate;
  TimeOfDay? _startTime;
  String? _startBudgetId;

  final FocusNode _amountFocus = FocusNode();

  /// Whether leaving was last known to lose input, so typing in a text
  /// field rebuilds (and arms the back gesture's check) only when it flips.
  bool _lastDirty = false;

  bool get _isEditing => widget.expenseId != null;
  bool get _isDuplicating => widget.copyFromId != null;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ExpenseBloc>();
    bloc.add(const ExpenseLoadCategories());
    // Default date/time are captured once by the BLoC and kept in state.
    if (!_isEditing) {
      bloc.add(const ExpenseInitialize());
      // The engine's input for the active budget, for [_todayImpact].
      bloc.add(const ExpenseLoadQuickAdd(days: 0));
    }
    _loadBudgets();
    if (_isEditing) {
      bloc.add(ExpenseLoadById(widget.expenseId!));
      _tabLinkKnown = false;
      _loadTabLink();
    }
    if (_isDuplicating) {
      bloc.add(ExpenseLoadById(widget.copyFromId!));
      _tabLinkKnown = false;
      _loadSourceTab();
    }
    // Keyboard after the page has settled, not during the transition.
    final prefill = widget.prefill;
    if (prefill != null && !_isEditing && !_isDuplicating) {
      if (prefill.amount != null) _amountController.text = prefill.amount!;
      if (prefill.note != null) _noteController.text = prefill.note!;
      _selectedCategoryId = prefill.categoryId;
      _date = prefill.date;
      _startDate = prefill.date;
      _selectedBudgetId = prefill.budgetId;
      _startBudgetId = prefill.budgetId;
      if (prefill.tabId != null) {
        _payLater = true;
        _tabId = prefill.tabId;
        _applyTabDefaults = true;
        _loadTabs();
      } else if (prefill.payLater) {
        _payLater = true;
        _loadTabs();
      }
    }
    if (!_isEditing) requestFocusAfterTransition(context, _amountFocus);
    _noteController.addListener(_onTextChanged);
    _amountController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final dirty = _isDirty;
    if (dirty != _lastDirty && mounted) setState(() => _lastDirty = dirty);
  }

  String _signature() => [
    _amountController.text.trim(),
    _selectedCategoryId,
    _date?.toIso8601String(),
    _time == null ? null : '${_time!.hour}:${_time!.minute}',
    _noteController.text.trim(),
    _tags.join(','),
    _receiptPath,
    _selectedBudgetId,
    _payLater ? _tabId ?? '' : null,
  ].join('|');

  /// Whether leaving now would lose something the person entered.
  bool get _isDirty {
    if (_justSaved) return false;
    final baseline = _baseline;
    if (baseline != null) return _signature() != baseline;
    if (_isEditing || _isDuplicating) return false; // still loading
    return _amountController.text.trim().isNotEmpty ||
        _selectedCategoryId != null ||
        _noteController.text.trim().isNotEmpty ||
        _tags.isNotEmpty ||
        _receiptPath != null ||
        (_startDate != null && _date != _startDate) ||
        (_startTime != null && _time != _startTime) ||
        (_startBudgetId != null && _selectedBudgetId != _startBudgetId);
  }

  /// A save is running: leaving now would not stop it.
  bool get _isBusy => context.read<ExpenseBloc>().state.isBusy;

  Future<void> _requestClose() async {
    if (_isBusy) return;
    if (!_isDirty) return _close();
    FocusManager.instance.primaryFocus?.unfocus();
    final discard = await ConfirmationDialog.show(
      context: context,
      title: _isEditing ? 'Discard changes?' : 'Discard this expense?',
      message: _isEditing
          ? "Your changes haven't been saved."
          : "What you entered hasn't been saved.",
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      icon: Icons.edit_off_outlined,
      isDestructive: true,
    );
    if (discard && mounted) _close();
  }

  @override
  void dispose() {
    _amountFocus.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Reads which tab the edited expense is on; true when that is known.
  Future<bool> _loadTabLink() async {
    try {
      final tabId = await _tabPurchases.tabIdFor(widget.expenseId!);
      if (!mounted) return false;
      setState(() {
        _originalTabId = tabId;
        _tabLinkKnown = true;
        if (tabId != null) {
          _payLater = true;
          _tabId = tabId;
        }
      });
      if (tabId != null) _loadTabs();
      _captureBaseline();
      return true;
    } catch (e) {
      debugPrint('[error] Reading the Pay later tab of an expense: $e');
      if (mounted && !_tabLinkReadFailed) {
        // Typed edits must still count as unsaved.
        _tabLinkReadFailed = true;
        _captureBaseline();
      }
      return false;
    }
  }

  /// A duplicate of a tab purchase starts on that tab ("the same meal
  /// again"); a plain expense, or a link that can't be read, copies as Now.
  Future<void> _loadSourceTab() async {
    String? tabId;
    try {
      tabId = await _tabPurchases.tabIdFor(widget.copyFromId!);
    } catch (e) {
      debugPrint('[error] Reading the Pay later tab of a copied expense: $e');
    }
    if (!mounted) return;
    if (tabId == null) {
      _decideSourceTab();
      return;
    }
    _sourceTabId = tabId;
    await _loadTabs();
    if (mounted) _applySourceTab();
  }

  /// Chooses the duplicate's source tab when it still exists, isn't
  /// archived and is in the selected budget's currency; otherwise Now.
  /// Waits for the copy, the tabs and the budgets; runs once.
  void _applySourceTab() {
    final tabId = _sourceTabId;
    if (tabId == null || _tabLinkKnown) return;
    if (!_populated || _loadingTabs || _loadingBudgets) return;
    PayLaterTab? tab;
    for (final t in _tabs ?? const <PayLaterTab>[]) {
      if (t.id == tabId) tab = t;
    }
    final budget = _selectedBudget;
    final usable =
        tab != null &&
        !tab.isArchived &&
        budget != null &&
        tab.currency == budget.currency;
    if (usable) {
      setState(() {
        _payLater = true;
        _tabId = tabId;
      });
    }
    _decideSourceTab();
  }

  /// The duplicate's Paid choice is settled: take the baseline.
  void _decideSourceTab() {
    setState(() => _tabLinkKnown = true);
    _captureBaseline();
  }

  Future<void> _loadTabs() async {
    setState(() {
      _loadingTabs = true;
      _tabsFailed = false;
    });
    final result = await getIt<GetTabsUseCase>()();
    if (!mounted) return;
    switch (result) {
      case PayLaterSuccess(:final data):
        setState(() {
          _tabs = data;
          _loadingTabs = false;
        });
        _applyOpenedTabDefaults();
      case PayLaterError(:final failure):
        debugPrint(
          '[error] Loading tabs for the expense form: ${failure.message}',
        );
        setState(() {
          _loadingTabs = false;
          _tabsFailed = true;
        });
    }
  }

  PayLaterTab? get _selectedTab {
    for (final tab in _tabs ?? const <PayLaterTab>[]) {
      if (tab.id == _tabId) return tab;
    }
    return null;
  }

  /// For a form opened from a tab: a tab that is gone or archived is not
  /// chosen; otherwise its default category is, once categories are known.
  void _applyOpenedTabDefaults() {
    if (!_applyTabDefaults) return;
    _applyTabDefaults = false;
    final tab = _selectedTab;
    if (tab == null || tab.isArchived) {
      setState(() => _tabId = null);
      return;
    }
    _pendingTabCategoryId = tab.defaultCategoryId;
    _applyTabCategory(context.read<ExpenseBloc>().state.categories);
  }

  /// Chooses the opened tab's default category when it exists, isn't
  /// archived and no category is chosen yet.
  void _applyTabCategory(List<ExpenseCategory> categories) {
    final id = _pendingTabCategoryId;
    if (id == null || categories.isEmpty) return;
    _pendingTabCategoryId = null;
    if (_selectedCategoryId != null) return;
    for (final category in categories) {
      if (category.id == id && !category.isArchived) {
        setState(() => _selectedCategoryId = id);
        return;
      }
    }
  }

  void _setPayLater(bool payLater) {
    setState(() {
      _payLater = payLater;
      _tabError = null;
    });
    if (payLater && _tabs == null && !_loadingTabs) _loadTabs();
  }

  /// Opens the tab form in the selected budget's currency; the new tab
  /// comes back chosen, and everything entered here stays as it was.
  Future<void> _createTab() async {
    final currency = _selectedBudget?.currency;
    final query = currency == null ? '' : '?currency=$currency';
    final id = await context.pushUnique<String>(
      '${AppRouter.payLaterPath}/new$query',
    );
    if (id == null || !mounted) return;
    setState(() {
      _payLater = true;
      _tabId = id;
      _tabError = null;
    });
    await _loadTabs();
  }

  /// Why the chosen tab can't take an expense in the selected budget, or
  /// null. A tab has one currency (spec §2, decision 10), so this blocks
  /// the save rather than warn.
  String? get _tabCurrencyError {
    if (!_payLater) return null;
    final tab = _selectedTab;
    final budget = _selectedBudget;
    if (tab == null || budget == null || tab.currency == budget.currency) {
      return null;
    }
    return '${tab.name} is in ${tab.currency}. Pick a budget in '
        '${tab.currency}, or another tab.';
  }

  void _showMessage(String message) {
    AppSnack.show(context, message);
  }

  /// Before an edit of a purchase on a tab: says where payment money on it
  /// would go, and asks. False when the user cancels or the check fails;
  /// a failed check is never taken as "nothing paid".
  Future<bool> _confirmPaymentImpact(double amount) async {
    if (!_isEditing || _originalTabId == null) return true;
    final PurchaseChangeImpact? impact;
    try {
      impact = await _tabPurchases.impactOf(
        widget.expenseId!,
        newAmount: amount,
        newTabId: _payLater ? _tabId : null,
      );
    } catch (e) {
      debugPrint('[error] Checking payments on a tab purchase: $e');
      if (mounted) _showMessage(PurchaseImpactDialog.checkFailed);
      return false;
    }
    if (!mounted) return false;
    if (impact == null || !impact.touchesPayments) return true;
    return PurchaseImpactDialog.show(context, impact: impact, deleting: false);
  }

  Future<void> _loadBudgets() async {
    setState(() {
      _loadingBudgets = true;
      _budgetsFailed = false;
    });
    try {
      final budgets = await _manageBudget.getAll();
      final activeId = await _manageBudget.activeBudgetId();
      if (!mounted) return;
      setState(() {
        _allBudgets = budgets;
        _activeBudgetId = activeId;
        _selectedBudgetId ??= activeId;
        if (!_isEditing && !_isDuplicating) {
          _startBudgetId ??= _selectedBudgetId;
        }
        _loadingBudgets = false;
      });
      _settleDuplicateBudget();
      _applySourceTab();
      _captureBaseline();
    } catch (e) {
      debugPrint('[error] Loading budgets for the expense form: $e');
      if (!mounted) return;
      setState(() {
        _loadingBudgets = false;
        _budgetsFailed = true;
      });
      _settleDuplicateBudget();
      _applySourceTab();
      _captureBaseline();
    }
  }

  /// A duplicate is dated today, so it starts in the active budget when
  /// its source's budget doesn't cover today (it ended, or was archived)
  /// and the active one does, rather than failing on save. Runs once both
  /// the copy and the budgets are known, before the baseline is taken.
  void _settleDuplicateBudget() {
    if (!_isDuplicating || _duplicateBudgetSettled) return;
    if (!_populated || _loadingBudgets) return;
    _duplicateBudgetSettled = true;
    final now = DateTime.now();
    final day = _date ?? DateTime(now.year, now.month, now.day);
    final source = _selectedBudget;
    if (source != null && ExpenseDateRules.outsideBudget(day, source) == null) {
      return;
    }
    BudgetEntity? active;
    for (final b in _budgets) {
      if (b.id == _activeBudgetId) active = b;
    }
    if (active == null || active.id == source?.id) return;
    // A source that is still there stays unless the active budget is a
    // better fit for today.
    if (source != null && ExpenseDateRules.outsideBudget(day, active) != null) {
      return;
    }
    setState(() => _selectedBudgetId = active!.id);
  }

  /// Budgets an expense can go to: those not archived, plus the one it is
  /// already in even when archived, so editing it keeps that budget and its
  /// currency's decimals.
  List<BudgetEntity> get _budgets => [
    for (final b in _allBudgets)
      if (!b.isArchived || b.id == _originalBudgetId) b,
  ];

  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  /// What a new expense today in the active budget does to today, before
  /// it is saved; null for anything else (an edit, a tab purchase, another
  /// day or budget), where the preview would not be today's story.
  Widget? _todayImpact(ExpenseState state) {
    final input = state.quickAddInput;
    if (input == null || _isEditing || _payLater) return null;
    if (_selectedBudget?.id != input.budgetId) return null;
    final date = _date ?? state.initialDate;
    if (date == null || !DateUtils.isSameDay(date, input.today)) return null;
    final before = _calculator.preview(input, draftToday: 0);
    if (!before.isRunning) return null;
    final after = _calculator.preview(
      input,
      draftToday: double.tryParse(_amountController.text.trim()) ?? 0,
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: TodayImpact(before: before, after: after),
    );
  }

  BudgetEntity? get _selectedBudget {
    for (final b in _budgets) {
      if (b.id == _selectedBudgetId) return b;
    }
    return null;
  }

  /// Pre-fills a *new* expense from [source]: what was bought and for which
  /// budget, but dated now and without the receipt file.
  void _populateAsCopy(ExpenseEntity source) {
    setState(() {
      _amountController.text = _formatAmountForInput(source.amount);
      _noteController.text = source.note ?? '';
      _selectedCategoryId = source.categoryId;
      _tags = List.of(source.tags);
      _tagsKey = GlobalKey<TagInputFieldState>();
      _selectedBudgetId = source.budgetId;
      _populated = true;
    });
    _settleDuplicateBudget();
    _applySourceTab();
  }

  void _populateFromExpense(ExpenseEntity expense) {
    setState(() {
      _amountController.text = _formatAmountForInput(expense.amount);
      _noteController.text = expense.note ?? '';
      _selectedCategoryId = expense.categoryId;
      _date = expense.date;
      _time = TimeOfDay(hour: expense.time.hour, minute: expense.time.minute);
      _receiptPath = expense.receiptImagePath;
      _tags = List.of(expense.tags);
      _tagsKey = GlobalKey<TagInputFieldState>();
      _selectedBudgetId = expense.budgetId;
      _originalBudgetId = expense.budgetId;
      _isBillPayment = expense.billId != null;
      _populated = true;
    });
  }

  /// The currency the edited expense is in now, when its budget is known.
  String? get _originalCurrency {
    for (final b in _budgets) {
      if (b.id == _originalBudgetId) return b.currency;
    }
    return null;
  }

  /// Whether this edit moves the expense into a budget in another currency.
  bool get _changesCurrency {
    final from = _originalCurrency;
    final to = _selectedBudget?.currency;
    return _isEditing && from != null && to != null && from != to;
  }

  /// Asked before saving an edit that changes the expense's currency: the
  /// amount is not converted, so the user confirms it is in the new one.
  Future<bool> _confirmCurrencyChange(double amount) async {
    if (!_changesCurrency) return true;
    final budget = _selectedBudget!;
    final shown = CurrencyFormatter.format(amount, code: budget.currency);
    return ConfirmationDialog.show(
      context: context,
      title: 'Count this in ${budget.currency}?',
      message:
          '${budget.name} uses ${budget.currency}, so this expense will be '
          'counted as $shown there. The amount is not converted; check it '
          'is in ${budget.currency} before saving.',
      confirmLabel: 'Save in ${budget.currency}',
      cancelLabel: 'Go back',
      icon: Icons.currency_exchange_rounded,
    );
  }

  /// Every decimal the amount was saved with, so OMR 7.125 is not edited
  /// back as 7.13.
  String _formatAmountForInput(double amount) => MoneyInput.forInput(amount);

  String? _validateDateInBudget(DateTime? date) =>
      ExpenseDateRules.outsideBudget(date, _selectedBudget);

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: AppMotion.respectReducedMotion(ctx, AppMotion.medium),
      curve: AppMotion.standardCurve,
      alignment: 0.1,
    );
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();

    // A tag typed but not yet added with + is added now, not dropped.
    final tagError = _tagsKey.currentState?.commitPending();

    final amountError = ExpenseValidator.validateAmount(
      _amountController.text,
      currency: _selectedBudget?.currency,
    );
    final categoryError = _selectedCategoryId == null
        ? 'Choose a category for this expense.'
        : null;
    final dateError =
        ExpenseValidator.validateDate(_date) ?? _validateDateInBudget(_date);
    final budgetError = _selectedBudgetId == null
        ? 'Choose the budget this expense belongs to.'
        : null;
    final tabError = _payLater && _tabId == null
        ? 'Choose a tab for this purchase.'
        : null;

    setState(() {
      _amountError = amountError;
      _categoryError = categoryError;
      _dateError = dateError;
      _budgetError = budgetError;
      _tabError = tabError;
    });
    _formKey.currentState?.validate();

    if (amountError != null) return _scrollTo(_amountKey);
    if (tabError != null) return _scrollTo(_paidKey);
    if (categoryError != null) return _scrollTo(_categoryKey);
    if (dateError != null) return _scrollTo(_dateKey);
    if (budgetError != null) return _scrollTo(_budgetKey);
    if (_tabCurrencyError != null) return _scrollTo(_budgetKey);
    if (tagError != null) return _scrollTo(_tagsKey);

    // A duplicate is still deciding whether it starts on its source's tab
    // (a moment after opening); saving now could drop it from the tab.
    if (_isDuplicating && !_tabLinkKnown) return;

    // An edit must know whether the expense is on a tab before saving.
    if (!_tabLinkKnown) {
      final known = await _loadTabLink();
      if (!mounted) return;
      if (!known) return _showMessage(PurchaseImpactDialog.saveCheckFailed);
      // It turned out to be on a tab: the form now shows it; save again.
      if (_originalTabId != null) return;
    }

    final amount = double.parse(_amountController.text.trim());
    if (!await _confirmCurrencyChange(amount)) return;
    if (!mounted) return;
    if (!await _confirmPaymentImpact(amount)) return;
    if (!mounted) return;
    final now = DateTime.now();
    final time = _time ?? TimeOfDay.now();
    final expenseDate = _date ?? now;
    final expenseTime = DateTime(
      expenseDate.year,
      expenseDate.month,
      expenseDate.day,
      time.hour,
      time.minute,
    );

    // Built fresh, so a duplicate never inherits the source's billId (a copy
    // of a bill payment is plain spending) and an edit never writes it.
    final expense = ExpenseEntity(
      id: _isEditing ? widget.expenseId! : const Uuid().v4(),
      budgetId: _selectedBudgetId!,
      amount: amount,
      categoryId: _selectedCategoryId!,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      date: expenseDate,
      time: expenseTime,
      receiptImagePath: _receiptPath,
      tags: _tags,
      createdAt: now,
      updatedAt: now,
    );

    final bloc = context.read<ExpenseBloc>();
    final tabId = _payLater ? _tabId : null;
    final wasOnTab = _originalTabId != null;
    if (tabId == null && !wasOnTab) {
      // "Now": today's exact events.
      bloc.add(_isEditing ? ExpenseUpdate(expense) : ExpenseCreate(expense));
    } else {
      bloc.add(
        _isEditing
            ? ExpenseUpdate(expense, tabId: tabId, wasOnTab: wasOnTab)
            : ExpenseCreate(expense, tabId: tabId),
      );
    }
  }

  /// An edit or duplicate is "unchanged" once it is fully filled in,
  /// including which tab an edited expense is on.
  void _captureBaseline() {
    if ((_isEditing || _isDuplicating) &&
        _populated &&
        _baseline == null &&
        _date != null &&
        _time != null &&
        (!_isDuplicating || _duplicateBudgetSettled) &&
        (_tabLinkKnown || _tabLinkReadFailed)) {
      _baseline = _signature();
    }
  }

  void _close() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      // Opened from the home-screen widget deep link: nothing to pop.
      context.go('/app/home');
    }
  }

  /// Quiet success: a light tap, the form closes, and a short note says it
  /// worked; after an add it says what is left today and offers Undo.
  /// Nothing holds the screen.
  void _onSaved(ExpenseState state) {
    AppHaptics.confirm();
    setState(() => _justSaved = true);
    final messenger = ScaffoldMessenger.of(context);
    final currency = _selectedBudget?.currency;
    _close();
    final added = state.expense;
    if (!_isEditing && added != null) {
      final note = added.note?.trim() ?? '';
      ExpenseUndo.offerAdded(
        messenger,
        added,
        title: note.isNotEmpty
            ? note
            : state.categories
                      .where((c) => c.id == added.categoryId)
                      .firstOrNull
                      ?.name ??
                  '',
        currency: currency,
        after: state.afterAdd,
      );
      return;
    }
    AppSnack.showOn(messenger, 'Changes saved');
  }

  @override
  Widget build(BuildContext context) {
    // While a save runs, Back does nothing: leaving would not stop it.
    return BlocSelector<ExpenseBloc, ExpenseState, bool>(
      selector: (state) => state.isBusy,
      builder: (context, busy) => PopScope(
        canPop: !busy && !_isDirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _requestClose();
        },
        child: _buildScaffold(context),
      ),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Edit expense'
              : _isDuplicating
              ? 'Duplicate expense'
              : 'Add expense',
        ),
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: _requestClose,
        ),
      ),
      body: BlocConsumer<ExpenseBloc, ExpenseState>(
        listener: (context, state) {
          if (state.status == ExpenseBlocStatus.success && !_justSaved) {
            context.read<ExpenseBloc>().add(const ExpenseClearMessage());
            _onSaved(state);
          } else if (state.status == ExpenseBlocStatus.error) {
            // Before the form is filled the failure was the load, so Retry
            // loads again; afterwards it was the save.
            final sourceId = widget.expenseId ?? widget.copyFromId;
            final loadFailed = sourceId != null && !_populated;
            final bloc = context.read<ExpenseBloc>();
            AppSnack.show(
              context,
              state.message ??
                  (loadFailed
                      ? "Couldn't open this expense. Try again."
                      : "Couldn't save the expense. Try again."),
              actionLabel: 'Retry',
              onAction: loadFailed
                  ? () => bloc.add(ExpenseLoadById(sourceId))
                  : _save,
            );
            context.read<ExpenseBloc>().add(const ExpenseClearMessage());
          }

          // Populate once the expense loads for editing / duplicating.
          if (_isEditing && !_populated && state.expense != null) {
            _populateFromExpense(state.expense!);
          } else if (_isDuplicating &&
              !_populated &&
              state.expense?.id == widget.copyFromId) {
            _populateAsCopy(state.expense!);
          }

          // Apply the BLoC-provided default date/time for new expenses.
          final needsDefaults = !_isEditing && (_date == null || _time == null);
          if (needsDefaults) {
            setState(() {
              _date ??= state.initialDate;
              if (_time == null && state.initialTime != null) {
                _time = TimeOfDay(
                  hour: state.initialTime!.hour,
                  minute: state.initialTime!.minute,
                );
              }
              if (!_isDuplicating) {
                _startDate ??= _date;
                _startTime ??= _time;
              }
            });
          }

          _applyTabCategory(state.categories);
          _captureBaseline();
        },
        builder: (context, state) {
          final isSaving = state.isBusy;

          if ((_isEditing || _isDuplicating) &&
              !_populated &&
              state.status == ExpenseBlocStatus.loading) {
            return const FormSkeleton(rows: 5);
          }

          return AbsorbPointer(
            absorbing: isSaving || _justSaved,
            child: Form(
              key: _formKey,
              child: AppPageBody(
                builder: (context, padding) => ListView(
                  padding: padding,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    // 1. Amount
                    KeyedSubtree(
                      key: _amountKey,
                      // No symbol until the budget is known, so no
                      // stand-in (₹) shows first for another currency.
                      child: AppAmountField(
                        hero: true,
                        controller: _amountController,
                        focusNode: _amountFocus,
                        currency: _selectedBudget?.currency,
                        errorText: _amountError,
                        // Checked on save; typing only clears the message.
                        onChanged: (_) => setState(() => _amountError = null),
                      ),
                    ),
                    ?_todayImpact(state),
                    const SizedBox(height: AppSpacing.lg),

                    // Paid: now or pay later.
                    KeyedSubtree(key: _paidKey, child: _buildPaidChoice()),
                    const SizedBox(height: AppSpacing.lg),

                    // 2. Category
                    KeyedSubtree(
                      key: _categoryKey,
                      child: CategoryPicker(
                        categories: state.categories,
                        failed: state.categoriesFailed,
                        onRetry: () => context.read<ExpenseBloc>().add(
                          const ExpenseLoadCategories(),
                        ),
                        selectedCategoryId: _selectedCategoryId,
                        errorText: _categoryError,
                        onSelected: (id) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() {
                            _selectedCategoryId = id;
                            _categoryError = null;
                          });
                        },
                        // Back from managing, the chips show any new or
                        // renamed category.
                        onManage: () async {
                          final bloc = context.read<ExpenseBloc>();
                          await context.pushUnique(AppRouter.categoriesPath);
                          bloc.add(const ExpenseLoadCategories());
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 3. Date & time, and the budget they must fall in.
                    KeyedSubtree(key: _dateKey, child: _buildDateTimeRow()),
                    const SizedBox(height: AppSpacing.md),
                    KeyedSubtree(key: _budgetKey, child: _buildBudgetPicker()),
                    const SizedBox(height: AppSpacing.lg),

                    // 4. Optional details
                    Semantics(
                      header: true,
                      child: Text(
                        'Details',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ExpenseNoteField(controller: _noteController),
                    const SizedBox(height: AppSpacing.md),
                    TagInputField(
                      key: _tagsKey,
                      initialTags: _tags,
                      onTagsChanged: (tags) => setState(() => _tags = tags),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ReceiptPicker(
                      receiptPath: _receiptPath,
                      onChanged: (path) => setState(() => _receiptPath = path),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      // Sticky action bar, lifted above the keyboard while it is open.
      bottomNavigationBar: BlocBuilder<ExpenseBloc, ExpenseState>(
        buildWhen: (a, b) => a.isBusy != b.isBusy,
        builder: (context, state) => AppFormActionBar(
          // Blueprint: Cancel (outlined) beside the filled save, 1 : 2.
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('cancelExpenseButton'),
                  onPressed: state.isBusy
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSpacing.smd),
              Expanded(
                flex: 2,
                // A spinner while saving and a brief check mark once
                // saved, so the confirmation shows without a dialog.
                child: PrimaryButton(
                  buttonKey: const Key('saveExpenseButton'),
                  onPressed: _save,
                  isLoading: state.isBusy,
                  isDone: _justSaved,
                  label: _isEditing ? 'Save changes' : 'Add expense',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBudgetPicker() {
    final theme = Theme.of(context);
    if (_loadingBudgets) {
      return const Shimmer(
        semanticsLabel: 'Loading budgets',
        child: SkeletonBox(height: 56, radius: AppSpacing.radiusMd),
      );
    }
    if (_budgetsFailed) {
      return StatusCard(
        color: theme.colorScheme.error,
        icon: Icons.error_outline_rounded,
        message: "Couldn't load your budgets.",
        trailing: TextButton(
          onPressed: _loadBudgets,
          child: const Text('Retry'),
        ),
      );
    }
    if (_budgets.isEmpty) {
      return AppNotice(
        tone: AppTone.caution,
        icon: Icons.account_balance_wallet_outlined,
        title: 'No budget yet',
        message: 'Create a budget before adding expenses.',
        action: TextButton(
          onPressed: () async {
            await context.pushUnique('/app/budgets/create');
            if (mounted) _loadBudgets();
          },
          child: const Text('Create'),
        ),
      );
    }
    // With budgets in more than one currency, each says which it uses.
    final showCurrency = _budgets.map((b) => b.currency).toSet().length > 1;
    final picker = DropdownButtonFormField<String>(
      value: _budgets.any((b) => b.id == _selectedBudgetId)
          ? _selectedBudgetId
          : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Budget',
        prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
        errorText: _budgetError,
      ),
      items: [
        for (final b in _budgets)
          DropdownMenuItem(
            value: b.id,
            child: Text(
              '${b.name} · ${AppDates.span(b.startDate, b.endDate)}'
              '${showCurrency ? ' · ${b.currency}' : ''}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (id) => setState(() {
        _selectedBudgetId = id;
        _budgetError = null;
        _dateError = null;
      }),
    );
    // One structure either way, so showing the note never rebuilds the
    // picker from scratch.
    final budget = _selectedBudget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        picker,
        if (_tabCurrencyError case final error?)
          FormFieldError(
            key: const ValueKey('tabCurrencyError'),
            message: error,
          )
        else if (_changesCurrency && budget != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppNotice(
            key: const ValueKey('expenseCurrencyChangeWarning'),
            tone: AppTone.caution,
            icon: Icons.currency_exchange_rounded,
            title: 'Different currency',
            message:
                '${budget.name} uses ${budget.currency}. The amount is not '
                'converted, so enter it in ${budget.currency}.',
          ),
        ],
      ],
    );
  }

  /// "Paid": Now (default) or Pay later, which reveals the tab selector.
  Widget _buildPaidChoice() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Blueprint: the label above a full-width segmented control.
        Text(
          'Paid',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: false,
                    label: Text('Now', key: Key('paidNowSegment')),
                  ),
                  ButtonSegment(
                    value: true,
                    enabled: !_isBillPayment,
                    label: const Text(
                      'Pay later',
                      key: Key('paidLaterSegment'),
                    ),
                  ),
                ],
                selected: {_payLater},
                onSelectionChanged: (choice) => _setPayLater(choice.first),
              ),
            ),
          ],
        ),
        if (_isBillPayment)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              "Bill payments can't go on a tab.",
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        AppAnimatedSize(
          duration: AppMotion.respectReducedMotion(context, AppMotion.medium),
          curve: AppMotion.standardCurve,
          alignment: Alignment.topCenter,
          child: _payLater
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: TabSelector(
                    key: const Key('tabSelector'),
                    tabs: _loadingTabs ? null : _tabs,
                    failed: _tabsFailed,
                    onRetry: _loadTabs,
                    currency: _selectedBudget?.currency,
                    selectedTabId: _tabId,
                    keepTabId: _originalTabId,
                    errorText: _tabError,
                    onSelected: (id) => setState(() {
                      _tabId = id;
                      _tabError = null;
                    }),
                    onCreateTab: _createTab,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _buildDateTimeRow() {
    final datePicker = ExpenseDatePicker(
      date: _date,
      budget: _selectedBudget,
      errorText: _dateError,
      onChanged: (date) => setState(() {
        _date = date;
        _dateError = null;
      }),
    );
    final timePicker = ExpenseTimePicker(
      time: _time,
      onChanged: (t) => setState(() => _time = t),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            children: [
              datePicker,
              const SizedBox(height: AppSpacing.md),
              timePicker,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: datePicker),
            const SizedBox(width: AppSpacing.smd),
            Expanded(flex: 2, child: timePicker),
          ],
        );
      },
    );
  }
}
