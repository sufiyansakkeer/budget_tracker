import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_copy.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_amount_pad.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../budget/presentation/start_next_period.dart';
import '../../../pay_later/domain/entities/pay_later_tab.dart';
import '../../../pay_later/domain/entities/pay_later_failure.dart';
import '../../../pay_later/domain/usecases/get_tabs_usecase.dart';
import '../../../pay_later/presentation/widgets/tab_selector.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/validators/expense_validator.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../widgets/category_visuals.dart';
import '../widgets/expense_date_rules.dart';
import '../widgets/expense_undo.dart';
import '../widgets/form_field_error.dart';
import '../widgets/today_impact.dart';
import 'add_copy.dart';
import 'amount_entry.dart';

/// The New expense (spec §3.2), the sheet the dock's + opens: the amount
/// on a docked number pad, what it was, one of the most used categories
/// and Paid: Now or Pay later, over a preview of what it does to today.
/// Defaults are today and Now, so amount, category and Add are three
/// interactions. The date chip changes the day; "More details" opens the
/// full form (budget, time, tags, receipt) with what was entered so far.
///
/// The form scrolls; the pad and Add stay docked. The sheet rises over
/// 200 ms and drops over 160 ms (spec §5 demo 2).
///
/// The expense goes to the active budget. Nothing is checked while typing;
/// tapping Add checks the amount, the category, the tab for Pay later and
/// that the day falls in the budget's period, and says what is missing. A
/// budget that has ended or not started yet is said up front.
///
/// Once an amount or a category is entered, Back, Close, a scrim tap or a
/// swipe down asks before throwing it away, as the full form does. After a
/// save the sheet closes; the snackbar says what was added with Undo, and
/// the dock's + shows a tick ([ExpenseUndo.offerAdded]).
class QuickAddSheet extends StatefulWidget {
  /// An amount to start from, in [currency] (e.g. a conversion from the
  /// Tools tab); null for an empty pad.
  final double? initialAmount;

  /// A note to start from; null for none.
  final String? initialNote;

  /// The currency [initialAmount] is in, for its decimals.
  final String? currency;

  const QuickAddSheet({
    super.key,
    this.initialAmount,
    this.initialNote,
    this.currency,
  });

  /// "Now" for the default day and time; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// How long the amount must stay unchanged before a screen reader is
  /// told it, so typing "250" says "Amount ₹250" once, not after each key;
  /// the preview's live region waits as long.
  @visibleForTesting
  static const amountAnnounceDelay = Duration(milliseconds: 700);

  /// Whether a sheet is open, so a second tap (or the home-screen widget)
  /// never stacks another.
  static bool _open = false;

  /// Opens the sheet over [context] unless one is already open. If the
  /// person asks for the full form (or to create a budget), that screen
  /// opens once the sheet has closed. [initialAmount] (in [currency]) and
  /// [initialNote] fill the form in.
  static Future<void> show(
    BuildContext context, {
    double? initialAmount,
    String? initialNote,
    String? currency,
  }) async {
    if (_open) return;
    _open = true;
    final String? route;
    try {
      route = await AppBottomSheet.show<String>(
        context: context,
        // The sheet has its own Close; a swipe on it can ask first.
        showDragHandle: false,
        enter: AppMotion.addSheet,
        exit: AppMotion.addSheetExit,
        builder: (_) => BlocProvider(
          create: (_) => getIt<ExpenseBloc>(),
          child: QuickAddSheet(
            initialAmount: initialAmount,
            initialNote: initialNote,
            currency: currency,
          ),
        ),
      );
    } finally {
      _open = false;
    }
    if (route == null || !context.mounted) return;
    final nextAfter = Uri.parse(route).queryParameters['next'];
    if (nextAfter != null) {
      unawaited(StartNextPeriod.open(context, nextAfter));
    } else {
      context.pushUnique(route);
    }
  }

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  late final DateTime _now = QuickAddSheet.clock();
  late AmountEntry _entry = widget.initialAmount == null
      ? AmountEntry.empty(widget.currency)
      : AmountEntry.of(widget.initialAmount!, widget.currency);
  late final TextEditingController _note = TextEditingController(
    text: widget.initialNote,
  );
  String? _categoryId;
  late DateTime _date = _today;

  bool _payLater = false;
  String? _tabId;
  List<PayLaterTab>? _tabs;
  bool _loadingTabs = false;
  bool _tabsFailed = false;

  String? _amountError;
  String? _categoryError;
  String? _dateError;
  String? _tabError;
  String? _saveError;

  /// The amount the preview's live region speaks: the amount as it was
  /// when typing last paused.
  late double _spokenDraft = _entry.value;

  DateTime get _today => DateTime(_now.year, _now.month, _now.day);

  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  /// Today's figures before and as if the amount were already saved, for
  /// an expense today in a running budget; null otherwise.
  (SafeToSpendEntity, SafeToSpendEntity, SafeToSpendEntity)? _preview(
    ExpenseState state,
  ) {
    final input = state.quickAddInput;
    if (input == null || !_isSameDay(_date, _today)) return null;
    final before = _calculator.preview(input, draftToday: 0);
    if (!before.isRunning) return null;
    return (
      before,
      _calculator.preview(input, draftToday: _entry.value),
      _calculator.preview(input, draftToday: _spokenDraft),
    );
  }

  /// Leaving now would lose what was entered.
  bool get _hasInput =>
      !_entry.isEmpty || _categoryId != null || _note.text.trim().isNotEmpty;

  /// Says the amount once typing pauses; see
  /// [QuickAddSheet.amountAnnounceDelay].
  Timer? _announceTimer;

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(ExpenseLoadQuickAdd(now: _now));
    _hadNote = _note.text.trim().isNotEmpty;
    _note.addListener(_onNoteChanged);
  }

  @override
  void dispose() {
    _announceTimer?.cancel();
    _note.dispose();
    super.dispose();
  }

  bool _hadNote = false;

  /// Rebuilds only when the note starts or stops counting as input.
  void _onNoteChanged() {
    final has = _note.text.trim().isNotEmpty;
    if (has != _hadNote) setState(() => _hadNote = has);
  }

  void _onKey(AmountPadKey key) {
    setState(() {
      _entry = switch (key) {
        DigitKey(:final digit) => _entry.digit(digit),
        DecimalKey() => _entry.decimal(),
        BackspaceKey() => _entry.backspace(),
      };
      _amountError = null;
    });
    _announceAmountSoon();
  }

  /// The amount is not a live region (that spoke on every key, on top of
  /// the key itself): once the keys stop, the preview's live region takes
  /// the new figures and, with a screen reader on, the amount is said.
  void _announceAmountSoon() {
    _announceTimer?.cancel();
    _announceTimer = Timer(QuickAddSheet.amountAnnounceDelay, () {
      if (!mounted) return;
      if (_spokenDraft != _entry.value) {
        setState(() => _spokenDraft = _entry.value);
      }
      if (!MediaQuery.accessibleNavigationOf(context)) return;
      final currency = context
          .read<ExpenseBloc>()
          .state
          .quickAddBudget
          ?.currency;
      SemanticsService.announce(
        AddCopy.amount(_entry.value, currency, empty: _entry.isEmpty),
        Directionality.of(context),
      );
    });
  }

  void _pickCategory(String id) {
    AppHaptics.selection();
    setState(() {
      _categoryId = id;
      _categoryError = null;
    });
  }

  void _setPayLater(bool payLater) {
    if (payLater == _payLater) return;
    AppHaptics.selection();
    setState(() {
      _payLater = payLater;
      _tabError = null;
    });
    if (payLater && _tabs == null && !_loadingTabs) _loadTabs();
  }

  /// The tabs, as the full form reads them.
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
      case PayLaterError(:final failure):
        debugPrint('[error] Loading tabs for quick add: ${failure.message}');
        setState(() {
          _loadingTabs = false;
          _tabsFailed = true;
        });
    }
  }

  Future<void> _pickDate(BudgetEntity? budget) async {
    final firstDate = budget == null
        ? DateTime(_today.year - 1, _today.month, _today.day)
        : DateTime(
            budget.startDate.year,
            budget.startDate.month,
            budget.startDate.day,
          );
    // Never after today, nor after the budget ends.
    var lastDate = _today;
    if (budget != null && budget.endDate.isBefore(lastDate)) {
      lastDate = DateTime(
        budget.endDate.year,
        budget.endDate.month,
        budget.endDate.day,
      );
    }
    if (lastDate.isBefore(firstDate)) lastDate = firstDate;
    final initial = _date.isBefore(firstDate)
        ? firstDate
        : (_date.isAfter(lastDate) ? lastDate : _date);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Expense date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
      _dateError = null;
    });
  }

  Future<void> _pickFromAll(List<ExpenseCategory> categories) async {
    final id = await AppBottomSheet.show<String>(
      context: context,
      builder: (context) =>
          _AllCategoriesSheet(categories: categories, selectedId: _categoryId),
    );
    if (id != null && mounted) _pickCategory(id);
  }

  void _save(ExpenseState state) {
    final budget = state.quickAddBudget;
    if (budget == null) return;
    final amountError = _entry.value <= 0
        ? ValidationCopy.amountEmpty
        : ExpenseValidator.validateAmount(
            _entry.normalized,
            currency: budget.currency,
          );
    final categoryError = _categoryId == null
        ? ValidationCopy.categoryMissing
        : null;
    final dateError = ExpenseDateRules.outsideBudget(_date, budget);
    final tabError = _payLater && _tabId == null
        ? 'Choose a tab for this purchase.'
        : null;
    setState(() {
      _amountError = amountError;
      _categoryError = categoryError;
      _dateError = dateError;
      _tabError = tabError;
      _saveError = null;
    });
    if (amountError != null ||
        categoryError != null ||
        dateError != null ||
        tabError != null) {
      return;
    }

    final now = QuickAddSheet.clock();
    final date = _date;
    final note = _note.text.trim();
    final expense = ExpenseEntity(
      id: const Uuid().v4(),
      budgetId: budget.id,
      amount: double.parse(_entry.normalized),
      categoryId: _categoryId!,
      note: note.isEmpty ? null : note,
      date: date,
      time: DateTime(date.year, date.month, date.day, now.hour, now.minute),
      createdAt: now,
      updatedAt: now,
    );
    context.read<ExpenseBloc>().add(
      ExpenseCreate(expense, tabId: _payLater ? _tabId : null),
    );
  }

  /// The full form with what has been entered so far.
  String _moreDetailsRoute(BudgetEntity? budget, {bool payLater = false}) =>
      Uri(
        path: '/app/expenses/add',
        queryParameters: {
          if (_entry.value > 0) 'amount': _entry.normalized,
          if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
          'category': ?_categoryId,
          'date': DateFormat('yyyy-MM-dd').format(_date),
          'budget': ?budget?.id,
          if (payLater) 'payLater': '1',
        },
      ).toString();

  /// The full form's question, so both ways of adding ask alike.
  Future<void> _requestClose() async {
    final discard = await ConfirmationDialog.show(
      context: context,
      title: 'Discard this expense?',
      message: "What you entered hasn't been saved.",
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      icon: Icons.edit_off_outlined,
      isDestructive: true,
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  void _onState(BuildContext context, ExpenseState state) {
    if (state.status == ExpenseBlocStatus.success &&
        state.lastAction == ExpenseAction.created) {
      AppHaptics.confirm();
      final added = state.expense!;
      final messenger = ScaffoldMessenger.of(context);
      final reduced = AppMotion.isReduced(context);
      // One after another (option B): the sheet drops, then the new piece
      // cuts into the line, then the snackbar rises 40 ms into it.
      if (!reduced) MotionHold.hold(AppMotion.addSheetExit);
      Navigator.of(context).pop();
      final note = added.note?.trim() ?? '';
      void offer() => ExpenseUndo.offerAdded(
        messenger,
        added,
        title: note.isNotEmpty
            ? note
            : state.categories
                      .where((c) => c.id == added.categoryId)
                      .firstOrNull
                      ?.name ??
                  '',
        currency: state.quickAddBudget?.currency,
        after: state.afterAdd,
      );
      if (reduced) {
        offer();
      } else {
        MotionHold.after(
          () => Timer(const Duration(milliseconds: 40), () {
            if (messenger.mounted) offer();
          }),
        );
      }
    } else if (state.status == ExpenseBlocStatus.error &&
        state.message != null) {
      setState(() => _saveError = state.message);
      context.read<ExpenseBloc>().add(const ExpenseClearMessage());
    }
  }

  bool _startsLater(BudgetEntity budget) => _today.isBefore(
    DateTime(
      budget.startDate.year,
      budget.startDate.month,
      budget.startDate.day,
    ),
  );

  /// Up front when the budget isn't running today: an ended one (until a
  /// day in its period is picked) and one not started yet.
  Widget? _periodNotice(BudgetEntity budget) {
    if (_startsLater(budget)) {
      return AppNotice(
        tone: AppTone.caution,
        icon: Icons.event_outlined,
        title:
            'Your ${budget.name} budget starts on '
            '${AppDates.day(budget.startDate)}',
        message: 'You can add expenses to it from that day.',
      );
    }
    if (budget.isActiveOn(_today) || budget.isActiveOn(_date)) return null;
    return AppNotice(
      tone: AppTone.caution,
      icon: Icons.event_busy_outlined,
      title:
          'Your ${budget.name} budget ended on '
          '${AppDates.day(budget.endDate)}',
      message: 'Start the next one, or add this to a day before it ended.',
      action: Wrap(
        spacing: AppSpacing.sm,
        children: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(StartNextPeriod.location(budget.id)),
            child: const Text('Start next budget'),
          ),
          TextButton(
            onPressed: () => _pickDate(budget),
            child: Text('Add to ${budget.name}'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasInput,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: _SwipeGuard(
        active: _hasInput,
        onSwipeDown: () => Navigator.of(context).maybePop(),
        child: ColoredBox(
          // The form on the ground, as the platform's cuts expect.
          color: Theme.of(context).scaffoldBackgroundColor,
          child: BlocConsumer<ExpenseBloc, ExpenseState>(
            listenWhen: (a, b) =>
                a.status != b.status || a.quickAddBudget != b.quickAddBudget,
            listener: (context, state) {
              final currency = state.quickAddBudget?.currency;
              final adapted = _entry.forCurrency(currency);
              if (adapted != _entry) setState(() => _entry = adapted);
              _onState(context, state);
            },
            builder: _buildSheet,
          ),
        ),
      ),
    );
  }

  Widget _buildSheet(BuildContext context, ExpenseState state) {
    final budget = state.quickAddBudget;
    final loaded = state.quickAddLoad == QuickAddLoad.loaded;
    final failed = state.quickAddLoad == QuickAddLoad.failed;
    final noBudget = loaded && budget == null;
    final currency = budget?.currency;
    final notice = loaded && budget != null ? _periodNotice(budget) : null;
    final notStarted = budget != null && _startsLater(budget);
    final preview = _preview(state);
    final busy = state.isBusy;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AmountDisplay(
          entry: _entry,
          currency: currency,
          hasError: _amountError != null,
        ),
        if (_amountError != null)
          Center(child: _CenteredError(message: _amountError!)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: _NoteField(controller: _note),
        ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: notice,
          ),
        if (failed)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: AppNotice(
              tone: AppTone.caution,
              icon: Icons.error_outline_rounded,
              title: "Couldn't load",
              message:
                  'Your budget and categories are still on this '
                  'device. Try again.',
              action: TextButton(
                onPressed: () => context.read<ExpenseBloc>().add(
                  ExpenseLoadQuickAdd(now: _now),
                ),
                child: const Text('Try again'),
              ),
            ),
          )
        else if (noBudget)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: AppNotice(
              tone: AppTone.caution,
              icon: Icons.account_balance_wallet_outlined,
              title: 'No budget yet',
              message: 'Create a budget before adding expenses.',
              action: TextButton(
                onPressed: () =>
                    Navigator.of(context).pop('/app/budgets/create'),
                child: const Text('Create budget'),
              ),
            ),
          )
        else ...[
          _CategoryChoice(
            loaded: loaded,
            frequent: state.frequentCategories,
            all: state.categories,
            selectedId: _categoryId,
            onSelected: _pickCategory,
            onMore: () => _pickFromAll(state.categories),
          ),
          if (_categoryError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FormFieldError(message: _categoryError!),
            ),
          if (_dateError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FormFieldError(message: _dateError!),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: _PaidChoice(payLater: _payLater, onChanged: _setPayLater),
          ),
          if (_payLater)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: TabSelector(
                key: const Key('tabSelector'),
                tabs: _loadingTabs ? null : _tabs,
                failed: _tabsFailed,
                onRetry: _loadTabs,
                currency: currency,
                selectedTabId: _tabId,
                errorText: _tabError,
                onSelected: (id) => setState(() {
                  _tabId = id;
                  _tabError = null;
                }),
                // A new tab is made from the full form, which keeps what
                // was entered here and comes back with the tab chosen.
                onCreateTab: () => Navigator.of(
                  context,
                ).pop(_moreDetailsRoute(budget, payLater: true)),
              ),
            ),
        ],
        if (preview != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: TodayImpact(
              before: preview.$1,
              after: preview.$2,
              spoken: preview.$3,
              liveRegion: true,
              draft: _entry.value,
              spentToday: [
                for (final e in state.quickAddToday)
                  (id: e.id, title: e.note ?? '', amount: e.amount),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _TextLink(
              key: const Key('quickAddMoreDetails'),
              label: AddCopy.moreDetails,
              onPressed: busy
                  ? null
                  : () => Navigator.of(
                      context,
                    ).pop(_moreDetailsRoute(budget, payLater: _payLater)),
            ),
          ),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AppBar(
          date: _date,
          today: _today,
          onClose: () => Navigator.of(context).maybePop(),
          onDate: () => _pickDate(budget),
        ),
        Flexible(child: SingleChildScrollView(child: form)),
        _PadDock(
          showDecimal: _entry.allowsDecimal,
          onKey: _onKey,
          onClear: () {
            setState(() {
              _entry = _entry.clear();
              _amountError = null;
            });
            _announceAmountSoon();
          },
          error: _saveError,
          // No amount in a stand-in currency before the budget is known.
          saveLabel: AddCopy.save(_entry.value, currency),
          busy: busy,
          onSave: budget != null && !notStarted ? () => _save(state) : null,
        ),
      ],
    );
  }
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Close · "New expense" · the date chip (spec §3.2.1): 56 dp.
class _AppBar extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final VoidCallback onClose;
  final VoidCallback onDate;

  const _AppBar({
    required this.date,
    required this.today,
    required this.onClose,
    required this.onDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.27,
      color: theme.colorScheme.onSurface,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 16, 2),
        child: Row(
          children: [
            IconButton(
              key: const Key('quickAddClose'),
              tooltip: AddCopy.close,
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded, size: 22),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(AddCopy.title, style: title),
              ),
            ),
            const SizedBox(width: 8),
            _Chip(
              key: const Key('quickDate'),
              label: AddCopy.dateChip(date, today),
              semanticsLabel: AddCopy.dateChipLabel(date, today),
              icon: Icons.calendar_today_outlined,
              compact: true,
              onTap: onDate,
            ),
          ],
        ),
      ),
    );
  }
}

/// The amount as typed (spec §3.2.2): 52 dp / 800 and centred, the
/// currency symbol at half size, raised, once the budget (and so its
/// currency) is known, and a 3 dp `brand` caret that blinks in 1 s steps
/// (steady with reduced motion). Said by the sheet when typing pauses.
class _AmountDisplay extends StatelessWidget {
  final AmountEntry entry;
  final String? currency;
  final bool hasError;

  const _AmountDisplay({
    required this.entry,
    required this.currency,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typography = context.appTypography;
    final empty = entry.isEmpty;
    final color = hasError
        ? context.tone(AppTone.critical).accent
        : empty
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurface;
    final figure = typography.addAmount.copyWith(
      color: color,
      letterSpacing: -1.56,
    );
    return Semantics(
      key: const Key('quickAddAmount'),
      label: AddCopy.amount(entry.value, currency, empty: empty),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 64,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (currency != null)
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
                  Text(entry.display, style: figure),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, top: 9),
                    child: _Caret(color: context.line.brand),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The amount's caret: 3 × 43 dp in `brand`, on for half a second, off for
/// half (CSS `steps(1)` over 1 s). Steady with reduced motion.
class _Caret extends StatefulWidget {
  final Color color;

  const _Caret({required this.color});

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> {
  Timer? _timer;
  bool _on = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
    _on = true;
    if (!AppMotion.isReduced(context)) {
      _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (mounted) setState(() => _on = !_on);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _on ? 1 : 0,
      child: SizedBox(
        width: 3,
        height: 43,
        child: ColoredBox(color: widget.color),
      ),
    );
  }
}

/// "What was it?" (spec §3.2.3): centred, 48 dp, a 1.5 dp `track`
/// underline (2 dp `fg` focused).
class _NoteField extends StatelessWidget {
  final TextEditingController controller;

  const _NoteField({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    return TextField(
      key: const Key('quickAddNote'),
      controller: controller,
      textAlign: TextAlign.center,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      maxLength: ExpenseValidator.maxNoteLength,
      buildCounter:
          (_, {required currentLength, required isFocused, maxLength}) => null,
      style: (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      decoration: InputDecoration(
        hintText: AddCopy.noteLabel,
        filled: false,
        isDense: true,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: UnderlineInputBorder(
          borderSide: BorderSide(color: line.track, width: 1.5),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: line.track, width: 1.5),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: ink, width: 2),
        ),
      ),
    );
  }
}

/// A chip (spec §1.4, §3.2.4): 48 dp, fully round, a 1.5 dp `track`
/// border, its icon and label in `fg`; chosen, `fg` with `bg` icon and
/// text. Pressing scales it to 0.96 over
/// 160 ms (spec §5 demo 3); the choice itself shows at once.
class _Chip extends StatefulWidget {
  final String label;
  final String? semanticsLabel;
  final IconData? icon;

  /// Null: an action, not a choice.
  final bool? selected;
  final bool compact;
  final String? tooltip;
  final VoidCallback onTap;

  const _Chip({
    super.key,
    required this.label,
    this.semanticsLabel,
    this.icon,
    this.selected,
    this.compact = false,
    this.tooltip,
    required this.onTap,
  });

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final on = widget.selected ?? false;
    final ink = on
        ? theme.scaffoldBackgroundColor
        : theme.colorScheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LineShapes.round),
      side: on
          ? BorderSide(color: theme.colorScheme.onSurface, width: 1.5)
          : BorderSide(color: line.track, width: 1.5),
    );
    final reduced = AppMotion.isReduced(context);
    // One node: the chip's name, its state, and the ink well's tap and
    // focus.
    Widget chip = MergeSemantics(
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: widget.semanticsLabel ?? widget.label,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.96 : 1,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 160),
          curve: AppMotion.lineOut,
          child: Material(
            color: on ? theme.colorScheme.onSurface : Colors.transparent,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (v) => setState(() => _pressed = v),
              splashFactory: NoSplash.splashFactory,
              highlightColor: on ? Colors.transparent : line.raised,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    widget.icon == null ? 16 : 12,
                    0,
                    14,
                    0,
                  ),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: 18, color: ink),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          widget.label,
                          maxLines: 1,
                          softWrap: false,
                          style:
                              (theme.textTheme.titleSmall ?? const TextStyle())
                                  .copyWith(
                                    fontSize: widget.compact ? 14 : 15,
                                    fontWeight: FontWeight.w600,
                                    color: ink,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      chip = Tooltip(
        message: widget.tooltip!,
        excludeFromSemantics: true,
        child: chip,
      );
    }
    return chip;
  }
}

class _CenteredError extends StatelessWidget {
  final String message;

  const _CenteredError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }
}

/// The most used categories as chips in one scrolling row (spec §3.2.4),
/// plus the one chosen from the full list when it is not among them, and
/// More.
class _CategoryChoice extends StatelessWidget {
  final bool loaded;
  final List<ExpenseCategory> frequent;
  final List<ExpenseCategory> all;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onMore;

  const _CategoryChoice({
    required this.loaded,
    required this.frequent,
    required this.all,
    required this.selectedId,
    required this.onSelected,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(20, 10, 20, 2);
    if (!loaded) {
      return Padding(
        padding: padding,
        child: Shimmer(
          semanticsLabel: 'Loading categories',
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final w in [88.0, 104.0, 72.0, 96.0])
                SkeletonBox(width: w, height: 48, radius: LineShapes.round),
            ],
          ),
        ),
      );
    }
    final shown = [...frequent];
    if (selectedId != null && !shown.any((c) => c.id == selectedId)) {
      for (final c in all) {
        if (c.id == selectedId) shown.add(c);
      }
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AddCopy.categories,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          children: [
            for (final c in shown) ...[
              _Chip(
                key: Key('quickCategory_${c.id}'),
                label: c.name,
                icon: CategoryVisuals.iconFor(c.icon),
                selected: c.id == selectedId,
                onTap: () => onSelected(c.id),
              ),
              const SizedBox(width: 8),
            ],
            _Chip(
              key: const Key('quickCategory_all'),
              label: AddCopy.more,
              semanticsLabel: AddCopy.allCategories,
              icon: Icons.more_horiz_rounded,
              tooltip: AddCopy.allCategories,
              onTap: onMore,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Paid" and its two segments, Now | Pay later (spec §3.2.5): a radio
/// group of 48 dp segments, the chosen one `fg`. From 1.5× text "Paid"
/// moves above, and the segments stay on one line.
class _PaidChoice extends StatelessWidget {
  final bool payLater;
  final ValueChanged<bool> onChanged;

  const _PaidChoice({required this.payLater, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final label = ExcludeSemantics(
      child: Text(
        AddCopy.paid,
        style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: muted,
        ),
      ),
    );
    final segments = Semantics(
      container: true,
      explicitChildNodes: true,
      label: AddCopy.paid,
      child: _Segments(payLater: payLater, onChanged: onChanged),
    );
    if (MediaQuery.textScalerOf(context).scale(1) >= 1.5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, const SizedBox(height: 4), segments],
      );
    }
    return Row(
      children: [
        label,
        const SizedBox(width: 10),
        Expanded(child: segments),
      ],
    );
  }
}

class _Segments extends StatelessWidget {
  final bool payLater;
  final ValueChanged<bool> onChanged;

  const _Segments({required this.payLater, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Equal halves, unless a label needs more: then each gets its own
        // width and they share what is left; never two lines.
        double need(String s) {
          final p = TextPainter(
            text: TextSpan(
              text: s,
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final w = p.width + 28 + 4;
          p.dispose();
          return w;
        }

        final a = need(AddCopy.paidNow);
        final b = need(AddCopy.paidLater);
        final room = constraints.maxWidth;
        final int flexA;
        final int flexB;
        if (math.max(a, b) * 2 <= room) {
          flexA = flexB = 1;
        } else {
          final spare = math.max(0.0, room - a - b) / 2;
          flexA = ((a + spare) * 10).round();
          flexB = ((b + spare) * 10).round();
        }
        return Row(
          children: [
            Expanded(
              flex: flexA,
              child: _Segment(
                key: const Key('quickPaid_now'),
                label: AddCopy.paidNow,
                selected: !payLater,
                first: true,
                style: style,
                onTap: () => onChanged(false),
              ),
            ),
            Expanded(
              flex: flexB,
              child: _Segment(
                key: const Key('quickPaid_later'),
                label: AddCopy.paidLater,
                selected: payLater,
                first: false,
                style: style,
                onTap: () => onChanged(true),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final bool first;
  final TextStyle style;
  final VoidCallback onTap;

  const _Segment({
    super.key,
    required this.label,
    required this.selected,
    required this.first,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    const r = Radius.circular(LineShapes.round);
    final shape = RoundedRectangleBorder(
      borderRadius: first
          ? const BorderRadius.horizontal(left: r)
          : const BorderRadius.horizontal(right: r),
      side: BorderSide(color: selected ? fg : line.track, width: 1.5),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: false,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        pressedScale: 0.98,
        child: Material(
          color: selected ? fg : Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            highlightColor: selected ? Colors.transparent : line.raised,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: style.copyWith(
                        color: selected ? theme.scaffoldBackgroundColor : fg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A text link: 48 dp, underlined 2 dp in `brand` (spec §3.1.8).
class _TextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _TextLink({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: ink,
      ),
      child: Text(
        label,
        style: (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: ink,
          decoration: TextDecoration.underline,
          decorationColor: context.line.brand,
          decorationThickness: 2,
        ),
      ),
    );
  }
}

/// The docked number pad and Add (spec §3.2.7): on `nav-bg` under a
/// `hair` line, padded 6 / 16; the full-width filled Add is 52 dp, radius
/// 26, 17 dp. Pressing Add scales it to 0.96.
class _PadDock extends StatelessWidget {
  final bool showDecimal;
  final ValueChanged<AmountPadKey> onKey;
  final VoidCallback onClear;
  final String? error;
  final String saveLabel;
  final bool busy;
  final VoidCallback? onSave;

  const _PadDock({
    required this.showDecimal,
    required this.onKey,
    required this.onClear,
    required this.error,
    required this.saveLabel,
    required this.busy,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: line.navBg,
        border: Border(top: BorderSide(color: line.hair)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: FormFieldError(message: error!),
              ),
            AppAmountPad(
              showDecimal: showDecimal,
              onKey: onKey,
              onClear: onClear,
            ),
            const SizedBox(height: 6),
            // The save: `action` with `on-brand` text, 52 dp, radius 26,
            // 17 dp; it shrinks to 0.96 while pressed.
            Theme(
              data: theme.copyWith(
                filledButtonTheme: FilledButtonThemeData(
                  style: FilledButton.styleFrom(
                    backgroundColor: line.action,
                    foregroundColor: line.onBrand,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(LineShapes.save),
                    ),
                    textStyle:
                        (theme.textTheme.titleMedium ?? const TextStyle())
                            .copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                  ),
                ),
              ),
              child: PrimaryButton(
                buttonKey: const Key('quickAddSave'),
                label: saveLabel,
                isLoading: busy,
                pressedScale: 0.96,
                onPressed: onSave,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// While [active], takes vertical drags from the sheet, whose own drag
/// closes it without asking; a swipe down calls [onSwipeDown] instead.
/// Otherwise the sheet drags as usual.
class _SwipeGuard extends StatelessWidget {
  final bool active;
  final VoidCallback onSwipeDown;
  final Widget child;

  const _SwipeGuard({
    required this.active,
    required this.onSwipeDown,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // Always present, so turning it on never rebuilds the sheet.
    return GestureDetector(
      onVerticalDragUpdate: active ? (_) {} : null,
      onVerticalDragEnd: active
          ? (details) {
              if ((details.primaryVelocity ?? 0) > 300) onSwipeDown();
            }
          : null,
      child: child,
    );
  }
}

/// Every category, for when the one needed is not a shortcut.
class _AllCategoriesSheet extends StatelessWidget {
  final List<ExpenseCategory> categories;
  final String? selectedId;

  const _AllCategoriesSheet({
    required this.categories,
    required this.selectedId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = [
      for (final c in categories)
        if (!c.isArchived) c,
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSheetHeader(title: 'Choose a category'),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                AppGroupedList(
                  dividerIndent: AppSizes.avatarSm + AppSpacing.md,
                  children: [
                    for (final c in shown)
                      AppListRow(
                        key: Key('allCategory_${c.id}'),
                        leading: IconTile(
                          icon: CategoryVisuals.iconFor(c.icon),
                          color: CategoryVisuals.adaptiveColor(
                            context,
                            c.colorHex,
                          ),
                          size: AppSizes.avatarSm,
                        ),
                        title: c.name,
                        trailing: c.id == selectedId
                            ? Icon(
                                Icons.check_rounded,
                                color: theme.colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(c.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
