import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_copy.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_amount_pad.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/refused_key_note.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../budget/presentation/start_next_period.dart';
import '../../../dashboard/presentation/line/home_budget_actions.dart';
import '../../../dashboard/presentation/line/home_not_started.dart';
import '../../../dashboard/presentation/line/home_set_up_focus.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../pay_later/domain/entities/pay_later_tab.dart';
import '../../../pay_later/domain/entities/pay_later_failure.dart';
import '../../../pay_later/domain/usecases/get_tabs_usecase.dart';
import '../../../pay_later/presentation/widgets/tab_selector.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/usecases/rank_categories_by_use_usecase.dart';
import '../../domain/validators/expense_validator.dart';
import '../bloc/expense_bloc.dart';
import '../bloc/expense_event.dart';
import '../bloc/expense_state.dart';
import '../widgets/category_chooser_sheet.dart';
import '../widgets/expense_date_rules.dart';
import '../widgets/expense_undo.dart';
import '../widgets/form_field_error.dart';
import '../widgets/today_impact.dart';
import 'add_copy.dart';
import 'add_description_field.dart';
import 'add_parts.dart';
import 'amount_entry.dart';
import '../../../../l10n/l10n.dart';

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

  // outside: P5
  /// Over the lock screen (the tile's opt-in "Add from the lock screen"):
  /// the sheet shows no more than the widget does. One figure, beside Add;
  /// no line, no tomorrow, no Used before or Description suggestions (both
  /// are history), no Pay later, no More details (it opens the app), and
  /// the categories in a fixed order (A to Z), never ranked by use. What
  /// it adds is marked "Added while locked".
  final bool lockedView;

  const QuickAddSheet({
    super.key,
    this.initialAmount,
    this.initialNote,
    this.currency,
    this.lockedView = false, // outside: P5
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
    if (route == HomeSetUpFocus.route) {
      HomeSetUpFocus.request();
      GoRouter.of(context).go(AppRouter.homePath);
      return;
    }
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

  /// The Description box has the keyboard: the pad folds away and Add
  /// rides on the keyboard with what it leaves today beside it.
  bool _typing = false;

  bool _payLater = false;
  String? _tabId;
  List<PayLaterTab>? _tabs;
  bool _loadingTabs = false;
  bool _tabsFailed = false;

  String? _amountError;

  /// Says why a pad key did nothing.
  final RefusedKeyController _refused = RefusedKeyController();
  String? _categoryError;
  String? _dateError;
  String? _tabError;
  String? _saveError;

  /// The amount the preview's live region speaks: the amount as it was
  /// when typing last paused.
  late double _spokenDraft = _entry.value;

  DateTime get _today => DateTime(_now.year, _now.month, _now.day);

  /// outside: P5 — the category chips over the lock screen, as many as
  /// the ranked row offers (`RankCategoriesByUseUseCase`'s limit).
  static const int _lockedShortcuts = 5;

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

  /// A budget started (or changed) elsewhere while the sheet is open, as
  /// "Start December today" does: read the one shown again.
  StreamSubscription<void>? _budgetsChanged;

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(ExpenseLoadQuickAdd(now: _now));
    _hadNote = _note.text.trim().isNotEmpty;
    _note.addListener(_onNoteChanged);
    _budgetsChanged = RefreshBuses.budgets.changes.listen((_) {
      if (!mounted) return;
      final bloc = context.read<ExpenseBloc>();
      bloc.add(
        ExpenseLoadQuickAdd(now: _now, budgetId: bloc.state.quickAddBudget?.id),
      );
    });
  }

  @override
  void dispose() {
    _budgetsChanged?.cancel();
    _announceTimer?.cancel();
    _note.dispose();
    _refused.dispose();
    super.dispose();
  }

  bool _hadNote = false;

  /// Rebuilds only when the note starts or stops counting as input.
  void _onNoteChanged() {
    final has = _note.text.trim().isNotEmpty;
    if (has != _hadNote) setState(() => _hadNote = has);
  }

  void _onKey(AmountPadKey key) {
    if (_entry.refusal(key) case final why?) return _refused.refuse(why);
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
  /// the key itself): once the keys stop, the preview's words line takes
  /// the new figures and, with a screen reader on, the amount is said; if
  /// the draft went past today's amount (or back within it) since it was
  /// last said, that is said once with it.
  void _announceAmountSoon() {
    _announceTimer?.cancel();
    _announceTimer = Timer(QuickAddSheet.amountAnnounceDelay, () {
      if (!mounted) return;
      final state = context.read<ExpenseBloc>().state;
      final wasSaid = _preview(state)?.$3;
      if (_spokenDraft != _entry.value) {
        setState(() => _spokenDraft = _entry.value);
      }
      if (!MediaQuery.accessibleNavigationOf(context)) return;
      final now = _preview(state)?.$2;
      final wasOver = (wasSaid?.overToday ?? 0) > 0;
      final isOver = (now?.overToday ?? 0) > 0;
      final crossing = wasSaid == null || now == null || wasOver == isOver
          ? null
          : (isOver ? AddCopy.crossed(now) : AddCopy.backUnder);
      final amount = AddCopy.amount(
        _entry.value,
        state.quickAddBudget?.currency,
        empty: _entry.isEmpty,
      );
      SemanticsService.announce(
        crossing == null ? amount : '$amount. $crossing',
        Directionality.of(context),
      );
    });
  }

  /// Closes the keyboard: the pad is back for the amount.
  void _backToAmount() => FocusManager.instance.primaryFocus?.unfocus();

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
    _chooseOnlyTab();
  }

  /// With Pay later on and no tab chosen, a lone tab that fits is chosen.
  void _chooseOnlyTab() {
    if (!_payLater || _tabId != null) return;
    final currency = context.read<ExpenseBloc>().state.quickAddBudget?.currency;
    final id = TabSelector.onlyChoice(_tabs, currency);
    if (id != null) setState(() => _tabId = id);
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
        _chooseOnlyTab();
      case PayLaterError(:final failure):
        debugPrint('[error] Loading tabs for quick add: ${failure.message}');
        setState(() {
          _loadingTabs = false;
          _tabsFailed = true;
        });
    }
  }

  Future<void> _pickDate(BudgetEntity? budget) async {
    // A budget that starts later has no day yet: the year to today, as
    // without one, so the picker never offers a future day.
    final firstDate = budget == null || _startsLater(budget)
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
      helpText: context.l10n.addDateHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
      _dateError = null;
    });
  }

  Future<void> _pickFromAll(CategoryRanking ranking) async {
    final id = await CategoryChooserSheet.show(
      context,
      categories: ranking.all,
      used: ranking.used.length,
      selectedId: _categoryId,
    );
    if (id != null && mounted) _pickCategory(id);
  }

  /// Another running budget to save to (T-07): the sheet reads that one's
  /// figures and saves there.
  Future<void> _chooseBudget(ExpenseState state) async {
    final current = state.quickAddBudget;
    final picked = await AppBottomSheet.show<BudgetEntity>(
      context: context,
      builder: (context) => _BudgetChooser(
        budgets: state.quickAddRunning,
        selectedId: current?.id,
      ),
    );
    if (picked == null || !mounted || picked.id == current?.id) return;
    _useBudget(picked);
  }

  /// Saves to [budget] instead: the sheet reads its figures; what was
  /// entered stays.
  void _useBudget(BudgetEntity budget) {
    AppHaptics.selection();
    context.read<ExpenseBloc>().add(
      ExpenseLoadQuickAdd(now: _now, budgetId: budget.id),
    );
  }

  /// Home's "Start it today instead?": the sheet that sets both ways side
  /// by side, then starts it (the budgets bus then reloads this sheet).
  /// Without the engine's figures it starts it at once, with Undo.
  void _startToday(ExpenseState state) {
    final budget = state.quickAddBudget;
    if (budget == null) return;
    final input = state.quickAddInput;
    final e = input == null ? null : _calculator.calculate(input);
    if (e != null && e.daysUntilStart > 0) {
      unawaited(StartTodaySheet.show(context, e));
    } else {
      unawaited(HomeBudgetActions.startToday(context, budget.id));
    }
  }

  /// The budgets running today other than [budget].
  static List<BudgetEntity> _others(ExpenseState state, BudgetEntity budget) =>
      [
        for (final b in state.quickAddRunning)
          if (b.id != budget.id) b,
      ];

  /// Add with the budget not started: where should it go? Start it today,
  /// or another running budget (Add then saves there).
  Future<void> _askWhere(ExpenseState state) async {
    final budget = state.quickAddBudget!;
    final input = state.quickAddInput;
    final e = input == null ? null : _calculator.calculate(input);
    final picked = await AppBottomSheet.show<Object>(
      context: context,
      builder: (_) => _WhereSheet(
        budget: budget,
        others: _others(state, budget),
        title: AddCopy.whereShouldGo(_entry.value, budget.currency),
        startSub: e == null || e.daysUntilStart <= 0
            ? null
            : AddCopy.aboutADay(
                LineCopy.safeFull(
                  NotStartedFigures.fromToday(e),
                  budget.currency,
                ),
                budget.endDate,
              ),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked is BudgetEntity) {
      _useBudget(picked);
    } else {
      _startToday(state);
    }
  }

  /// The New tab form over this sheet; "Add tab" comes back with the new
  /// tab chosen, and closing it leaves everything as it was.
  Future<void> _createTab(BudgetEntity? budget) async {
    final currency = budget?.currency;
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
    final notStarted = _startsLater(budget);
    // A budget that starts later: no day of it can be picked yet, so Add
    // asks where it should go rather than naming its period.
    final dateError = notStarted
        ? null
        : ExpenseDateRules.outsideBudget(_date, budget);
    final tabError = _payLater && _tabId == null
        ? context.l10n.addChooseTab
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
    if (notStarted) {
      unawaited(_askWhere(state));
      return;
    }

    final now = QuickAddSheet.clock();
    final date = _date;
    final note = _note.text.trim();
    // Today's expense takes the clock's time; one for an earlier day gets
    // none rather than an invented one (its midnight only sorts it).
    final today = DateUtils.isSameDay(date, now);
    final expense = ExpenseEntity(
      id: const Uuid().v4(),
      budgetId: budget.id,
      amount: double.parse(_entry.normalized),
      categoryId: _categoryId!,
      note: note.isEmpty ? null : note,
      date: date,
      time: today
          ? DateTime(date.year, date.month, date.day, now.hour, now.minute)
          : DateTime(date.year, date.month, date.day),
      hasTime: today,
      createdAt: now,
      updatedAt: now,
      addedWhileLocked: widget.lockedView, // outside: P5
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
      title: context.l10n.addDiscardTitle,
      message: context.l10n.addDiscardMessage,
      confirmLabel: context.l10n.addDiscard,
      cancelLabel: context.l10n.commonKeepEditing,
      isDestructive: true,
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  void _onState(BuildContext context, ExpenseState state) {
    if (state.status == ExpenseBlocStatus.success &&
        state.lastAction == ExpenseAction.created) {
      // An ordinary add, even one that went over: the crossing had its
      // tap on the key that crossed.
      AppHaptics.confirm();
      final added = state.expense!;
      final messenger = ScaffoldMessenger.of(context);
      final reduced = AppMotion.isReduced(context);
      // One after another: the sheet drops, then the new piece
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
  Widget? _periodNotice(BudgetEntity budget, ExpenseState state) {
    if (_startsLater(budget)) {
      // Home's two ways on, the one that keeps the budget whole first.
      final others = _others(state, budget);
      return AppNotice(
        tone: AppTone.caution,
        icon: Icons.event_outlined,
        title: AddCopy.startsOn(budget.name, budget.startDate),
        action: Wrap(
          spacing: AppSpacing.md,
          children: [
            TextButton(
              key: const Key('quickAddStartToday'),
              onPressed: () => _startToday(state),
              child: Text(AddCopy.startToday(budget.name)),
            ),
            if (others.length == 1)
              TextButton(
                key: const Key('quickAddUseOther'),
                onPressed: () => _useBudget(others.single),
                child: Text(AddCopy.addInstead(others.single.name)),
              )
            else if (others.length > 1)
              TextButton(
                key: const Key('quickAddUseOther'),
                onPressed: () => _chooseBudget(state),
                child: Text(AddCopy.addElsewhere),
              ),
          ],
        ),
      );
    }
    if (budget.isActiveOn(_today) || budget.isActiveOn(_date)) return null;
    return AppNotice(
      tone: AppTone.caution,
      icon: Icons.event_busy_outlined,
      title: AddCopy.endedOn(budget.name, budget.endDate),
      action: Wrap(
        spacing: AppSpacing.md,
        children: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(StartNextPeriod.location(budget.id)),
            child: Text(AddCopy.startNewPeriod),
          ),
          TextButton(
            onPressed: () => _pickDate(budget),
            child: Text(AddCopy.addToDayIn(budget.name)),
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

  // outside: P5
  /// Every category that isn't archived, A to Z: the lock screen's fixed
  /// order, which says nothing about what was bought.
  static List<ExpenseCategory> _fixedOrder(ExpenseState state) =>
      [...state.categoryRanking.all]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  Widget _buildSheet(BuildContext context, ExpenseState state) {
    final locked = widget.lockedView; // outside: P5
    final budget = state.quickAddBudget;
    final loaded = state.quickAddLoad == QuickAddLoad.loaded;
    final failed = state.quickAddLoad == QuickAddLoad.failed;
    final noBudget = loaded && budget == null;
    final currency = budget?.currency;
    final notice = loaded && budget != null
        ? _periodNotice(budget, state)
        : null;
    final preview = _preview(state);
    final busy = state.isBusy;
    final fixed = locked ? _fixedOrder(state) : null; // outside: P5

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Why a key did nothing shows in the line under the figure, which
        // also carries the amount's error.
        RefusedKeyNote(
          controller: _refused,
          // While typing, a tap on the amount brings the pad back.
          figure: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _typing ? _backToAmount : null,
            child: _AmountDisplay(
              entry: _entry,
              currency: currency,
              hasError: _amountError != null,
            ),
          ),
          idle: _amountError != null
              ? Center(child: _CenteredError(message: _amountError!))
              : _typing
              ? Center(
                  child: _TextLink(
                    key: const Key('quickAddBackToAmount'),
                    label: AddCopy.tapToChangeAmount,
                    small: true,
                    onPressed: _backToAmount,
                  ),
                )
              : null,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: AddDescriptionField(
            controller: _note,
            past: locked ? const [] : state.pastDescriptions, // outside: P5
            loading: !loaded && !failed,
            categories: state.categories,
            categoryId: _categoryId,
            onCategory: (id) => setState(() {
              _categoryId = id;
              if (id != null) _categoryError = null;
            }),
            onTypingChanged: (typing) {
              if (typing != _typing) setState(() => _typing = typing);
            },
          ),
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
              title: context.l10n.addLoadFailedTitle,
              message: context.l10n.addLoadFailedMessage,
              action: TextButton(
                onPressed: () => context.read<ExpenseBloc>().add(
                  ExpenseLoadQuickAdd(now: _now),
                ),
                child: Text(context.l10n.commonTryAgain),
              ),
            ),
          )
        else if (noBudget)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: AppNotice(
              tone: AppTone.caution,
              icon: Icons.account_balance_wallet_outlined,
              title: AddCopy.needsBudgetTitle,
              message: AddCopy.needsBudget,
              // Home asks for the budget: the sheet closes onto it, with
              // its amount focused.
              action: TextButton(
                key: const Key('setUpOnToday'),
                onPressed: () =>
                    Navigator.of(context).pop(HomeSetUpFocus.route),
                child: Text(AddCopy.setUpOnToday),
              ),
            ),
          )
        else ...[
          AddCategoryChoice(
            loaded: loaded,
            // outside: P5 — over the lock screen, A to Z.
            frequent: fixed == null
                ? state.frequentCategories
                : fixed.take(_lockedShortcuts).toList(),
            all: state.categories,
            selectedId: _categoryId,
            onSelected: _pickCategory,
            onMore: () => _pickFromAll(
              fixed == null
                  ? state.categoryRanking
                  : CategoryRanking(notUsed: fixed),
            ),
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
          if (!locked) // outside: P5 — no Pay later over the lock screen.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: AddPaidChoice(
                payLater: _payLater,
                onChanged: _setPayLater,
              ),
            ),
          // Opens under the switch as it fades in and closes once it has
          // faded out; what is below moves with it. The pad is docked, so
          // its keys stay where they are.
          if (!locked)
            AppAnimatedSize(
              duration: AppMotion.standard,
              curve: AppMotion.lineOut,
              alignment: Alignment.topCenter,
              child: AppFadeSwap(
                duration: AppMotion.micro,
                child: _payLater
                    ? Padding(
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
                          onCreateTab: () => _createTab(budget),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ),
        ],
        if (loaded && budget != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: _BudgetLine(
              budget: budget,
              // Whenever another budget runs today, even if this one
              // doesn't.
              onChange: _others(state, budget).isNotEmpty
                  ? () => _chooseBudget(state)
                  : null,
            ),
          ),
        // outside: P5 — over the lock screen, the figure beside Add alone.
        if (preview != null && !locked)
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
        if (locked) // outside: P5 — More details would open the app.
          const SizedBox(height: 12)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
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
          typing: _typing,
          lockedView: locked, // outside: P5
          live: preview == null
              ? null
              : (
                  figure: AddCopy.figure(preview.$2),
                  words: AddCopy.words(preview.$2),
                  over: preview.$2.overToday > 0,
                ),
          // No amount in a stand-in currency before the budget is known.
          saveLabel: AddCopy.save(_entry.value, currency),
          busy: busy,
          onSave: budget != null ? () => _save(state) : null,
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
            AddChip(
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
                // An amount reads left to right in every language (its
                // digits are Western): sign, digits, caret.
                textDirection: TextDirection.ltr,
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
/// half (CSS `steps(1)` over 1 s). Steady with reduced motion (spec §5).
///
/// The blink only runs while it can be seen: it stops (caret on) while
/// tickers are muted below a covering route ([TickerMode]) and while the
/// app is in the background, and starts again on return.
class _Caret extends StatefulWidget {
  final Color color;

  const _Caret({required this.color});

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with WidgetsBindingObserver {
  Timer? _timer;
  bool _on = true;

  /// Motion allowed and tickers on here.
  bool _blinks = false;

  /// The app is on screen.
  bool _foreground = true;

  static bool _isForeground(AppLifecycleState? state) =>
      state == null ||
      state == AppLifecycleState.resumed ||
      state == AppLifecycleState.inactive;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _blinks = TickerMode.of(context) && !AppMotion.isReduced(context);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = _isForeground(state);
    if (foreground == _foreground) return;
    _foreground = foreground;
    setState(_sync);
  }

  /// Starts or stops the blink to match [_blinks] and [_foreground]; the
  /// caret is on whenever it starts or stops.
  void _sync() {
    final run = _blinks && _foreground;
    if (run == (_timer != null)) return;
    _timer?.cancel();
    _timer = null;
    _on = true;
    if (run) {
      _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (mounted) setState(() => _on = !_on);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

/// A text link: 48 dp, underlined 2 dp in `brand` (spec §3.1.8).
class _TextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  /// 13 dp, as the line under the amount.
  final bool small;

  const _TextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.small = false,
  });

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
          fontSize: small ? 13 : 15,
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

  /// The keyboard is up: the pad folds away as it rises (the two meet, so
  /// Add rides up on the keyboard) and comes back as it drops.
  final bool typing;

  /// What Add leaves today, beside Add while the keyboard hides the
  /// preview; null when there is no preview (another day).
  final ({String figure, String words, bool over})? live;

  // outside: P5
  /// Over the lock screen: [live] is the one figure, always beside Add.
  final bool lockedView;

  const _PadDock({
    required this.showDecimal,
    required this.onKey,
    required this.onClear,
    required this.error,
    required this.saveLabel,
    required this.busy,
    required this.onSave,
    this.typing = false,
    this.live,
    this.lockedView = false, // outside: P5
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
            // Clipped and faded while it folds; out of the tree and of
            // the focus order once folded.
            TweenAnimationBuilder<double>(
              tween: Tween(end: typing ? 0 : 1),
              duration: AppMotion.isReduced(context)
                  ? Duration.zero
                  : AppMotion.standard,
              curve: AppMotion.lineOut,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: AppAmountPad(
                  showDecimal: showDecimal,
                  onKey: onKey,
                  onClear: onClear,
                ),
              ),
              builder: (context, t, pad) => t == 0
                  ? const SizedBox(width: double.infinity)
                  : ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: t,
                        child: Opacity(opacity: t, child: pad),
                      ),
                    ),
            ),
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
              child: Row(
                children: [
                  AppAnimatedSize(
                    duration: AppMotion.standard,
                    curve: AppMotion.lineOut,
                    alignment: AlignmentDirectional.centerStart,
                    child: (typing || lockedView) && live != null
                        ? _LiveLeft(live: live!, crossFade: lockedView)
                        : const SizedBox(height: 52),
                  ),
                  Expanded(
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
          ],
        ),
      ),
    );
  }
}

/// Beside Add while the keyboard is up: "₹318.18 / left today", faded in
/// once the pad has made room.
class _LiveLeft extends StatelessWidget {
  final ({String figure, String words, bool over}) live;

  // outside: P5
  /// Over the lock screen this is the sheet's one figure: each new figure
  /// cross-fades in over 160 ms (in place with reduced motion).
  final bool crossFade;

  const _LiveLeft({required this.live, this.crossFade = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = live.over
        ? context.tone(AppTone.critical).accent
        : theme.colorScheme.onSurface;
    return Semantics(
      container: true,
      label: CurrencyFormatter.forSpeech('${live.figure} ${live.words}'),
      excludeSemantics: true,
      child: FadeSlideIn(
        offset: 0,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _crossFading(
                context,
                Text(
                  live.figure,
                  key: ValueKey(live.figure),
                  style: LineType.rowTitle.copyWith(
                    color: ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                live.words,
                style: LineType.meta.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // outside: P5
  /// [figure] as it is, or cross-fading from the last one ([crossFade]).
  Widget _crossFading(BuildContext context, Widget figure) {
    if (!crossFade) return figure;
    return AnimatedSwitcher(
      duration: AppMotion.isReduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      switchInCurve: AppMotion.lineOut,
      switchOutCurve: AppMotion.lineOut,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      child: figure,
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

/// Where the expense is saved (T-07): "To December, 1–30 Dec". When more
/// than one budget runs today, the line is a button that offers the
/// others; with one it only says it.
class _BudgetLine extends StatelessWidget {
  final BudgetEntity budget;
  final VoidCallback? onChange;

  const _BudgetLine({required this.budget, this.onChange});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = theme.colorScheme.onSurface;
    final words = AddCopy.savesTo(
      budget.name,
      AppDates.span(budget.startDate, budget.endDate),
    );
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: words.lead),
          TextSpan(
            text: budget.name,
            style: TextStyle(color: ink, fontWeight: FontWeight.w700),
          ),
          TextSpan(text: words.tail),
        ],
      ),
      style: LineType.meta.copyWith(color: muted),
    );
    if (onChange == null) {
      return Semantics(
        label: words.spoken,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: text,
        ),
      );
    }
    return Semantics(
      button: true,
      label: '${words.spoken}. ${AddCopy.changeBudget}',
      excludeSemantics: true,
      onTap: onChange,
      child: InkWell(
        key: const Key('quickAddBudgetLine'),
        onTap: onChange,
        borderRadius: BorderRadius.circular(8),
        splashFactory: NoSplash.splashFactory,
        highlightColor: context.line.raised,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Flexible(child: text),
              const SizedBox(width: 4),
              Icon(Icons.expand_more_rounded, size: 18, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The running budgets, the one saved to ticked; picking one closes the
/// sheet with it.
class _BudgetChooser extends StatelessWidget {
  final List<BudgetEntity> budgets;
  final String? selectedId;

  const _BudgetChooser({required this.budgets, required this.selectedId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          title: AddCopy.budgetSheetTitle,
          subtitle: AddCopy.budgetSheetSub,
        ),
        for (final (i, b) in budgets.indexed)
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: b.id == selectedId,
            label: '${b.name}, ${AppDates.span(b.startDate, b.endDate)}',
            excludeSemantics: true,
            onTap: () => Navigator.of(context).pop(b),
            child: InkWell(
              key: Key('quickAddBudget_${b.id}'),
              onTap: () => Navigator.of(context).pop(b),
              splashFactory: NoSplash.splashFactory,
              highlightColor: context.line.raised,
              child: Container(
                constraints: const BoxConstraints(minHeight: 60),
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : Border(top: BorderSide(color: context.line.hair)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            b.name,
                            style: LineType.rowTitle.copyWith(color: ink),
                          ),
                          Text(
                            AppDates.span(b.startDate, b.endDate),
                            style: LineType.meta.copyWith(color: muted),
                          ),
                        ],
                      ),
                    ),
                    if (b.id == selectedId)
                      Icon(Icons.check_rounded, color: ink),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// Add with the budget not started yet: "Where should ₹250 go?", each way
/// with what it does, in the notice's order: start [budget] today, then
/// each budget running today. Closes with `true` for starting today, or
/// the budget picked; Keep editing closes with nothing.
class _WhereSheet extends StatelessWidget {
  final BudgetEntity budget;
  final List<BudgetEntity> others;
  final String title;

  /// "About ₹837.83 a day, to 14 Jan"; null when it can't be worked out.
  final String? startSub;

  const _WhereSheet({
    required this.budget,
    required this.others,
    required this.title,
    required this.startSub,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;

    Widget way({
      required Key key,
      required String name,
      required String? sub,
      required Object result,
      required bool first,
    }) => Semantics(
      button: true,
      label: sub == null ? name : '$name, $sub',
      excludeSemantics: true,
      onTap: () => Navigator.of(context).pop(result),
      child: InkWell(
        key: key,
        onTap: () => Navigator.of(context).pop(result),
        splashFactory: NoSplash.splashFactory,
        highlightColor: context.line.raised,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            border: first
                ? null
                : Border(top: BorderSide(color: context.line.hair)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, style: LineType.rowTitle.copyWith(color: ink)),
                    if (sub != null)
                      Text(sub, style: LineType.meta.copyWith(color: muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(
          title: title,
          subtitle: '${AddCopy.startsOn(budget.name, budget.startDate)}.',
        ),
        way(
          key: const Key('quickAddWhere_start'),
          name: AddCopy.startToday(budget.name),
          sub: startSub,
          result: true,
          first: true,
        ),
        for (final b in others)
          way(
            key: Key('quickAddWhere_${b.id}'),
            name: b.name,
            sub: AppDates.span(b.startDate, b.endDate),
            result: b,
            first: false,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: TextButton(
            key: const Key('quickAddWhereKeep'),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AddCopy.keepEditing),
          ),
        ),
      ],
    );
  }
}
