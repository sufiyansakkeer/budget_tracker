import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/events/refresh_bus.dart';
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
import 'end_picks.dart';
import 'end_ruler.dart';
import 'onboarding_continue_button.dart';
import 'payday_sheet.dart';
import 'start_date_sheet.dart';
import '../../../../l10n/l10n.dart';

/// Dates, step 2 ("2 of 3"; the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3): when the budget ends,
/// set by dragging the end of the day line ([EndRuler]), with − and + for
/// exact days, or by picking a named end ([EndPicks]: end of the month, a
/// month, three months, the day before payday with its [PaydaySheet]); the
/// start line with its sheet ([StartDateSheet]), and the daily figure the
/// dates give. The ruler's view follows the length ([EndRuler.scaleFor]):
/// set on entry, on a pick and after the start sheet, widened when − / +
/// or a drag reaches its edge.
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

  /// Opened from a Ready row: the button reads "Done" and goes back there.
  final bool detour;

  /// Run the line's entrance (reached going forward).
  final bool playEntrance;

  /// Attach to the heading; the parent focuses it once a move settles.
  final FocusNode? focusNode;

  const DatesStepWidget({
    super.key,
    required this.onContinue,
    this.detour = false,
    this.playEntrance = true,
    this.focusNode,
  });

  /// Said under the start when midnight moved the start and its end.
  static String get movedBoth => L10n.current.onboardingDatesMovedBoth;

  /// Said when midnight moved the start alone (a named end stayed).
  static String get movedStart => L10n.current.onboardingDatesMovedStart;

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
  static AppLocalizations get _t => L10n.current;

  /// A new key after the start sheet, so the ruler starts again at rest.
  GlobalKey<EndRulerState> _ruler = GlobalKey();

  /// Today, read when it is needed, so a screen left open past midnight
  /// says the new day ([RefreshBuses.day] redraws it).
  DateTime get _today => DatesStepWidget.clock().dateOnly;
  StreamSubscription<void>? _daySubscription;

  /// The view: an index into [EndRuler.scales], picked to fit the length.
  late int _scale;

  /// The last length asked of the bloc (its state may not have it yet).
  int? _asked;

  /// A picked end is on its way: when it lands, the view fits it.
  bool _fitOnLand = false;

  /// Whether the start sheet has been shown (no entrance after it).
  bool _restarted = false;
  late final AnimationController _rulerFade;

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
    _shake = AnimationController(vsync: this, duration: AppMotion.standard);
    _daySubscription = RefreshBuses.day.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _daySubscription?.cancel();
    _speech?.cancel();
    _rulerFade.dispose();
    _shake.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- words

  _DatesResult _resultOf(OnboardingState s) {
    if (!s.isBudgetValid) {
      return _DatesResult(error: _t.onboardingDatesSetAmountFirst);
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
          ? _t.onboardingDatesByDayPast(
              per,
              DateWords.days(days),
              DateWords.days(left),
              dailyText,
            )
          : _t.onboardingDatesByDay(per, DateWords.days(days));
      return _DatesResult(
        parts: described.parts,
        value: total,
        word: _t.onboardingInTotal,
        sub: sub,
        spokenFigure: described.spoken,
        speech: _t.onboardingDatesSpeechTotal(described.spoken, range),
      );
    }
    final described = AppMoney.describe(
      preview.dailySafeToSpend,
      currency: code,
      floored: true,
    );
    final total = AppMoney.format(s.budgetAmount!, currency: code);
    final sub = notStarted
        ? _t.onboardingDatesSpreadFrom(
            total,
            DateWords.days(days),
            DateWords.day(s.startDate, _today),
          )
        : past
        ? _t.onboardingDatesSpreadLeft(total, DateWords.days(left))
        : _t.onboardingDatesSpread(total, DateWords.days(days));
    // Late in a budget that started earlier, say how little time is left.
    final warn = past && left <= 3
        ? (left == 1
              ? _t.onboardingDatesOnlyToday
              : _t.onboardingDatesOnlyLeft(DateWords.days(left), days))
        : null;
    final speech = _t.onboardingDatesSpeechDay(described.spoken, range);
    return _DatesResult(
      parts: described.parts,
      value: preview.dailySafeToSpend,
      word: _t.onboardingADay,
      sub: sub,
      warn: warn,
      spokenFigure: described.spoken,
      speech: warn == null ? speech : '$speech $warn',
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

  /// Between − and +: a limit, a catch (a month end, whole weeks), or the
  /// length in weeks and days.
  String _note(OnboardingState s) {
    final n = s.periodDays;
    final limit = _limitText(n, s);
    if (limit != null) return limit;
    final end = s.endDate;
    if (end.addDays(1).day == 1) {
      return _t.onboardingEndOfMonth(EndPicks.monthName(end));
    }
    final weeks = n ~/ 7;
    final rest = n % 7;
    if (rest == 0) return _t.onboardingWeeksExactly(weeks);
    if (weeks == 0) return DateWords.days(n, nb: false);
    return _t.onboardingWeeksAndDays(weeks, DateWords.days(rest, nb: false));
  }

  /// The start's lead words and date; [relative] when the lead names the
  /// day ("Starts today"), so a comma comes before the date.
  ({String lead, String date, bool relative}) _startWords(OnboardingState s) {
    final k = calendarDaysBetween(_today, s.startDate);
    final date = DateWords.day(s.startDate, _today);
    if (k == 0) {
      return (lead: _t.onboardingStartsToday, date: date, relative: true);
    }
    if (k == 1) {
      return (lead: _t.onboardingStartsTomorrow, date: date, relative: true);
    }
    if (k > 1) return (lead: _t.onboardingStarts, date: date, relative: false);
    if (k == -1) {
      return (lead: _t.onboardingStartedYesterday, date: date, relative: true);
    }
    return (lead: _t.onboardingStarted, date: date, relative: false);
  }

  // ---------------------------------------------------------------- actions

  void _announce(String text) {
    SemanticsService.announce(text, Directionality.of(context));
  }

  void _setDays(int n) {
    _asked = n;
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

  /// A drag let go at the edge of its view widens the view to fit, so the
  /// next drag can go further.
  void _dragEnded() {
    final s = _bloc.state;
    final n = _asked ?? s.periodDays;
    _asked = null;
    if (n >= EndRuler.scales[_scale] - 1) {
      final wider = EndRuler.scaleFor(n);
      if (wider > _scale) setState(() => _scale = wider);
    }
    final limit = _limitText(n, s);
    if (limit != null) _announce(limit);
  }

  /// A named end: the knob, the line and the flag glide to it (200 ms),
  /// and the view fits it when it lands.
  void _pick(OnboardingEnd end) {
    final s = _bloc.state;
    if (s.endPick == end) return;
    final to = OnboardingEnds.endFor(
      end,
      s.startDate,
      _today,
      payday: s.payday,
    );
    if (to == null) return;
    _glideTo(to);
    _bloc.add(OnboardingEndPickedEvent(end));
  }

  void _glideTo(DateTime end) {
    if (DateUtils.isSameDay(end, _bloc.state.endDate)) return;
    _ruler.currentState?.glideNext();
    _fitOnLand = true;
  }

  Future<void> _openPayday() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final s = _bloc.state;
    final payday = await PaydaySheet.show(
      context,
      start: s.startDate,
      today: _today,
      minDays: _minDays(s),
      current: s.payday,
      figureFor: _figureFor,
    );
    _sheetOpen = false;
    if (payday == null || !mounted) return;
    final now = _bloc.state;
    final to = OnboardingEnds.endFor(
      OnboardingEnd.payday,
      now.startDate,
      _today,
      payday: payday,
    );
    if (to == null) return;
    _glideTo(to);
    _bloc.add(OnboardingPaydaySetEvent(payday));
  }

  /// The figure the draft would give with [end], for the payday sheet.
  ({String figure, String word})? _figureFor(DateTime end) {
    final r = _resultOf(
      _bloc.state.copyWith(endDate: end, clearDateValidationError: true),
    );
    return r.ok ? (figure: r.figure, word: r.word) : null;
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
      listener: (context, state) {
        // Before the rebuild, so the ruler gets the length and its view at
        // once and glides in one move.
        if (_fitOnLand) {
          _fitOnLand = false;
          _scale = EndRuler.scaleFor(state.periodDays);
        }
        _scheduleSpeech();
      },
      builder: (context, state) {
        final theme = Theme.of(context);
        final line = context.line;
        final scaler = MediaQuery.textScalerOf(context);
        final pinned = scaler.scale(1) >= _pinTextScale;
        final result = _resultOf(state);
        final valid = state.isDateRangeValid && state.isBudgetValid;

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
                                      context.l10n.onboardingDatesHeading,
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
                                  ),
                                ),
                                if (!pinned) ...[
                                  const SizedBox(height: AppSpacing.mlg),
                                  resultBlock(showSub: true),
                                ],
                                const Spacer(),
                                const SizedBox(height: AppSpacing.lg),
                                _controls(context, state, pinned),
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
                      label: widget.detour ? context.l10n.commonDone : null,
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
    // The lead before the date, as the sentence has it: "Starts today, ".
    const mark = '\u0000';
    final shown = words.relative
        ? _t.onboardingStartLineRelative(words.lead, mark)
        : _t.onboardingStartLine(words.lead, mark);
    final cut = shown.indexOf(mark);
    final before = shown.substring(0, cut);
    final after = shown.substring(cut + mark.length);
    final spokenDate = DateWords.day(state.startDate, _today, nb: false);
    final moved = switch (state.startMoved) {
      OnboardingStartMoved.startAndEnd => DatesStepWidget.movedBoth,
      OnboardingStartMoved.start => DatesStepWidget.movedStart,
      null => null,
    };
    final line = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.smd,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: before),
              TextSpan(
                text: words.date,
                style: TextStyle(color: fg, fontWeight: FontWeight.w600),
              ),
              if (after.isNotEmpty) TextSpan(text: after),
            ],
          ),
          style: LineType.bodyLarge.copyWith(color: muted),
        ),
        _ChangeLink(
          label: _t.onboardingChangeStart(words.lead.toLowerCase(), spokenDate),
          onTap: _openStart,
        ),
      ],
    );
    if (moved == null) return line;
    // What midnight moved, said once, under the start it is about.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        line,
        Semantics(
          liveRegion: true,
          child: Text(
            moved,
            key: const Key('datesStartMoved'),
            style: LineType.body.copyWith(color: muted),
          ),
        ),
      ],
    );
  }

  Widget _controls(BuildContext context, OnboardingState state, bool stacked) {
    final theme = Theme.of(context);
    final n = state.periodDays;
    final atMin = n <= _minDays(state);
    final atMax = n >= OnboardingState.longestDays;
    final limit = _limitText(n, state);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EndPicks(
          state: state,
          today: _today,
          stacked: stacked,
          onPick: _pick,
          onSetPayday: _openPayday,
        ),
        const SizedBox(height: AppSpacing.smd),
        Row(
          children: [
            _StepButton(
              key: const Key('datesEarlier'),
              icon: Icons.remove_rounded,
              label: context.l10n.onboardingDayEarlier,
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
              label: context.l10n.onboardingDayLater,
              atLimit: atMax,
              onStep: (repeat) => _step(_holdStep(repeat)),
            ),
          ],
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
                    context.l10n.commonChange,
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
            L10n.current.onboardingSentence('${cur.spokenFigure} ${cur.word}'),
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
      // The sign stays before the digits in every language.
      textDirection: TextDirection.ltr,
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
