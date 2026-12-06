import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import 'end_ruler.dart';
import 'onboarding_continue_button.dart';
import 'start_date_sheet.dart';

/// Dates, step 2 ("2 of 3"; the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3): when the budget ends,
/// set by dragging the end of the day line ([EndRuler]), with − and + for
/// exact days, the view (1 month, 3 months, 1 year), the start line with
/// its sheet ([StartDateSheet]), and the daily figure the dates give.
///
/// **Contract with `OnboardingScreen`** (fixed; ask the lead before adding
/// a parameter):
/// * Reads and writes the draft through `context.read<OnboardingBloc>()` /
///   `BlocBuilder<OnboardingBloc, OnboardingState>`: the length
///   (`OnboardingPeriodLengthChangedEvent`, clamped by the bloc to
///   `state.shortestDaysOn(today)` … `OnboardingState.longestDays`), the
///   start (`OnboardingStartDateChangedEvent`; the end keeps the length,
///   clamped). Limits: `OnboardingState.dateErrorFor`, words in
///   `OnboardingDateCopy`. Figures only from
///   `state.safeToSpendPreview(today)`.
/// * [onContinue]: called only when the screen is valid
///   (`state.isDateRangeValid && state.isBudgetValid`); a blocked tap
///   nudges the reason under the figure and says it.
/// * [playEntrance]: true when Dates is reached going forward (from
///   Amount): the line stretches to the end. False when reached with Back
///   or from a Ready row: the line shows at rest. Reduced motion is checked
///   here.
/// * [focusNode]: on the heading; the parent focuses it once a move has
///   settled.
/// * The parent draws the chrome above this screen and gives it the rest of
///   the safe area with no horizontal padding: this screen pads its content
///   (20) and pins its foot.
/// * [clock] gives "today"; tests replace it (as the bloc's own clock).
class DatesStepWidget extends StatefulWidget {
  final VoidCallback onContinue;

  /// Run the line's entrance (reached going forward).
  final bool playEntrance;

  /// Attach to the heading; the parent focuses it once a move settles.
  final FocusNode? focusNode;

  const DatesStepWidget({
    super.key,
    required this.onContinue,
    this.playEntrance = true,
    this.focusNode,
  });

  /// "Now", for today's date; tests replace it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<DatesStepWidget> createState() => _DatesStepWidgetState();
}

/// The spoken result waits this long after the last change (no token).
const Duration _speechDelay = Duration(milliseconds: 650);

/// − and +: the first repeat after this hold, then one every [_holdEvery]
/// (no tokens).
const Duration _holdDelay = Duration(milliseconds: 420);
const Duration _holdEvery = Duration(milliseconds: 80);

/// Text at or above this scale pins the result above Continue.
const double _pinTextScale = 1.6;

/// The words under the figure, from the draft (every figure from
/// `state.safeToSpendPreview(today)`).
class _DatesResult {
  final String? error;
  final MoneyParts? parts;
  final double value;
  final String word;
  final String sub;
  final String? warn;
  final String spokenFigure;
  final String speech;

  const _DatesResult({
    this.error,
    this.parts,
    this.value = 0,
    this.word = '',
    this.sub = '',
    this.warn,
    this.spokenFigure = '',
    this.speech = '',
  });

  bool get ok => error == null;
  String get figure => parts?.join() ?? '';

  @override
  bool operator ==(Object other) =>
      other is _DatesResult &&
      other.error == error &&
      other.figure == figure &&
      other.word == word &&
      other.sub == sub &&
      other.warn == warn;

  @override
  int get hashCode => Object.hash(error, figure, word, sub, warn);
}

class _DatesStepWidgetState extends State<DatesStepWidget>
    with TickerProviderStateMixin {
  /// A new key after the start sheet, so the ruler starts again at rest.
  GlobalKey<EndRulerState> _ruler = GlobalKey();
  late final DateTime _today = DatesStepWidget.clock().dateOnly;

  /// The view: an index into [EndRuler.scales].
  late int _scale;

  /// Whether the start sheet has been shown (no entrance after it).
  bool _restarted = false;
  late final AnimationController _rulerFade;

  /// The next view's hint at the end of a shorter one.
  late final AnimationController _hint;
  int _hintIndex = -1;

  /// The reason's nudge on a blocked Continue.
  late final AnimationController _shake;

  final ScrollController _scroll = ScrollController();
  bool _edge = false;
  Timer? _speech;
  bool _sheetOpen = false;

  OnboardingBloc get _bloc => context.read<OnboardingBloc>();

  @override
  void initState() {
    super.initState();
    _scale = EndRuler.scaleFor(_bloc.state.periodDays);
    _rulerFade = AnimationController(
      vsync: this,
      duration: AppMotion.crossFade,
      value: 1,
    );
    _hint = AnimationController(vsync: this, duration: AppMotion.standard);
    _shake = AnimationController(vsync: this, duration: AppMotion.standard);
  }

  @override
  void dispose() {
    _speech?.cancel();
    _rulerFade.dispose();
    _hint.dispose();
    _shake.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- words

  _DatesResult _resultOf(OnboardingState s) {
    if (!s.isBudgetValid) {
      return const _DatesResult(error: 'Go back and set an amount first.');
    }
    final preview = s.safeToSpendPreview(_today);
    if (preview == null) {
      return _DatesResult(
        error: s.dateValidationError ?? OnboardingDateCopy.endTooSoon,
      );
    }
    final code = s.selectedCurrency.code;
    final days = preview.totalDays;
    final left = preview.remainingDays;
    final past = s.startDate.isBefore(_today);
    final notStarted = s.startDate.isAfter(_today);
    final range = DateWords.range(s.startDate, s.endDate, _today, nb: false);
    final dailyText = AppMoney.format(
      preview.dailySafeToSpend,
      currency: code,
      floored: true,
    );
    if (s.amountByDay) {
      final total = s.budgetAmount!;
      final described = AppMoney.describe(total, currency: code);
      final per = AppMoney.format(s.parsedBudget!, currency: code);
      final sub = past
          ? '$per a day for ${DateWords.days(days)}. With '
                '${DateWords.days(left)} left, that’s $dailyText a day '
                'from today.'
          : '$per a day for ${DateWords.days(days)}';
      return _DatesResult(
        parts: described.parts,
        value: total,
        word: 'in total',
        sub: sub,
        spokenFigure: described.spoken,
        speech: '${described.spoken} in total. $range.',
      );
    }
    final described = AppMoney.describe(
      preview.dailySafeToSpend,
      currency: code,
      floored: true,
    );
    final total = AppMoney.format(s.budgetAmount!, currency: code);
    final sub = notStarted
        ? '$total spread over ${DateWords.days(days)} from '
              '${DateWords.day(s.startDate, _today)}'
        : past
        ? '$total spread over the ${DateWords.days(left)} left, today '
              'included'
        : '$total spread over ${DateWords.days(days)}, today included';
    // Late in a budget that started earlier, say how little time is left.
    final warn = past && left <= 3
        ? (left == 1
              ? 'Only today is left, so all of it is today’s.'
              : 'Only ${DateWords.days(left)} of $days are left.')
        : null;
    return _DatesResult(
      parts: described.parts,
      value: preview.dailySafeToSpend,
      word: 'a day',
      sub: sub,
      warn: warn,
      spokenFigure: described.spoken,
      speech:
          '${described.spoken} a day. $range.${warn == null ? '' : ' $warn'}',
    );
  }

  /// The figure in words for the start sheet's summary.
  String? _figureWords(OnboardingState s) {
    final r = _resultOf(s);
    return r.ok ? DateWords.nb('${r.figure} ${r.word}') : null;
  }

  int _minDays(OnboardingState s) => s.shortestDaysOn(_today);

  String? _limitText(int n, OnboardingState s) {
    if (n >= OnboardingState.longestDays) return OnboardingDateCopy.longestNote;
    if (n <= _minDays(s)) {
      return s.startDate.isBefore(_today)
          ? OnboardingDateCopy.beforeTodayNote
          : OnboardingDateCopy.shortestNote;
    }
    return null;
  }

  static final DateFormat _monthName = DateFormat('MMMM');

  /// Between − and +: a limit, a catch (a month end, whole weeks), or the
  /// length in weeks and days.
  String _note(OnboardingState s) {
    final n = s.periodDays;
    final limit = _limitText(n, s);
    if (limit != null) return limit;
    final end = s.endDate;
    if (end.addDays(1).day == 1) return 'End of ${_monthName.format(end)}';
    final weeks = n ~/ 7;
    final rest = n % 7;
    final w = '$weeks week${weeks == 1 ? '' : 's'}';
    if (rest == 0) return '$w exactly';
    if (weeks == 0) return DateWords.days(n, nb: false);
    return '$w and ${DateWords.days(rest, nb: false)}';
  }

  ({String lead, String date}) _startWords(OnboardingState s) {
    final k = calendarDaysBetween(_today, s.startDate);
    final date = DateWords.day(s.startDate, _today);
    if (k == 0) return (lead: 'Starts today', date: date);
    if (k == 1) return (lead: 'Starts tomorrow', date: date);
    if (k > 1) return (lead: 'Starts', date: date);
    return (lead: 'Started', date: date);
  }

  // ---------------------------------------------------------------- actions

  void _announce(String text) {
    SemanticsService.announce(text, Directionality.of(context));
  }

  void _setDays(int n) {
    if (n != _bloc.state.periodDays) {
      _bloc.add(OnboardingPeriodLengthChangedEvent(n));
    }
  }

  /// ± days from − / +, the knob's keys or a screen reader: at a limit it
  /// nudges and says the limit; a length past the view picks the view that
  /// fits it.
  void _step(int delta) {
    final s = _bloc.state;
    final n = s.periodDays;
    final min = _minDays(s);
    if (delta > 0 && n >= OnboardingState.longestDays) return _atLimit(1, s);
    if (delta < 0 && n <= min) return _atLimit(-1, s);
    final next = (n + delta).clamp(min, OnboardingState.longestDays);
    _setDays(next);
    if (next > EndRuler.scales[_scale] - 1) {
      setState(() => _scale = EndRuler.scaleFor(next));
    }
    final limit = _limitText(next, s);
    if (limit != null) _announce(limit);
  }

  void _atLimit(int dir, OnboardingState s) {
    _ruler.currentState?.nudge(dir);
    final limit = _limitText(s.periodDays, s);
    if (limit != null) _announce(limit);
  }

  void _jump(int n) {
    final s = _bloc.state;
    final next = n.clamp(_minDays(s), OnboardingState.longestDays);
    _setDays(next);
    setState(() => _scale = EndRuler.scaleFor(next));
    final limit = _limitText(next, s);
    if (limit != null) _announce(limit);
  }

  void _dragEnded() {
    final s = _bloc.state;
    final limit = _limitText(s.periodDays, s);
    if (limit != null) _announce(limit);
  }

  void _pastEnd() {
    if (_scale >= EndRuler.scales.length - 1) return;
    if (AppMotion.isReduced(context)) return;
    setState(() => _hintIndex = _scale + 1);
    _hint.forward(from: 0);
  }

  /// One step of a held − or +: a day at first, then a week, then a month
  /// (N16), so a far end on the 1-year view is quick to reach.
  static int _holdStep(int repeat) => repeat <= 10
      ? 1
      : repeat <= 18
      ? 7
      : 30;

  Future<void> _openStart() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    await StartDateSheet.show(
      context,
      today: _today,
      figureWords: _figureWords,
    );
    // The bloc settles the dates (or puts them back) first.
    await Future<void>.delayed(Duration.zero);
    _sheetOpen = false;
    if (!mounted) return;
    setState(() {
      _scale = EndRuler.scaleFor(_bloc.state.periodDays);
      _ruler = GlobalKey();
      _restarted = true;
    });
    if (!AppMotion.isReduced(context)) _rulerFade.forward(from: 0);
  }

  void _explainBlocked(String reason) {
    if (!AppMotion.isReduced(context)) _shake.forward(from: 0);
    _announce(reason);
  }

  void _scheduleSpeech() {
    _speech?.cancel();
    _speech = Timer(_speechDelay, () {
      if (!mounted) return;
      final r = _resultOf(_bloc.state);
      if (r.ok) _announce(r.speech);
    });
  }

  bool _onScroll(ScrollMetrics m) {
    final edge = m.extentAfter > 1;
    if (edge != _edge) setState(() => _edge = edge);
    return false;
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingBloc, OnboardingState>(
      listenWhen: (a, b) =>
          a.startDate != b.startDate ||
          a.endDate != b.endDate ||
          a.parsedBudget != b.parsedBudget ||
          a.amountByDay != b.amountByDay ||
          a.selectedCurrency != b.selectedCurrency,
      listener: (context, state) => _scheduleSpeech(),
      builder: (context, state) {
        final theme = Theme.of(context);
        final line = context.line;
        final scaler = MediaQuery.textScalerOf(context);
        final pinned = scaler.scale(1) >= _pinTextScale;
        final result = _resultOf(state);
        final valid = state.isDateRangeValid && state.isBudgetValid;
        final reduced = AppMotion.isReduced(context);

        Widget resultBlock({required bool showSub}) =>
            _ResultBlock(data: result, showSub: showSub, shake: _shake);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = box.maxWidth - 2 * AppSpacing.mlg;
                  return NotificationListener<ScrollMetricsNotification>(
                    onNotification: (n) => _onScroll(n.metrics),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) => _onScroll(n.metrics),
                      child: SingleChildScrollView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.mlg,
                          AppSpacing.xs,
                          AppSpacing.mlg,
                          AppSpacing.mlg,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: math.max(
                              0,
                              box.maxHeight - AppSpacing.xs - AppSpacing.mlg,
                            ),
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Focus(
                                  focusNode: widget.focusNode,
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      'When does it end?',
                                      style: theme.textTheme.headlineSmall,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _startLine(context, state),
                                const SizedBox(height: AppSpacing.lg),
                                FadeTransition(
                                  opacity: _rulerFade,
                                  child: EndRuler(
                                    key: _ruler,
                                    width: width,
                                    start: state.startDate,
                                    today: _today,
                                    days: state.periodDays,
                                    minDays: _minDays(state),
                                    daysInView: EndRuler.scales[_scale],
                                    playEntrance:
                                        !_restarted && widget.playEntrance,
                                    onChanged: _setDays,
                                    onDragEnd: _dragEnded,
                                    onStep: _step,
                                    onJump: _jump,
                                    onPastEnd: _pastEnd,
                                  ),
                                ),
                                if (!pinned) ...[
                                  const SizedBox(height: AppSpacing.mlg),
                                  resultBlock(showSub: true),
                                ],
                                const Spacer(),
                                const SizedBox(height: AppSpacing.lg),
                                _controls(context, state, width, reduced),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (pinned)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(top: BorderSide(color: line.hair)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.mlg,
                    AppSpacing.sm,
                    AppSpacing.mlg,
                    AppSpacing.xs,
                  ),
                  child: resultBlock(showSub: false),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(color: theme.scaffoldBackgroundColor),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AnimatedOpacity(
                      opacity: _edge && !pinned ? 1 : 0,
                      duration: AppMotion.respectReducedMotion(
                        context,
                        AppMotion.crossFade,
                      ),
                      child: Container(height: 1, color: line.hair),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.mlg,
                      AppSpacing.smd,
                      AppSpacing.mlg,
                      AppSpacing.lg,
                    ),
                    child: OnboardingContinueButton(
                      buttonKey: const Key('datesContinueButton'),
                      blocked: !valid,
                      blockedReason: result.error,
                      onBlockedTap: () => _explainBlocked(
                        result.error ?? OnboardingDateCopy.endTooSoon,
                      ),
                      onPressed: widget.onContinue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _startLine(BuildContext context, OnboardingState state) {
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final words = _startWords(state);
    final comma =
        words.lead.endsWith('today') || words.lead.endsWith('tomorrow')
        ? ','
        : '';
    final spokenDate = DateWords.day(state.startDate, _today, nb: false);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.smd,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${words.lead}$comma '),
              TextSpan(
                text: words.date,
                style: TextStyle(color: fg, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          style: LineType.bodyLarge.copyWith(color: muted),
        ),
        _ChangeLink(
          label:
              'Change the start date, ${words.lead.toLowerCase()} '
              '$spokenDate',
          onTap: _openStart,
        ),
      ],
    );
  }

  Widget _controls(
    BuildContext context,
    OnboardingState state,
    double width,
    bool reduced,
  ) {
    final theme = Theme.of(context);
    final n = state.periodDays;
    final atMin = n <= _minDays(state);
    final atMax = n >= OnboardingState.longestDays;
    final limit = _limitText(n, state);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _StepButton(
              key: const Key('datesEarlier'),
              icon: Icons.remove_rounded,
              label: 'A day earlier',
              atLimit: atMin,
              onStep: (repeat) => _step(-_holdStep(repeat)),
            ),
            const SizedBox(width: AppSpacing.smd),
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  _note(state),
                  textAlign: TextAlign.center,
                  style: LineType.rowTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: limit != null
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.smd),
            _StepButton(
              key: const Key('datesLater'),
              icon: Icons.add_rounded,
              label: 'A day later',
              atLimit: atMax,
              onStep: (repeat) => _step(_holdStep(repeat)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.smd),
        _ScaleControl(
          width: width,
          selected: _scale,
          hint: _hint,
          hintIndex: _hintIndex,
          reduced: reduced,
          // A view only: the end never changes here.
          onChanged: (i) => setState(() => _scale = i),
        ),
      ],
    );
  }
}

/// "Change", a 48 dp text link with the app's underline.
class _ChangeLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ChangeLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: const Key('datesStartChange'),
        onTap: onTap,
        excludeFromSemantics: true,
        borderRadius: AppSpacing.borderRadiusSm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: line.track, width: 1.5),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    'Change',
                    style: LineType.action.copyWith(
                      color: theme.colorScheme.onSurface,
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

/// − or +: a 52 dp circle, a day a tap; held, it repeats every 80 ms after
/// 420 ms, faster as it goes (see `_holdStep`). At a limit it looks
/// disabled and says so, but stays tappable to nudge.
class _StepButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool atLimit;

  /// 0 for a tap, then 1, 2, 3 … for each repeat of a hold.
  final ValueChanged<int> onStep;

  const _StepButton({
    super.key,
    required this.icon,
    required this.label,
    required this.atLimit,
    required this.onStep,
  });

  @override
  State<_StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<_StepButton> {
  Timer? _hold;
  Timer? _repeat;
  int _count = 0;
  bool _repeated = false;
  bool _pressed = false;
  bool _focused = false;
  Offset _down = Offset.zero;

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    _hold?.cancel();
    _repeat?.cancel();
    _hold = null;
    _repeat = null;
  }

  void _onDown(PointerDownEvent e) {
    _stop();
    _repeated = false;
    _count = 0;
    _down = e.position;
    setState(() => _pressed = true);
    _hold = Timer(_holdDelay, () {
      _repeated = true;
      _repeat = Timer.periodic(_holdEvery, (_) {
        if (!mounted) return _stop();
        widget.onStep(++_count);
      });
    });
  }

  void _onUp() {
    _stop();
    if (mounted) setState(() => _pressed = false);
  }

  void _tap() {
    if (_repeated) {
      _repeated = false;
      return;
    }
    widget.onStep(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final micro = AppMotion.respectReducedMotion(context, AppMotion.micro);
    final ring =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Semantics(
      container: true,
      button: true,
      enabled: !widget.atLimit,
      label: widget.label,
      onTap: _tap,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: _onDown,
        onPointerMove: (e) {
          if ((e.position - _down).distance > kTouchSlop) _onUp();
        },
        onPointerUp: (_) => _onUp(),
        onPointerCancel: (_) => _onUp(),
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: micro,
          curve: AppMotion.lineOut,
          child: Opacity(
            opacity: widget.atLimit ? 0.38 : 1,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: _tap,
                onFocusChange: (f) => setState(() => _focused = f),
                excludeFromSemantics: true,
                customBorder: const CircleBorder(),
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                child: AnimatedContainer(
                  duration: micro,
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _pressed ? line.raised : Colors.transparent,
                    border: Border.all(
                      color: ring ? line.focus : line.track,
                      width: ring ? 3 : 1.5,
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    size: 24,
                    color: theme.colorScheme.onSurface,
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

/// "The line shows": 1 month, 3 months, 1 year, as radio segments in a
/// pill; the chosen one carries a `raised` thumb that glides (200 ms).
class _ScaleControl extends StatefulWidget {
  final double width;
  final int selected;
  final Animation<double> hint;
  final int hintIndex;
  final bool reduced;
  final ValueChanged<int> onChanged;

  const _ScaleControl({
    required this.width,
    required this.selected,
    required this.hint,
    required this.hintIndex,
    required this.reduced,
    required this.onChanged,
  });

  static const List<String> labels = ['1 month', '3 months', '1 year'];

  @override
  State<_ScaleControl> createState() => _ScaleControlState();
}

class _ScaleControlState extends State<_ScaleControl> {
  final List<FocusNode> _nodes = [
    for (final l in _ScaleControl.labels) FocusNode(debugLabel: 'scale $l'),
  ];
  int? _focused;

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowUp => -1,
      _ => 0,
    };
    if (k == 0) return KeyEventResult.ignored;
    final n = _ScaleControl.labels.length;
    final i = (widget.selected + k + n) % n;
    widget.onChanged(i);
    _nodes[i].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    const border = 1.5;
    const pad = 3.0;
    const gap = 2.0;
    final inner = widget.width - 2 * border - 2 * pad;
    final seg = (inner - 2 * gap) / 3;
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 20 / 14);
    final ring =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    return Semantics(
      container: true,
      label: 'The line shows',
      explicitChildNodes: true,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Container(
          padding: const EdgeInsets.all(pad),
          decoration: BoxDecoration(
            border: Border.all(color: line.hair, width: border),
            borderRadius: BorderRadius.circular(27),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: widget.reduced ? Duration.zero : AppMotion.standard,
                curve: AppMotion.lineOut,
                left: widget.selected * (seg + gap),
                top: 0,
                bottom: 0,
                width: seg,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: line.raised,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: fg, width: 1.5),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    SizedBox(
                      width: seg,
                      child: AnimatedBuilder(
                        animation: widget.hint,
                        builder: (context, child) {
                          final t = widget.hint.isAnimating
                              ? AppMotion.lineOut.transform(widget.hint.value)
                              : 0.0;
                          final s = i == widget.hintIndex
                              ? 1 + 0.08 * (1 - (2 * t - 1).abs())
                              : 1.0;
                          return Transform.scale(scale: s, child: child);
                        },
                        child: Semantics(
                          inMutuallyExclusiveGroup: true,
                          checked: i == widget.selected,
                          button: true,
                          label: _ScaleControl.labels[i],
                          excludeSemantics: true,
                          onTap: () => widget.onChanged(i),
                          child: InkWell(
                            key: Key('datesScale_$i'),
                            focusNode: _nodes[i],
                            onTap: () => widget.onChanged(i),
                            onFocusChange: (f) =>
                                setState(() => _focused = f ? i : null),
                            excludeFromSemantics: true,
                            borderRadius: BorderRadius.circular(22),
                            splashFactory: NoSplash.splashFactory,
                            highlightColor: Colors.transparent,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              decoration: _focused == i && ring
                                  ? BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: line.focus,
                                        width: 3,
                                      ),
                                    )
                                  : null,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _ScaleControl.labels[i],
                                  maxLines: 1,
                                  textScaler: scaler,
                                  style: LineType.rowTitle.copyWith(
                                    fontSize: 14,
                                    color: fg,
                                    fontWeight: i == widget.selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The figure the dates give, under the ruler: "₹967.74 a day" (or the
/// total, by day) with its sub line and warning, or the reason it can't be
/// worked out. Changed digits roll (160 ms; up when it grows); when the
/// digit count or the word changes, the old figure fades out (80 ms) and
/// the new one in (120 ms), the sub line on the same beat.
class _ResultBlock extends StatefulWidget {
  final _DatesResult data;
  final bool showSub;
  final Animation<double> shake;

  const _ResultBlock({
    required this.data,
    required this.showSub,
    required this.shake,
  });

  @override
  State<_ResultBlock> createState() => _ResultBlockState();
}

/// The fade's out part (80 ms of 200; no token).
const double _fadeSplit = 0.4;

class _ResultBlockState extends State<_ResultBlock>
    with TickerProviderStateMixin {
  late _DatesResult _cur = widget.data;
  _DatesResult? _old;
  Map<int, DigitRoll>? _plan;
  int _dir = 1;

  late final AnimationController _roll = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade + const Duration(milliseconds: 40),
  );

  @override
  void didUpdateWidget(_ResultBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a = _cur;
    final b = widget.data;
    if (a == b) return;
    final animate = !AppMotion.isReduced(context) && a.ok && b.ok;
    if (!animate || a.figure == b.figure && a.word == b.word) {
      _cur = b;
      if (!animate) {
        _roll.value = 0;
        _fade.value = 0;
        _plan = null;
        _old = null;
      }
      return;
    }
    final plan = a.word == b.word
        ? LineMotion.rollPlan(a.figure, b.figure)
        : null;
    if (plan == null) {
      // Mid-fade, the new value lands in the figure already fading in.
      if (!_fade.isAnimating) {
        _old = a;
        _fade.forward(from: 0);
      }
      _plan = null;
      _roll.value = 0;
      _cur = b;
      return;
    }
    _dir = b.value > a.value ? 1 : -1;
    _plan = {for (final r in plan) r.index: r};
    _cur = b;
    _roll.forward(from: 0);
  }

  @override
  void dispose() {
    _roll.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final cur = _cur;
    final label = cur.ok
        ? [
            '${cur.spokenFigure} ${cur.word}.',
            CurrencyFormatter.forSpeech(cur.sub),
            ?cur.warn,
          ].join(' ')
        : cur.error!;

    return Semantics(
      key: const Key('datesResult'),
      container: true,
      label: label,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_roll, _fade, widget.shake]),
        builder: (context, _) {
          if (!cur.ok) {
            final t = widget.shake.isAnimating
                ? AppMotion.lineInOut.transform(widget.shake.value)
                : 0.0;
            return Transform.translate(
              offset: Offset(4 * math.sin(math.pi * t), 0),
              child: Text(
                cur.error!,
                style: LineType.rowTitle.copyWith(color: line.over),
              ),
            );
          }
          final fading = _fade.isAnimating && _old != null;
          final f = _fade.value;
          final shown = fading && f < _fadeSplit ? _old! : cur;
          final opacity = !fading
              ? 1.0
              : f < _fadeSplit
              ? 1 - AppMotion.lineIn.transform(f / _fadeSplit)
              : (f - _fadeSplit) / (1 - _fadeSplit);
          final rolling = _roll.isAnimating ? _plan : null;
          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _figure(context, shown, rolling),
                if (widget.showSub) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(shown.sub, style: LineType.meta.copyWith(color: muted)),
                ],
                if (shown.warn != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    shown.warn!,
                    style: LineType.meta.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _figure(
    BuildContext context,
    _DatesResult r,
    Map<int, DigitRoll>? plan,
  ) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final scaler = MediaQuery.textScalerOf(context);
    final parts = r.parts!;
    final long = (parts.whole + parts.fraction).length > 9;
    final size = long
        ? math.min(scaler.scale(30), 44.0)
        : math.min(scaler.scale(40), 56.0);
    final dark = theme.brightness == Brightness.dark;
    final base = AppTypography.figureAt(type.figure, size: size).copyWith(
      color: ink,
      height: 1.1,
      letterSpacing: size * (dark ? -0.02 : -0.03),
    );
    final cents = AppTypography.figureAt(
      type.figure,
      size: size * 0.5,
      weight: FontWeight.w700,
    ).copyWith(color: muted, height: 1.1, letterSpacing: 0);
    final sign = AppTypography.figureAt(
      type.figure,
      size: size * 0.55,
      weight: FontWeight.w700,
    ).copyWith(color: ink, height: 1.1, letterSpacing: 0);
    final k = AppMotion.lineInOut.transform(_roll.value);

    List<InlineSpan> digits(String text, int offset, TextStyle style) {
      if (plan == null) return [TextSpan(text: text, style: style)];
      return [
        for (var i = 0; i < text.length; i++)
          if (plan[offset + i] case final roll?)
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: _Roller(
                from: roll.from,
                to: roll.to,
                style: style,
                t: k,
                dir: _dir,
              ),
            )
          else
            TextSpan(text: text[i], style: style),
      ];
    }

    final prefix = parts.sign + parts.prefix;
    final newSign = CurrencyFormatter.startsWithNewSign(parts.prefix);
    final wholeAt = prefix.length;
    final figure = Text.rich(
      TextSpan(
        children: [
          if (prefix.isNotEmpty)
            if (newSign)
              TextSpan(
                text: prefix,
                style: base.copyWith(color: muted),
              )
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Transform.translate(
                  offset: Offset(0, -size * 0.25),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 1),
                    child: Text(
                      prefix,
                      style: sign,
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
              ),
          ...digits(parts.whole, wholeAt, base),
          if (parts.fraction.isNotEmpty)
            ...digits(parts.fraction, wholeAt + parts.whole.length, cents),
          if (parts.suffix.isNotEmpty)
            TextSpan(text: parts.suffix, style: cents),
        ],
      ),
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: figure,
          ),
        ),
        const SizedBox(width: 6),
        Text(r.word, style: LineType.word.copyWith(color: muted)),
      ],
    );
  }
}

/// One rolling digit: the new digit comes in from below (or above, when the
/// figure shrinks) as the old one leaves the other way, clipped to its slot.
class _Roller extends StatelessWidget {
  final String from;
  final String to;
  final TextStyle style;
  final double t;
  final int dir;

  const _Roller({
    required this.from,
    required this.to,
    required this.style,
    required this.t,
    required this.dir,
  });

  @override
  Widget build(BuildContext context) {
    Text digit(String d) =>
        Text(d, style: style, textScaler: TextScaler.noScaling);
    return ClipRect(
      child: Stack(
        children: [
          FractionalTranslation(
            translation: Offset(0, dir * (1 - t)),
            child: digit(to),
          ),
          Positioned.fill(
            child: FractionalTranslation(
              translation: Offset(0, -dir * t),
              child: digit(from),
            ),
          ),
        ],
      ),
    );
  }
}
