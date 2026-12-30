import 'package:flutter/material.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/budget_names.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../settings/presentation/widgets/data_file_flows.dart';
import '../../../settings/presentation/widgets/restore_backup_flow.dart';
import '../../domain/services/bill_occurrence_enumerator.dart';
import '../../domain/services/next_period_planner.dart';
import '../../domain/services/unlinked_occurrences.dart';
import '../bloc/dashboard_state.dart';
import 'home_budget_actions.dart';
import 'home_figure.dart';
import 'home_set_up_focus.dart';
import 'line_copy.dart';
import 'line_direction.dart';
import 'not_running_copy.dart';
import 'the_sum.dart';

/// What Home's set-up works out from the answers so far.
typedef _Figures = ({
  double total,
  int days,
  DateTime end,
  NextPeriodPlan? plan,
  Map<BillEntity, double> notLinked,
});

/// No budget yet (the spec's "Set it up here"): Home asks the two things
/// that decide today's figure, the money there is until the next pay and
/// when that pay arrives, under the place where the figure will live. The
/// figure leads, set as it is typed; "Start budget" creates the budget
/// (named after its month, starting today) with Undo. Everything else
/// (currency, kept aside, savings goal, bills) is in the full form behind
/// "More options". When the active budget is archived ([DashboardEmpty.
/// carry]) the amount comes from it, its unpaid bills move over and the
/// figure counts them.
class NoBudgetSetUp extends StatefulWidget {
  final DashboardEmpty state;

  /// Opens the full budget form.
  final VoidCallback onMoreOptions;

  const NoBudgetSetUp({
    super.key,
    required this.state,
    required this.onMoreOptions,
  });

  /// The likely paydays after [today]: the next 1st of a month and the
  /// month's last day, soonest-first 1st. A payday at most a day away moves
  /// on a month, so a budget always runs at least two days. The budget
  /// ends the day before payday.
  static List<DateTime> likelyPaydays(DateTime today) {
    final day = today.dateOnly;
    DateTime first(int ahead) => DateTime(day.year, day.month + ahead, 1);
    DateTime last(int ahead) => DateTime(day.year, day.month + ahead + 1, 0);
    bool tooSoon(DateTime p) => calendarDaysBetween(day, p) < 2;
    final firstOf = tooSoon(first(1)) ? first(2) : first(1);
    final lastOf = tooSoon(last(0)) ? last(1) : last(0);
    return [firstOf, lastOf];
  }

  @override
  State<NoBudgetSetUp> createState() => _NoBudgetSetUpState();
}

class _NoBudgetSetUpState extends State<NoBudgetSetUp> {
  static final _planner = NextPeriodPlanner(
    enumerator: const BillOccurrenceEnumerator(),
    calculator: SafeToSpendCalculator(BudgetCalculationService()),
  );

  final _amount = TextEditingController();
  final _amountNode = FocusNode(debugLabel: 'set-up amount');
  final _amountKey = GlobalKey(debugLabel: 'set-up amount');

  /// The payday picked, or null for the first likely one.
  DateTime? _payday;

  /// Picked with "Pick a date" (not one of the likely ones).
  DateTime? _pickedPayday;

  /// Why Start couldn't go on (no amount, or more than the app holds),
  /// said under the field until the amount changes to one it can.
  String? _amountProblem;
  bool _saving = false;

  DateTime get _today => (widget.state.today ?? DateTime.now()).dateOnly;
  String get _currency => widget.state.currency;
  List<DateTime> get _likely => NoBudgetSetUp.likelyPaydays(_today);
  DateTime get _paydayOrFirst => _payday ?? _likely.first;

  /// The budget's last day: the day before payday.
  DateTime get _end => _paydayOrFirst.addDays(-1);

  double get _typed =>
      double.tryParse(_amount.text.replaceAll(',', '').trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    final carry = widget.state.carry;
    if (carry != null) {
      _amount.text = MoneyInput.forInput(carry.from.monthlyAmount);
    }
    _amount.addListener(_changed);
    HomeSetUpFocus.requested.addListener(_focusAsked);
    if (HomeSetUpFocus.requested.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusAsked());
    }
  }

  void _changed() => setState(() {
    if (_typed > 0 && MoneyMath.isWithinLimit(_typed)) _amountProblem = null;
  });

  @override
  void dispose() {
    HomeSetUpFocus.requested.removeListener(_focusAsked);
    _amount.removeListener(_changed);
    _amount.dispose();
    _amountNode.dispose();
    super.dispose();
  }

  /// "Set up on Today" from the + : the amount takes focus.
  void _focusAsked() {
    if (!mounted || !HomeSetUpFocus.take()) return;
    _focusAmount();
  }

  void _focusAmount() {
    _amountNode.requestFocus();
    final target = _amountKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, alignment: 0.3, duration: Duration.zero);
    }
  }

  /// The budget's amount and days, or null until an amount is typed. With
  /// an archived budget, [plan] sets aside the bills linked to it, and
  /// [notLinked] holds the bills in the period no budget sets aside, each
  /// with what falls due: disclosed, never deducted.
  _Figures? get _figures {
    final n = _typed;
    if (n <= 0 || !MoneyMath.isWithinLimit(n)) return null;
    final end = _end;
    final days = calendarDaysBetween(_today, end) + 1;
    final carry = widget.state.carry;
    final plan = carry == null
        ? null
        : _planner.plan(
            ended: carry.from.copyWith(
              monthlyAmount: n,
              remainingAmount: n,
              clearReservedAmount: true,
              clearSavingsTarget: true,
            ),
            start: _today,
            end: end,
            // Only the archived budget's own bills move over.
            bills: [
              for (final b in carry.bills)
                if (b.budgetId == carry.from.id) b,
            ],
            budgets: carry.budgets,
            loans: carry.loans,
            today: _today,
          );
    return (
      total: n,
      days: days,
      end: end,
      plan: plan,
      notLinked: carry == null || plan == null
          ? const <BillEntity, double>{}
          : _notLinked(carry, plan),
    );
  }

  /// The bills due in [plan]'s period that no budget sets aside once it
  /// takes the archived budget's, with what falls due of each.
  Map<BillEntity, double> _notLinked(HomeCarry carry, NextPeriodPlan plan) {
    final draft = plan.budget;
    final result = <BillEntity, double>{};
    for (final (_, bill) in unlinkedOccurrences(
      enumerator: _planner.enumerator,
      budget: draft,
      bills: [
        for (final b in carry.bills)
          plan.links.containsKey(b.id) ? b.copyWith(budgetId: draft.id) : b,
      ],
      budgetsById: {for (final b in carry.budgets) b.id: b, draft.id: draft},
      today: _today,
    )) {
      result[bill] = (result[bill] ?? 0) + bill.amount;
    }
    return result;
  }

  Future<void> _pickPayday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _pickedPayday ?? _paydayOrFirst,
      firstDate: _today.addDays(1),
      lastDate: _today.addDays(366),
      helpText: NotRunningCopy.whenPaid,
    );
    if (picked == null || !mounted) return;
    AppHaptics.selection();
    setState(() {
      final day = picked.dateOnly;
      _pickedPayday = _likely.contains(day) ? null : day;
      _payday = day;
    });
  }

  Future<void> _start() async {
    if (_saving) return;
    final f = _figures;
    if (f == null) {
      if (_typed <= 0 || !MoneyMath.isWithinLimit(_typed)) {
        setState(
          () => _amountProblem = _typed <= 0
              ? NotRunningCopy.addMoneyFirst
              : NotRunningCopy.tooMuch,
        );
        _focusAmount();
      }
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final carry = widget.state.carry;
    final draft =
        (f.plan?.budget ??
                BudgetEntity(
                  id: '',
                  name: '',
                  monthlyAmount: f.total,
                  remainingAmount: f.total,
                  currency: _currency,
                  startDate: _today,
                  endDate: f.end,
                  createdAt: now,
                  updatedAt: now,
                ))
            .copyWith(name: BudgetNames.forPeriod(_today, f.end));
    final ok = await HomeBudgetActions.create(
      context,
      draft,
      links: f.plan?.links ?? const {},
      previousActive: carry?.from.id,
    );
    if (!ok && mounted) setState(() => _saving = false);
  }

  /// Restores a backup in place of setting up (a reinstall), as Settings
  /// does: pick, confirm, then the whole app waits for it.
  Future<void> _restore() async {
    final messenger = ScaffoldMessenger.of(context);
    void show(String message) => AppSnack.showOn(messenger, message);
    final settings = getIt<SettingsBloc>();
    try {
      final path = await RestoreBackupFlow.pickAndConfirm(
        context,
        preview: settings.restoreDataUseCase.preview,
        backUp: (sheetContext) =>
            DataFileFlows.backUpAndReport(sheetContext, settings),
        lastBackupAt: settings.backupRecord?.lastBackupAt,
      );
      if (path == null || !mounted) return;
      final done = settings.stream
          .skipWhile((s) => !s.isBusy)
          .firstWhere((s) => !s.isBusy);
      settings.add(SettingsRestoreEvent(path));
      await RestoreBackupFlow.showProgressUntil(context, done);
      final result = await done;
      if (result.errorMessage case final error?) show(error);
    } catch (e) {
      debugPrint('[error] Restoring a backup from Home: $e');
      show(NotRunningCopy.restoreFailed);
    } finally {
      await settings.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final f = _figures;
    final carry = widget.state.carry;
    final likely = _likely;
    final picked = _pickedPayday;

    Widget payChip(DateTime day, {required Key key}) {
      final on = _paydayOrFirst == day;
      return ChoiceChip(
        key: key,
        selected: on,
        showCheckmark: false,
        label: Text(AppDates.weekdayMonth(day)),
        onSelected: (_) {
          AppHaptics.selection();
          setState(() => _payday = day);
        },
      );
    }

    final pickedOn = picked != null && _paydayOrFirst == picked;
    final pickChip = ChoiceChip(
      key: const Key('paydayPick'),
      selected: pickedOn,
      showCheckmark: false,
      avatar: Icon(
        Icons.calendar_today_rounded,
        size: 18,
        color: AppTheme.chipInk(context, selected: pickedOn),
      ),
      label: Text(
        picked == null
            ? NotRunningCopy.pickDate
            : AppDates.weekdayMonth(picked),
      ),
      onSelected: (_) => _pickPayday(),
    );

    // The bills an archived budget's new period sets aside.
    final moving = <String, ({String title, double amount})>{};
    for (final c in f?.plan?.firstDay.billCommitments ?? const []) {
      final had = moving[c.billId];
      moving[c.billId] = (
        title: c.title,
        amount: (had?.amount ?? 0) + c.amount,
      );
    }
    String amt(double v) => LineCopy.amount(v, _currency);
    final fromHint = carry == null
        ? null
        : NotRunningCopy.fromArchived(
            carry.from.name,
            [for (final m in moving.values) '${m.title} ${amt(m.amount)}'],
            notLinked: [
              for (final MapEntry(key: bill, value: due)
                  in (f?.notLinked ?? const <BillEntity, double>{}).entries)
                '${bill.title} ${amt(due)}',
            ],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        _Draft(figures: f, currency: _currency),
        const SizedBox(height: 22),
        Semantics(
          header: true,
          child: Text(
            NotRunningCopy.howMuch,
            style: LineType.heading.copyWith(color: ink),
          ),
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: _amountKey,
          child: AppAmountField(
            key: const Key('noBudgetAmount'),
            controller: _amount,
            focusNode: _amountNode,
            currency: _currency,
            hero: true,
            roundsDown: true,
            label: NotRunningCopy.amountLabel,
            hintText: NotRunningCopy.amountHint,
          ),
        ),
        if (carry != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              fromHint!,
              key: const Key('noBudgetFromArchived'),
              semanticsLabel: CurrencyFormatter.speechLabel(fromHint),
              style: LineType.meta.copyWith(color: muted),
            ),
          ),
        if (_amountProblem case final problem?) _AmountProblem(problem),
        const SizedBox(height: 20),
        Text(
          NotRunningCopy.nextPay,
          style: LineType.meta.copyWith(
            color: muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          NotRunningCopy.paydaySetsEnd,
          key: const Key('paydaySetsEnd'),
          style: LineType.meta.copyWith(color: muted),
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: NotRunningCopy.nextPay,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, day) in likely.indexed)
                payChip(day, key: Key('payday_$i')),
              pickChip,
            ],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LineOutlineButton(
              key: const Key('startBudgetHere'),
              label: NotRunningCopy.startBudget,
              icon: Icons.start_rounded,
              onPressed: _saving ? null : _start,
            ),
            LineTextLink(
              key: const Key('moreOptions'),
              label: NotRunningCopy.moreOptions,
              onTap: widget.onMoreOptions,
            ),
          ],
        ),
        if (carry == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineTextLink(
              key: const Key('restoreBackup'),
              label: NotRunningCopy.restore,
              onTap: _restore,
            ),
          ),
      ],
    );
  }
}

/// "Add the money you have first" (Start with the amount empty) or
/// "That’s more than Monivo can hold" (at or over the app's limit), under
/// the amount: in ink (crimson is only for over), said once.
class _AmountProblem extends StatelessWidget {
  final String message;

  const _AmountProblem(this.message);

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, size: 18, color: ink),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                message,
                style: LineType.meta.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the figure will live: the kicker, the figure at Home's size (or,
/// until an amount is typed, what will appear there, in the same height so
/// nothing jumps), the draft platform and how it's worked out. The figure
/// changes without animation (it follows every key).
class _Draft extends StatelessWidget {
  final _Figures? figures;
  final String currency;

  const _Draft({required this.figures, required this.currency});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final f = figures;
    String amt(double v) => LineCopy.amount(v, currency);

    final first = f?.plan?.firstDay;
    final daily = f == null
        ? null
        : first?.dailySafeToSpend ?? f.total / f.days;
    final figure = daily == null ? null : LineCopy.safeFull(daily, currency);
    final bills = first?.upcomingCommitments ?? 0;
    final caption = f == null
        ? NotRunningCopy.workedOutFrom
        : (first?.loansSetAside ?? 0) > 0
        ? NotRunningCopy.lessSetAside(amt(f.total), amt(bills), f.days, f.end)
        : bills > 0
        ? NotRunningCopy.lessBills(amt(f.total), amt(bills), f.days, f.end)
        : NotRunningCopy.overDays(amt(f.total), f.days, f.end);

    // Both are laid out, one shown: the place keeps the taller one's
    // height whichever is on screen.
    final place = Stack(
      alignment: AlignmentDirectional.bottomStart,
      children: [
        Visibility(
          visible: figure != null,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Semantics(
            liveRegion: true,
            label: figure == null
                ? null
                : CurrencyFormatter.forSpeech(NotRunningCopy.wouldBe(figure)),
            child: HomeFigure(
              figure: figure ?? LineCopy.safeFull(0, currency),
              word: NotRunningCopy.today,
            ),
          ),
        ),
        Visibility(
          visible: figure == null,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Text(
            NotRunningCopy.enterAmount,
            key: const Key('noBudgetFigureWaiting'),
            style: LineType.rowTitle.copyWith(
              color: muted,
              fontWeight: FontWeight.w600,
              fontSize: 17,
            ),
          ),
        ),
      ],
    );

    return Column(
      key: Key(figure == null ? 'noBudgetPreviewWaiting' : 'noBudgetPreview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          figure == null ? NotRunningCopy.kicker : NotRunningCopy.wouldBeKicker,
          style: LineType.meta.copyWith(
            color: muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        place,
        const SizedBox(height: 10),
        const _DraftPlatform(),
        const SizedBox(height: 10),
        Text(
          caption,
          semanticsLabel: CurrencyFormatter.speechLabel(caption),
          style: LineType.meta.copyWith(color: muted),
        ),
      ],
    );
  }
}

/// The platform drawn as a draft (spec 2.11): a dashed outline in `spent`
/// with the end stop at its end, filled once the budget starts.
class _DraftPlatform extends StatelessWidget {
  const _DraftPlatform();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 26,
        child: CustomPaint(
          painter: _DraftPainter(
            dash: context.line.spent,
            stop: Theme.of(context).colorScheme.onSurface,
            direction: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

class _DraftPainter extends CustomPainter {
  final Color dash;
  final Color stop;

  /// Right to left, the drawing is mirrored (paintInDirection).
  final TextDirection direction;

  _DraftPainter({
    required this.dash,
    required this.stop,
    this.direction = TextDirection.ltr,
  });

  @override
  void paint(Canvas canvas, Size size) =>
      paintInDirection(canvas, size, direction, () => _paintLtr(canvas, size));

  void _paintLtr(Canvas canvas, Size size) {
    final w = size.width - 6;
    final body = Rect.fromLTWH(0, 6, w, 14);
    final paint = Paint()
      ..color = dash
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..isAntiAlias = true;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          body.deflate(1),
          topLeft: const Radius.circular(7),
          bottomLeft: const Radius.circular(7),
        ),
      );
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 6, 0, 6, 26),
        const Radius.circular(3),
      ),
      Paint()..color = stop,
    );
  }

  @override
  bool shouldRepaint(_DraftPainter old) =>
      old.dash != dash || old.stop != stop || old.direction != direction;
}
