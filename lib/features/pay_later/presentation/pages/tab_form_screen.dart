import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_disclosure.dart';
import '../../../../core/widgets/app_form_action_bar.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../../data/services/tab_reminder_service.dart';
import '../../domain/entities/pay_later_tab.dart';
import '../../domain/entities/settle_rhythm.dart';
import '../../domain/services/pay_later_ledger.dart';
import '../../domain/services/settle_schedule.dart';
import '../bloc/tab_form_cubit.dart';
import '../bloc/tab_form_rhythms.dart';
import '../bloc/tab_form_state.dart';
import '../widgets/settle_rhythm_sheet.dart';
import '../widgets/tab_branch_line.dart';
import '../widgets/tab_form_parts.dart';
import '../../../../l10n/l10n.dart';

/// Add/Edit a Pay Later tab. The create route pops the new tab's id.
class TabFormScreen extends StatefulWidget {
  /// Null when creating.
  final String? tabId;

  /// Currency a new tab starts with (query parameter), else the active
  /// budget's.
  final String? currency;

  /// The day the form works its dates out for; the clock's when null.
  final DateTime? today;

  const TabFormScreen({super.key, this.tabId, this.currency, this.today});

  @override
  State<TabFormScreen> createState() => _TabFormScreenState();
}

class _TabFormScreenState extends State<TabFormScreen> {
  bool get _isEditing => widget.tabId != null;

  /// The form, to ask before Close discards what was typed.
  final _form = GlobalKey<_TabFormState>();

  @override
  void initState() {
    super.initState();
    context.read<TabFormCubit>().load(
      tabId: widget.tabId,
      currencyQuery: widget.currency,
    );
  }

  void _close([String? createdId]) {
    if (context.canPop()) {
      context.pop(createdId);
    } else {
      context.go(AppRouter.payLaterPath);
    }
  }

  /// Close: asks first when the form holds something unsaved, the question
  /// growing out of the button ([origin]).
  void _requestClose(Offset origin) {
    final form = _form.currentState;
    if (form == null) return _close();
    form.requestClose(origin: origin);
  }

  void _retry() => context.read<TabFormCubit>().load(
    tabId: widget.tabId,
    currencyQuery: widget.currency,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? _t.payLaterEditTab : _t.planNewTab),
        leading: Builder(
          builder: (button) => IconButton(
            tooltip: _t.commonClose,
            icon: const Icon(Icons.close_rounded),
            onPressed: () {
              final box = button.findRenderObject() as RenderBox?;
              _requestClose(
                box == null || !box.hasSize
                    ? Offset.zero
                    : box.localToGlobal(box.size.center(Offset.zero)),
              );
            },
          ),
        ),
      ),
      body: BlocConsumer<TabFormCubit, TabFormState>(
        listenWhen: (a, b) => a.saved != b.saved || a.saveError != b.saveError,
        listener: (context, state) {
          final saved = state.saved;
          if (saved != null) {
            AppHaptics.confirm();
            AppSnack.show(
              context,
              _isEditing ? _t.payLaterTabSaved : _t.payLaterTabAdded,
            );
            _close(_isEditing ? null : saved.id);
          } else if (state.saveError != null) {
            AppSnack.show(context, state.saveError!);
          }
        },
        builder: (context, state) {
          switch (state.status) {
            case TabFormStatus.loading:
              return const FormSkeleton(rows: 6);
            case TabFormStatus.notFound:
              return EmptyState(
                icon: Icons.receipt_long_outlined,
                title: _t.payLaterTabNotFound,
                message: _t.payLaterMayBeDeleted,
                actionLabel: _t.payLaterBackToPayLater,
                actionIcon: Icons.arrow_back_rounded,
                onAction: _close,
              );
            case TabFormStatus.loadFailed:
              return ErrorState(
                title: TabFormCubit.loadFailedTitle,
                message: TabFormCubit.loadFailedMessage,
                onRetry: _retry,
              );
            case TabFormStatus.ready:
              return _TabForm(
                key: _form,
                state: state,
                today: (widget.today ?? DateTime.now()).dateOnly,
              );
          }
        },
      ),
    );
  }
}

class _TabForm extends StatefulWidget {
  final TabFormState state;
  final DateTime today;

  const _TabForm({super.key, required this.state, required this.today});

  @override
  State<_TabForm> createState() => _TabFormState();
}

/// One answer in the Settle up list and the key its row goes by.
typedef _Option = ({String id, SettleRhythm rhythm});

/// The form (spec): name, type, the Settle up list with each rhythm's next
/// date, the tab's branch as a preview, Remind me, the locked currency
/// when it is fixed, and contact, note and defaults folded in one row.
class _TabFormState extends State<_TabForm> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _note = TextEditingController();

  String? _nameError;
  PayLaterTabCategory _category = PayLaterTabCategory.other;
  late String _currency;

  /// The chosen rhythm; a new tab starts on When asked (never overdue).
  SettleRhythm _rhythm = const OnDemand();

  /// A rhythm made under Something else: it joins the list.
  SettleRhythm? _extra;

  /// What the every-N-days answers count from, and the day the monthly
  /// answer uses (see [TabFormRhythms.anchorFor] and
  /// [TabFormRhythms.monthDayFor]).
  late final DateTime _anchor;
  late final int _monthDay;
  String? _defaultCategoryId;
  bool _reminderEnabled = false;
  int _reminderOffset = 0;

  PayLaterTab? get _original => widget.state.original;
  DateTime get _today => widget.today;

  /// What the form held when it opened, to tell whether closing loses
  /// anything.
  late final String _baseline;

  String _signature() => [
    _name.text.trim(),
    _contact.text.trim(),
    _note.text.trim(),
    _category.name,
    _currency,
    _rhythm,
    _defaultCategoryId,
    _reminderEnabled,
    _reminderOffset,
  ].join('|');

  /// Whether leaving now would lose something the person entered. A saved
  /// tab has nothing to lose.
  bool get _isDirty => widget.state.saved == null && _signature() != _baseline;

  /// Asks before discarding (the bill form's question); closes at once when
  /// nothing changed. The dialog grows out of [origin].
  Future<void> requestClose({required Offset origin}) async {
    if (!_isDirty) return _leave();
    FocusManager.instance.primaryFocus?.unfocus();
    final editing = _original != null;
    final discard = await ConfirmationDialog.show(
      context: context,
      title: editing ? _t.payLaterDiscardChanges : _t.payLaterDiscardTab,
      message: editing
          ? _t.payLaterChangesNotSaved
          : _t.payLaterEnteredNotSaved,
      confirmLabel: _t.commonDiscard,
      cancelLabel: _t.commonKeepEditing,
      isDestructive: true,
      origin: origin,
    );
    if (discard && mounted) _leave();
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.payLaterPath);
    }
  }

  /// The back gesture comes from the screen's start edge.
  Offset _edge() {
    final size = MediaQuery.sizeOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Offset(rtl ? size.width : 0, size.height / 2);
  }

  @override
  void initState() {
    super.initState();
    final original = _original;
    _currency = widget.state.defaultCurrency;
    _anchor = TabFormRhythms.anchorFor(original?.rhythm, _today);
    _monthDay = TabFormRhythms.monthDayFor(original?.rhythm, _today);
    if (original != null) _fill(original);
    _baseline = _signature();
    // Typing rebuilds only when it changes whether back has to ask.
    for (final c in [_name, _contact, _note]) {
      c.addListener(_onTextChanged);
    }
  }

  bool _askOnBack = false;

  void _onTextChanged() {
    final dirty = _isDirty;
    if (dirty != _askOnBack) setState(() => _askOnBack = dirty);
  }

  void _fill(PayLaterTab original) {
    _name.text = original.name;
    _contact.text = original.contact ?? '';
    _note.text = original.note ?? '';
    _category = original.category;
    _currency = original.currency;
    _defaultCategoryId = original.defaultCategoryId;
    _reminderEnabled = original.reminderEnabled;
    _reminderOffset = original.reminderOffsetDays.clamp(0, 7);
    _rhythm = original.rhythm;
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _note.dispose();
    super.dispose();
  }

  /// When asked, every week, every 15 days, every month on the day; then
  /// the edited tab's own rhythm when it is none of those, and one made
  /// under Something else.
  List<_Option> get _options {
    final presets = TabFormRhythms.presets(
      anchor: _anchor,
      monthDay: _monthDay,
    );
    const ids = ['onDemand', 'every7', 'every15', 'monthly'];
    final options = <_Option>[
      for (final (i, r) in presets.indexed) (id: ids[i], rhythm: r),
    ];
    final current = _original?.rhythm;
    if (current != null && !presets.contains(current)) {
      options.add((id: 'current', rhythm: current));
    }
    final extra = _extra;
    if (extra != null && !options.any((o) => o.rhythm == extra)) {
      options.add((id: 'custom', rhythm: extra));
    }
    return options;
  }

  /// "Next: Wed 16 Dec"; the selected answer also says how far off
  /// ("Next: Tue 15 Dec, in 6 days"); the edited tab's own rhythm ends
  /// "as now", and another one says what it would make overdue.
  String _subFor(SettleRhythm r, {required bool selected}) {
    final original = _original;
    final isCurrent = original != null && r == original.rhythm;
    String text;
    if (r is OnDemand) {
      text = TabFormRhythms.whenAskedSub;
    } else {
      final due = TabFormRhythms.dueFor(r, _today);
      text = due == null
          ? _t.payLaterNoSettleDateSet
          : _t.payLaterNextWhen(
              selected
                  ? PlanCopy.settleWhen(due, _today)
                  : PlanCopy.day(due, _today),
            );
    }
    if (isCurrent) return _t.payLaterAsNow(text);
    final ledger = widget.state.ledger;
    if (ledger != null && r is! OnDemand) {
      final warning = TabFormRhythms.overdueWarning(
        r,
        ledger.purchases,
        _today,
      );
      if (warning != null) return _t.payLaterSentences(text, warning);
    }
    return text;
  }

  Future<void> _openMore() async {
    final presets = TabFormRhythms.presets(
      anchor: _anchor,
      monthDay: _monthDay,
    );
    final picked = await SettleRhythmSheet.show(
      context,
      initial: presets.contains(_rhythm) ? _extra : _rhythm,
      anchor: _anchor,
      original: _original?.rhythm,
      today: _today,
    );
    if (picked == null || !mounted) return;
    AppHaptics.selection();
    setState(() {
      if (!presets.contains(picked) && picked != _original?.rhythm) {
        _extra = picked;
      }
      _rhythm = picked;
    });
  }

  /// The stop the tab's branch ends at with [r], as Plan → Pay later would
  /// draw it: for an edited tab that owes, the settle-up its purchases are
  /// due on and what it owes (or "Owed, no settle-up day"); otherwise the
  /// settle-up something bought today would be due on.
  BranchRow _branchEnd(SettleRhythm r) {
    final ledger = widget.state.ledger;
    final noDaySub = r is OnDemand ? PlanCopy.payWhenAsked : PlanCopy.setDate;
    if (ledger != null && ledger.owed > 0) {
      final code = ledger.tab.currency;
      final money = MoneyMath.forCurrency(code);
      String amt(double v) => AppMoney.format(v, currency: code);
      final owed = amt(ledger.owed);
      final next = PayLaterLedger.nextSettleUpDue(
        r,
        _today,
        ledger.purchases,
        money,
      );
      if (next == null) {
        return BranchRow(BranchMark.open, PlanCopy.noDay, noDaySub, owed);
      }
      final overdueUnits = money.sumUnits([
        for (final p in ledger.purchases)
          if (p.owes > 0 &&
              (SettleSchedule.periodFor(
                    r,
                    p.expense.date,
                  )?.settleUp?.isBefore(_today) ??
                  false))
            p.owes,
      ]);
      final when = PlanCopy.settleWhen(next, _today);
      return BranchRow(
        BranchMark.settle,
        PlanCopy.settleUp,
        overdueUnits > 0
            ? _t.payLaterSentences(
                when,
                PlanCopy.overdue(amt(money.toAmount(overdueUnits))),
              )
            : when,
        owed,
        overdue: overdueUnits > 0,
      );
    }
    final due = TabFormRhythms.dueFor(r, _today);
    return due == null
        ? BranchRow(BranchMark.open, PlanCopy.noDay, noDaySub, '')
        : BranchRow(
            BranchMark.settle,
            PlanCopy.settleUp,
            PlanCopy.settleWhen(due, _today),
            '',
          );
  }

  /// Why no reminder can be set with the chosen rhythm (spec §8: none when
  /// asked, none without a settle-up day), or null when one can.
  String? get _reminderUnavailable {
    if (_rhythm is OnDemand) {
      return _t.payLaterNoReminderWhenAsked;
    }
    if (TabFormRhythms.dueFor(_rhythm, _today) == null) {
      return _t.payLaterPickDateForReminder;
    }
    return null;
  }

  /// The reminder as shown and saved: never on when it could never fire.
  /// The user's choice is kept, so it comes back with a rhythm that has a
  /// settle-up day.
  bool get _reminderOn => _reminderEnabled && _reminderUnavailable == null;

  /// "Wed 23 Dec, 9:00 AM, the day before".
  String _reminderSub() {
    final unavailable = _reminderUnavailable;
    if (unavailable != null) return unavailable;
    final r = TabFormRhythms.reminder(_rhythm, _today, _reminderOffset);
    if (r == null) return _t.payLaterBeforeSettleDay;
    final fire = r.fireDay;
    final time = AppDates.time(
      context,
      DateTime(
        fire.year,
        fire.month,
        fire.day,
        TabReminderService.reminderHour,
      ),
    );
    return _t.payLaterReminderSub(
      PlanCopy.day(fire, _today),
      time,
      TabFormRhythms.offsetWords(_reminderOffset),
    );
  }

  /// "₹ INR · new purchases go to Food · no contact".
  String _foldSummary({required bool locked}) {
    final parts = <String>[
      if (!locked) '${CurrencyFormatter.symbolFor(_currency)} $_currency',
    ];
    String? categoryName;
    for (final c in widget.state.categories) {
      if (c.id == _defaultCategoryId) categoryName = c.name;
    }
    parts.add(
      categoryName == null
          ? _t.payLaterNoDefaultCategory
          : _t.payLaterNewPurchasesGoTo(categoryName),
    );
    parts.add(
      _contact.text.trim().isEmpty
          ? _t.payLaterNoContact
          : _t.payLaterContactSaved,
    );
    if (_note.text.trim().isNotEmpty) parts.add(_t.payLaterNoteSaved);
    final text = parts.join(' · ');
    return text[0].toUpperCase() + text.substring(1);
  }

  /// "₹ Indian Rupee. Fixed: this tab has purchases."
  String _lockedCurrency() {
    var name = _currency;
    for (final c in availableCurrencies) {
      if (c.code == _currency) name = c.name;
    }
    final ledger = widget.state.ledger;
    final purchases = ledger?.purchases.isNotEmpty ?? false;
    final payments = ledger?.payments.isNotEmpty ?? false;
    final fixed = purchases && payments
        ? _t.payLaterFixedBoth
        : payments
        ? _t.payLaterFixedPayments
        : _t.payLaterFixedPurchases;
    return _t.payLaterSentences(
      '${CurrencyFormatter.symbolFor(_currency)} $name',
      fixed,
    );
  }

  void _save() {
    final name = _name.text.trim();
    setState(() {
      _nameError = name.isEmpty || name.length > 100
          ? _t.payLaterNameError
          : null;
    });
    if (_nameError != null) return;
    final original = _original;
    final now = DateTime.now();
    String? orNull(TextEditingController c) {
      final t = c.text.trim();
      return t.isEmpty ? null : t;
    }

    context.read<TabFormCubit>().save(
      PayLaterTab(
        id: original?.id ?? const Uuid().v4(),
        name: name,
        category: _category,
        currency: _currency,
        note: orNull(_note),
        contact: orNull(_contact),
        defaultCategoryId: _defaultCategoryId,
        rhythm: _rhythm,
        reminderEnabled: _reminderOn,
        reminderOffsetDays: _reminderOffset,
        isArchived: original?.isArchived ?? false,
        createdAt: original?.createdAt ?? now,
        updatedAt: now,
      ),
    );
  }

  Future<void> _pickCurrency() async {
    // The selector closes its own sheet after a pick; popping here too
    // would close this form as well.
    final picked = await CurrencySelector.show(
      context,
      title: _t.payLaterCurrency,
      subtitle: _t.payLaterCurrencyFixedOnce,
      selectedCode: _currency,
    );
    if (picked != null && mounted) setState(() => _currency = picked.code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final state = widget.state;
    final locked = state.hasActivity;
    final categories = state.categories
        .where((c) => !c.isArchived || c.id == _defaultCategoryId)
        .toList();
    final defaultCategoryValue =
        categories.any((c) => c.id == _defaultCategoryId)
        ? _defaultCategoryId
        : null;
    final options = _options;
    final name = _name.text.trim();

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) requestClose(origin: _edge());
      },
      child: Column(
        children: [
          Expanded(
            child: AppPageBody(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.mlg,
                AppSpacing.sm,
                AppSpacing.mlg,
                AppSpacing.md,
              ),
              builder: (context, padding) {
                // The Type chips run edge to edge; everything else keeps the
                // page's sides.
                Widget side(Widget child) => Padding(
                  padding: EdgeInsets.only(
                    left: padding.left,
                    right: padding.right,
                  ),
                  child: child,
                );
                return ListView(
                  // The save bar below clears the home indicator.
                  padding: EdgeInsets.only(
                    top: padding.top,
                    bottom: AppSpacing.md,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    side(
                      TextFormField(
                        key: const Key('tabNameField'),
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: _t.payLaterTabName,
                          hintText: _t.payLaterTabNameHint,
                          errorText: _nameError,
                        ),
                        onChanged: (_) => setState(() => _nameError = null),
                      ),
                    ),
                    const SizedBox(height: 14),
                    side(
                      Text(
                        _t.payLaterType,
                        style: LineType.meta.copyWith(
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      label: _t.payLaterType,
                      container: true,
                      explicitChildNodes: true,
                      child: TabTypeChips(
                        selected: _category,
                        labelOf: PlanCopy.categoryLabel,
                        startPadding:
                            Directionality.of(context) == TextDirection.rtl
                            ? padding.right
                            : padding.left,
                        endPadding: 40,
                        onSelected: (c) => setState(() => _category = c),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.mlg),
                    side(
                      Semantics(
                        header: true,
                        child: Text(
                          PlanCopy.settleUp,
                          style: LineType.word.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                    side(
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: ConstrainedBox(
                            // Descriptions are capped at 34 em (spec §1.3).
                            constraints: const BoxConstraints(
                              maxWidth: 34 * 13,
                            ),
                            child: Text(
                              TabFormRhythms.sectionSub,
                              style: LineType.meta.copyWith(color: muted),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    side(
                      Semantics(
                        label: PlanCopy.settleUp,
                        container: true,
                        explicitChildNodes: true,
                        child: Column(
                          key: const Key('tabRhythmList'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, o) in options.indexed)
                              SettleRhythmRow(
                                key: Key('tabRhythm_${o.id}'),
                                first: i == 0,
                                title: TabFormRhythms.label(o.rhythm),
                                sub: _subFor(
                                  o.rhythm,
                                  selected: o.rhythm == _rhythm,
                                ),
                                selected: o.rhythm == _rhythm,
                                onTap: () {
                                  if (o.rhythm == _rhythm) return;
                                  AppHaptics.selection();
                                  setState(() => _rhythm = o.rhythm);
                                },
                              ),
                            SettleRhythmRow(
                              key: const Key('tabRhythm_more'),
                              title: TabFormRhythms.moreTitle,
                              sub: _original == null
                                  ? TabFormRhythms.moreSubNew
                                  : TabFormRhythms.moreSubEdit,
                              selected: false,
                              more: true,
                              onTap: _openMore,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.mlg),
                    side(
                      TabBranchPreview(
                        key: const Key('tabBranchPreview'),
                        name: name.isEmpty ? _t.planNewTab : name,
                        category: _category,
                        kind: L10n.current.planTabKind(
                          PlanCopy.categoryLabel(_category),
                          PlanCopy.rhythm(_rhythm),
                        ),
                        end: _branchEnd(_rhythm),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    side(
                      TabReminderRow(
                        value: _reminderOn,
                        sub: _reminderSub(),
                        onChanged: _reminderUnavailable != null
                            ? null
                            : (v) => setState(() => _reminderEnabled = v),
                      ),
                    ),
                    if (locked)
                      side(
                        TabFormInfoRow(
                          key: const Key('tabCurrencyLocked'),
                          title: _t.payLaterCurrency,
                          sub: _lockedCurrency(),
                          icon: Icons.lock_outline_rounded,
                        ),
                      ),
                    side(
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: context.line.hair),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: AppDisclosure(
                            key: const Key('tabMoreFold'),
                            title: _t.payLaterMoreFold,
                            summary: _foldSummary(locked: locked),
                            child: _foldFields(
                              locked: locked,
                              categories: categories,
                              defaultCategoryValue: defaultCategoryValue,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          // The body already sits above the keyboard, so the bar's keyboard
          // padding is zero here; it keeps the safe area and the tablet width.
          AppFormActionBar(
            child: PrimaryButton(
              key: const Key('tabSaveButton'),
              onPressed: state.saving ? null : _save,
              isLoading: state.saving,
              label: _original == null
                  ? _t.payLaterAddTab
                  : _t.payLaterSaveChanges,
            ),
          ),
        ],
      ),
    );
  }

  /// What the fold holds: the currency while it can change, where new
  /// purchases go, contact, note, and when the reminder comes.
  Widget _foldFields({
    required bool locked,
    required List<ExpenseCategory> categories,
    required String? defaultCategoryValue,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!locked) ...[
          _PickerField(
            key: const Key('tabCurrencyField'),
            label: _t.payLaterCurrency,
            value: '${CurrencyFormatter.symbolFor(_currency)} $_currency',
            onTap: _pickCurrency,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        DropdownButtonFormField<String?>(
          key: const Key('tabDefaultCategory'),
          value: defaultCategoryValue,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: _t.payLaterNewPurchasesGoToLabel,
          ),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(_t.payLaterNoDefaultCategoryLabel),
            ),
            for (final c in categories)
              DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
          ],
          onChanged: (id) => setState(() => _defaultCategoryId = id),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          key: const Key('tabContactField'),
          controller: _contact,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: _t.payLaterContact,
            hintText: _t.payLaterContactHint,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          key: const Key('tabNoteField'),
          controller: _note,
          maxLines: 3,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: _t.payLaterNote),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<int>(
          key: const Key('tabReminderOffset'),
          value: _reminderOffset,
          isExpanded: true,
          decoration: InputDecoration(labelText: _t.payLaterReminderComes),
          items: [
            for (final d in TabFormRhythms.offsets)
              DropdownMenuItem(
                value: d,
                child: Text(TabFormRhythms.offsetLabel(d)),
              ),
          ],
          onChanged: (d) {
            if (d != null) setState(() => _reminderOffset = d);
          },
        ),
      ],
    );
  }
}

/// A field that opens a picker (the currency): its label and value on the
/// form's underline.
class _PickerField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: [label, value].join(_t.commonListSeparator),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: context.line.raised,
        splashFactory: NoSplash.splashFactory,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: Icon(
              Icons.expand_more_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          child: Text(
            value,
            style: theme.textTheme.bodyLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
