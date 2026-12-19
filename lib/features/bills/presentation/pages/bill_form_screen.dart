import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_amount_field.dart';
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
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../../../settings/domain/entities/settings_failure.dart';
import '../../../settings/domain/usecases/load_settings_usecase.dart';
import '../../domain/entities/bill_entity.dart';
import '../../domain/entities/bill_enums.dart';
import '../../../expenses/presentation/widgets/form_field_error.dart';
import '../../domain/validators/bill_validator.dart';
import '../bloc/bill_bloc.dart';
import '../bloc/bill_event.dart';
import '../bloc/bill_state.dart';
import 'bill_budget_link.dart';
import 'bill_widgets.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_disclosure.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/notifications/notification_permission_notice.dart';
import '../../../../core/constants/app_copy.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../widgets/bill_parts.dart';
import '../../../../l10n/l10n.dart';

/// Add/Edit bill (the spec's short form with safe defaults).
///
/// Everything a bill needs on one screen, in reading order: the name (with
/// common bills as chips that also set the category), the amount and the
/// due date side by side (stacked from 1.5× text), Repeats (Monthly on a
/// new bill), Set aside from (the active budget on a new bill), and under
/// them what the bill does to Today's Safe Spending. Reminder, category,
/// time and note fold into one row that states its values.
///
/// A new bill has no due date until one is picked, so a blank form never
/// warns that its reminder has passed. A budget can only set a bill aside
/// when it is due within its dates, so budgets that end before the due
/// date can't be picked for a new bill (the reason is said under them).
///
/// A bill is only set aside from a budget in its own currency, so picking
/// a budget in another currency switches the bill to it: silently on
/// create (with a helper saying so), after a confirmation on edit, where
/// the amount was entered in the old currency. The save button is pinned
/// to the bottom, above the keyboard. Closing with unsaved input asks
/// first.
class BillFormScreen extends StatefulWidget {
  final String? billId;

  const BillFormScreen({super.key, this.billId});

  /// "Now", for the due date's defaults, the reminder and today's amount;
  /// replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<BillFormScreen> createState() => _BillFormScreenState();
}

/// A common bill: the chip's words, its icon and the category it sets.
typedef _CommonBill = (String name, IconData icon, BillCategory category);

class _BillFormScreenState extends State<BillFormScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _intervalController = TextEditingController(text: '1');
  final _dueDateKey = GlobalKey();

  /// Each named by its category, in the app's language; the first field
  /// (English) only keys its chip.
  static const List<_CommonBill> _commonBills = [
    ('Rent', Icons.home_rounded, BillCategory.rent),
    ('Electricity', Icons.bolt_rounded, BillCategory.electricity),
    ('Internet', Icons.wifi_rounded, BillCategory.internet),
    ('Phone', Icons.phone_iphone_rounded, BillCategory.phone),
    ('Insurance', Icons.shield_outlined, BillCategory.insurance),
  ];

  String? _titleError;
  String? _amountError;
  String? _dueDateError;
  String? _intervalError;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  BillCategory _selectedCategory = BillCategory.other;

  /// The category was picked by hand (or by a common bill), so the name no
  /// longer guesses it.
  bool _categoryChosen = false;

  /// New bills repeat monthly by default: rent saved untouched comes back.
  bool _isRecurring = true;
  RecurrenceType _recurrenceType = RecurrenceType.monthly;
  int _recurrenceInterval = 1;
  bool _reminderEnabled = true;
  int _reminderOffsetDays = 1;
  String _currency = 'INR';
  BillEntity? _original;
  bool _populated = false;

  /// [_signature] when the form was filled in, to tell an edit apart.
  String? _baseline;
  bool _lastDirty = false;
  bool _justSaved = false;

  List<BudgetEntity> _budgets = const [];
  String? _activeBudgetId;
  bool _loadingBudgets = true;
  bool _budgetsFailed = false;
  String? _budgetId;

  /// The budget was picked by hand, so the default no longer follows the
  /// due date.
  bool _budgetChosen = false;

  /// The engine's input per budget, for the effect under the choices.
  final Map<String, SafeToSpendInput?> _inputs = {};
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());
  static const _enumerator = BillOccurrenceEnumerator();

  /// Set when picking a budget switched the bill's currency.
  String? _currencyNote;

  /// The currency was chosen by hand (a bill not linked to a budget), so the
  /// settings currency no longer replaces it.
  bool _currencyChosen = false;

  final FocusNode _titleFocus = FocusNode();

  bool get _isEditing => widget.billId != null;

  DateTime get _today {
    final now = BillFormScreen.clock();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _loadCurrency();
    _loadBudgets();
    if (_isEditing) {
      context.read<BillBloc>().add(BillLoadById(widget.billId!));
    } else {
      // No due date until one is picked: a blank form has no reminder to
      // warn about.
      _baseline = _signature();
      // Keyboard after the page has settled, not during the transition.
      requestFocusAfterTransition(context, _titleFocus);
    }
    for (final c in [
      _titleController,
      _amountController,
      _noteController,
      _intervalController,
    ]) {
      c.addListener(_onTextChanged);
    }
    _titleController.addListener(_guessCategory);
  }

  void _onTextChanged() {
    final dirty = _isDirty;
    if (dirty != _lastDirty && mounted) setState(() => _lastDirty = dirty);
  }

  /// The category from a common name ("Electricity bill" → Electricity),
  /// until one is picked by hand.
  void _guessCategory() {
    if (_categoryChosen) return;
    final guess = guessBillCategory(_titleController.text);
    if (guess != _selectedCategory && mounted) {
      setState(() => _selectedCategory = guess);
    }
  }

  // The currency counts only when chosen by hand: otherwise it follows the
  // settings or the budget picked.
  String _signature() => [
    if (_currencyChosen) _currency,
    _titleController.text.trim(),
    _amountController.text.trim(),
    _noteController.text.trim(),
    _intervalController.text.trim(),
    _dueDate?.toIso8601String(),
    _dueTime == null ? null : '${_dueTime!.hour}:${_dueTime!.minute}',
    if (_categoryChosen || _isEditing) _selectedCategory.name,
    _isRecurring,
    _recurrenceType.name,
    _reminderEnabled,
    _reminderOffsetDays,
    if (_budgetChosen || _isEditing) _budgetId,
  ].join('|');

  /// Whether leaving now would lose something the person entered. An edit
  /// still loading has nothing to lose.
  bool get _isDirty {
    if (_justSaved) return false;
    final baseline = _baseline;
    return baseline != null && _signature() != baseline;
  }

  Future<void> _requestClose() async {
    if (!_isDirty) return _close();
    FocusManager.instance.primaryFocus?.unfocus();
    final discard = await ConfirmationDialog.show(
      context: context,
      title: _isEditing
          ? context.l10n.billDiscardChangesTitle
          : context.l10n.billDiscardTitle,
      message: _isEditing
          ? context.l10n.billChangesNotSaved
          : context.l10n.billEntryNotSaved,
      confirmLabel: context.l10n.commonDiscard,
      cancelLabel: context.l10n.commonKeepEditing,
      isDestructive: true,
    );
    if (discard && mounted) _close();
  }

  Future<void> _loadCurrency() async {
    try {
      final result = await getIt<LoadSettingsUseCase>()();
      if (result case SettingsSuccess(:final data)) {
        // A budget picked meanwhile already set the currency.
        if (mounted && !_populated && _budgetId == null && !_currencyChosen) {
          setState(() => _currency = data.currencyCode);
        }
      }
    } catch (e) {
      // Keep the default currency.
      debugPrint('[error] Loading the currency setting: $e');
    }
  }

  Future<void> _loadBudgets() async {
    setState(() {
      _loadingBudgets = true;
      _budgetsFailed = false;
    });
    try {
      final useCase = getIt<ManageBudgetUseCase>();
      final budgets = await useCase.getAll();
      String? activeId;
      try {
        activeId = await useCase.activeBudgetId();
      } catch (e) {
        debugPrint('[error] Reading the active budget for a bill: $e');
      }
      if (!mounted) return;
      setState(() {
        _budgets = budgets;
        _activeBudgetId = activeId;
        _loadingBudgets = false;
      });
      _applyDefaultBudget();
      final active = activeId;
      if (active != null) unawaited(_loadInput(active));
    } catch (e) {
      debugPrint('[error] Loading budgets for the bill form: $e');
      if (!mounted) return;
      setState(() {
        _loadingBudgets = false;
        _budgetsFailed = true;
      });
    }
  }

  /// The engine's input for [budgetId], once.
  Future<void> _loadInput(String budgetId) async {
    if (_inputs.containsKey(budgetId)) return;
    if (!getIt.isRegistered<GetSafeToSpendUseCase>()) return;
    _inputs[budgetId] = null;
    try {
      final input = await getIt<GetSafeToSpendUseCase>().inputFor(
        budgetId: budgetId,
        referenceDate: BillFormScreen.clock(),
      );
      if (mounted) setState(() => _inputs[budgetId] = input);
    } catch (e) {
      debugPrint('[error] Reading today’s amount for a bill: $e');
    }
  }

  /// The budgets offered under "Set aside from".
  List<BudgetEntity> get _options => BillBudgetLink.pickerOptions(
    _budgets,
    currentId: _original?.budgetId,
    today: _today,
  );

  /// Whether [budget] can't set this bill aside: it ends before the due
  /// date. The bill's saved link is never disabled.
  bool _endsBeforeDue(BudgetEntity budget) {
    final due = _dueDate;
    if (due == null || budget.id == _original?.budgetId) return false;
    return due.dateOnly.isAfter(budget.endDate.dateOnly);
  }

  /// A new bill is linked to the active budget, unless it ends before the
  /// bill is due; until the budget is picked by hand.
  void _applyDefaultBudget() {
    if (_isEditing || _budgetChosen || _loadingBudgets) return;
    final active = _options.where((b) => b.id == _activeBudgetId);
    final target = active.isNotEmpty && !_endsBeforeDue(active.first)
        ? active.first.id
        : null;
    if (target == _budgetId) return;
    _onBudgetPicked(target, byHand: false);
  }

  /// The budget id to save. While budgets are unknown (loading or failed)
  /// the bill keeps its link; once loaded, a link to a budget that no longer
  /// exists is dropped rather than written back.
  String? get _budgetIdToSave {
    if (_budgetId == null || _loadingBudgets || _budgetsFailed) {
      return _budgetId;
    }
    return _budgets.any((b) => b.id == _budgetId) ? _budgetId : null;
  }

  Future<void> _onBudgetPicked(String? id, {bool byHand = true}) async {
    if (byHand) _budgetChosen = true;
    if (id != null) unawaited(_loadInput(id));
    if (id == null) {
      setState(() {
        _budgetId = null;
        _currencyNote = null;
      });
      return;
    }
    final budget = _budgets.firstWhere((b) => b.id == id);
    final note = context.l10n.billAmountInCurrency(
      budget.currency,
      budget.name,
    );
    if (budget.currency == _currency) {
      setState(() {
        _budgetId = id;
        _currencyNote = null;
      });
      return;
    }
    if (!_isEditing) {
      setState(() {
        _budgetId = id;
        _currency = budget.currency;
        _currencyNote = note;
      });
      return;
    }

    final amount = _amountController.text.trim();
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: context.l10n.billChangeCurrencyTitle(budget.currency),
      message: amount.isEmpty
          ? context.l10n.billChangeCurrencyEmpty(budget.currency)
          : context.l10n.billChangeCurrencyAmount(amount, budget.currency),
      confirmLabel: context.l10n.billChangeTo(budget.currency),
    );
    if (!mounted) return;
    if (confirmed) {
      setState(() {
        _budgetId = id;
        _currency = budget.currency;
        _currencyNote = note;
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _titleFocus.dispose();
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  void _populateFromBill(BillEntity bill) {
    setState(() {
      _original = bill;
      _populated = true;
      _categoryChosen = true;
      _budgetChosen = true;
      _titleController.text = bill.title;
      // Every saved decimal, so OMR 12.125 is not edited back as 12.13.
      _amountController.text = MoneyInput.forInput(bill.amount);
      _noteController.text = bill.note ?? '';
      _dueDate = bill.dueDate;
      if (bill.dueTime != null) {
        _dueTime = TimeOfDay(
          hour: bill.dueTime!.hour,
          minute: bill.dueTime!.minute,
        );
      }
      _selectedCategory = bill.category;
      _isRecurring = bill.isRecurring;
      _recurrenceType = bill.recurrenceType == RecurrenceType.none
          ? RecurrenceType.monthly
          : bill.recurrenceType;
      _recurrenceInterval = bill.recurrenceInterval;
      _intervalController.text = '${bill.recurrenceInterval}';
      _reminderEnabled = bill.reminderEnabled;
      _reminderOffsetDays = bill.reminderOffsetDays;
      _currency = bill.currency;
      _budgetId = bill.budgetId;
      _baseline = _signature();
    });
    final effect = bill.budgetId ?? _activeBudgetId;
    if (effect != null) unawaited(_loadInput(effect));
  }

  String? _validateTitle() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return ValidationCopy.billNameEmpty;
    if (title.length > BillValidator.maxTitleLength) {
      return ValidationCopy.nameTooLong(BillValidator.maxTitleLength);
    }
    return null;
  }

  String? _validateAmount() {
    final text = _amountController.text.trim();
    if (text.isEmpty) return ValidationCopy.amountEmpty;
    final value = double.tryParse(text);
    if (value == null) return ValidationCopy.amountInvalid;
    if (value <= 0) return ValidationCopy.amountNotPositive;
    if (!MoneyMath.isWithinLimit(value)) {
      return ValidationCopy.amountTooLarge;
    }
    // The currency's minor units, never fewer than two (OMR three).
    return MoneyInput.decimalsError(text, _currency);
  }

  /// The repeat interval as typed. An empty or zero field used to be ignored,
  /// saving the previous interval while the field showed something else.
  String? _validateInterval() {
    if (!_isRecurring) return null;
    final n = int.tryParse(_intervalController.text.trim());
    if (n == null || n < 1) return context.l10n.billIntervalHint;
    _recurrenceInterval = n;
    return null;
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();

    final titleError = _validateTitle();
    final amountError = _validateAmount();
    final dueDateError = _dueDate == null
        ? context.l10n.billDueDateRequired
        : null;
    final intervalError = _validateInterval();
    setState(() {
      _titleError = titleError;
      _amountError = amountError;
      _dueDateError = dueDateError;
      _intervalError = intervalError;
    });
    if (titleError != null || amountError != null || intervalError != null) {
      return;
    }
    if (dueDateError != null) {
      final ctx = _dueDateKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: AppMotion.respectReducedMotion(ctx, AppMotion.medium),
          curve: AppMotion.standardCurve,
        );
      }
      return;
    }

    context.read<BillBloc>().add(
      _isEditing ? BillUpdate(_draft()!) : BillCreate(_draft()!),
    );
  }

  /// The bill as the form stands, or null without a due date or a valid
  /// amount.
  BillEntity? _draft() {
    final due = _dueDate;
    final amount = double.tryParse(_amountController.text.trim());
    if (due == null || amount == null || amount <= 0) return null;
    final now = BillFormScreen.clock();
    return BillEntity(
      id: _isEditing ? widget.billId! : _newBillId,
      title: _titleController.text.trim(),
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      amount: amount,
      currency: _currency,
      category: _selectedCategory,
      budgetId: _budgetIdToSave,
      dueDate: due,
      dueTime: _dueTime != null
          ? DateTime(
              due.year,
              due.month,
              due.day,
              _dueTime!.hour,
              _dueTime!.minute,
            )
          : null,
      isRecurring: _isRecurring,
      recurrenceType: _isRecurring ? _recurrenceType : RecurrenceType.none,
      recurrenceInterval: _isRecurring ? _recurrenceInterval : 1,
      reminderEnabled: _reminderEnabled,
      reminderOffsetDays: _reminderOffsetDays,
      // Editing keeps the bill's payment state and creation time.
      isPaid: _original?.isPaid ?? false,
      paidDate: _original?.paidDate,
      createdAt: _original?.createdAt ?? now,
      updatedAt: now,
    );
  }

  late final String _newBillId = const Uuid().v4();

  Future<void> _pickDueDate() async {
    final now = BillFormScreen.clock();
    final initial = _dueDate ?? now;
    final lastYear = DateTime(now.year - 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      // An unpaid bill can be due long ago; the picker needs it in range.
      firstDate: initial.isBefore(lastYear) ? initial : lastYear,
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: context.l10n.billDueDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _dueDate = picked;
        _dueDateError = null;
      });
      _afterDueChanged();
    }
  }

  /// A new due date can put the linked budget out of reach: a new bill
  /// then falls back to "Not linked" (or back to the active budget while
  /// the link wasn't picked by hand).
  void _afterDueChanged() {
    if (_isEditing) return;
    if (!_budgetChosen) {
      _applyDefaultBudget();
      return;
    }
    final id = _budgetId;
    if (id == null) return;
    final picked = _budgets.where((b) => b.id == id);
    if (picked.isNotEmpty && _endsBeforeDue(picked.first)) {
      _onBudgetPicked(null, byHand: false);
    }
  }

  Future<void> _pickDueTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? BillVisuals.defaultDueTime,
      helpText: context.l10n.billDueTime,
    );
    if (picked != null && mounted) setState(() => _dueTime = picked);
  }

  void _pickCommonBill(_CommonBill bill) {
    final (_, _, category) = bill;
    final name = category.label;
    _titleController.text = name;
    _titleController.selection = TextSelection.collapsed(offset: name.length);
    setState(() {
      _selectedCategory = category;
      _categoryChosen = true;
      _titleError = null;
    });
  }

  void _close() => context.canPop() ? context.pop() : context.go('/app/bills');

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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? context.l10n.billEditTooltip : context.l10n.billsNewBill,
        ),
        leading: IconButton(
          tooltip: context.l10n.commonClose,
          icon: const Icon(Icons.close_rounded),
          onPressed: _requestClose,
        ),
      ),
      body: BlocConsumer<BillBloc, BillState>(
        listener: (context, state) {
          if (state.isBusy) return;
          if (state.status == BillBlocStatus.success) {
            AppHaptics.confirm();
            AppSnack.show(context, state.message ?? context.l10n.billSaved);
            context.read<BillBloc>().add(const BillClearMessage());
            _justSaved = true;
            _close();
          } else if (state.status == BillBlocStatus.error) {
            AppSnack.show(
              context,
              state.message ?? context.l10n.billSaveFailed,
              actionLabel: context.l10n.commonRetry,
              onAction: _save,
            );
            context.read<BillBloc>().add(const BillClearMessage());
          }
          if (_isEditing && !_populated && state.selectedBill != null) {
            _populateFromBill(state.selectedBill!);
          }
        },
        builder: (context, state) {
          if (_isEditing &&
              !_populated &&
              state.status == BillBlocStatus.loading) {
            return const FormSkeleton(rows: 5);
          }
          if (_isEditing &&
              !_populated &&
              state.selectedBill == null &&
              state.status != BillBlocStatus.loading &&
              state.status != BillBlocStatus.initial) {
            return Center(
              child: Text(
                context.l10n.billNotFound,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }

          return AbsorbPointer(
            absorbing: state.isBusy,
            child: AppPageBody(
              builder: (context, padding) => ListView(
                padding: padding,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  TextFormField(
                    key: const Key('billNameField'),
                    controller: _titleController,
                    focusNode: _titleFocus,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: context.l10n.billNameLabel,
                      hintText: context.l10n.billNameHint,
                      errorText: _titleError,
                    ),
                    onChanged: (_) {
                      if (_titleError != null) {
                        setState(() => _titleError = null);
                      }
                    },
                  ),
                  _commonBillChips(),
                  const SizedBox(height: AppSpacing.md),
                  _amountAndDue(context),
                  if (_budgetId == null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: CurrencyPickerField(
                        key: const Key('billCurrencyPicker'),
                        value:
                            availableCurrencies.any((c) => c.code == _currency)
                            ? _currency
                            : null,
                        sheetSubtitle: context.l10n.billCurrencySubtitle,
                        onChanged: (code) => setState(() {
                          _currency = code;
                          _currencyChosen = true;
                          _amountError = null;
                        }),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _repeats(theme),
                  const SizedBox(height: AppSpacing.lg),
                  _setAsideFrom(theme),
                  const SizedBox(height: AppSpacing.md),
                  _effect(theme),
                  const SizedBox(height: AppSpacing.md),
                  AppDisclosure(
                    key: const ValueKey('billMoreOptions'),
                    title: context.l10n.billMoreOptions,
                    summary: _foldSummary(),
                    initiallyExpanded: false,
                    child: _foldBody(theme),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: BlocBuilder<BillBloc, BillState>(
        buildWhen: (a, b) => a.isBusy != b.isBusy,
        builder: (context, state) => AppFormActionBar(
          child: PrimaryButton(
            onPressed: state.isBusy ? null : _save,
            isLoading: state.isBusy,
            icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
            label: _isEditing
                ? context.l10n.billSaveChanges
                : context.l10n.billsAddBill,
          ),
        ),
      ),
    );
  }

  /// Common bills, while a new bill has no name: one tap fills the name
  /// and the category.
  Widget _commonBillChips() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _titleController,
      builder: (context, value, _) {
        if (_isEditing || value.text.trim().isNotEmpty) {
          return const SizedBox.shrink();
        }
        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: context.l10n.billCommonBillsLabel,
          child: SingleChildScrollView(
            key: const Key('billCommonBills'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(top: AppSpacing.smd),
            child: Row(
              children: [
                for (final bill in _commonBills) ...[
                  ActionChip(
                    key: Key('billCommon_${bill.$1}'),
                    avatar: Icon(
                      bill.$2,
                      size: 18,
                      color: AppTheme.chipInk(context, selected: false),
                    ),
                    label: Text(bill.$3.label),
                    onPressed: () => _pickCommonBill(bill),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// The amount and the due date side by side, stacked from 1.5× text so
  /// neither label is cut.
  Widget _amountAndDue(BuildContext context) {
    final amount = AppAmountField(
      controller: _amountController,
      currency: _currency,
      errorText: _amountError,
      onChanged: (_) => setState(() => _amountError = null),
    );
    final due = KeyedSubtree(
      key: _dueDateKey,
      child: _PickerField(
        key: const Key('billDueField'),
        label: context.l10n.billDue,
        icon: Icons.calendar_today_outlined,
        value: _dueDate == null
            ? context.l10n.billPickDate
            : _dueLabel(_dueDate!),
        placeholder: _dueDate == null,
        errorText: _dueDateError,
        onTap: _pickDueDate,
      ),
    );
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >= BillChoice.wrapScale;
    final note = _currencyNote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stacked) ...[
          amount,
          const SizedBox(height: AppSpacing.md),
          due,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: amount),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: due),
            ],
          ),
        if (note != null && _budgetId != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(note, style: _hintStyle(Theme.of(context))),
          ),
      ],
    );
  }

  TextStyle? _hintStyle(ThemeData theme) => theme.textTheme.bodySmall?.copyWith(
    fontSize: 13,
    color: theme.colorScheme.onSurfaceVariant,
  );

  Widget _label(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  /// Once | Weekly | Monthly | Yearly, and the next dates it gives.
  Widget _repeats(ThemeData theme) {
    final selected = _isRecurring ? _recurrenceType : RecurrenceType.none;
    return Column(
      key: const Key('billRepeats'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: _label(theme, context.l10n.billRepeats)),
        BillChoice<RecurrenceType>(
          label: context.l10n.billRepeats,
          options: [
            (value: RecurrenceType.none, label: context.l10n.repeatOnce),
            (value: RecurrenceType.weekly, label: context.l10n.repeatWeekly),
            (value: RecurrenceType.monthly, label: context.l10n.repeatMonthly),
            (value: RecurrenceType.yearly, label: context.l10n.repeatYearly),
          ],
          selected: selected,
          onChanged: (type) => setState(() {
            _isRecurring = type != RecurrenceType.none;
            if (type != RecurrenceType.none) _recurrenceType = type;
            if (!_isRecurring) _intervalError = null;
          }),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppFadeSwap(
          alignment: AlignmentDirectional.topStart,
          child: Text(
            _repeatHint(),
            key: ValueKey(_repeatHint()),
            style: _hintStyle(theme),
          ),
        ),
      ],
    );
  }

  /// "On the 20th: Sun 20 Dec, then 20 Jan, 20 Feb."
  String _repeatHint() {
    final t = context.l10n;
    final due = _dueDate;
    if (due == null) {
      return _isRecurring ? t.billPickDueToSeeNext : t.billPickDue;
    }
    final first = AppDates.weekday(due, now: _today);
    if (!_isRecurring) return t.billOnceOn(first);
    final probe = BillEntity(
      id: '_',
      title: '_',
      amount: 1,
      currency: _currency,
      category: _selectedCategory,
      dueDate: due,
      isRecurring: true,
      recurrenceType: _recurrenceType,
      recurrenceInterval: _recurrenceInterval,
      createdAt: due,
      updatedAt: due,
    );
    final second = probe.nextDueDate;
    final third = probe.copyWith(dueDate: second).nextDueDate;
    String short(DateTime d) => AppDates.day(d, now: _today);
    final lead = switch (_recurrenceType) {
      RecurrenceType.weekly when _recurrenceInterval == 1 => t.billEveryWeekday(
        AppDates.weekdayName(due),
      ),
      RecurrenceType.monthly when _recurrenceInterval == 1 =>
        t.billOnTheDayOfMonth(_ordinal(due.day), '${due.day}'),
      RecurrenceType.yearly when _recurrenceInterval == 1 =>
        t.billEveryDayMonth(AppDates.dayMonth(due)),
      _ => _recurrenceSummary(),
    };
    return t.billRepeatHint(lead, first, short(second), short(third));
  }

  /// "20th": English only (the other languages say the day plainly).
  static String _ordinal(int n) {
    final teen = n % 100 >= 11 && n % 100 <= 13;
    final suffix = teen
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$n$suffix';
  }

  /// The budgets as answers, then "Not linked"; budgets that end before
  /// the bill is due are shown but can't be picked.
  Widget _setAsideFrom(ThemeData theme) {
    final t = context.l10n;
    final header = ExcludeSemantics(
      child: _label(theme, t.billSetAsideFromLabel),
    );
    if (_loadingBudgets) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Shimmer(
            semanticsLabel: t.billLoadingBudgets,
            child: const SkeletonBox(height: 48, radius: AppSpacing.radiusMd),
          ),
        ],
      );
    }
    if (_budgetsFailed) {
      return StatusCard(
        color: theme.colorScheme.error,
        icon: Icons.error_outline_rounded,
        message: _budgetId == null
            ? t.billBudgetsLoadFailed
            : t.billBudgetsLoadFailedKeeps,
        trailing: TextButton(
          onPressed: _loadBudgets,
          child: Text(t.commonRetry),
        ),
      );
    }
    final options = _options;
    if (options.isEmpty) {
      return AppNotice(
        key: const ValueKey('billBudgetPickerEmpty'),
        tone: AppTone.info,
        icon: Icons.account_balance_wallet_outlined,
        title: t.billNoBudgetToLink,
        message: t.billNoBudgetToLinkMessage,
      );
    }
    final today = _today;
    final selected = options.any((b) => b.id == _budgetId) ? _budgetId : null;
    final disabled = {
      for (final b in options)
        if (_endsBeforeDue(b)) b.id,
    };
    final selectedBudget = selected == null
        ? null
        : options.firstWhere((b) => b.id == selected);
    // A link kept from before the budget's currency changed.
    final mismatch =
        selectedBudget != null && selectedBudget.currency != _currency;
    final String? hint;
    if (disabled.isNotEmpty) {
      final names = [
        for (final b in options)
          if (disabled.contains(b.id)) b.name,
      ];
      final ends = options
          .where((b) => disabled.contains(b.id))
          .map((b) => b.endDate.dateOnly)
          .toSet();
      final who = _titleController.text.trim().isEmpty
          ? t.billTheBill
          : _titleController.text.trim();
      hint = ends.length == 1
          ? t.billBudgetsEndOn(
              names.length,
              _joinNames(names),
              AppDates.day(ends.first, now: today),
              who,
            )
          : t.billBudgetsEnd(names.length, _joinNames(names), who);
    } else if (mismatch) {
      hint = t.billCurrencyMismatch(
        selectedBudget.name,
        selectedBudget.currency,
      );
    } else {
      hint = null;
    }
    return Column(
      key: const Key('billSetAsideFrom'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        BillChoice<String?>(
          label: t.billSetAsideFromLabel,
          options: [
            for (final b in options)
              (value: b.id, label: BillBudgetLink.budgetLabel(b, today)),
            (value: null, label: BillBudgetLink.notLinked),
          ],
          selected: selected,
          disabled: disabled,
          onChanged: _onBudgetPicked,
        ),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(hint, style: _hintStyle(theme)),
          ),
      ],
    );
  }

  static String _joinNames(List<String> names) {
    if (names.length < 2) return names.join();
    final t = L10n.current;
    return t.billNamesAnd(
      names.sublist(0, names.length - 1).join(t.commonListSeparator),
      names.last,
    );
  }

  /// What the bill does to Today's Safe Spending, in the line's grammar:
  /// the bill square when it's set aside, the dashed branch when not. Its
  /// space is kept before there's anything to say.
  Widget _effect(ThemeData theme) {
    final draft = _draft();
    final Widget child;
    if (draft == null) {
      child = _EffectCard(
        key: const ValueKey('billEffectEmpty'),
        lead: null,
        text: context.l10n.billEffectEmpty,
      );
    } else {
      child = _effectFor(draft);
    }
    return Semantics(
      container: true,
      liveRegion: true,
      child: AppFadeSwap(child: child),
    );
  }

  Widget _effectFor(BillEntity draft) {
    final t = context.l10n;
    final today = _today;
    final code = _currency;
    final linked = draft.budgetId == null
        ? null
        : _budgets.where((b) => b.id == draft.budgetId).firstOrNull;
    // Whose today it changes: the budget it's linked to, else (an edit
    // dropping its link) the one it was linked to, else the active one.
    final targetId = linked?.id ?? _original?.budgetId ?? _activeBudgetId;
    final target = targetId == null
        ? null
        : _budgets.where((b) => b.id == targetId).firstOrNull;
    final input = target == null ? null : _inputs[target.id];
    final amount = AppMoney.format(draft.amount, currency: code);
    final due = AppDates.day(draft.dueDate, now: today);

    SafeToSpendEntity? before;
    SafeToSpendEntity? after;
    var held = <CommitmentOccurrence>[];
    if (target != null && input != null && input.currency == code) {
      final b = _calculator.calculate(input);
      if (b.isRunning) {
        held = draft.budgetId == target.id
            ? _enumerator
                  .forBudget(
                    budget: target,
                    bills: [draft],
                    budgetsById: {target.id: target},
                    today: today,
                  )
                  .occurrences
            : const [];
        before = b;
        after = _calculator.calculate(
          _withCommitments(input, [
            for (final c in input.commitments ?? const <CommitmentOccurrence>[])
              if (c.billId != draft.id) c,
            ...held,
          ]),
        );
      }
    }

    String? stays;
    if (before != null) {
      stays = LineCopy.safeFull(before.dailySafeToSpend, code);
    }
    // A second sentence, when today's amount is known.
    final staysSentence = stays == null ? '' : ' ${t.billTodayStays(stays)}';

    if (linked != null) {
      final contained = !draft.dueDate.dateOnly.isAfter(
        linked.endDate.dateOnly,
      );
      if (!contained) {
        return _EffectCard(
          key: const ValueKey('billEffectAfterEnd'),
          shape: MoneyShapeKind.branch,
          lead: t.billNotSetAsideYet,
          text:
              '${t.billAfterEndCantHold(due, linked.name, AppDates.day(linked.endDate, now: today))}'
              '$staysSentence',
        );
      }
      if (before == null || after == null || target?.id != linked.id) {
        final starts = linked.startDate.dateOnly.isAfter(today);
        return _EffectCard(
          key: const ValueKey('billEffectLater'),
          shape: MoneyShapeKind.bill,
          lead: t.billSetAsideFromLead(linked.name),
          text: starts
              ? t.billHeldFromStart(
                  amount,
                  AppDates.day(linked.startDate, now: today),
                  linked.name,
                )
              : t.billHeldUntilPaid(amount),
        );
      }
      final money = MoneyMath.forCurrency(code);
      final perDay = money.subtract(
        before.dailySafeToSpend,
        after.dailySafeToSpend,
      );
      final heldTotal = money.toAmount(
        money.sumUnits([for (final c in held) c.amount]),
      );
      final heldText = AppMoney.format(
        heldTotal > 0 ? heldTotal : draft.amount,
        currency: code,
      );
      final days = before.remainingDays;
      return _EffectCard(
        key: const ValueKey('billEffectSetAside'),
        shape: MoneyShapeKind.bill,
        lead: t.billSetAsideFromLead(linked.name),
        text: perDay > 0
            ? t.billHeldPerDay(
                days,
                heldText,
                AppMoney.format(perDay, currency: code),
              )
            : t.billHeldUntilPaid(heldText),
        rows: _rows(before, after, code),
      );
    }

    // Not linked.
    final options = _options;
    final noneCover =
        options.isNotEmpty && options.every((b) => _endsBeforeDue(b));
    if (noneCover) {
      final active = options.where((b) => b.id == _activeBudgetId).firstOrNull;
      final first = active ?? options.first;
      return _EffectCard(
        key: const ValueKey('billEffectNoBudget'),
        shape: MoneyShapeKind.branch,
        lead: t.billNotSetAsideYet,
        text:
            '${t.billAfterEndCantHold(due, first.name, AppDates.day(first.endDate, now: today))}'
            '$staysSentence',
        small: draft.title.isEmpty
            ? t.billNoBudgetCoversYetIt(due)
            : t.billNoBudgetCoversYet(due, draft.title),
      );
    }
    final released =
        before != null &&
        after != null &&
        before.dailySafeToSpend != after.dailySafeToSpend;
    return _EffectCard(
      key: const ValueKey('billEffectNotLinked'),
      shape: MoneyShapeKind.branch,
      lead: released ? t.billNoLongerSetAside : t.billNotSetAsideDot,
      text: released
          ? t.billStopsHolding(target!.name, amount)
          : '${t.billNotHeldAnywhere(amount)}$staysSentence',
      rows: released ? _rows(before, after, code) : const [],
    );
  }

  List<(String, String?, String)> _rows(
    SafeToSpendEntity before,
    SafeToSpendEntity after,
    String code,
  ) {
    final next = after.tomorrowIfNoMoreSpending;
    final t = L10n.current;
    return [
      (
        t.billTodaysAmount,
        LineCopy.safeFull(before.dailySafeToSpend, code),
        LineCopy.safeFull(after.dailySafeToSpend, code),
      ),
      (
        after.overToday > 0 ? t.billOverToday : t.billLeftToday,
        null,
        after.overToday > 0
            ? LineCopy.amount(after.overToday, code)
            : LineCopy.safeFull(after.remainingToday, code),
      ),
      if (next != null)
        (t.commonTomorrow, null, t.billAbout(LineCopy.safeFull(next, code))),
    ];
  }

  static SafeToSpendInput _withCommitments(
    SafeToSpendInput input,
    List<CommitmentOccurrence> commitments,
  ) => SafeToSpendInput(
    budgetId: input.budgetId,
    budgetName: input.budgetName,
    currency: input.currency,
    startDate: input.startDate,
    endDate: input.endDate,
    today: input.today,
    budgetAmount: input.budgetAmount,
    periodSpent: input.periodSpent,
    todaySpent: input.todaySpent,
    committedSpentInPeriod: input.committedSpentInPeriod,
    committedSpentToday: input.committedSpentToday,
    commitments: commitments,
    currencyExcluded: input.currencyExcluded,
    unlinked: input.unlinked,
    reservedAmount: input.reservedAmount,
    savingsTarget: input.savingsTarget,
    thresholds: input.thresholds,
  );

  /// What the fold holds, as its values: "Sat 19 Dec, 9:00 AM ·
  /// Internet".
  String _foldSummary() {
    final t = context.l10n;
    final String reminder;
    if (!_reminderEnabled) {
      reminder = t.billNoReminder;
    } else if (_dueDate == null) {
      reminder = t.billReminderAt(
        _reminderSummary().toLowerCase(),
        (_dueTime ?? BillVisuals.defaultDueTime).format(context),
      );
    } else {
      final at = _reminderAt!;
      reminder = _reminderHasPassed
          ? t.billReminderTimePassed
          : t.billDayTime(
              AppDates.weekday(at, now: _today),
              TimeOfDay.fromDateTime(at).format(context),
            );
    }
    final category =
        !_categoryChosen && !_isEditing && _titleController.text.trim().isEmpty
        ? t.billCategoryFromName
        : _selectedCategory.label;
    return '$reminder · $category';
  }

  /// When the reminder comes: the due time (else 9:00), that many days
  /// before the due date ([BillEntity.reminderDateTime]).
  DateTime? get _reminderAt {
    final due = _dueDate;
    if (due == null) return null;
    final day = due.addDays(-_reminderOffsetDays);
    final time = _dueTime ?? BillVisuals.defaultDueTime;
    return DateTime(day.year, day.month, day.day, time.hour, time.minute);
  }

  /// Whether the reminder as set falls before now, so it is never sent (the
  /// scheduler skips past times).
  bool get _reminderHasPassed {
    final at = _reminderAt;
    if (!_reminderEnabled || at == null) return false;
    return at.isBefore(BillFormScreen.clock());
  }

  Widget _foldBody(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToggleSection(
          icon: Icons.notifications_outlined,
          title: context.l10n.billRemindMe,
          subtitle: _reminderEnabled
              ? _reminderSummary()
              : context.l10n.billNoReminder,
          value: _reminderEnabled,
          onChanged: (value) => setState(() => _reminderEnabled = value),
          child: _ReminderOffsets(
            selected: _reminderOffsetDays,
            hasPassed: _reminderHasPassed,
            onSelected: (days) => setState(() => _reminderOffsetDays = days),
          ),
        ),
        NotificationPermissionNotice(remindersOn: _reminderEnabled),
        const SizedBox(height: AppSpacing.sm),
        _PickerField(
          key: const Key('billTimeField'),
          label: context.l10n.billDueTime,
          icon: Icons.access_time_rounded,
          value: _dueTime == null
              ? BillVisuals.defaultDueTime.format(context)
              : _dueTime!.format(context),
          hint: _dueTime == null ? context.l10n.billDefault : null,
          onTap: _pickDueTime,
          onClear: _dueTime == null
              ? null
              : () => setState(() => _dueTime = null),
        ),
        if (_isRecurring) ...[
          const SizedBox(height: AppSpacing.md),
          _RepeatOptions(
            intervalController: _intervalController,
            onIntervalChanged: (value) {
              final n = int.tryParse(value);
              setState(() {
                if (n != null && n >= 1) _recurrenceInterval = n;
                // 0 is wrong as typed; empty waits for save.
                _intervalError = n != null && n < 1
                    ? context.l10n.billIntervalHint
                    : null;
              });
            },
            unitLabel: _unitLabel(),
            intervalError: _intervalError,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<BillCategory>(
          value: _selectedCategory,
          isExpanded: true,
          decoration: InputDecoration(labelText: context.l10n.commonCategory),
          items: [
            for (final cat in BillCategory.values)
              DropdownMenuItem(
                value: cat,
                child: Row(
                  children: [
                    Icon(
                      BillVisuals.iconFor(cat),
                      size: AppSizes.iconMd,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.smd),
                    Flexible(child: Text(cat.label)),
                  ],
                ),
              ),
          ],
          selectedItemBuilder: (context) => [
            for (final cat in BillCategory.values) Text(cat.label),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedCategory = value;
                _categoryChosen = true;
              });
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _noteController,
          maxLines: 3,
          minLines: 1,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: context.l10n.commonNote,
            hintText: context.l10n.billNoteHint,
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }

  String _dueLabel(DateTime date) {
    final today = _today;
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return context.l10n.commonToday;
    if (d == today.addDays(1)) return context.l10n.commonTomorrow;
    return AppDates.weekday(date, now: today);
  }

  String _unitLabel() {
    final t = context.l10n;
    final n = _recurrenceInterval;
    return switch (_recurrenceType) {
      RecurrenceType.weekly => t.repeatUnitWeeks(n),
      RecurrenceType.monthly => t.repeatUnitMonths(n),
      RecurrenceType.yearly => t.repeatUnitYears(n),
      RecurrenceType.none => '',
    };
  }

  String _recurrenceSummary() {
    if (_recurrenceInterval == 1) return _recurrenceType.label;
    final t = context.l10n;
    final n = _recurrenceInterval;
    return switch (_recurrenceType) {
      RecurrenceType.weekly => t.repeatEveryWeeksTitle(n),
      RecurrenceType.monthly => t.repeatEveryMonthsTitle(n),
      RecurrenceType.yearly => t.repeatEveryYearsTitle(n),
      RecurrenceType.none => _recurrenceType.label,
    };
  }

  String _reminderSummary() => switch (_reminderOffsetDays) {
    0 => context.l10n.billOnDueDate,
    1 => context.l10n.billTheDayBefore,
    7 => context.l10n.billOneWeekBefore,
    final d => context.l10n.billDaysBefore(d),
  };
}

/// The category a bill's [name] most likely is, from common words
/// ("Electricity bill" → electricity, "Netflix" → subscription); other
/// when nothing matches.
@visibleForTesting
BillCategory guessBillCategory(String name) {
  final n = name.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['rent', 'lease'])) return BillCategory.rent;
  if (has(['electric', 'power'])) return BillCategory.electricity;
  if (has(['water'])) return BillCategory.water;
  if (has(['gas', 'utilit'])) return BillCategory.utilities;
  if (has(['internet', 'wifi', 'wi-fi', 'broadband', 'fibre', 'fiber'])) {
    return BillCategory.internet;
  }
  if (has(['phone', 'mobile', 'airtel', 'jio'])) return BillCategory.phone;
  if (has(['insurance', 'policy'])) return BillCategory.insurance;
  if (has([
    'netflix',
    'spotify',
    'prime',
    'youtube',
    'hotstar',
    'subscription',
    'icloud',
  ])) {
    return BillCategory.subscription;
  }
  if (has(['emi', 'loan', 'mortgage'])) return BillCategory.emi;
  if (has(['credit card', 'card bill'])) return BillCategory.creditCard;
  if (has(['school', 'tuition', 'college', 'course'])) {
    return BillCategory.education;
  }
  if (has(['doctor', 'hospital', 'medical', 'pharmacy', 'gym'])) {
    return BillCategory.healthcare;
  }
  if (has(['tax'])) return BillCategory.government;
  return BillCategory.other;
}

/// The effect card under "Set aside from": a shape, a bold lead and the
/// rest of the sentence; optional figure rows ("Today’s amount ₹868.18 →
/// ₹818.18") and a small line.
class _EffectCard extends StatelessWidget {
  final MoneyShapeKind? shape;
  final String? lead;
  final String text;
  final List<(String, String?, String)> rows;
  final String? small;

  const _EffectCard({
    super.key,
    this.shape,
    required this.lead,
    required this.text,
    this.rows = const [],
    this.small,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final body = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 14,
      height: 1.45,
      color: lead == null ? muted : ink,
    );
    final figure = theme.textTheme.titleSmall?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w800,
      color: ink,
    );
    final spoken = [
      [?lead, text].join(' '),
      for (final (k, was, now) in rows)
        was == null ? '$k, $now' : L10n.current.billEffectBecomes(k, was, now),
      ?small,
    ].join('. ');
    return Semantics(
      label: CurrencyFormatter.forSpeech(spoken),
      excludeSemantics: true,
      child: Container(
        key: const Key('billEffect'),
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (shape != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: MoneyShape(kind: shape!, size: 14),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (lead != null)
                          TextSpan(
                            text: '$lead ',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        TextSpan(text: text),
                      ],
                    ),
                    style: body,
                  ),
                ),
              ],
            ),
            for (final (k, was, now) in rows)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.md,
                  children: [
                    Text(k, style: body?.copyWith(fontWeight: FontWeight.w600)),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (was != null)
                            TextSpan(
                              text: '$was → ',
                              style: TextStyle(
                                color: muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          TextSpan(text: now),
                        ],
                      ),
                      style: figure,
                    ),
                  ],
                ),
              ),
            if (small != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  small!,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A switch, and under it the options it turns on, revealed as it is
/// switched on.
class _ToggleSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;

  const _ToggleSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          value: value,
          onChanged: (v) {
            AppHaptics.toggle(v);
            onChanged(v);
          },
        ),
        AppFadeSwap(
          child: !value
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.xxl - AppSpacing.sm,
                    bottom: AppSpacing.sm,
                  ),
                  child: child,
                ),
        ),
      ],
    );
  }
}

/// How often a repeating bill comes back: every N weeks, months or years.
class _RepeatOptions extends StatelessWidget {
  final TextEditingController intervalController;
  final ValueChanged<String> onIntervalChanged;
  final String unitLabel;
  final String? intervalError;

  const _RepeatOptions({
    required this.intervalController,
    required this.onIntervalChanged,
    required this.unitLabel,
    required this.intervalError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // The field is labelled as a whole, so "Repeats every" and the
            // unit are not read again around it.
            ExcludeSemantics(
              child: Text(
                context.l10n.billRepeatsEvery,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // At least 64 dp, wider when large text needs it.
            ConstrainedBox(
              key: const Key('billIntervalField'),
              constraints: const BoxConstraints(minWidth: 64),
              child: IntrinsicWidth(
                child: Semantics(
                  label: context.l10n.billRepeatEveryLabel(unitLabel),
                  child: TextField(
                    controller: intervalController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.smd,
                      ),
                      enabledBorder: intervalError == null
                          ? null
                          : theme.inputDecorationTheme.errorBorder,
                    ),
                    onChanged: onIntervalChanged,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: ExcludeSemantics(
                child: Text(unitLabel, style: theme.textTheme.bodyMedium),
              ),
            ),
          ],
        ),
        if (intervalError != null) FormFieldError(message: intervalError!),
      ],
    );
  }
}

/// When the reminder comes, in days before the due date, and a note when
/// that time [hasPassed].
class _ReminderOffsets extends StatelessWidget {
  final int selected;
  final bool hasPassed;
  final ValueChanged<int> onSelected;

  const _ReminderOffsets({
    required this.selected,
    required this.hasPassed,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (days, label) in [
              (0, context.l10n.billOnTheDay),
              (1, context.l10n.billDaysBefore(1)),
              (2, context.l10n.billDaysBefore(2)),
              (3, context.l10n.billDaysBefore(3)),
              (7, context.l10n.billOneWeekBefore),
            ])
              ChoiceChip(
                label: Text(label),
                selected: selected == days,
                onSelected: (_) => onSelected(days),
              ),
          ],
        ),
        if (hasPassed)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              context.l10n.billReminderPassed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  final String label;
  final IconData icon;
  final String value;
  final String? hint;
  final String? errorText;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  /// [value] is a prompt ("Pick a date"), shown muted.
  final bool placeholder;

  const _PickerField({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    this.hint,
    this.errorText,
    required this.onTap,
    this.onClear,
    this.placeholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // One node: the error is part of its label, and Clear, otherwise hidden
    // inside it, is a custom action.
    return Semantics(
      button: true,
      label: [label, value, ?errorText].join(', '),
      onTap: onTap,
      customSemanticsActions: onClear == null
          ? null
          : {CustomSemanticsAction(label: context.l10n.commonClear): onClear!},
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            helperText: hint,
            suffixIcon: onClear == null
                ? Icon(icon, size: 18)
                : IconButton(
                    tooltip: context.l10n.commonClear,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: onClear,
                  ),
          ),
          // Wraps rather than cutting at large text (no "9:…").
          child: Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: placeholder ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
        ),
      ),
    );
  }
}
