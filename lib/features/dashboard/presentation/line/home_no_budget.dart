import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_amount_field.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../budget/domain/services/budget_names.dart';
import '../bloc/dashboard_state.dart';
import 'home_budget_actions.dart';
import 'home_figure.dart';
import 'line_copy.dart';
import 'not_running_copy.dart';

/// How the typed amount is meant.
enum BudgetAmountMode { total, perDay }

/// The end dates Home offers.
enum BudgetEndChoice { endOfMonth, thirtyDays, other }

/// No budget yet (the spec's "Set it up here"): Home asks the two things a
/// budget needs, how much and until when, and shows today's figure as it
/// is typed, then creates it in one tap. Everything else (name, currency,
/// kept aside, savings goal) is in the full form behind "More options".
class NoBudgetSetUp extends StatefulWidget {
  final DashboardEmpty state;

  /// Opens the full budget form.
  final VoidCallback onMoreOptions;

  const NoBudgetSetUp({
    super.key,
    required this.state,
    required this.onMoreOptions,
  });

  @override
  State<NoBudgetSetUp> createState() => _NoBudgetSetUpState();
}

class _NoBudgetSetUpState extends State<NoBudgetSetUp> {
  final _amount = TextEditingController();
  BudgetAmountMode _mode = BudgetAmountMode.total;
  BudgetEndChoice _end = BudgetEndChoice.endOfMonth;
  DateTime? _otherEnd;
  bool _saving = false;

  DateTime get _today => (widget.state.today ?? DateTime.now()).dateOnly;
  String get _currency => widget.state.currency;

  /// The month's last day, or next month's when today is the last.
  static DateTime endOfMonth(DateTime today) {
    final last = DateTime(today.year, today.month + 1, 0);
    return last == today ? DateTime(today.year, today.month + 2, 0) : last;
  }

  DateTime? get _endDate => switch (_end) {
    BudgetEndChoice.endOfMonth => endOfMonth(_today),
    BudgetEndChoice.thirtyDays => _today.addDays(29),
    BudgetEndChoice.other => _otherEnd,
  };

  double get _typed =>
      double.tryParse(_amount.text.replaceAll(',', '').trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    _amount.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _amount.removeListener(_changed);
    _amount.dispose();
    super.dispose();
  }

  /// The budget's amount and days, or null until both are known.
  ({double total, int days, DateTime end})? get _figures {
    final end = _endDate;
    final n = _typed;
    if (end == null || n <= 0) return null;
    final days = calendarDaysBetween(_today, end) + 1;
    final money = MoneyMath.forCurrency(_currency);
    final total = _mode == BudgetAmountMode.total
        ? n
        : money.toAmount(money.toUnits(n) * days);
    if (!MoneyMath.isWithinLimit(total)) return null;
    return (total: total, days: days, end: end);
  }

  Future<void> _pickOther() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _otherEnd ?? _today.addDays(29),
      firstDate: _today.addDays(1),
      lastDate: _today.addDays(366),
      helpText: NotRunningCopy.chooseLastDay,
    );
    if (picked == null || !mounted) return;
    AppHaptics.selection();
    setState(() {
      _otherEnd = picked.dateOnly;
      _end = BudgetEndChoice.other;
    });
  }

  Future<void> _create() async {
    final f = _figures;
    if (f == null || _saving) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final ok = await HomeBudgetActions.create(
      context,
      BudgetEntity(
        id: '',
        name: BudgetNames.forPeriod(_today, f.end),
        monthlyAmount: f.total,
        remainingAmount: f.total,
        currency: _currency,
        startDate: _today,
        endDate: f.end,
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (!ok && mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final heading = LineType.heading.copyWith(color: ink);
    final f = _figures;
    final eom = endOfMonth(_today);
    final d30 = _today.addDays(29);
    final name = BudgetNames.forPeriod(_today, _endDate ?? eom);

    Widget chip(BudgetEndChoice k, String label, String sub) {
      final on = _end == k;
      return ChoiceChip(
        key: Key('endChoice_${k.name}'),
        selected: on,
        showCheckmark: false,
        onSelected: (_) {
          if (k == BudgetEndChoice.other) {
            _pickOther();
            return;
          }
          AppHaptics.selection();
          setState(() => _end = k);
        },
        label: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: LineType.rowTitle),
            Text(sub, style: LineType.meta.copyWith(color: muted)),
          ],
        ),
      );
    }

    final other = _otherEnd;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(NotRunningCopy.howMuch, style: heading),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: NotRunningCopy.amountIs,
          container: true,
          child: SegmentedButton<BudgetAmountMode>(
            key: const Key('amountMode'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: BudgetAmountMode.total,
                label: Text(NotRunningCopy.inTotal),
              ),
              ButtonSegment(
                value: BudgetAmountMode.perDay,
                label: Text(NotRunningCopy.perDay),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (v) {
              AppHaptics.selection();
              setState(() => _mode = v.single);
            },
          ),
        ),
        const SizedBox(height: 12),
        AppAmountField(
          key: const Key('noBudgetAmount'),
          controller: _amount,
          currency: _currency,
          hero: true,
          label: _mode == BudgetAmountMode.total
              ? 'Budget amount'
              : 'Amount a day',
          helperText: _mode == BudgetAmountMode.total
              ? NotRunningCopy.hintTotal
              : NotRunningCopy.hintDay,
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(NotRunningCopy.whenEnds, style: heading),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            chip(
              BudgetEndChoice.endOfMonth,
              NotRunningCopy.endOfMonth(eom),
              NotRunningCopy.endSub(eom, calendarDaysBetween(_today, eom) + 1),
            ),
            chip(
              BudgetEndChoice.thirtyDays,
              NotRunningCopy.thirtyDays,
              NotRunningCopy.toDay(d30),
            ),
            chip(
              BudgetEndChoice.other,
              other == null
                  ? NotRunningCopy.otherDate
                  : AppDates.weekdayMonth(other),
              other == null
                  ? NotRunningCopy.chooseLastDay
                  : NotRunningCopy.days(calendarDaysBetween(_today, other) + 1),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _Preview(
          figures: f,
          mode: _mode,
          typed: _typed,
          currency: _currency,
          loose: widget.state.looseBills,
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('createBudgetHere'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: f == null || _saving ? null : _create,
          child: const Text(NotRunningCopy.create),
        ),
        const SizedBox(height: 10),
        Text(
          NotRunningCopy.savedAs(name),
          style: LineType.meta.copyWith(color: muted),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('moreOptions'),
            onPressed: widget.onMoreOptions,
            child: const Text(NotRunningCopy.moreOptions),
          ),
        ),
      ],
    );
  }
}

/// "Your Home, once it's created": the figure the answers make and today's
/// platform with nothing spent, or a waiting outline until they're given.
class _Preview extends StatelessWidget {
  final ({double total, int days, DateTime end})? figures;
  final BudgetAmountMode mode;
  final double typed;
  final String currency;
  final List<(DateTime, BillEntity)> loose;

  const _Preview({
    required this.figures,
    required this.mode,
    required this.typed,
    required this.currency,
    required this.loose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = theme.colorScheme.onSurface;
    final note = LineType.body.copyWith(color: muted);
    final bold = note.copyWith(fontWeight: FontWeight.w700, color: ink);
    final f = figures;
    String amt(double v) => LineCopy.amount(v, currency);

    // Bills no budget sets aside, due before the chosen end.
    final end = f?.end;
    final due = [
      for (final (day, bill) in loose)
        if (end == null || !day.isAfter(end)) (day, bill),
    ];
    final names = <String>[];
    for (final (_, bill) in due) {
      if (!names.contains(bill.title)) names.add(bill.title);
    }
    final money = MoneyMath.forCurrency(currency);
    final looseSum = money.toAmount(
      money.sumUnits([for (final (_, bill) in due) bill.amount]),
    );

    final caption = Text(
      NotRunningCopy.yourHome,
      style: LineType.meta.copyWith(fontWeight: FontWeight.w700, color: muted),
    );

    if (f == null) {
      return Column(
        key: const Key('noBudgetPreviewWaiting'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          caption,
          const SizedBox(height: 10),
          const _Platform(waiting: true),
          const SizedBox(height: 10),
          Text(NotRunningCopy.asYouType, style: note),
          if (names.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: NotRunningCopy.billsFromBefore, style: bold),
                  TextSpan(
                    text: NotRunningCopy.looseBefore(
                      names,
                      amt(looseSum),
                      due.last.$1,
                    ),
                  ),
                ],
              ),
              style: note,
            ),
          ],
        ],
      );
    }

    final daily = f.total / f.days;
    final figure = LineCopy.safeFull(daily, currency);
    final afterBills = (f.total - looseSum) / f.days;
    return Column(
      key: const Key('noBudgetPreview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        caption,
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          label: CurrencyFormatter.forSpeech(NotRunningCopy.wouldBe(figure)),
          child: HomeFigure(figure: figure, word: NotRunningCopy.today),
        ),
        const SizedBox(height: 8),
        const _Platform(waiting: false),
        const SizedBox(height: 10),
        Text(
          mode == BudgetAmountMode.perDay
              ? NotRunningCopy.perDayTimes(amt(typed), f.days, amt(f.total))
              : NotRunningCopy.overDays(amt(f.total), f.days, f.end),
          semanticsLabel: CurrencyFormatter.speechLabel(
            mode == BudgetAmountMode.perDay
                ? NotRunningCopy.perDayTimes(amt(typed), f.days, amt(f.total))
                : NotRunningCopy.overDays(amt(f.total), f.days, f.end),
          ),
          style: note,
        ),
        if (names.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: NotRunningCopy.beforeBills, style: bold),
                TextSpan(
                  text: NotRunningCopy.looseAfter(
                    names,
                    amt(looseSum),
                    LineCopy.safeFull(
                      afterBills < 0 ? 0 : afterBills,
                      currency,
                    ),
                  ),
                ),
              ],
            ),
            style: note,
          ),
        ],
      ],
    );
  }
}

/// Today's platform with nothing spent: all of it the brand colour, the
/// end stop at its end. It grows in once (200 ms) when the figure first
/// appears; waiting, it is a dashed outline.
class _Platform extends StatelessWidget {
  final bool waiting;

  const _Platform({required this.waiting});

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final ink = Theme.of(context).colorScheme.onSurface;
    final reduced = AppMotion.isReduced(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: 26,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(waiting),
          tween: Tween(begin: waiting || reduced ? 1 : 0, end: 1),
          duration: waiting || reduced
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: AppMotion.lineOut,
          builder: (context, t, _) => CustomPaint(
            painter: _PlatformPainter(
              waiting: waiting,
              grown: t,
              fill: line.brand,
              track: line.track,
              stop: ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlatformPainter extends CustomPainter {
  final bool waiting;
  final double grown;
  final Color fill;
  final Color track;
  final Color stop;

  _PlatformPainter({
    required this.waiting,
    required this.grown,
    required this.fill,
    required this.track,
    required this.stop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - 6;
    final body = Rect.fromLTWH(0, 6, w, 14);
    if (waiting) {
      final paint = Paint()
        ..color = track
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
    } else {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, 6, w * grown, 14),
          topLeft: const Radius.circular(7),
          bottomLeft: const Radius.circular(7),
        ),
        Paint()..color = fill,
      );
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
  bool shouldRepaint(_PlatformPainter old) =>
      old.waiting != waiting ||
      old.grown != grown ||
      old.fill != fill ||
      old.track != track ||
      old.stop != stop;
}
