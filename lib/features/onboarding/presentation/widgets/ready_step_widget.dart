import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/line_motion.dart';
import '../../../dashboard/presentation/line/today_block.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import '../handoff/ready_hand_off.dart';
import 'day_bar_preview.dart';
import 'onboarding_continue_button.dart';
import '../../../../l10n/l10n.dart';

/// Ready, step 3 ("3 of 3"; the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.4 and §3): the heading,
/// today's figure drawn as Home draws it ([ReadyHero]), the name (an
/// editable field, suggested from the dates), the Amount, Days and
/// Currency rows that go back to change them, the reason when something
/// blocks creating, and Create budget, which starts the hand-off to Home
/// ([ReadyHandOff]).
///
/// **Contract with `OnboardingScreen`** (fixed; ask the lead before adding
/// a parameter):
/// * Reads the draft through `BlocBuilder<OnboardingBloc, OnboardingState>`
///   and writes the name with `OnboardingBudgetNameChangedEvent` (the bloc
///   caps it at `OnboardingState.nameMaxLength`; empty saves
///   `state.suggestedName`, see `state.budgetName`). Figures only from
///   `state.safeToSpendPreview(clock())`.
/// * [onEdit]: a row goes back to its screen: `onEdit(OnboardingStep.amount,
///   'amount')` for Amount, `(OnboardingStep.amount, 'currency')` for
///   Currency, `(OnboardingStep.dates, 'days')` for Days.
/// * [changedRow]: the row whose screen was just left with Back or Done;
///   it is tinted `raised`, fading out over 300 ms (it stays without
///   fading with reduced motion), so the eye lands on what changed.
/// * [onCreate]: the parent dispatches `OnboardingSubmittedEvent`. Called
///   only when `state.isAllValid`. In the same tap, before it, this screen
///   reads its rects and starts the hand-off ([ReadyHandOff.start]), whose
///   layer lives in the root overlay and outlives this screen.
///   - `loading`: the parent locks Back and fades the chrome; this screen
///     makes its rows inert, hides its hero and CTA (the layer draws them)
///     and plays its leaving moves.
///   - `success`: the parent goes Home; this screen is disposed.
///   - `failure`: the layer fades out (160 ms) and this screen restores
///     itself (its leaving moves turn back over 160 ms).
/// * [focusNode]: on a `Focus` around the heading `Semantics(header: true)`.
/// * [clock] gives "now" for the preview's day; tests replace it.
class ReadyStepWidget extends StatefulWidget {
  /// Go back to a step to change it: [OnboardingStep.amount] or
  /// [OnboardingStep.dates], with the row tapped ("amount", "days",
  /// "currency").
  final void Function(int step, String row) onEdit;

  /// The row just come back from ([row] as [onEdit] names it); [mark]
  /// changes with each return. Null after none.
  final ({String? row, int mark})? changedRow;

  /// Create the budget (the parent submits); see the class comment.
  final VoidCallback onCreate;

  /// Attach to the heading; the parent focuses it once a move settles.
  final FocusNode? focusNode;

  const ReadyStepWidget({
    super.key,
    required this.onEdit,
    required this.onCreate,
    this.changedRow,
    this.focusNode,
  });

  /// "Now" for the preview's day; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// The heading, verbatim from the spec.
  static String get heading => L10n.current.onboardingReadyHeading;

  @override
  State<ReadyStepWidget> createState() => _ReadyStepWidgetState();
}

/// Leaving moves on Create (the spec §3.1): the heading and the name row go
/// over 80 ms, the other rows over 120 ms after 12 ms.
const Duration _leaveFast = Duration(milliseconds: 80);
const Duration _leaveRowsDelay = Duration(milliseconds: 12);
const Duration _leaveRows = Duration(milliseconds: 120);

/// How far the name row and the rows sink as they leave.
const double _leaveShift = 6;

/// While the keyboard opens for the name, the name row scrolls into view
/// after this (the spec §2.4).
const Duration _nameScrollDelay = Duration(milliseconds: 270);

/// The gap between the heading and the hero. The spec puts the hero at
/// max(6, Home's hero top − its natural top). Home's hero sits 58 dp under
/// the safe area (its 2 dp page padding, the 48 dp budget chips and their
/// 8 dp gap, `dashboard_screen.dart`), the chrome takes 56 of those, so
/// with the 20 sp heading above it the natural top is always lower and
/// the rule gives 6. The hand-off glides Home's hero up into its place.
const double _heroGap = 6;

class _ReadyStepWidgetState extends State<ReadyStepWidget>
    with SingleTickerProviderStateMixin {
  final GlobalKey _heroKey = GlobalKey(debugLabel: 'ready hero');
  final GlobalKey _ctaKey = GlobalKey(debugLabel: 'ready cta');
  final GlobalKey _nameRowKey = GlobalKey(debugLabel: 'ready name row');
  final GlobalKey _reasonKey = GlobalKey(debugLabel: 'ready reason');

  late final AnimationController _leave = AnimationController(
    vsync: this,
    duration: _leaveRowsDelay + _leaveRows,
  );

  late final TextEditingController _name;
  final FocusNode _nameFocus = FocusNode(debugLabel: 'ready name');
  Timer? _nameScroll;

  /// Create was tapped and the hand-off runs (until a failure).
  bool _handingOff = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<OnboardingBloc>().state;
    _name = TextEditingController(
      text: state.budgetNameInput.isEmpty
          ? state.suggestedName
          : state.budgetNameInput,
    )..addListener(_onNameText);
    _nameFocus.addListener(_onNameFocus);
  }

  @override
  void dispose() {
    _nameScroll?.cancel();
    _leave.dispose();
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  bool get _nameEmpty => _name.text.trim().isEmpty;

  void _onNameText() => setState(() {});

  void _onNameFocus() {
    _nameScroll?.cancel();
    if (_nameFocus.hasFocus) {
      _nameScroll = Timer(_nameScrollDelay, () {
        final row = _nameRowKey.currentContext;
        if (!mounted || row == null) return;
        Scrollable.ensureVisible(
          row,
          duration: AppMotion.respectReducedMotion(context, AppMotion.standard),
          curve: AppMotion.lineInOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    } else if (_nameEmpty) {
      // Left empty: the suggestion shows again, and is what gets saved.
      _name.text = context.read<OnboardingBloc>().state.suggestedName;
    }
    setState(() {});
  }

  void _commitName() => _nameFocus.unfocus();

  static Rect _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _create(OnboardingState state) {
    if (_handingOff || !state.isAllValid) return;
    // The keyboard drops on the hand-off's first frame.
    FocusManager.instance.primaryFocus?.unfocus();
    final reduced = AppMotion.isReduced(context);
    ReadyHandOff.start(
      context,
      bloc: context.read<OnboardingBloc>(),
      facts: ReadyFacts.of(state, ReadyStepWidget.clock()),
      heroFrom: _rectOf(_heroKey),
      ctaFrom: _rectOf(_ctaKey),
    );
    setState(() => _handingOff = true);
    if (!reduced) _leave.forward(from: 0);
    widget.onCreate();
  }

  void _showReason() {
    final reason = _reasonKey.currentContext;
    if (reason == null) return;
    Scrollable.ensureVisible(
      reason,
      duration: AppMotion.respectReducedMotion(context, AppMotion.standard),
      curve: AppMotion.lineInOut,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  void _onStatus(BuildContext context, OnboardingState state) {
    if (state.status != OnboardingStatus.failure || !_handingOff) return;
    // The layer fades out on its own; the screen comes back under it.
    setState(() => _handingOff = false);
    if (AppMotion.isReduced(context)) {
      _leave.value = 0;
    } else {
      _leave.animateBack(
        0,
        duration: AppMotion.crossFade,
        curve: Curves.linear,
      );
    }
  }

  /// [child] leaving between [from] and [from] + [length] of [_leave],
  /// fading and (with [sink]) sinking 6 dp.
  Widget _leaving(
    Widget child, {
    Duration from = Duration.zero,
    required Duration length,
    bool sink = true,
  }) {
    final total = _leave.duration!.inMicroseconds;
    final curve = Interval(
      from.inMicroseconds / total,
      math.min(1, (from + length).inMicroseconds / total),
      curve: AppMotion.lineIn,
    );
    return AnimatedBuilder(
      animation: _leave,
      child: child,
      builder: (context, child) {
        final p = curve.transform(_leave.value);
        return Opacity(
          opacity: 1 - p,
          child: sink
              ? Transform.translate(
                  offset: Offset(0, _leaveShift * p),
                  child: child,
                )
              : child,
        );
      },
    );
  }

  /// The tint mark for [row] when it is the one just come back from.
  int? _tintFor(String row) {
    final changed = widget.changedRow;
    return changed != null && changed.row == row ? changed.mark : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduced = AppMotion.isReduced(context);
    return BlocConsumer<OnboardingBloc, OnboardingState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: _onStatus,
      builder: (context, state) {
        final facts = ReadyFacts.of(state, ReadyStepWidget.clock());
        final busy =
            _handingOff ||
            state.status == OnboardingStatus.loading ||
            state.status == OnboardingStatus.success;
        // The layer draws the hero and the CTA while it runs.
        final drawnByLayer = _handingOff && !reduced;
        final reason = facts.reason;

        final rows = IgnorePointer(
          ignoring: busy,
          child: ExcludeFocus(
            excluding: busy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReadyRow(
                  key: const Key('readyRowAmount'),
                  term: context.l10n.onboardingReadyAmount,
                  value: facts.amountWords,
                  tint: _tintFor('amount'),
                  onTap: () => widget.onEdit(OnboardingStep.amount, 'amount'),
                ),
                _ReadyRow(
                  key: const Key('readyRowDays'),
                  term: context.l10n.onboardingReadyDays,
                  value: facts.daysWords,
                  tint: _tintFor('days'),
                  onTap: () => widget.onEdit(OnboardingStep.dates, 'days'),
                ),
                _ReadyRow(
                  key: const Key('readyRowCurrency'),
                  term: context.l10n.onboardingCurrency,
                  value: facts.currencyWords,
                  tint: _tintFor('currency'),
                  onTap: () => widget.onEdit(OnboardingStep.amount, 'currency'),
                ),
                if (reason != null)
                  Padding(
                    key: _reasonKey,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.mlg,
                      AppSpacing.smd,
                      AppSpacing.mlg,
                      0,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 34 * 13),
                        child: Text(
                          reason,
                          key: const Key('readyReason'),
                          style: LineType.meta.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.line.over,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );

        final name = IgnorePointer(
          ignoring: busy,
          child: ExcludeFocus(
            excluding: busy,
            child: _NameRow(
              rowKey: _nameRowKey,
              controller: _name,
              focusNode: _nameFocus,
              suggestion: state.suggestedName,
              showHint: _nameFocus.hasFocus && _nameEmpty,
              onChanged: (text) => context.read<OnboardingBloc>().add(
                OnboardingBudgetNameChangedEvent(text.trim()),
              ),
              onCommit: _commitName,
            ),
          ),
        );

        // The rows sit right under the hero (spec §5 N21) and scroll; the
        // CTA stays pinned at the foot like every other step's.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _leaving(
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.mlg,
                          6,
                          AppSpacing.mlg,
                          0,
                        ),
                        child: Focus(
                          focusNode: widget.focusNode,
                          child: Semantics(
                            header: true,
                            child: Text(
                              ReadyStepWidget.heading,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                      length: _leaveFast,
                      sink: false,
                    ),
                    const SizedBox(height: _heroGap),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.mlg,
                      ),
                      child: Opacity(
                        opacity: drawnByLayer ? 0 : 1,
                        child: KeyedSubtree(
                          key: _heroKey,
                          child: ReadyHero(
                            key: const Key('readyHero'),
                            facts: facts,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.smd),
                    _leaving(name, length: _leaveFast),
                    _leaving(rows, from: _leaveRowsDelay, length: _leaveRows),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.mlg,
                AppSpacing.smd,
                AppSpacing.mlg,
                AppSpacing.lg,
              ),
              child: Opacity(
                opacity: drawnByLayer ? 0 : 1,
                child: KeyedSubtree(
                  key: _ctaKey,
                  child: OnboardingContinueButton(
                    buttonKey: const Key('createBudgetButton'),
                    label: context.l10n.onboardingCreateBudget,
                    icon: Icons.add_rounded,
                    isLoading: busy,
                    blocked: !state.isAllValid,
                    blockedReason: reason,
                    onBlockedTap: _showReason,
                    onPressed: () => _create(state),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ── Facts in words ──────────────────────────────────────────────────────────

/// What Ready and the hand-off say about the draft, in the spec's words
/// (§2.4), from [OnboardingState.safeToSpendPreview] only.
class ReadyFacts {
  final OnboardingState state;

  /// "Today", date only.
  final DateTime today;

  /// The engine's first day; null while the dates are invalid.
  final SafeToSpendEntity? entity;

  /// The start, when it is still to come.
  final DateTime? startsOn;

  const ReadyFacts._(this.state, this.today, this.entity, this.startsOn);

  factory ReadyFacts.of(OnboardingState state, DateTime now) {
    final today = now.dateOnly;
    final start = state.startDate.dateOnly;
    return ReadyFacts._(
      state,
      today,
      state.safeToSpendPreview(today),
      start.isAfter(today) ? start : null,
    );
  }

  static AppLocalizations get _t => L10n.current;

  static String get noAmount => _t.onboardingNoAmount;
  static String get noAmountLine => _t.onboardingReadyNoAmountLine;
  static String get amountReason => _t.onboardingReadyAmountReason;
  static String get daysReason => _t.onboardingReadyDaysReason;

  String get currency => state.selectedCurrency.code;

  /// There is a daily figure to draw.
  bool get hasFigure => entity != null && state.isBudgetValid;

  bool get notStarted => startsOn != null;

  /// "₹967.74", floored, as Home's figure shows it.
  String get figure =>
      LineCopy.safeFull(entity?.dailySafeToSpend ?? 0, currency);

  String get _figureSpoken => CurrencyFormatter.forSpeech(figure);

  /// "Mon 4 Jan 2027" by the app's year rule, never split across lines.
  String date(DateTime d) => _nb(AppDates.weekday(d, now: today));

  static String _nb(String s) => s.replaceAll(' ', ' ');

  /// "From Mon 7 Dec, fixed each day until midnight" (not started).
  String get fixedLineNotStarted =>
      _t.onboardingReadyFixedNotStarted(date(startsOn!));

  /// "a day from Mon 7 Dec", the bracket's words (not started).
  String get bracketNotStarted => _t.onboardingADayFrom(date(startsOn!));

  /// The hero's one label.
  String get heroLabel {
    if (!hasFigure) return noAmount;
    if (notStarted) {
      return _t.onboardingFigureADayFrom(
        _figureSpoken,
        AppDates.longWeekday(startsOn!),
      );
    }
    return _t.onboardingReadyHeroToday(_figureSpoken);
  }

  String get amountWords {
    final total = state.budgetAmount;
    if (!state.isBudgetValid || total == null) return noAmount;
    final all = AppMoney.format(total, currency: currency);
    if (!state.amountByDay) return _t.onboardingFigureInTotal(all);
    final day = AppMoney.format(state.parsedBudget!, currency: currency);
    return _t.onboardingReadyAmountByDay(day, all);
  }

  /// "31 days, Sat 5 Dec to Mon 4 Jan 2027"; a start that has passed says
  /// the days left ("27 of 31 days left, …").
  String get daysWords {
    final days = state.periodDays;
    final left = entity?.remainingDays ?? days;
    final count = !notStarted && left != days
        ? _t.onboardingReadyDaysLeft(left, days)
        : _t.onboardingDays(days);
    return _t.onboardingReadyDaysWords(
      count,
      date(state.startDate),
      date(state.endDate),
    );
  }

  String get currencyWords => _t.onboardingReadyCurrencyWords(
    state.selectedCurrency.name,
    state.selectedCurrency.code,
  );

  /// Why Create is blocked, or null.
  String? get reason {
    if (!state.isBudgetValid) return amountReason;
    if (!state.isDateRangeValid) return daysReason;
    return null;
  }

  /// Said once Home has landed.
  String get announcement {
    final name = state.budgetName;
    if (notStarted) {
      return _t.onboardingReadyCreatedNotStarted(
        name,
        _figureSpoken,
        AppDates.longWeekday(startsOn!),
      );
    }
    return _t.onboardingReadyCreated(name, _figureSpoken);
  }
}

// ── The hero ────────────────────────────────────────────────────────────────

/// Today's figure for the draft, laid out as Home's Today block
/// ([TodayBlock]) lays it out at the same width: the figure and its word,
/// the "fixed until midnight" line, then the map, the bracket and its words.
///
/// Home's block can't be reused as is: it always draws its status (Ready
/// shows none) and always says "today" (a start still to come says "a
/// day"). So this draws Home's own map ([AnimatedLineRow] from
/// [TodayBlock.lineAt]) under a figure set exactly as Home's, and the
/// hand-off passes Home's status as [status]. A start still to come uses
/// [DayBarPreview], Home's bar with its own words; no amount draws a dash
/// over an empty hairline.
///
/// One image for screen readers, labelled [ReadyFacts.heroLabel].
class ReadyHero extends StatelessWidget {
  final ReadyFacts facts;

  /// Home's status at the figure's end (the hand-off); null draws none.
  final Widget? status;

  const ReadyHero({super.key, required this.facts, this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final small = LineType.meta.copyWith(color: muted);
    final f = facts;
    final e = f.entity;
    return Semantics(
      container: true,
      image: true,
      label: f.heroLabel,
      excludeSemantics: true,
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final String word;
            final String line;
            final Widget map;
            if (!f.hasFigure || e == null) {
              word = '';
              line = ReadyFacts.noAmountLine;
              map = _EmptyMap(color: context.line.hair);
            } else if (f.notStarted) {
              word = L10n.current.onboardingADay;
              line = f.fixedLineNotStarted;
              map = DayBarPreview(
                words: DayBarWords(
                  figure: f.figure,
                  words: f.bracketNotStarted,
                ),
              );
            } else {
              final (g, copy) = TodayBlock.lineAt(
                e,
                const [],
                constraints.maxWidth,
              );
              word = copy.today;
              line = copy.fixedLine;
              map = AnimatedLineRow(geometry: g, copy: copy);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    _HomeFigure(
                      figure: f.hasFigure ? f.figure : '–',
                      word: word,
                      empty: !f.hasFigure,
                    ),
                    ?status,
                  ],
                ),
                Text(line, style: small),
                const SizedBox(height: 6),
                map,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// No amount yet: an empty 2 dp `hair` line where the platform would be,
/// in the room Home's map takes (its bracket and words left out).
class _EmptyMap extends StatelessWidget {
  final Color color;

  const _EmptyMap({required this.color});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: DayBarPreview(
            words: DayBarWords(figure: '0', words: ''),
          ),
        ),
        // Centred on the platform: 4 dp of room, then the 38 dp drawing.
        PositionedDirectional(
          top: 4 + 19 - 1,
          start: 0,
          end: 0,
          height: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ],
    );
  }
}

/// Home's figure and its word, set as [TodayBlock] sets them at rest: the
/// figure 48 sp (growing with text up to 76), the currency sign at half
/// size raised to the digits' top, the decimals at 0.42 in muted; the word
/// beside it on the baseline. [empty] mutes the whole figure (the dash).
class _HomeFigure extends StatelessWidget {
  final String figure;
  final String word;
  final bool empty;

  const _HomeFigure({
    required this.figure,
    required this.word,
    this.empty = false,
  });

  /// Splits "₹1,868.18" into ("₹", "1,868", ".18", "").
  static (String, String, String, String) _parts(String figure) {
    final first = figure.indexOf(RegExp(r'\d'));
    final last = figure.lastIndexOf(RegExp(r'\d'));
    if (first < 0) return ('', figure, '', '');
    final prefix = figure.substring(0, first).trim();
    final number = figure.substring(first, last + 1);
    final suffix = figure.substring(last + 1).trim();
    final dot = number.lastIndexOf('.');
    return dot < 0
        ? (prefix, number, '', suffix)
        : (prefix, number.substring(0, dot), number.substring(dot), suffix);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = empty ? muted : theme.colorScheme.onSurface;
    final size = math.min(MediaQuery.textScalerOf(context).scale(48), 76.0);
    final base = AppTypography.figureAt(type.figure, size: size).copyWith(
      color: ink,
      letterSpacing:
          size * (theme.brightness == Brightness.dark ? -0.02 : -0.03),
    );
    final cur = AppTypography.figureAt(
      type.figure,
      size: size * 0.5,
      weight: FontWeight.w700,
    ).copyWith(color: ink, letterSpacing: 0);
    final paise = AppTypography.figureAt(
      type.figure,
      size: size * 0.42,
      weight: FontWeight.w700,
    ).copyWith(color: muted, letterSpacing: -0.01 * size * 0.42);
    final (prefix, whole, fraction, suffix) = _parts(figure);
    final drawn = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            if (prefix.isNotEmpty)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Transform.translate(
                  offset: Offset(0, -size * 0.27),
                  child: Padding(
                    padding: EdgeInsets.only(right: size * 0.03),
                    child: Text(
                      prefix,
                      style: cur,
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
              ),
            TextSpan(text: whole, style: base),
            if (fraction.isNotEmpty) TextSpan(text: fraction, style: paise),
            if (suffix.isNotEmpty) TextSpan(text: ' $suffix', style: paise),
          ],
        ),
        softWrap: false,
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        // The sign stays before the digits in every language.
        textDirection: TextDirection.ltr,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: drawn),
        if (word.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(word, style: LineType.word.copyWith(color: muted)),
        ],
      ],
    );
  }
}

// ── Rows ────────────────────────────────────────────────────────────────────

/// The row's term: 13 sp 600 `muted`.
TextStyle _termStyle(BuildContext context) => LineType.meta.copyWith(
  fontWeight: FontWeight.w600,
  height: 1.3,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

/// The row's value: 17 sp 700 `fg`.
TextStyle _valueStyle(BuildContext context) => LineType.word.copyWith(
  fontWeight: FontWeight.w700,
  height: 1.3,
  color: Theme.of(context).colorScheme.onSurface,
);

/// A row's frame: at least 64 dp, padding 10 20, a hairline above inset
/// 20 dp, and the 3 dp focus ring inside its edge.
class _RowFrame extends StatelessWidget {
  final Widget child;
  final bool focused;
  final Color? fill;

  const _RowFrame({required this.child, this.focused = false, this.fill});

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    return AnimatedContainer(
      duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
      color: fill ?? Colors.transparent,
      foregroundDecoration: focused
          ? BoxDecoration(
              border: Border.all(color: line.focus, width: 3),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSmd),
            )
          : null,
      child: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            start: AppSpacing.mlg,
            end: AppSpacing.mlg,
            height: 1,
            child: ColoredBox(color: line.hair),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.mlg,
                vertical: 10,
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// A whole-row button that goes back to change an answer: the term, the
/// value and a chevron; said as "Term: value. Change".
class _ReadyRow extends StatefulWidget {
  final String term;
  final String value;
  final VoidCallback onTap;

  /// Set when this row's screen was just left: the row is tinted, the
  /// tint fading out. A new value plays it again.
  final int? tint;

  const _ReadyRow({
    super.key,
    required this.term,
    required this.value,
    required this.onTap,
    this.tint,
  });

  /// How long the tint takes to fade.
  static const Duration tintFade = Duration(milliseconds: 300);

  /// The tint holds while Ready moves back in (the page move's 80 ms
  /// delay and its 240 ms), so the fade is seen.
  static const Duration tintHold = Duration(milliseconds: 320);

  @override
  State<_ReadyRow> createState() => _ReadyRowState();
}

class _ReadyRowState extends State<_ReadyRow>
    with SingleTickerProviderStateMixin {
  bool _focused = false;

  /// The tint's strength: 1 when it starts, 0 when gone.
  late final AnimationController _tint = AnimationController(
    vsync: this,
    duration: _ReadyRow.tintHold + _ReadyRow.tintFade,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.tint != null && _tint.value == 0 && !_tint.isAnimating) {
      _playTint();
    }
  }

  @override
  void didUpdateWidget(_ReadyRow old) {
    super.didUpdateWidget(old);
    if (widget.tint != null && widget.tint != old.tint) _playTint();
  }

  /// Tinted at once, then fading out once Ready has settled; with
  /// reduced motion it stays.
  void _playTint() {
    _tint.value = 1;
    if (!AppMotion.isReduced(context)) {
      final hold =
          _ReadyRow.tintHold.inMicroseconds /
          (_ReadyRow.tintHold + _ReadyRow.tintFade).inMicroseconds;
      _tint.animateTo(0, curve: Interval(hold, 1, curve: AppMotion.lineOut));
    }
  }

  @override
  void dispose() {
    _tint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: CurrencyFormatter.forSpeech(
        context.l10n.onboardingReadyRowLabel(widget.term, widget.value),
      ),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (v) => setState(() => _focused = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          focusColor: Colors.transparent,
          hoverColor: line.raised,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: FadeTransition(
                    key: ValueKey('${widget.term} tint'),
                    opacity: _tint,
                    child: ColoredBox(color: line.raised),
                  ),
                ),
              ),
              _RowFrame(
                focused: _focused,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.term, style: _termStyle(context)),
                          const SizedBox(height: 2),
                          Text(widget.value, style: _valueStyle(context)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.smd),
                    Icon(Icons.chevron_right_rounded, color: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name: an editable field (17 sp 700, wraps, at most 40 characters)
/// with an edit icon. While editing: a 2 dp `fg` underline and a `raised`
/// row. A tap anywhere on the row edits; Enter or Escape commits. While
/// the field is empty, the hint under it says what it will be called.
class _NameRow extends StatelessWidget {
  final GlobalKey rowKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String suggestion;
  final bool showHint;
  final ValueChanged<String> onChanged;
  final VoidCallback onCommit;

  const _NameRow({
    required this.rowKey,
    required this.controller,
    required this.focusNode,
    required this.suggestion,
    required this.showHint,
    required this.onChanged,
    required this.onCommit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final muted = theme.colorScheme.onSurfaceVariant;
    final editing = focusNode.hasFocus;
    final value = _valueStyle(context);
    final field = CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onCommit},
      child: AnimatedContainer(
        duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
        padding: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: editing ? theme.colorScheme.onSurface : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: TextField(
          key: const Key('readyNameField'),
          controller: controller,
          focusNode: focusNode,
          style: value,
          maxLines: null,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          maxLength: OnboardingState.nameMaxLength,
          buildCounter:
              (_, {required currentLength, required isFocused, maxLength}) =>
                  null,
          inputFormatters: [FilteringTextInputFormatter.deny('\n')],
          autocorrect: false,
          decoration: InputDecoration(
            isCollapsed: true,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            hintText: suggestion,
            hintStyle: value.copyWith(color: muted),
          ),
          onChanged: onChanged,
          onSubmitted: (_) => onCommit(),
        ),
      ),
    );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            key: rowKey,
            behavior: HitTestBehavior.opaque,
            onTap: focusNode.requestFocus,
            child: _RowFrame(
              fill: editing ? line.raised : null,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.onboardingReadyName,
                          style: _termStyle(context),
                        ),
                        const SizedBox(height: 2),
                        field,
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.smd),
                  ExcludeSemantics(
                    child: Icon(Icons.edit_outlined, color: muted),
                  ),
                ],
              ),
            ),
          ),
          if (showHint)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.mlg,
                AppSpacing.xs,
                AppSpacing.mlg,
                AppSpacing.sm,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 34 * 13),
                child: Text(
                  context.l10n.onboardingReadyNameHint(suggestion),
                  key: const Key('readyNameHint'),
                  style: LineType.meta.copyWith(color: muted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
