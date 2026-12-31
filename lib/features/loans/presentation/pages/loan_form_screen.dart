import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/notifications/notification_permission_notice.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/exact_decimal.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_disclosure.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/app_form_action_bar.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../../expenses/presentation/quick_add/add_parts.dart';
import '../../../pay_later/presentation/bloc/tab_form_rhythms.dart';
import '../../../plan/presentation/plan_tab.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../../domain/entities/loan.dart';
import '../../domain/services/loan_budgets.dart';
import '../../domain/services/loan_form_values.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loan_reminders.dart';
import '../../domain/usecases/manage_loan_usecase.dart';
import '../bloc/loan_form_cubit.dart';
import '../loan_actions.dart';
import '../loan_copy.dart';
import '../widgets/loan_budget_sheet.dart';
import '../widgets/loan_change_rows.dart';
import '../widgets/loan_flight.dart';
import '../widgets/loan_mark.dart';
import '../widgets/loan_stop.dart';
import '../widgets/loan_switch.dart';

/// Lend or borrow, or edit a loan: filled in as the line it will become,
/// the day the money moved and then the day it is due. What it does to
/// today's amount shows as it is typed.
class LoanFormScreen extends StatefulWidget {
  /// Set to edit that loan.
  final String? loanId;

  /// Which way a new loan starts.
  final LoanDirection side;

  const LoanFormScreen({
    super.key,
    this.loanId,
    this.side = LoanDirection.lent,
  });

  @override
  State<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends State<LoanFormScreen> {
  /// The form, to ask before Close discards what was typed.
  final _form = GlobalKey<_LoanFormState>();

  bool get _isEdit => widget.loanId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => context.read<LoanFormCubit>().load(loanId: widget.loanId);

  void _leave([LoanDirection? saved]) => context.canPop()
      ? context.pop(saved)
      : context.go(PlanTab.loans.location);

  void _onSaved(LoanFormState state) {
    final saved = state.saved!;
    final original = state.original;
    final messenger = ScaffoldMessenger.of(context);
    final t = context.l10n;
    final amount = LoanCopy.money(saved.original, saved.loan.currency);
    final manage = getIt<ManageLoanUseCase>();
    final flies = original == null && _fly(saved);
    _leave(saved.loan.direction);
    LoanActions.announce(
      messenger,
      message: original != null
          ? t.loanChangesSaved
          : saved.loan.isLent
          ? t.loanLentNotice(amount, saved.loan.person.name)
          : t.loanBorrowedNotice(amount, saved.loan.person.name),
      tail: LoanActions.tail(state.budgets, saved),
      after: flies ? LoanFlight.beforeNotice : Duration.zero,
      undo: () => original != null
          ? manage.update(LoanActions.draftOf(original))
          : manage.delete(saved.loan.id),
    );
  }

  /// Sends the new loan to its place in the list this was opened from.
  /// False when it can't: there is no such list, it has no due date to lift
  /// off from, or that is out of view.
  bool _fly(LoanLedger saved) {
    final landing = LoanLanding.open;
    if (landing == null || AppMotion.isReduced(context)) return false;
    final form = _form.currentState;
    final lift = form?.lift();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (form == null || lift == null || overlay == null) return false;
    LoanFlight.launch(
      overlay,
      landing: landing,
      loan: saved,
      from: lift,
      onLifted: form.letGo,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? t.loanEdit : t.loanNew),
        leading: Builder(
          builder: (button) => IconButton(
            key: const Key('loanFormClose'),
            tooltip: t.commonClose,
            icon: const Icon(Icons.close_rounded),
            onPressed: () {
              final form = _form.currentState;
              if (form == null) return _leave();
              final box = button.findRenderObject()! as RenderBox;
              form.requestClose(
                box.localToGlobal(box.size.center(Offset.zero)),
              );
            },
          ),
        ),
      ),
      body: BlocConsumer<LoanFormCubit, LoanFormState>(
        listenWhen: (a, b) => a.saved != b.saved || a.failure != b.failure,
        listener: (context, state) {
          if (state.saved != null) {
            _onSaved(state);
          } else if (state.failure case final failure?) {
            AppHaptics.reject();
            AppSnack.show(context, failure.message);
          }
        },
        builder: (context, state) => switch (state.status) {
          LoanFormStatus.loading => const FormSkeleton(rows: 5),
          LoanFormStatus.failed => ErrorState(
            title: t.loanFormFailed,
            message: t.loanFormFailedBody,
            onRetry: _load,
          ),
          LoanFormStatus.notFound => EmptyState(
            icon: Icons.search_off_rounded,
            title: t.loanGoneTitle,
            message: t.loanGoneBody,
            actionLabel: t.loanBackToLoans,
            actionIcon: Icons.arrow_back_rounded,
            onAction: _leave,
          ),
          LoanFormStatus.ready => _LoanForm(
            key: _form,
            state: state,
            side: widget.side,
            onLeave: _leave,
          ),
        },
      ),
    );
  }
}

class _LoanForm extends StatefulWidget {
  final LoanFormState state;
  final LoanDirection side;
  final VoidCallback onLeave;

  const _LoanForm({
    super.key,
    required this.state,
    required this.side,
    required this.onLeave,
  });

  @override
  State<_LoanForm> createState() => _LoanFormState();
}

class _LoanFormState extends State<_LoanForm> {
  final _amount = TextEditingController();
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _note = TextEditingController();
  final _dueMark = GlobalKey();
  final _amountFocus = FocusNode();
  final _nameFocus = FocusNode();

  late LoanFormValues _v;
  late final LoanFormValues _opened;
  LoanDueChoice? _tapped;

  /// A contact typed here stays; else it follows the person named, and a
  /// loan's own person keeps theirs under a new name.
  bool _contactTyped = false;

  /// Save was tried: what is missing is said, and clears as it is filled.
  bool _tried = false;

  LoanBudgets get _budgets => widget.state.budgets!;
  DateTime get _today => _budgets.today.dateOnly;
  bool get _isEdit => _v.original != null;
  bool get _isDirty => widget.state.saved == null && _v != _opened;

  @override
  void initState() {
    super.initState();
    final original = widget.state.original;
    _v = original == null
        ? LoanFormValues.blank(
            _budgets,
            id: const Uuid().v4(),
            direction: widget.side,
            currency: widget.state.currency,
          )
        : LoanFormValues.of(original, _budgets);
    if (original != null) {
      _amount.text = MoneyInput.forInput(_v.amount);
      _name.text = _v.personName;
      _contact.text = _v.contact;
      _note.text = _v.note;
    }
    _opened = _v;
  }

  @override
  void dispose() {
    for (final c in [_amount, _name, _contact, _note]) {
      c.dispose();
    }
    _amountFocus.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  // ── Changes ────────────────────────────────────────────────────────────

  void _onAmount(String text) => setState(
    () => _v = _v.change(
      _budgets,
      amount: ExactDecimal.tryParse(text.trim())?.toDouble() ?? 0,
    ),
  );

  void _onName(String text) {
    var contact = _v.contact;
    if (!_contactTyped) {
      final person = _personNamed(text) ?? _v.original?.loan.person;
      contact = person?.contact ?? '';
      _contact.text = contact;
    }
    setState(
      () => _v = _v.change(_budgets, personName: text, contact: contact),
    );
  }

  LoanPerson? _personNamed(String name) =>
      widget.state.people.where((p) => p.isNamed(name)).firstOrNull;

  void _choosePerson(LoanPerson person) {
    AppHaptics.selection();
    _name.text = person.name;
    _nameFocus.unfocus();
    _onName(person.name);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final latest = _v.latestDate(_budgets);
    final oldest = DateTime(_today.year - 20);
    final picked = await showDatePicker(
      context: context,
      initialDate: _v.date.isAfter(latest) ? latest : _v.date,
      firstDate: _v.date.isBefore(oldest) ? _v.date : oldest,
      lastDate: latest,
    );
    if (picked == null || !mounted) return;
    setState(() => _v = _v.change(_budgets, date: picked));
  }

  Future<void> _chooseDue(LoanDueChoice choice) async {
    FocusScope.of(context).unfocus();
    if (choice == LoanDueChoice.pick) return _pickDue();
    AppHaptics.selection();
    final due = switch (choice) {
      LoanDueChoice.week => _v.dueInAWeek(_budgets),
      LoanDueChoice.end => _v.dueAtEnd(_budgets),
      _ => null,
    };
    setState(() {
      _tapped = choice;
      _v = _v.change(_budgets, due: () => due);
    });
  }

  Future<void> _pickDue() async {
    final initial = _v.due ?? _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      // Back to the loan's own day, for one written down late.
      firstDate: _v.date,
      lastDate: DateTime(_today.year + 20, 12, 31),
      helpText: context.l10n.loanDueDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _tapped = LoanDueChoice.pick;
      _v = _v.change(_budgets, due: () => picked);
    });
  }

  Future<void> _pickBudget() async {
    FocusScope.of(context).unfocus();
    final choice = await LoanBudgetSheet.show(
      context,
      budgets: _budgets,
      currency: _v.currency,
      date: _v.date,
      selected: _v.budgetId,
      leaves: _v.isLent,
    );
    if (choice == null || !mounted) return;
    setState(() => _v = _v.change(_budgets, budgetId: () => choice.id));
  }

  // ── Saving ─────────────────────────────────────────────────────────────

  String? get _amountError {
    final t = context.l10n;
    if (_v.amount <= 0) return t.loanAddAmount;
    final decimals = MoneyInput.decimalsError(_amount.text, _v.currency);
    if (decimals != null) return decimals;
    return _v.amount < _v.settled
        ? t.loanMinSettled(LoanCopy.money(_v.settled, _v.currency))
        : null;
  }

  String? get _nameError {
    final name = _v.personName.trim();
    if (name.isEmpty) return context.l10n.loanAddName;
    return name.length > LoanPerson.maxName ? context.l10n.loanNameError : null;
  }

  void _save() {
    final missing = _amountError != null
        ? _amountFocus
        : _nameError != null
        ? _nameFocus
        : null;
    if (missing != null) {
      AppHaptics.reject();
      setState(() => _tried = true);
      // Focus brings the field into view.
      missing.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<LoanFormCubit>().save(_v.draft(_budgets));
  }

  // ── Leaving for the list ───────────────────────────────────────────────

  /// The due ring, the name and the amount are on their way to the list.
  bool _lifted = false;

  void letGo() {
    if (mounted) setState(() => _lifted = true);
  }

  /// Where the new loan's parts are on screen; null without a due date, or
  /// with it out of view.
  LoanLift? lift() {
    if (_v.due == null) return null;
    final context = _dueMark.currentContext;
    final mark = context?.findRenderObject();
    if (context == null || mark is! RenderBox) return null;
    final ring = mark.localToGlobal(Offset.zero) & mark.size;
    final view = Scrollable.of(context).context.findRenderObject()!;
    if (view is! RenderBox) return null;
    final page = view.localToGlobal(Offset.zero) & view.size;
    if (ring.top < page.top || ring.bottom > page.bottom) return null;
    return LoanLift(
      ring: ring,
      name: _typed(_nameFocus, page),
      amount: _typed(_amountFocus, page),
    );
  }

  /// Where the text typed in a field is, and its size; null when it is
  /// scrolled out of [page].
  static (Rect, double)? _typed(FocusNode field, Rect page) {
    final text = field.context?.findAncestorStateOfType<EditableTextState>();
    final box = text?.renderEditable;
    if (box == null || !box.hasSize) return null;
    final length = box.text?.toPlainText().length ?? 0;
    final boxes = box.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: length),
    );
    if (boxes.isEmpty) return null;
    final rect = boxes
        .map((b) => b.toRect())
        .reduce((a, b) => a.expandToInclude(b))
        .intersect(Offset.zero & box.size);
    final shown = rect.shift(box.localToGlobal(Offset.zero));
    if (rect.width <= 0 || shown.top < page.top || shown.bottom > page.bottom) {
      return null;
    }
    return (shown, box.text?.style?.fontSize ?? 15);
  }

  /// [child] as it is, unseen once it has lifted off.
  Widget _leaves(Widget child) =>
      Visibility.maintain(visible: !_lifted, child: child);

  /// Asks before discarding; closes at once when nothing changed. The
  /// dialog grows out of [origin]; [leave] goes elsewhere than back.
  Future<void> requestClose(Offset origin, {VoidCallback? leave}) async {
    leave ??= widget.onLeave;
    if (!_isDirty) return leave();
    FocusManager.instance.primaryFocus?.unfocus();
    final t = context.l10n;
    final discard = await ConfirmationDialog.show(
      context: context,
      title: _isEdit ? t.billDiscardChangesTitle : t.loanDiscardNew,
      message: _isEdit ? t.billChangesNotSaved : t.billEntryNotSaved,
      confirmLabel: t.commonDiscard,
      cancelLabel: t.commonKeepEditing,
      isDestructive: true,
      origin: origin,
    );
    if (discard && mounted) leave();
  }

  /// A purchase belongs in Pay later: closes this and opens it.
  Future<void> _openPayLater() async {
    final router = GoRouter.of(context);
    await requestClose(
      _edge(),
      leave: () => router.go(PlanTab.payLater.location),
    );
  }

  /// The back gesture comes from the screen's start edge.
  Offset _edge() {
    final size = MediaQuery.sizeOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Offset(rtl ? size.width : 0, size.height / 2);
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final line = context.line;
    final due = _v.due;
    final late = due != null && due.isBefore(_today);
    final mark = due == null
        ? LoanMarkKind.noDate
        : late
        ? LoanMarkKind.overdue
        : _v.asideId(_budgets) != null
        ? LoanMarkKind.setAside
        : LoanMarkKind.due;
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) requestClose(_edge());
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
              builder: (context, padding) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: padding.copyWith(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _direction(),
                    const SizedBox(height: AppSpacing.md),
                    LoanStop(
                      mark: FadeSwap(
                        swapKey: _v.direction,
                        child: LoanMark(
                          _v.isLent ? LoanMarkKind.lent : LoanMarkKind.borrowed,
                        ),
                      ),
                      markTop: 12,
                      before: null,
                      after: line.spent,
                      child: _moved(),
                    ),
                    LoanStop(
                      mark: _leaves(
                        FadeSwap(
                          key: _dueMark,
                          swapKey: mark,
                          child: LoanMark(mark),
                        ),
                      ),
                      markTop: 4,
                      before: line.spent,
                      after: null,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: _dueStop(late: late),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppDisclosure(
                      key: const Key('loanMoreFold'),
                      title: t.loanMoreTitle,
                      summary: _foldSummary(),
                      child: _more(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AppFormActionBar(
            child: PrimaryButton(
              buttonKey: const Key('loanSave'),
              onPressed: widget.state.saving ? null : _save,
              isLoading: widget.state.saving,
              label: _saveLabel(),
            ),
          ),
        ],
      ),
    );
  }

  String _saveLabel() {
    final t = context.l10n;
    if (_isEdit) return t.loanSaveChanges;
    if (_v.amount <= 0) {
      return _v.isLent ? t.loanSaveLent : t.loanSaveBorrowed;
    }
    final amount = LoanCopy.money(_v.amount, _v.currency);
    return _v.isLent
        ? t.loanSaveLentAmount(amount)
        : t.loanSaveBorrowedAmount(amount);
  }

  TextStyle get _quiet => LineType.meta.copyWith(
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(
      text,
      style: LineType.heading.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );

  /// "I lent | I borrowed", or which it was once part of it is settled.
  Widget _direction() {
    final t = context.l10n;
    final ink = Theme.of(context).colorScheme.onSurface;
    if (_v.isLocked) {
      return MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _v.isLent ? t.loanYouLentThis : t.loanYouBorrowedThis,
              style: LineType.action.copyWith(color: ink),
            ),
            Text(t.loanFixed, style: _quiet),
          ],
        ),
      );
    }
    LoanSwitchOption option(String key, String label) => LoanSwitchOption(
      key: Key('loanWay_$key'),
      semantics: label,
      builder: (context, ink) => Text(
        label,
        textAlign: TextAlign.center,
        style: LineType.action.copyWith(color: ink),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoanSwitch(
          label: t.loanWhichWay,
          selected: _v.direction.index,
          onChanged: (i) => setState(
            () => _v = _v.change(_budgets, direction: LoanDirection.values[i]),
          ),
          options: [
            option('lent', t.loanILent),
            option('borrowed', t.loanIBorrowed),
          ],
        ),
        AppFadeSwap(
          child: _v.isLent
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.loanCashOnly, style: _quiet),
                      if (!_isEdit)
                        LineTextLink(
                          key: const Key('loanOpenPayLater'),
                          label: t.loanOpenPayLater,
                          onTap: _openPayLater,
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  /// The day the money moved: how much, when, from or into which budget,
  /// and with whom.
  Widget _moved() {
    final t = context.l10n;
    final stacked = AppSizes.isLargeText(context);
    final hasChoice =
        _v.budgetId != null ||
        _budgets.choices(currency: _v.currency, date: _v.date).isNotEmpty;
    final amount = _leaves(
      AppAmountField(
        key: const Key('loanAmount'),
        controller: _amount,
        focusNode: _amountFocus,
        currency: _v.currency,
        label: t.commonAmount,
        errorText: _tried ? _amountError : null,
        textInputAction: TextInputAction.next,
        onChanged: _onAmount,
        onSubmitted: (_) => _nameFocus.requestFocus(),
      ),
    );
    final date = _DateField(
      key: const Key('loanDate'),
      label: t.loanOn,
      value: LoanCopy.dayOrToday(_v.date, _today),
      onTap: _pickDate,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              _heading(_v.isLent ? t.loanYouLent : t.loanYouBorrowed),
              if (hasChoice)
                AddChip(
                  key: const Key('loanBudget'),
                  label: LoanCopy.budgetChip(
                    _budgets.byId(_v.budgetId)?.name,
                    leaves: _v.isLent,
                  ),
                  trailingIcon: Icons.keyboard_arrow_down_rounded,
                  onTap: _pickBudget,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (stacked) ...[
          amount,
          const SizedBox(height: AppSpacing.smd),
          date,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: amount),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: date),
            ],
          ),
        const SizedBox(height: AppSpacing.smd),
        _leaves(
          TextField(
            key: const Key('loanName'),
            controller: _name,
            focusNode: _nameFocus,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: _v.isLent ? t.loanLentTo : t.loanBorrowedFrom,
              errorText: _tried ? _nameError : null,
            ),
            onChanged: _onName,
          ),
        ),
        _people(),
        const SizedBox(height: AppSpacing.sm),
        _effect(),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  /// People used before whose name holds what is typed.
  Widget _people() {
    final typed = _v.personName.trim().toLowerCase();
    final named = _personNamed(typed) != null;
    final people = [
      if (!named)
        for (final p in widget.state.people)
          if (p.name.toLowerCase().contains(typed)) p,
    ];
    return AppFadeSwap(
      alignment: AlignmentDirectional.topStart,
      child: people.isEmpty
          ? const SizedBox(width: double.infinity)
          : Semantics(
              container: true,
              explicitChildNodes: true,
              label: context.l10n.loanPeople,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  children: [
                    for (final p in people)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: AddChip(
                          key: Key('loanPerson_${p.id}'),
                          label: p.name,
                          onTap: () => _choosePerson(p),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  /// What it does to today's amount, or why it does nothing.
  Widget _effect() {
    final t = context.l10n;
    final budget = _budgets.byId(_v.budgetId);
    final ledger = _v.ledger(_budgets);
    final always = _isEdit ? null : _v.budgetId;
    final String? words;
    if (_v.amount > 0 && _budgets.changes(ledger, always: always).isNotEmpty) {
      words = null;
    } else if (_isEdit) {
      words = t.loanEffectNoChange;
    } else if (budget == null) {
      words = t.loanEffectNone;
    } else if (_budgets.hasEnded(budget)) {
      words = t.loanEffectEnded(budget.name);
    } else {
      words = _v.isLent
          ? t.loanEffectLeaves(budget.name)
          : t.loanEffectAdds(budget.name);
    }
    return AppFadeSwap(
      alignment: AlignmentDirectional.topStart,
      child: words == null
          ? LoanChangeRows(
              key: const ValueKey('changes'),
              budgets: _budgets,
              after: ledger,
              always: always,
            )
          : SizedBox(
              key: ValueKey(words),
              width: double.infinity,
              child: Text(words, style: _quiet),
            ),
    );
  }

  /// The day it is due, the quick answers, and keeping it aside.
  Widget _dueStop({required bool late}) {
    final t = context.l10n;
    final title = LoanCopy.dueTitle(_v.direction, _v.due, _today);
    final sub = late
        ? t.loanDaysLate(calendarDaysBetween(_v.due!, _today))
        : LoanCopy.dueSub(_v.direction, _v.due, _today)!;
    final chosen = _v.dueChoice(_budgets, tapped: _tapped);
    final end = _v.endBudget(_budgets);
    Widget chip(LoanDueChoice choice, String label, [IconData? icon]) =>
        AddChip(
          key: Key('loanDue_${choice.name}'),
          label: label,
          icon: icon,
          selected: choice == chosen,
          onTap: () => _chooseDue(choice),
        );
    final chips = [
      chip(LoanDueChoice.none, t.loanNoDueDate),
      chip(LoanDueChoice.week, t.loanInAWeek),
      chip(
        LoanDueChoice.end,
        end == null ? t.loanInAMonth : t.loanEndOf(end.name),
      ),
      chip(
        LoanDueChoice.pick,
        chosen == LoanDueChoice.pick
            ? LoanCopy.day(_v.due!, _today)
            : t.billPickDate,
        Icons.calendar_today_outlined,
      ),
    ];
    final aside = _v.asideBudget(_budgets);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _leaves(
          Semantics(
            liveRegion: true,
            child: FadeSwap(
              swapKey: title,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading(title),
                    Text(
                      sub,
                      style: late
                          ? _quiet.copyWith(
                              color: context.line.over,
                              fontWeight: FontWeight.w600,
                            )
                          : _quiet,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.smd),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: t.loanDueDate,
          child: _Pairs(chips),
        ),
        AppFadeSwap(
          child: aside == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: _Toggle(
                    key: const Key('loanSetAside'),
                    title: t.loanSetItAside,
                    sub: t.loanSetItAsideSub(
                      aside.name,
                      LoanCopy.day(_v.due!, _today),
                    ),
                    value: _v.aside,
                    onChanged: (on) =>
                        setState(() => _v = _v.change(_budgets, aside: on)),
                  ),
                ),
        ),
      ],
    );
  }

  /// The next reminder it would send; null when it would send none.
  DateTime? get _nextReminder => !_v.remind || _v.due == null
      ? null
      : LoanReminders.next(
          LoanReminders.onDays(_v.due!, offsetDays: _v.remindDays),
          _budgets.today,
        );

  /// "₹ INR · No reminder · 98470 12345".
  String _foldSummary() {
    final t = context.l10n;
    final next = _nextReminder;
    return [
      if (!_v.isLocked)
        '${CurrencyFormatter.symbolFor(_v.currency)} ${_v.currency}',
      next == null
          ? t.billNoReminder
          : t.loanReminderOn(LoanCopy.day(next, _today)),
      if (_v.contact.trim().isNotEmpty) LoanCopy.ltr(_v.contact.trim()),
      if (_v.note.trim().isNotEmpty) _v.note.trim(),
    ].join(' · ');
  }

  Widget _more() {
    final t = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_v.isLocked) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CurrencyPickerField(
              key: const Key('loanCurrency'),
              value: _v.currency,
              onChanged: (code) =>
                  setState(() => _v = _v.change(_budgets, currency: code)),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (_v.due == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(t.loanRemindNeedsDate, style: _quiet),
          )
        else
          _Toggle(
            key: const Key('loanRemind'),
            title: t.billRemindMe,
            sub: t.loanRemindSub,
            value: _v.remind,
            onChanged: (on) =>
                setState(() => _v = _v.change(_budgets, remind: on)),
          ),
        AppFadeSwap(
          child: !_v.remind || _v.due == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: DropdownButtonFormField<int>(
                    key: const Key('loanRemindDays'),
                    value: _v.remindDays.clamp(0, 7),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t.payLaterReminderComes,
                    ),
                    items: [
                      for (final d in TabFormRhythms.offsets)
                        DropdownMenuItem(
                          value: d,
                          child: Text(TabFormRhythms.offsetLabel(d)),
                        ),
                    ],
                    onChanged: (days) => setState(
                      () => _v = _v.change(_budgets, remindDays: days),
                    ),
                  ),
                ),
        ),
        NotificationPermissionNotice(remindersOn: _v.remind && _v.due != null),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const Key('loanContactField'),
          controller: _contact,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: t.loanContactLabel),
          onChanged: (text) => setState(() {
            _contactTyped = true;
            _v = _v.change(_budgets, contact: text);
          }),
        ),
        const SizedBox(height: AppSpacing.smd),
        TextField(
          key: const Key('loanNoteField'),
          controller: _note,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: t.loanNoteLabel),
          onChanged: (text) =>
              setState(() => _v = _v.change(_budgets, note: text)),
        ),
      ],
    );
  }
}

/// Two by two in equal widths, one with longer words on a line of its own;
/// one under another at large text.
class _Pairs extends StatelessWidget {
  final List<Widget> children;

  const _Pairs(this.children);

  @override
  Widget build(BuildContext context) {
    if (AppSizes.isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: children,
      );
    }
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final child in children)
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: ((box.maxWidth - 8) / 2).floorToDouble(),
              ),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// A named switch with what it does under it.
class _Toggle extends StatelessWidget {
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _Toggle({
    super.key,
    required this.title,
    required this.sub,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: LineType.rowTitle.copyWith(color: scheme.onSurface),
      ),
      subtitle: Text(
        sub,
        style: LineType.meta.copyWith(color: scheme.onSurfaceVariant),
      ),
      value: value,
      onChanged: (on) {
        AppHaptics.toggle(on);
        onChanged(on);
      },
    );
  }
}

/// A day in a field's frame; a tap opens the calendar.
class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: [label, value].join(context.l10n.commonListSeparator),
    onTap: onTap,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      highlightColor: context.line.raised,
      splashFactory: NoSplash.splashFactory,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        // As tall as the amount beside it, so the two lines meet.
        child: Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge,
          strutStyle: StrutStyle.fromTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            forceStrutHeight: true,
          ),
        ),
      ),
    ),
  );
}
