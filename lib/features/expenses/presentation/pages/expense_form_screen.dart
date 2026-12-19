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
import '../../../../core/widgets/app_fade_swap.dart';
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
import '../widgets/expense_date_picker.dart';
import '../widgets/expense_date_rules.dart';
import '../widgets/expense_time_picker.dart';
import '../widgets/expense_undo.dart';
import '../widgets/form_field_error.dart';
import '../widgets/receipt_picker.dart';
import '../widgets/tag_input_field.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../quick_add/add_copy.dart';
import '../quick_add/add_description_field.dart';
import '../quick_add/add_parts.dart';
import '../widgets/category_chooser_sheet.dart';
import '../../../../l10n/l10n.dart';
import '../expense_copy.dart';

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
/// The spec draws it as the New expense sheet grown to full height, in the
/// same order: the amount ("was ₹120 · tap to change"), "What was it?", the
/// most used categories with More, Paid (Now | Pay later and which tab),
/// then what the expense does: today's platform with it outlined, or for an
/// earlier day what it takes from the days left. Details follow: Budget as
/// chips, tags and the receipt. Date and time share the chip at the top; a
/// day other than today has no time unless one is set. Close is the only
/// other exit, and the one filled button saves. The budget defaults to the
/// active one (a duplicate keeps its source's unless that one doesn't cover
/// today), drives the currency, and the date must fall inside its period.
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

  /// The form's clock: what today is for the date chip, the budget's
  /// dates and a duplicate's day. Tests fix it so the form never changes
  /// with the calendar.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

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

  /// Null: no time of day (an earlier day's expense, unless one is set).
  TimeOfDay? _time;

  /// The new expense's date and time defaults have been applied.
  bool _defaultsApplied = false;

  /// The expense being edited as it was saved, for "was ₹120" and what the
  /// change does to today.
  ExpenseEntity? _original;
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
    if (!_isEditing) bloc.add(const ExpenseInitialize());
    // The engine's input for the active budget (what the expense does) and
    // the most used categories, as the New expense sheet ranks them.
    bloc.add(const ExpenseLoadQuickAdd());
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
    // The keyboard stays folded until the amount is tapped, unless there
    // is no amount yet.
    if (!_isEditing && !_isDuplicating && _amountController.text.isEmpty) {
      requestFocusAfterTransition(context, _amountFocus);
    }
    _amountFocus.addListener(_onAmountFocus);
    _noteController.addListener(_onTextChanged);
    _amountController.addListener(_onTextChanged);
  }

  void _onAmountFocus() {
    if (mounted) setState(() {});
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
      title: _isEditing
          ? context.l10n.expenseDiscardChangesTitle
          : context.l10n.addDiscardTitle,
      message: _isEditing
          ? context.l10n.expenseDiscardChangesMessage
          : context.l10n.addDiscardMessage,
      confirmLabel: context.l10n.commonDiscard,
      cancelLabel: context.l10n.commonKeepEditing,
      isDestructive: true,
    );
    if (discard && mounted) _close();
  }

  @override
  void dispose() {
    _amountFocus.removeListener(_onAmountFocus);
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
        _chooseOnlyTab();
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
    _chooseOnlyTab();
  }

  /// With Pay later on and no tab chosen, a lone tab that fits is chosen.
  void _chooseOnlyTab() {
    if (!_payLater || _tabId != null) return;
    final id = TabSelector.onlyChoice(_tabs, _selectedBudget?.currency);
    if (id != null) setState(() => _tabId = id);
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
    return L10n.current.expenseTabCurrency(tab.name, tab.currency);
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
    final now = ExpenseFormScreen.clock();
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
      _time = expense.hasTime
          ? TimeOfDay(hour: expense.time.hour, minute: expense.time.minute)
          : null;
      _original = expense;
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
      title: context.l10n.expenseCountInTitle(budget.currency),
      message: context.l10n.expenseCountInMessage(
        budget.name,
        budget.currency,
        shown,
      ),
      confirmLabel: context.l10n.expenseSaveIn(budget.currency),
      cancelLabel: context.l10n.expenseGoBack,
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
        ? context.l10n.expenseChooseCategoryError
        : null;
    final dateError =
        ExpenseValidator.validateDate(_date) ?? _validateDateInBudget(_date);
    final budgetError = _selectedBudgetId == null
        ? context.l10n.expenseChooseBudgetError
        : null;
    final tabError = _payLater && _tabId == null
        ? context.l10n.addChooseTab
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
    final now = ExpenseFormScreen.clock();
    final expenseDate = _date ?? now;
    // No time set: the day's midnight, marked as having no time.
    final time = _time;
    final expenseTime = DateTime(
      expenseDate.year,
      expenseDate.month,
      expenseDate.day,
      time?.hour ?? 0,
      time?.minute ?? 0,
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
      hasTime: time != null,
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
        (_isEditing || _defaultsApplied) &&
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
    AppSnack.showOn(messenger, L10n.current.expenseChangesSaved);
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        // Duplicate is a new expense, dated today, without the receipt.
        title: Text(_isEditing ? context.l10n.expenseEditTitle : AddCopy.title),
        leading: IconButton(
          tooltip: AddCopy.close,
          icon: const Icon(Icons.close_rounded),
          onPressed: _requestClose,
        ),
        actions: [
          if (_date != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
              child: Center(child: _whenChip()),
            ),
        ],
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
                      ? ExpenseCopy.openFailed
                      : ExpenseCopy.saveFailed),
              actionLabel: context.l10n.commonRetry,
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

          // A new expense starts today at the time it was opened; quick
          // add's earlier day comes without a time (none is invented).
          if (!_isEditing && !_defaultsApplied && state.initialDate != null) {
            setState(() {
              _defaultsApplied = true;
              _date ??= state.initialDate;
              final at = state.initialTime;
              if (at != null && DateUtils.isSameDay(_date, at)) {
                _time = TimeOfDay(hour: at.hour, minute: at.minute);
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

          const side = EdgeInsets.symmetric(horizontal: 20);
          return AbsorbPointer(
            absorbing: isSaving || _justSaved,
            child: Form(
              key: _formKey,
              child: AppPageBody(
                padding: EdgeInsets.zero,
                builder: (context, padding) => ListView(
                  padding: padding.copyWith(bottom: AppSpacing.lg),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    if (_dateError != null)
                      Padding(
                        key: _dateKey,
                        padding: side,
                        child: FormFieldError(message: _dateError!),
                      )
                    else
                      SizedBox(key: _dateKey),
                    // The amount, then "was ₹120 · tap to change".
                    KeyedSubtree(key: _amountKey, child: _amountField(theme)),
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: side,
                      child: AddDescriptionField(
                        controller: _noteController,
                        fieldKey: const Key('expenseNoteField'),
                        past: state.pastDescriptions,
                        loading:
                            state.quickAddLoad == QuickAddLoad.loading ||
                            state.quickAddLoad == QuickAddLoad.idle,
                        categories: state.categories,
                        categoryId: _selectedCategoryId,
                        onCategory: (id) => setState(() {
                          _selectedCategoryId = id;
                          if (id != null) _categoryError = null;
                        }),
                      ),
                    ),
                    KeyedSubtree(
                      key: _categoryKey,
                      child: _categoryChoice(context, state),
                    ),
                    KeyedSubtree(
                      key: _paidKey,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: _buildPaidChoice(),
                      ),
                    ),
                    ?_effect(state),
                    const SizedBox(height: AppSpacing.lg),
                    Padding(padding: side, child: _details(theme)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      // One filled button, lifted above the keyboard while it is open.
      bottomNavigationBar: BlocBuilder<ExpenseBloc, ExpenseState>(
        buildWhen: (a, b) => a.isBusy != b.isBusy,
        builder: (context, state) => AppFormActionBar(
          // A spinner while saving and a brief check mark once saved, so
          // the confirmation shows without a dialog.
          child: ListenableBuilder(
            listenable: _amountController,
            builder: (context, _) => PrimaryButton(
              buttonKey: const Key('saveExpenseButton'),
              onPressed: _save,
              isLoading: state.isBusy,
              isDone: _justSaved,
              label: _isEditing
                  ? context.l10n.expenseSaveChanges
                  : AddCopy.save(
                      double.tryParse(_amountController.text.trim()) ?? 0,
                      _selectedBudget?.currency,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// The date chip at the top: "Today, 1:10 PM", or "Mon 7 Dec" for an
  /// earlier day without a time. It opens the date and time.
  Widget _whenChip() {
    final date = _date!;
    final now = ExpenseFormScreen.clock();
    final day = AddCopy.dateChip(date, now);
    final time = _time;
    final at = time == null
        ? null
        : AppDates.time(
            context,
            DateTime(date.year, date.month, date.day, time.hour, time.minute),
          );
    final label = at == null ? day : context.l10n.expenseDayTime(day, at);
    return AddChip(
      key: const Key('expenseWhenChip'),
      label: label,
      semanticsLabel: at == null
          ? context.l10n.expenseWhenNoTime(AddCopy.spokenDay(date, now))
          : context.l10n.expenseWhenLabel(label.toLowerCase()),
      icon: Icons.calendar_today_outlined,
      compact: true,
      onTap: _pickWhen,
    );
  }

  /// The date and the time in one sheet. Another day than today drops the
  /// clock time (none is invented); today starts at now.
  Future<void> _pickWhen() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await AppBottomSheet.show<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          void update(VoidCallback change) {
            setState(change);
            setSheet(() {});
          }

          final today = DateUtils.isSameDay(_date, ExpenseFormScreen.clock());
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHeader(title: context.l10n.expenseDateAndTime),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExpenseDatePicker(
                      date: _date,
                      budget: _selectedBudget,
                      errorText: _dateError,
                      onChanged: (date) => update(() {
                        final wasToday = DateUtils.isSameDay(
                          _date,
                          ExpenseFormScreen.clock(),
                        );
                        _date = date;
                        _dateError = null;
                        final isToday = DateUtils.isSameDay(
                          date,
                          ExpenseFormScreen.clock(),
                        );
                        if (!isToday && wasToday) _time = null;
                        if (isToday && _time == null) {
                          _time = TimeOfDay.fromDateTime(
                            ExpenseFormScreen.clock(),
                          );
                        }
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ExpenseTimePicker(
                      time: _time,
                      onChanged: (t) => update(() => _time = t),
                    ),
                    if (_time != null && !today)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: LineTextLink(
                          key: const Key('clearExpenseTime'),
                          label: context.l10n.expenseNoTime,
                          onTap: () => update(() => _time = null),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The big amount: the keyboard stays folded until it is tapped. An edit
  /// says what it was.
  Widget _amountField(ThemeData theme) {
    final typography = context.appTypography;
    final currency = _selectedBudget?.currency;
    final hasError = _amountError != null;
    final color = hasError
        ? context.tone(AppTone.critical).accent
        : theme.colorScheme.onSurface;
    final figure = typography.addAmount.copyWith(
      color: color,
      letterSpacing: -1.56,
    );
    final original = _original;
    final focused = _amountFocus.hasFocus;
    final String? under;
    if (focused) {
      under = null;
    } else if (_isEditing && original != null && currency != null) {
      final was = AppMoney.format(original.amount, currency: currency);
      final now = double.tryParse(_amountController.text.trim());
      under = now == original.amount
          ? context.l10n.expenseTapToChange
          : context.l10n.expenseWasTapToChange(was);
    } else {
      under = _amountController.text.trim().isEmpty
          ? null
          : context.l10n.expenseTapToChange;
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AppAmountField(
            key: const Key('expenseAmountField'),
            controller: _amountController,
            focusNode: _amountFocus,
            currency: currency,
            hintText: '0',
            bare: (
              figure: figure,
              symbol: AppTypography.figureAt(
                typography.addAmount,
                size: 26,
              ).copyWith(color: color),
            ),
            errorText: _amountError,
            // Checked on save; typing only clears the message.
            onChanged: (_) => setState(() => _amountError = null),
          ),
        ),
        if (under != null)
          // "tap to change" does what it says; the field itself is only as
          // wide as the figure.
          ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _amountFocus.requestFocus,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Text(
                  under,
                  key: const Key('expenseAmountWas'),
                  style: LineType.meta.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// The most used categories as ink chips with More, as the New expense
  /// sheet draws them.
  Widget _categoryChoice(BuildContext context, ExpenseState state) {
    final theme = Theme.of(context);
    final bloc = context.read<ExpenseBloc>();
    final loaded = state.categories.isNotEmpty;
    final usable = [
      for (final c in state.categories)
        if (!c.isArchived || c.id == _selectedCategoryId) c,
    ];
    final ranked = state.frequentCategories.isNotEmpty
        ? [
            for (final c in state.frequentCategories)
              if (!c.isArchived) c,
          ]
        : usable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.categoriesFailed && !loaded)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.expenseCategoriesFailed,
                    style: LineType.body.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                LineTextLink(
                  label: context.l10n.commonRetry,
                  onTap: () => bloc.add(const ExpenseLoadCategories()),
                ),
              ],
            ),
          )
        else
          AddCategoryChoice(
            keyPrefix: 'form',
            loaded: loaded,
            frequent: ranked,
            all: usable,
            selectedId: _selectedCategoryId,
            onSelected: (id) {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() {
                _selectedCategoryId = id;
                _categoryError = null;
              });
            },
            onMore: () async {
              // Every category, most used first; an archived one the
              // expense is in stays offered, last.
              final ranking = state.categoryRanking;
              final all = ranking.all.isEmpty ? usable : ranking.all;
              final id = await CategoryChooserSheet.show(
                context,
                categories: [
                  ...all,
                  for (final c in usable)
                    if (!all.any((a) => a.id == c.id)) c,
                ],
                used: ranking.all.isEmpty ? 0 : ranking.used.length,
                selectedId: _selectedCategoryId,
              );
              if (id == null || !mounted) return;
              setState(() {
                _selectedCategoryId = id;
                _categoryError = null;
              });
            },
          ),
        if (_categoryError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FormFieldError(message: _categoryError!),
          ),
      ],
    );
  }

  /// What the expense does, before it is saved, when it is in the budget
  /// the engine has open: today's platform with it outlined (an edit moves
  /// today by new − old), or for an earlier day what it takes from the
  /// days left. Null for a bill payment, another budget, or a future day.
  Widget? _effect(ExpenseState state) {
    final input = state.quickAddInput;
    if (input == null || _isBillPayment) return null;
    if (_selectedBudget?.id != input.budgetId) return null;
    final date = _date ?? state.initialDate;
    if (date == null) return null;
    final today = DateUtils.dateOnly(input.today);
    final day = DateUtils.dateOnly(date);
    if (day.isAfter(today)) return null;
    final before = _calculator.calculate(input);
    if (!before.isRunning) return null;

    final money = MoneyMath.forCurrency(input.currency);
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    // What the edited expense already counts in this budget.
    var oldToday = 0.0;
    var oldEarlier = 0.0;
    final original = _original;
    if (_isEditing &&
        original != null &&
        original.budgetId == input.budgetId &&
        original.billId == null) {
      final was = DateUtils.dateOnly(original.date);
      if (was == today) {
        oldToday = original.amount;
      } else if (!was.isAfter(today) &&
          !was.isBefore(DateUtils.dateOnly(input.startDate))) {
        oldEarlier = original.amount;
      }
    }
    final isToday = day == today;
    final newToday = isToday ? amount : 0.0;
    final newEarlier = isToday ? 0.0 : amount;
    final todayChange = money.subtract(newToday, oldToday);

    if (isToday && oldEarlier == 0) {
      final after = _calculator.preview(input, draftToday: todayChange);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: TodayImpact(
          before: before,
          after: after,
          draft: _isEditing ? todayChange : amount,
          // Not a live region (it changes on every character); the
          // crossing is said once.
          announceCrossing: true,
        ),
      );
    }
    final earlierChange = money.subtract(newEarlier, oldEarlier);
    final after = _calculator.calculate(
      _withSpending(
        input,
        period: money.toAmount(
          money.toUnits(todayChange) + money.toUnits(earlierChange),
        ),
        today: todayChange,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: _EarlierDay(
        day: day,
        today: today,
        change: earlierChange,
        before: before,
        after: after,
      ),
    );
  }

  /// [input] with [period] more spent in the period, [today] of it today.
  static SafeToSpendInput _withSpending(
    SafeToSpendInput input, {
    required double period,
    required double today,
  }) {
    final money = MoneyMath.forCurrency(input.currency);
    return SafeToSpendInput(
      budgetId: input.budgetId,
      budgetName: input.budgetName,
      currency: input.currency,
      startDate: input.startDate,
      endDate: input.endDate,
      today: input.today,
      budgetAmount: input.budgetAmount,
      periodSpent: money.toAmount(
        money.toUnits(input.periodSpent) + money.toUnits(period),
      ),
      todaySpent: money.toAmount(
        money.toUnits(input.todaySpent) + money.toUnits(today),
      ),
      committedSpentInPeriod: input.committedSpentInPeriod,
      committedSpentToday: input.committedSpentToday,
      commitments: input.commitments,
      currencyExcluded: input.currencyExcluded,
      unlinked: input.unlinked,
      reservedAmount: input.reservedAmount,
      savingsTarget: input.savingsTarget,
      thresholds: input.thresholds,
    );
  }

  /// "Details": Budget as chips, tags and the receipt.
  Widget _details(ThemeData theme) {
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: LineType.meta.copyWith(
          fontWeight: FontWeight.w600,
          color: muted,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.expenseDetails,
            style: LineType.heading.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        label(context.l10n.commonBudget),
        KeyedSubtree(key: _budgetKey, child: _buildBudgetPicker()),
        const SizedBox(height: AppSpacing.lg),
        label(context.l10n.activitySheetTags),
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
      ],
    );
  }

  void _chooseBudget(String id) {
    if (id == _selectedBudgetId) return;
    setState(() {
      _selectedBudgetId = id;
      _budgetError = null;
      _dateError = null;
    });
    // What the expense does follows the chosen budget.
    context.read<ExpenseBloc>().add(ExpenseLoadQuickAdd(budgetId: id));
  }

  Widget _buildBudgetPicker() {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    if (_loadingBudgets) {
      return Shimmer(
        semanticsLabel: context.l10n.activityMenuLoadingBudgets,
        child: Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final w in [112.0, 96.0])
              SkeletonBox(width: w, height: 48, radius: LineShapes.round),
          ],
        ),
      );
    }
    if (_budgetsFailed) {
      return Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.expenseBudgetsFailed,
              style: LineType.body.copyWith(color: muted),
            ),
          ),
          LineTextLink(label: context.l10n.commonRetry, onTap: _loadBudgets),
        ],
      );
    }
    if (_budgets.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.expenseCreateBudgetFirst,
              style: LineType.body.copyWith(color: muted),
            ),
          ),
          LineTextLink(
            label: context.l10n.expenseCreate,
            onTap: () async {
              await context.pushUnique('/app/budgets/create');
              if (mounted) _loadBudgets();
            },
          ),
        ],
      );
    }
    // With budgets in more than one currency, each says which it uses.
    final showCurrency = _budgets.map((b) => b.currency).toSet().length > 1;
    final budget = _selectedBudget;
    final now = ExpenseFormScreen.clock();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: context.l10n.commonBudget,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final b in _budgets)
                AddChip(
                  key: Key('formBudget_${b.id}'),
                  label: showCurrency ? '${b.name} · ${b.currency}' : b.name,
                  selected: b.id == _selectedBudgetId,
                  onTap: () => _chooseBudget(b.id),
                ),
            ],
          ),
        ),
        if (budget != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              context.l10n.expenseBudgetDates(
                AppDates.span(budget.startDate, budget.endDate, now: now),
              ),
              style: LineType.meta.copyWith(color: muted),
            ),
          ),
        if (_budgetError != null) FormFieldError(message: _budgetError!),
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
            title: context.l10n.expenseDifferentCurrency,
            message: context.l10n.expenseDifferentCurrencyMessage(
              budget.name,
              budget.currency,
            ),
          ),
        ],
      ],
    );
  }

  /// "Paid": Now (default) or Pay later, which reveals "Which tab".
  Widget _buildPaidChoice() {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AddPaidChoice(
          keyPrefix: 'form',
          payLater: _payLater,
          laterEnabled: !_isBillPayment,
          onChanged: _setPayLater,
        ),
        if (_isBillPayment)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              context.l10n.expenseBillNoTab,
              style: LineType.meta.copyWith(color: muted),
            ),
          ),
        AppFadeSwap(
          child: _payLater
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExcludeSemantics(
                        child: Text(
                          context.l10n.expenseWhichTab,
                          style: LineType.meta.copyWith(
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TabSelector(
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
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// An earlier day's expense: it comes out of what is left for the rest of
/// the period, so today's amount moves now. Says how much and why, then
/// today's amount (was → now), what is left today, and tomorrow.
class _EarlierDay extends StatelessWidget {
  final DateTime day;
  final DateTime today;

  /// How much more the earlier day now spends (less when negative).
  final double change;
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;

  const _EarlierDay({
    required this.day,
    required this.today,
    required this.change,
    required this.before,
    required this.after,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final code = after.currency;
    final dayName = AppDates.weekday(day, now: today);
    final money = MoneyMath.forCurrency(code);
    final drop = money.subtract(
      before.dailySafeToSpend,
      after.dailySafeToSpend,
    );
    final days = before.remainingDays;
    final t = context.l10n;
    final String why;
    if (change == 0 || drop == 0) {
      why = t.expenseEarlierStays(
        dayName,
        before.budgetName,
        LineCopy.safeFull(after.dailySafeToSpend, code),
      );
    } else {
      final by = CurrencyFormatter.format(
        drop.abs(),
        code: code,
        decimalDigits: CurrencyFormatter.decimalDigitsFor(code),
      );
      final spread = LineCopy.amount(change.abs(), code);
      why = drop > 0
          ? t.expenseEarlierDrops(days, dayName, before.budgetName, by, spread)
          : t.expenseEarlierRises(days, dayName, before.budgetName, by, spread);
    }
    final tomorrow = AddCopy.tomorrowFigure(after);
    final rows = <(String, String?, String)>[
      (
        t.expenseTodaysAmount,
        drop == 0 ? null : LineCopy.safeFull(before.dailySafeToSpend, code),
        LineCopy.safeFull(after.dailySafeToSpend, code),
      ),
      (
        after.overToday > 0 ? t.expenseOverToday : t.expenseLeftToday,
        null,
        AddCopy.figure(after),
      ),
      if (tomorrow != null) (AddCopy.tomorrow, null, tomorrow),
    ];
    return Semantics(
      key: const Key('earlierDayEffect'),
      container: true,
      explicitChildNodes: true,
      label: AddCopy.previewLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.line.raised,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  t.expenseEarlierDay,
                  style: LineType.rowTitle.copyWith(color: ink),
                ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 34 * 15),
                child: Text(why, style: LineType.body.copyWith(color: muted)),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final (i, (k, was, now)) in rows.indexed)
                MergeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : Border(top: BorderSide(color: context.line.hair)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              k,
                              style: LineType.body.copyWith(
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                          ),
                          if (was != null) ...[
                            Text(
                              t.expenseWasArrow(was),
                              semanticsLabel: t.expenseWasNow(was),
                              style: LineType.meta.copyWith(color: muted),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            now,
                            style: LineType.body.copyWith(
                              fontWeight: FontWeight.w700,
                              color: ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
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
