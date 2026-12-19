import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_copy.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_amount_pad.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import 'amount_figure.dart';
import 'day_bar_preview.dart';
import 'onboarding_continue_button.dart';
import '../../../../l10n/l10n.dart';

/// The Amount screen's words that the app's shared `ValidationCopy` has no
/// copy for (the spec, `design-artifacts/onboarding/HANDOVER.md` §2.2).
/// Empty, zero and too many decimals use `ValidationCopy`, as every other
/// money form does.
abstract final class AmountCopy {
  static AppLocalizations get _t => L10n.current;

  static String get heading => _t.onboardingAmountHeading;
  static String get modeGroup => _t.onboardingAmountModeGroup;
  static String get inTotal => _t.onboardingAmountInTotal;
  static String get aDay => _t.onboardingAmountADay;
  static String get noAmount => _t.onboardingNoAmount;
  static String get hintTotal => _t.onboardingAmountHintTotal;
  static String get hintDay => _t.onboardingAmountHintDay;

  /// An amount is typed but can't be used yet.
  static String get hintFix => _t.onboardingAmountHintFix;
  static String get barEmpty => _t.onboardingAmountBarEmpty;

  /// "₹967 left today, drawn as Home will show it."
  static String barDrawn(String bar) => _t.onboardingAmountBarDrawn(bar);
  static String get chooseNext => _t.onboardingAmountChooseNext;
  static String get changeNext => _t.onboardingAmountChangeNext;

  /// The button while the step was opened from Ready.
  static String get done => _t.commonDone;

  /// The phone's region has none of the app's currencies: said in place
  /// of the quiet line until a currency is picked.
  static String fallbackCurrency(String symbol) =>
      _t.onboardingAmountFallbackCurrency(symbol);

  /// Refused keys (shown for [noteFor]).
  static String get onePoint => _t.onboardingAmountOnePoint;
  static String get twelveDigits => _t.onboardingAmountTwelveDigits;
  static String get digitsOnly => _t.onboardingAmountDigitsOnly;
  static String decimalsAtMost(int n) => _t.onboardingAmountDecimalsAtMost(n);

  /// Said once, after a delete leaves more than one character.
  static String get holdHint => _t.onboardingAmountHoldHint;

  /// "Currency: Indian Rupee. Change".
  static String currencyKey(String name) =>
      _t.onboardingAmountCurrencyKey(name);

  /// "That’s less than ₹0.01 a day. Enter a larger amount."
  static String tooSmall(String minorUnit) =>
      _t.onboardingAmountTooSmall(minorUnit);
}

/// Amount, step 1 ("1 of 3"; the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.2): the heading, "In total"
/// or "A day", the currency key and the typed figure, Home's day bar saying
/// what the amount leaves today, and the dock (Continue and the number pad,
/// pinned). There is no system keyboard; a hardware keyboard types digits,
/// "." or ",", Backspace, and Enter for Continue.
///
/// **Contract with `OnboardingScreen`** (fixed):
/// * Reads and writes the draft through the [OnboardingBloc]: amount
///   (`OnboardingBudgetInputChangedEvent`), mode
///   (`OnboardingAmountModeChangedEvent`), currency
///   (`OnboardingCurrencySelectedEvent`). Figures only from
///   `state.safeToSpendPreview(today)`.
/// * [onContinue] runs only when the amount is valid; a blocked tap shows
///   the reason under the bar and nudges it.
/// * [focusNode] sits on the screen's own key-handling `Focus`; the parent
///   focuses it once the page move settles.
/// * [detour]: opened from a Ready row. The button reads "Done" and the
///   quiet line doesn't say the days come next (they are chosen).
/// * The parent draws the chrome above and the page move; this screen pads
///   its own content and pins its dock.
class AmountStepWidget extends StatefulWidget {
  final VoidCallback onContinue;

  /// Opened from Ready: Done goes back there.
  final bool detour;

  /// Attach to the screen's key-handling `Focus`.
  final FocusNode? focusNode;

  const AmountStepWidget({
    super.key,
    required this.onContinue,
    this.detour = false,
    this.focusNode,
  });

  /// "Now", for the preview's day; tests replace it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  static const Key figureKey = Key('amountFigure');
  static const Key modeTotalKey = Key('amountModeTotal');
  static const Key modeDayKey = Key('amountModeDay');
  static const Key currencyKey = Key('amountCurrencyKey');
  static const Key reasonKey = Key('amountReason');
  static const Key continueKey = Key('amountContinueButton');

  @override
  State<AmountStepWidget> createState() => _AmountStepWidgetState();
}

/// How long a refused key's note and the one-time hint stay.
const Duration _noteFor = Duration(milliseconds: 1800);
const Duration _hintFor = Duration(milliseconds: 2600);

/// How long the sub line is flagged after a mode switch.
const Duration _flagFor = Duration(milliseconds: 1800);

/// The live region speaks once typing pauses this long.
const Duration _speakAfter = Duration(milliseconds: 900);

/// The most whole digits the figure takes: every pad's one limit, the
/// most below MoneyMath's largest amount.
const int _maxWholeDigits = 12;

/// The figure: 52 sp, never above 72 dp; the sign 24 sp, never above 34.
const double _figureSize = 52;
const double _figureMax = 72;
const double _signSize = 24;
const double _signMax = 34;

/// Why the screen can't go on, if it can't.
typedef _Check = ({bool ok, String? error, bool loud});

class _AmountStepWidgetState extends State<AmountStepWidget>
    with TickerProviderStateMixin {
  late String _text;
  bool _tried = false;
  bool _hinted = false;
  String? _note;
  Timer? _noteTimer;
  bool _flagged = false;
  Timer? _flagTimer;

  /// Bumped on a mode switch with an amount, so the sub line fades in.
  int _modeSwitches = 0;

  String _spoken = '';
  String _pendingSpoken = '';
  Timer? _speakTimer;

  /// False until the first frame: nothing animates in on arrival.
  bool _settled = false;

  bool _scrolled = false;
  bool _over = false;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _subKey = GlobalKey();
  final GlobalKey _barKey = GlobalKey();

  late final AnimationController _figureNudge = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );
  late final AnimationController _saysNudge = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );
  late final AnimationController _signIn = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
    value: 1,
  );

  OnboardingBloc get _bloc => context.read<OnboardingBloc>();

  @override
  void initState() {
    super.initState();
    _text = context.read<OnboardingBloc>().state.monthlyBudgetInput;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _settled = true);
    });
  }

  @override
  void dispose() {
    _noteTimer?.cancel();
    _flagTimer?.cancel();
    _speakTimer?.cancel();
    _scroll.dispose();
    _figureNudge.dispose();
    _saysNudge.dispose();
    _signIn.dispose();
    super.dispose();
  }

  bool get _reduced => AppMotion.isReduced(context);

  // ---------------------------------------------------------------- input

  /// Why [next] can't be typed in [code], or null.
  static String? _refusal(String next, String code) {
    final dot = next.indexOf('.');
    final whole = dot < 0 ? next : next.substring(0, dot);
    if (whole.length > _maxWholeDigits) return AmountCopy.twelveDigits;
    final allowed = MoneyInput.padDecimals(code);
    if (dot >= 0 && next.length - dot - 1 > allowed) {
      return AmountCopy.decimalsAtMost(allowed);
    }
    return null;
  }

  void _press(String key) {
    final current = _text;
    final code = _bloc.state.selectedCurrency.code;
    if (key == 'del') {
      if (current.isEmpty) return;
      final next = current.substring(0, current.length - 1);
      _setText(next == '0' ? '' : next);
      if (next.length > 1 && !_hinted) {
        _hinted = true;
        _flash(AmountCopy.holdHint, hint: true);
      }
      return;
    }
    final String next;
    if (key == '.') {
      if (MoneyInput.padDecimals(code) == 0) {
        return _flash(AmountCopy.digitsOnly);
      }
      if (current.contains('.')) return _flash(AmountCopy.onePoint);
      next = '${current.isEmpty ? '0' : current}.';
    } else {
      // A leading zero followed by a digit drops the zero.
      next = current.isEmpty && key == '0'
          ? '0'
          : '$current$key'.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    }
    final refused = _refusal(next, code);
    if (refused != null) return _flash(refused);
    _setText(next);
  }

  void _setText(String raw) {
    if (raw == _text) return;
    _noteTimer?.cancel();
    setState(() {
      _text = raw;
      _note = null;
    });
    _bloc.add(OnboardingBudgetInputChangedEvent(raw));
    // At large text the content scrolls above the pinned pad: keep the
    // figure's words in view while typing.
    _reveal(_barKey);
  }

  void _clear() {
    _hinted = true;
    _setText('');
  }

  /// A refused key's note (1.8 s, and the figure nudges) or the one-time
  /// hint (2.6 s), in the sub line.
  void _flash(String message, {bool hint = false}) {
    _noteTimer?.cancel();
    setState(() => _note = message);
    _noteTimer = Timer(hint ? _hintFor : _noteFor, () {
      if (mounted) setState(() => _note = null);
    });
    if (!hint && !_reduced) _figureNudge.forward(from: 0);
    // Polite, as every pad's reason: said once, as the key is refused.
    if (!hint) {
      SemanticsService.announce(
        message,
        Directionality.maybeOf(context) ?? TextDirection.ltr,
      );
    }
    _reveal(_subKey);
  }

  /// Scrolls the least so [key]'s box shows above the dock (large text).
  void _reveal(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (!mounted || target == null || !_scroll.hasClients) return;
      if (_scroll.position.maxScrollExtent <= 0) return;
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: _reduced ? Duration.zero : AppMotion.standard,
        curve: AppMotion.lineOut,
      );
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final digit = _digitKeys[key];
    final char = event.character;
    if (digit != null) {
      _press('$digit');
    } else if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      _press(char);
    } else if (char == '.' ||
        char == ',' ||
        key == LogicalKeyboardKey.numpadDecimal ||
        key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.comma) {
      _press('.');
    } else if (key == LogicalKeyboardKey.backspace) {
      _press('del');
    } else if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) &&
        event is KeyDownEvent &&
        node.hasPrimaryFocus) {
      _continue();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  static final Map<LogicalKeyboardKey, int> _digitKeys = {
    LogicalKeyboardKey.digit0: 0,
    LogicalKeyboardKey.digit1: 1,
    LogicalKeyboardKey.digit2: 2,
    LogicalKeyboardKey.digit3: 3,
    LogicalKeyboardKey.digit4: 4,
    LogicalKeyboardKey.digit5: 5,
    LogicalKeyboardKey.digit6: 6,
    LogicalKeyboardKey.digit7: 7,
    LogicalKeyboardKey.digit8: 8,
    LogicalKeyboardKey.digit9: 9,
    LogicalKeyboardKey.numpad0: 0,
    LogicalKeyboardKey.numpad1: 1,
    LogicalKeyboardKey.numpad2: 2,
    LogicalKeyboardKey.numpad3: 3,
    LogicalKeyboardKey.numpad4: 4,
    LogicalKeyboardKey.numpad5: 5,
    LogicalKeyboardKey.numpad6: 6,
    LogicalKeyboardKey.numpad7: 7,
    LogicalKeyboardKey.numpad8: 8,
    LogicalKeyboardKey.numpad9: 9,
  };

  // ---------------------------------------------------------------- actions

  void _continue() {
    final state = _bloc.state;
    final check = _check(
      state,
      state.safeToSpendPreview(AmountStepWidget.clock()),
    );
    if (check.ok) {
      widget.onContinue();
      return;
    }
    setState(() => _tried = true);
    if (!_reduced) _saysNudge.forward(from: 0);
    // At large text the reason would sit below the fold: bring it up
    // beside the pad.
    _reveal(_subKey);
  }

  void _setMode(bool byDay) {
    if (byDay == _bloc.state.amountByDay) return;
    AppHaptics.selection();
    _bloc.add(OnboardingAmountModeChangedEvent(byDay));
    if (_text.isEmpty) return;
    // The same digits now mean something else: flag the line that changed.
    _flagTimer?.cancel();
    setState(() {
      _flagged = true;
      _modeSwitches++;
    });
    _flagTimer = Timer(_flagFor, () {
      if (mounted) setState(() => _flagged = false);
    });
  }

  Future<void> _pickCurrency() async {
    final current = _bloc.state.selectedCurrency.code;
    final picked = await CurrencySelector.show(
      context,
      title: context.l10n.onboardingCurrency,
      selectedCode: current,
    );
    if (!mounted || picked == null || picked.code == current) return;
    _bloc.add(
      OnboardingCurrencySelectedEvent(code: picked.code, symbol: picked.symbol),
    );
    if (!_reduced) _signIn.forward(from: 0);
    // The decimals may no longer fit the new currency: that error shows at
    // once, so bring it into view at large text.
    _reveal(_subKey);
  }

  // ---------------------------------------------------------------- words

  static String _nb(String text) => text.replaceAll(' ', '\u00A0');

  /// Can the screen continue, and if not, why. Dates are the next screen's
  /// job, so they never block here.
  _Check _check(OnboardingState state, SafeToSpendEntity? preview) {
    final text = state.monthlyBudgetInput;
    final code = state.selectedCurrency.code;
    if (text.isEmpty) {
      return (ok: false, error: ValidationCopy.amountEmpty, loud: false);
    }
    final decimals = MoneyInput.decimalsError(text, code);
    if (decimals != null) return (ok: false, error: decimals, loud: true);
    if (!state.isBudgetValid) {
      return (
        ok: false,
        error: state.budgetValidationError ?? ValidationCopy.amountNotPositive,
        loud: false,
      );
    }
    if (preview == null || preview.status == SafeToSpendStatus.periodEnded) {
      return (ok: true, error: null, loud: false);
    }
    final shown = CurrencyFormatter.floorForDisplay(
      preview.dailySafeToSpend,
      code: code,
    ).amount;
    if (shown <= 0) {
      final digits = CurrencyFormatter.decimalDigitsFor(code);
      final minor = AppMoney.format(1 / math.pow(10, digits), currency: code);
      return (ok: false, error: AmountCopy.tooSmall(minor), loud: true);
    }
    return (ok: true, error: null, loud: false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OnboardingBloc, OnboardingState>(
      builder: (context, state) => _build(context, state),
    );
  }

  Widget _build(BuildContext context, OnboardingState state) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final scaler = MediaQuery.textScalerOf(context);
    final large = scaler.scale(1) >= AppAmountPad.largeTextScale;
    final reduced = _reduced;
    final today = AmountStepWidget.clock();
    final now = today;
    final code = state.selectedCurrency.code;
    final byDay = state.amountByDay;

    final preview = state.safeToSpendPreview(today);
    final check = _check(state, preview);
    final showError = !check.ok && (check.loud || _tried);
    final full =
        check.ok &&
        preview != null &&
        preview.status != SafeToSpendStatus.periodEnded &&
        state.isBudgetValid;

    // Dates in words, never split.
    final start = state.startDate;
    final end = state.endDate;
    final startIsToday = DateUtils.isSameDay(start, today);
    final t = context.l10n;
    final endWords = _nb(AppDates.day(end, now: now));
    final range = startIsToday
        ? t.onboardingRangeFromToday(endWords)
        : t.onboardingRange(_nb(AppDates.day(start, now: now)), endWords);
    final pastStart = DateUtils.dateOnly(
      start,
    ).isBefore(DateUtils.dateOnly(today));
    final notStarted = preview?.status == SafeToSpendStatus.notStarted;

    // Home's words under the bar.
    String? daily;
    var barWords = '';
    var barSpoken = '';
    if (full) {
      daily = AppMoney.format(
        preview.dailySafeToSpend,
        currency: code,
        floored: true,
      );
      barWords = notStarted
          ? t.onboardingADayFrom(_nb(AppDates.weekday(start, now: now)))
          : t.onboardingLeftToday;
      barSpoken = notStarted
          ? t.onboardingFigureADayFrom(
              daily,
              AppDates.spokenDay(start, now: now),
            )
          : t.onboardingFigureLeftToday(daily);
    }
    final hint = _text.isNotEmpty && showError
        ? AmountCopy.hintFix
        : byDay
        ? AmountCopy.hintDay
        : AmountCopy.hintTotal;

    // The quiet line under it. On a detour from Ready the days are
    // already chosen.
    final choose = widget.detour ? '' : ' ${AmountCopy.chooseNext}';
    final change = widget.detour ? '' : ' ${AmountCopy.changeNext}';
    String sub;
    if (full) {
      final total = AppMoney.format(state.budgetAmount!, currency: code);
      final days = preview.totalDays;
      final left = preview.remainingDays;
      final leftWords = t.onboardingDays(left);
      if (byDay && pastStart) {
        final typed = AppMoney.format(state.parsedBudget!, currency: code);
        sub = t.onboardingAmountSubByDayPast(
          typed,
          _nb(AppDates.day(start, now: now)),
          total,
          leftWords,
        );
      } else if (pastStart) {
        sub = '${t.onboardingAmountSubPast(total, leftWords, endWords)}$change';
      } else {
        final inSentence = startIsToday
            ? t.onboardingRangeFromTodayInSentence(endWords)
            : range;
        final daysWords = t.onboardingDays(days);
        sub =
            '${byDay ? t.onboardingAmountSubTotalByDay(total, daysWords, inSentence) : t.onboardingAmountSubTotal(total, daysWords, inSentence)}'
            '$choose';
      }
    } else {
      sub = '${t.onboardingSentence(range)}$choose';
    }
    if (state.currencyIsFallback) {
      sub = AmountCopy.fallbackCurrency(state.selectedCurrency.symbol);
    }
    final note = showError ? null : _note;

    final figureLabel = _text.isEmpty
        ? AmountCopy.noAmount
        : byDay
        ? t.onboardingFigureADay(
            AppMoney.spoken(double.tryParse(_text) ?? 0, currency: code),
          )
        : t.onboardingFigureInTotal(
            AppMoney.spoken(double.tryParse(_text) ?? 0, currency: code),
          );

    // The live region, debounced so it speaks once typing pauses.
    final spoken = showError
        ? check.error!
        : full
        ? CurrencyFormatter.forSpeech(
            t.onboardingSpokenParts(figureLabel, barSpoken, sub),
          )
        : '';
    _schedule(spoken);

    final wordsKind = showError ? 'error' : (full ? 'full' : 'hint');
    final subKind = showError ? 'error' : 'plain';

    // ---- type
    final headingStyle = theme.textTheme.headlineSmall!.copyWith(
      fontSize: 26,
      height: 1.15,
      letterSpacing: -0.02 * 26,
      color: ink,
    );
    final modeStyle = theme.textTheme.bodyLarge!.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    final figureSize = math.min(scaler.scale(_figureSize), _figureMax);
    final tracking = theme.brightness == Brightness.dark ? -0.02 : -0.03;
    final figureStyle = AppTypography.figureAt(
      context.appTypography.addAmount,
      size: figureSize,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: tracking * figureSize, height: 1.12);
    final decimalSize = figureSize * 0.6;
    final decimalStyle = AppTypography.figureAt(
      figureStyle,
      size: decimalSize,
      weight: FontWeight.w700,
    ).copyWith(color: muted, letterSpacing: tracking * decimalSize);
    final subStyle = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      height: 1.4,
      color: muted,
      fontWeight: FontWeight.w400,
    );

    // ---- pieces
    final words = ConstrainedBox(
      constraints: BoxConstraints(minHeight: scaler.scale(30)),
      child: _Arrive(
        key: ValueKey(wordsKind),
        play: _settled && !reduced,
        child: full
            ? ExcludeSemantics(
                child: DayBarWords(figure: daily, words: barWords),
              )
            : Text(
                hint,
                style: theme.textTheme.bodyLarge!.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: muted,
                ),
              ),
      ),
    );

    final subLine = ConstrainedBox(
      key: AmountStepWidget.reasonKey,
      constraints: BoxConstraints(maxWidth: scaler.scale(13) * 34),
      child: showError
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: scaler.scale(13) * 0.15),
                  child: Icon(
                    Icons.close_rounded,
                    size: AppSizes.iconSm,
                    color: line.over,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    check.error!,
                    style: subStyle.copyWith(
                      color: line.over,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          : AnimatedDefaultTextStyle(
              duration: reduced ? Duration.zero : AppMotion.crossFade,
              curve: Curves.linear,
              style: note != null
                  ? subStyle.copyWith(color: ink, fontWeight: FontWeight.w600)
                  : _flagged
                  ? subStyle.copyWith(color: ink, fontWeight: FontWeight.w700)
                  : subStyle,
              child: Text(
                note ?? sub,
                semanticsLabel: CurrencyFormatter.speechLabel(note ?? sub),
              ),
            ),
    );

    final says = _Nudge(
      animation: _saysNudge,
      offsets: const [0, -4, 3, -2, 0],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DayBarPreview(
            key: _barKey,
            full: full,
            rail: true,
            semanticsLabel: full
                ? AmountCopy.barDrawn(barSpoken)
                : AmountCopy.barEmpty,
            words: words,
          ),
          const SizedBox(height: AppSpacing.sm),
          KeyedSubtree(
            key: _subKey,
            child: _Arrive(
              key: ValueKey('$subKind$_modeSwitches'),
              play: _settled && !reduced,
              from: subKind == 'plain' && _modeSwitches > 0 && _flagged
                  ? 0.35
                  : 0,
              child: subLine,
            ),
          ),
        ],
      ),
    );

    final figureRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: _CurrencyKey(
            key: AmountStepWidget.currencyKey,
            symbol: state.selectedCurrency.symbol,
            name: state.selectedCurrency.name,
            height: figureSize * 1.08,
            signSize: math.min(scaler.scale(_signSize), _signMax),
            signIn: _signIn,
            onTap: _pickCurrency,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _Nudge(
            animation: _figureNudge,
            offsets: const [0, -5, 4, -2, 0],
            child: AmountFigure(
              key: AmountStepWidget.figureKey,
              text: _text,
              style: figureStyle,
              decimalStyle: decimalStyle,
              placeholderStyle: figureStyle.copyWith(color: line.track),
              height: figureSize * 1.12,
              semanticsLabel: figureLabel,
            ),
          ),
        ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 10, bottom: large ? 0 : 6),
          child: Semantics(
            header: true,
            child: Text(AmountCopy.heading, style: headingStyle),
          ),
        ),
        _ModeSwitch(
          byDay: byDay,
          style: modeStyle,
          ink: ink,
          muted: muted,
          hair: line.hair,
          onChanged: _setMode,
        ),
        SizedBox(height: large ? 8 : 18),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 10),
          child: figureRow,
        ),
        SizedBox(height: large ? 10 : 18),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 10),
          child: says,
        ),
      ],
    );

    final edge = reduced ? Duration.zero : AppMotion.micro;
    final scrollArea = NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) {
        _edges(n.metrics);
        return false;
      },
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) {
          _edges(n.metrics);
          return false;
        },
        child: AnimatedContainer(
          duration: edge,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: _scrolled ? line.hair : line.hair.withValues(alpha: 0),
              ),
            ),
          ),
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsetsDirectional.fromSTEB(
              10,
              AppSpacing.xs,
              AppSpacing.mlg,
              large ? AppSpacing.sm : AppSpacing.smd,
            ),
            child: content,
          ),
        ),
      ),
    );

    final dock = AnimatedContainer(
      duration: edge,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: _over ? line.hair : line.hair.withValues(alpha: 0),
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        large ? AppSpacing.sm : AppSpacing.smd,
        AppSpacing.md,
        large ? 22 : 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnboardingContinueButton(
            buttonKey: AmountStepWidget.continueKey,
            label: widget.detour ? AmountCopy.done : null,
            blocked: !check.ok,
            blockedReason: check.error,
            onPressed: _continue,
            onBlockedTap: _continue,
          ),
          SizedBox(height: large ? AppSpacing.sm : AppSpacing.smd),
          AppAmountPad(
            filled: true,
            showDecimal: MoneyInput.padDecimals(code) > 0,
            onKey: (key) => switch (key) {
              DigitKey(:final digit) => _press('$digit'),
              DecimalKey() => _press('.'),
              BackspaceKey() => _press('del'),
            },
            onClear: _clear,
          ),
        ],
      ),
    );

    return Focus(
      focusNode: widget.focusNode,
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: scrollArea),
              dock,
            ],
          ),
          // One polite live region, spoken once typing pauses.
          PositionedDirectional(
            start: 0,
            top: 0,
            width: 1,
            height: 1,
            child: Semantics(
              container: true,
              liveRegion: true,
              label: _spoken,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }

  void _schedule(String spoken) {
    if (spoken == _pendingSpoken) return;
    _pendingSpoken = spoken;
    _speakTimer?.cancel();
    _speakTimer = Timer(_speakAfter, () {
      if (mounted && _spoken != _pendingSpoken) {
        setState(() => _spoken = _pendingSpoken);
      }
    });
  }

  void _edges(ScrollMetrics m) {
    final scrolled = m.pixels > 0;
    final over = m.extentAfter > 1;
    if (scrolled != _scrolled || over != _over) {
      setState(() {
        _scrolled = scrolled;
        _over = over;
      });
    }
  }
}

/// "In total" / "A day": two quiet labels on a hairline, the chosen one
/// `fg` and underlined (3 dp, sliding 200 ms). The labels' text lines up
/// with the column: the group starts 10 dp outside it.
class _ModeSwitch extends StatelessWidget {
  final bool byDay;
  final TextStyle style;
  final Color ink;
  final Color muted;
  final Color hair;
  final ValueChanged<bool> onChanged;

  const _ModeSwitch({
    required this.byDay,
    required this.style,
    required this.ink,
    required this.muted,
    required this.hair,
    required this.onChanged,
  });

  static const double _pad = 10;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final reduced = AppMotion.isReduced(context);
    double widthOf(String label) {
      final tp = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = tp.width;
      tp.dispose();
      return w;
    }

    final total = widthOf(AmountCopy.inTotal);
    final day = widthOf(AmountCopy.aDay);
    final lineStart = byDay ? _pad + total + _pad + _gap + _pad : _pad;
    final lineWidth = byDay ? day : total;

    Widget option(Key key, String label, bool chosen, bool value) => Semantics(
      button: true,
      toggled: chosen,
      child: InkWell(
        key: key,
        onTap: () => onChanged(value),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _pad),
            child: Center(
              widthFactor: 1,
              child: AnimatedDefaultTextStyle(
                duration: reduced ? Duration.zero : AppMotion.crossFade,
                curve: Curves.linear,
                style: style.copyWith(color: chosen ? ink : muted),
                child: Text(label, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AmountCopy.modeGroup,
      child: Stack(
        children: [
          PositionedDirectional(
            start: _pad,
            end: 0,
            bottom: 6,
            height: 1,
            child: ColoredBox(color: hair),
          ),
          AnimatedPositionedDirectional(
            duration: reduced ? Duration.zero : AppMotion.standard,
            curve: AppMotion.lineOut,
            start: lineStart,
            width: lineWidth,
            bottom: 5,
            height: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              option(
                AmountStepWidget.modeTotalKey,
                AmountCopy.inTotal,
                !byDay,
                false,
              ),
              const SizedBox(width: _gap),
              option(AmountStepWidget.modeDayKey, AmountCopy.aDay, byDay, true),
            ],
          ),
        ],
      ),
    );
  }
}

/// The currency key: the sign over a `muted` chevron on `raised` (dark adds
/// a `hair` inset), radius 14, 48 dp wide. Pressed: `hair` fill and 0.94.
class _CurrencyKey extends StatefulWidget {
  final String symbol;
  final String name;
  final double height;
  final double signSize;
  final Animation<double> signIn;
  final VoidCallback onTap;

  const _CurrencyKey({
    super.key,
    required this.symbol,
    required this.name,
    required this.height,
    required this.signSize,
    required this.signIn,
    required this.onTap,
  });

  @override
  State<_CurrencyKey> createState() => _CurrencyKeyState();
}

class _CurrencyKeyState extends State<_CurrencyKey> {
  bool _pressed = false;

  void _press(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final reduced = AppMotion.isReduced(context);
    final dark = theme.brightness == Brightness.dark;
    final sign = AnimatedBuilder(
      animation: widget.signIn,
      builder: (context, child) {
        final t = AppMotion.lineOut.transform(widget.signIn.value);
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
        );
      },
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.symbol,
          textScaler: TextScaler.noScaling,
          maxLines: 1,
          style: theme.textTheme.titleLarge!.copyWith(
            fontSize: widget.signSize,
            fontWeight: FontWeight.w800,
            height: 1.05,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: AmountCopy.currencyKey(widget.name),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.94 : 1,
          duration: reduced ? Duration.zero : AppMotion.micro,
          curve: AppMotion.lineOut,
          child: AnimatedContainer(
            duration: reduced ? Duration.zero : AppMotion.micro,
            width: AppSizes.touchTarget,
            height: math.max(widget.height, AppSizes.touchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: _pressed ? line.hair : line.raised,
              borderRadius: BorderRadius.circular(LineShapes.key),
              border: dark ? Border.all(color: line.hair) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: sign),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: AppSizes.iconSm,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades its child in from [from] opacity and 4 dp below (200 ms,
/// [AppMotion.lineOut]) when it first builds with [play]; give it a new
/// key to play again.
class _Arrive extends StatefulWidget {
  final bool play;
  final double from;
  final Widget child;

  const _Arrive({
    super.key,
    required this.play,
    this.from = 0,
    required this.child,
  });

  @override
  State<_Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<_Arrive> with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: widget.play ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.play) _in.forward();
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _in,
    builder: (context, child) {
      final t = AppMotion.lineOut.transform(_in.value);
      if (t >= 1) return child!;
      return Opacity(
        opacity: widget.from + (1 - widget.from) * t,
        child: Transform.translate(
          offset: Offset(0, 4 * (1 - t)),
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}

/// Shakes its child sideways through [offsets] (evenly spaced keyframes,
/// dp) over [animation] on [AppMotion.lineInOut].
class _Nudge extends StatelessWidget {
  final Animation<double> animation;
  final List<double> offsets;
  final Widget child;

  const _Nudge({
    required this.animation,
    required this.offsets,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final v = animation.value;
      if (v <= 0 || v >= 1) return child!;
      final t = AppMotion.lineInOut.transform(v) * (offsets.length - 1);
      final i = t.floor().clamp(0, offsets.length - 2);
      final x = offsets[i] + (offsets[i + 1] - offsets[i]) * (t - i);
      return Transform.translate(offset: Offset(x, 0), child: child);
    },
    child: child,
  );
}
