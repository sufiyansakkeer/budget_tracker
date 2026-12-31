import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/exact_decimal.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_amount_pad.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/refused_key_note.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../../expenses/presentation/quick_add/amount_entry.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../../domain/entities/exchange_rate_failure.dart';
import '../../domain/entities/rate_lookup.dart';
import '../bloc/currency_converter_bloc.dart';
import '../../../../l10n/l10n.dart';
import 'converter_copy.dart';
import 'swap_motion.dart';

/// A conversion to record as an expense: the amount in the budget's
/// currency (rounded up) and its note, "$25 at ₹88.42".
typedef ConvertedExpense = ({double amount, String note, String currency});

/// "Convert a price" (spec, P-15): the one place the app converts, a
/// sheet that opens from Activity's Convert pill, Plan → Tools' row and a
/// long-press on the dock's +.
///
/// It answers and nothing more: the amount on its own pad with the From
/// pill at the end of its line (the last currency used), a 48 dp Swap that
/// makes the two pills trade lines ([SwapMotion]), "is about ₹442.10" with
/// the To pill, which starts at the budget's currency, and the rate's own
/// date. Its one filled button, "Use ₹442.10 in a new expense", closes it
/// and opens New expense with that amount; only the budget's currency is
/// ever stored, and the note keeps "$5 at ₹88.42". When To is another
/// currency the answer still shows, but one line says why it can't be an
/// expense, with "Show in rupees".
///
/// Every figure comes from the [CurrencyConverterBloc] above it (cache
/// first: an offline answer uses the saved rate and says its date and
/// age).
class ConvertSheet extends StatefulWidget {
  /// Reads the active budget's currency when the sheet opens; null
  /// without a budget.
  final Future<String?> Function() readBudgetCurrency;

  /// "Now", for the rate's "checked today 12:00 PM".
  final DateTime Function() clock;

  /// The filled button's words for the answer ("₹442.10"). Defaults to
  /// "Use ₹442.10 in a new expense".
  final String Function(String answer) useLabel;

  const ConvertSheet({
    super.key,
    required this.readBudgetCurrency,
    this.clock = DateTime.now,
    this.useLabel = newExpenseLabel,
  });

  /// "Use ₹442.10 in a new expense".
  static String newExpenseLabel(String answer) =>
      L10n.current.converterUseInExpense(answer);

  /// "Use ₹1,105.25", for a field the answer goes back into.
  static String fieldLabel(String answer) => L10n.current.converterUse(answer);

  static String get title => L10n.current.converterTitle;

  /// Opens the sheet. [bloc] is the converter already on screen (Plan's
  /// Tools tab); without one the sheet makes its own and closes it after.
  /// "Use … in a new expense" opens New expense from [context] once the
  /// sheet has gone.
  static Future<void> show(
    BuildContext context, {
    CurrencyConverterBloc? bloc,
    Future<String?> Function()? budgetCurrency,
    DateTime Function() clock = DateTime.now,
  }) async {
    final owned = bloc == null
        ? (getIt<CurrencyConverterBloc>()
            ..add(const CurrencyConverterStarted()))
        : null;
    final converter = bloc ?? owned!;
    final used = await AppBottomSheet.show<ConvertedExpense>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: converter,
        child: ConvertSheet(
          readBudgetCurrency: budgetCurrency ?? activeBudgetCurrency,
          clock: clock,
        ),
      ),
    );
    owned?.close();
    if (used == null || !context.mounted) return;
    await QuickAddSheet.show(
      context,
      initialAmount: used.amount,
      initialNote: used.note,
      currency: used.currency,
    );
  }

  /// Opens the sheet over a form for an amount pasted in another currency:
  /// [amount] in [from], answered in [into] (the field's currency). Its
  /// Use, "Use ₹1,105.25", closes it and completes with that amount for
  /// the field; nothing is saved and no expense opens. Null when closed.
  static Future<double?> fillField(
    BuildContext context, {
    required String from,
    required String amount,
    required String into,
    DateTime Function() clock = DateTime.now,
  }) async {
    final converter = getIt<CurrencyConverterBloc>()
      ..add(
        CurrencyConverterStarted(
          sourceCode: from,
          targetCode: into,
          amountText: amount,
        ),
      );
    final used = await AppBottomSheet.show<ConvertedExpense>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: converter,
        child: ConvertSheet(
          readBudgetCurrency: () async => into,
          clock: clock,
          useLabel: fieldLabel,
        ),
      ),
    );
    converter.close();
    return used?.amount;
  }

  /// The active budget's currency from the app's repository.
  static Future<String?> activeBudgetCurrency() async {
    final repository = getIt<BudgetRepository>();
    final id = await repository.getActiveBudgetId();
    if (id == null) return null;
    final budget = await repository.getBudgetById(id);
    return budget == null || budget.isArchived ? null : budget.currency;
  }

  /// What "Use … in a new expense" saves: `amount × rate` rounded up to
  /// the target's minor unit, so spending is never understated (₹265.281
  /// is saved as ₹265.29). The answer on screen keeps the receipt
  /// rounding.
  static ExactDecimal expenseAmount(
    ExactDecimal amount,
    ExactDecimal rate,
    String targetCode,
  ) => (amount * rate).ceilToScale(
    CurrencyFormatter.decimalDigitsFor(targetCode),
  );

  /// [amount] as typed, in [currency]: "$25", "$25.50".
  static String sourceText(ExactDecimal amount, CurrencyEntity currency) {
    final digits = CurrencyFormatter.decimalDigitsFor(currency.code);
    return CurrencyFormatter.formatDecimal(
      amount,
      symbol: currency.symbol,
      decimalDigits: amount.scale == 0
          ? 0
          : (amount.scale > digits ? amount.scale : digits),
    );
  }

  /// The rate as the sheet shows it: "₹88.42".
  static String rateText(RateLookup lookup, CurrencyEntity target) =>
      CurrencyFormatter.formatRate(
        lookup.rate.rate,
        symbol: target.symbol,
        code: target.code,
      );

  /// [value] in [currency] at its own decimals: "₹442.10".
  static String money(ExactDecimal value, CurrencyEntity currency) =>
      CurrencyFormatter.formatDecimal(
        value,
        symbol: currency.symbol,
        decimalDigits: CurrencyFormatter.decimalDigitsFor(currency.code),
      );

  /// A currency's name in running text: "US Dollar" → "US dollar".
  static String nameInText(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    return [
      for (var i = 0; i < words.length; i++)
        i > 0 && RegExp(r'^[A-Z][a-z]+$').hasMatch(words[i])
            ? words[i].toLowerCase()
            : words[i],
    ].join(' ');
  }

  @override
  State<ConvertSheet> createState() => _ConvertSheetState();
}

class _ConvertSheetState extends State<ConvertSheet>
    with SingleTickerProviderStateMixin {
  String? _budgetCurrency;
  bool _budgetRead = false;

  /// The To pill starts at the budget's currency once per opening.
  bool _targetSet = false;

  late AmountEntry _entry;

  /// Says why a pad key did nothing.
  final RefusedKeyController _refused = RefusedKeyController();

  late final SwapMotion _motion = SwapMotion(this);

  /// Whether the last thing changed was the pair, by a swap: its figures
  /// turn, and its codes come with their pills instead of fading.
  bool _swapped = false;

  /// The swaps seen so far.
  int _swapCount = 0;

  /// The last state whose rate belonged to its pair.
  CurrencyConverterState? _answered;

  /// The last state seen, so a swap knows what it began from.
  late CurrencyConverterState _seen;

  /// The answer of the pair a swap turned round, kept on show for
  /// [_holdFor] while the swap waits for its rate: a saved rate lands within
  /// it, so nothing blinks. After it, the sheet says it is getting the rate.
  /// Null when that pair had no answer, or once the time is up.
  CurrencyConverterState? _held;
  Timer? _hold;
  static const Duration _holdFor = AppMotion.micro;

  /// Whether the answer's figure has a line of its own.
  bool _ownLine = false;

  static bool _hasOwnRate(CurrencyConverterState state) =>
      state.rate?.rate.baseCurrency == state.source.code &&
      state.rate?.rate.quoteCurrency == state.target.code;

  void _onSwapped() {
    _swapped = true;
    _motion.swap(
      reduced: AppMotion.isReduced(context),
      direction: Directionality.of(context),
    );
    // Swapped again before its rate came: what is held is still on show.
    if (_hasOwnRate(_seen)) _held = _seen;
    _hold?.cancel();
    _hold = Timer(_holdFor, () {
      if (mounted) setState(() => _held = null);
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    _motion.dispose();
    _refused.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final state = context.read<CurrencyConverterBloc>().state;
    _entry = _entryFrom(state);
    _swapCount = state.swapCount;
    _seen = state;
    if (_hasOwnRate(state)) _answered = state;
    _readBudget();
  }

  Future<void> _readBudget() async {
    String? code;
    try {
      code = await widget.readBudgetCurrency();
    } catch (_) {
      code = null;
    }
    if (!mounted) return;
    setState(() {
      _budgetCurrency = code;
      _budgetRead = true;
    });
    _startAtBudget(context.read<CurrencyConverterBloc>().state);
  }

  /// Sets To to the budget's currency, once, after the saved pair is back.
  /// A saved From already in the budget's currency keeps the pair: there
  /// is nothing to bring back into it.
  void _startAtBudget(CurrencyConverterState state) {
    final code = _budgetCurrency;
    if (_targetSet || !_budgetRead || !state.isRestored) return;
    _targetSet = true;
    if (code == null ||
        state.target.code == code ||
        state.source.code == code) {
      return;
    }
    context.read<CurrencyConverterBloc>().add(
      CurrencyConverterTargetSelected(code),
    );
  }

  static AmountEntry _entryFrom(CurrencyConverterState state) {
    final value = double.tryParse(state.amountText.replaceAll(',', '.'));
    return value == null
        ? AmountEntry.empty(state.source.code)
        : AmountEntry.of(value, state.source.code);
  }

  void _onKey(AmountPadKey key) {
    if (_entry.refusal(key) case final why?) return _refused.refuse(why);
    setState(() {
      _swapped = false;
      _entry = switch (key) {
        DigitKey(:final digit) => _entry.digit(digit),
        DecimalKey() => _entry.decimal(),
        BackspaceKey() => _entry.backspace(),
      };
    });
    _sendAmount();
  }

  void _onClear() {
    setState(() {
      _swapped = false;
      _entry = _entry.clear();
    });
    _sendAmount();
  }

  void _sendAmount() => context.read<CurrencyConverterBloc>().add(
    CurrencyConverterAmountChanged(_entry.normalized),
  );

  Future<void> _pick(CurrencyConverterState state, {required bool from}) async {
    final bloc = context.read<CurrencyConverterBloc>();
    final currencies = state.currencies.isEmpty
        ? availableCurrencies
        : state.currencies;
    final currency = await CurrencySelector.show(
      context,
      title: from ? context.l10n.converterFrom : context.l10n.converterTo,
      subtitle: state.currencyListIsPartial
          ? context.l10n.converterListPartial
          : context.l10n.converterCurrencyCount(currencies.length),
      selectedCode: from ? state.source.code : state.target.code,
      currencies: currencies,
    );
    if (currency == null) return;
    bloc.add(
      from
          ? CurrencyConverterSourceSelected(currency.code)
          : CurrencyConverterTargetSelected(currency.code),
    );
  }

  void _swap() {
    AppHaptics.selection();
    context.read<CurrencyConverterBloc>().add(const CurrencyConverterSwapped());
  }

  /// The expense "Use …" hands to New expense; null when the answer can't
  /// be one (no answer yet, or not in the budget's currency).
  ConvertedExpense? _expense(CurrencyConverterState state) {
    final amount = state.amount;
    final lookup = state.rate;
    final result = state.result;
    final budget = _budgetCurrency;
    if (amount == null || lookup == null || result == null) return null;
    if (budget == null || state.target.code != budget) return null;
    final saved = ConvertSheet.expenseAmount(
      amount,
      lookup.rate.rate,
      state.target.code,
    );
    if (saved.compareTo(ExactDecimal.zero) <= 0) return null;
    return (
      amount: saved.toDouble(),
      note: context.l10n.converterExpenseNote(
        ConvertSheet.sourceText(amount, state.source),
        ConvertSheet.rateText(lookup, state.target),
      ),
      currency: state.target.code,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CurrencyConverterBloc, CurrencyConverterState>(
          listenWhen: (a, b) =>
              a.swapCount != b.swapCount ||
              a.source.code != b.source.code ||
              a.target.code != b.target.code,
          // Told apart from a picked currency by the count.
          listener: (_, state) {
            if (state.swapCount == _swapCount) {
              _swapped = false;
              _held = null;
              return;
            }
            _swapCount = state.swapCount;
            _onSwapped();
          },
        ),
        BlocListener<CurrencyConverterBloc, CurrencyConverterState>(
          // After the one above, which needs the state before.
          listener: (_, state) {
            _seen = state;
            if (_hasOwnRate(state)) _answered = state;
          },
        ),
        BlocListener<CurrencyConverterBloc, CurrencyConverterState>(
          listenWhen: (a, b) => !a.isRestored && b.isRestored,
          listener: (_, state) {
            setState(() => _entry = _entryFrom(state));
            _startAtBudget(state);
          },
        ),
        // A new From currency keeps the digits under its own decimals,
        // unless the converter carried the answer over as the amount.
        BlocListener<CurrencyConverterBloc, CurrencyConverterState>(
          listenWhen: (a, b) => a.source.code != b.source.code,
          listener: (_, state) {
            if (state.amountText != _entry.normalized) {
              setState(() => _entry = _entryFrom(state));
              return;
            }
            final adapted = _entry.forCurrency(state.source.code);
            if (adapted == _entry) return;
            setState(() => _entry = adapted);
            _sendAmount();
          },
        ),
      ],
      child: BlocBuilder<CurrencyConverterBloc, CurrencyConverterState>(
        builder: (context, state) {
          final expense = _expense(state);
          final saved = expense == null
              ? null
              : CurrencyFormatter.formatDecimal(
                  ExactDecimal.parse(expense.amount.toString()),
                  symbol: state.target.symbol,
                  decimalDigits: CurrencyFormatter.decimalDigitsFor(
                    state.target.code,
                  ),
                );
          return Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: ConvertSheet.title,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSheetHeader(
                  title: ConvertSheet.title,
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 0),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: SwapRows(
                      key: _motion.rows,
                      firstOnTop: _motion.fromOnTop,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _amountRow(context, state),
                        _swapRow(context, state),
                        ..._answer(context, state),
                      ],
                    ),
                  ),
                ),
                _PadDock(
                  showDecimal: _entry.allowsDecimal,
                  onKey: _onKey,
                  onClear: _onClear,
                  useLabel: saved == null ? null : widget.useLabel(saved),
                  noUse: _noUse(state),
                  onUse: expense == null
                      ? null
                      : () => Navigator.of(context).pop(expense),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Text at 150 % and up: the answer takes a line of its own.
  static bool _isLarge(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) >= 1.5;

  /// A line's height, with a 48 dp pill at its end.
  static const double _lineHeight = 56;

  /// [side]'s pill, drawn on its way there after a swap.
  Widget _pill(CurrencyConverterState state, {required bool from}) {
    final theme = Theme.of(context);
    final currency = from ? state.source : state.target;
    return _motion.seat(
      onFrom: from,
      pill: _Pill(
        key: Key(from ? 'convertFrom' : 'convertTo'),
        label: currency.code,
        labelFades: !_swapped,
        ground:
            theme.bottomSheetTheme.backgroundColor ?? theme.colorScheme.surface,
        semanticLabel: from
            ? context.l10n.converterCurrencySpoken(currency.name)
            : currency.code == _budgetCurrency
            ? context.l10n.converterIntoBudgetSpoken(currency.name)
            : context.l10n.converterIntoSpoken(currency.name),
        onPressed: () => _pick(state, from: from),
      ),
    );
  }

  /// The amount as typed (46 / 800, its symbol at half size), and the From
  /// pill at the end of the line. The symbol's room is the wider of the
  /// pair's two, so a swap never moves the digits.
  Widget _amountRow(BuildContext context, CurrencyConverterState state) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final figure = AppTypography.figureAt(
      context.appTypography.moneyBody,
      size: 46,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -1.38, height: 1.1);
    final sign = AppTypography.figureAt(
      context.appTypography.moneyBody,
      size: 23,
      weight: FontWeight.w700,
    ).copyWith(color: muted);
    final signWidth = math.max(
      _textWidth(context, state.source.symbol, sign),
      _textWidth(context, state.target.symbol, sign),
    );
    final amount = Semantics(
      label: context.l10n.converterAmountSpoken(
        '${CurrencyFormatter.speechLabel('${state.source.symbol}${_entry.display}')}',
        state.source.name,
      ),
      excludeSemantics: true,
      // A fixed line, fitted down: large text never pushes the figure
      // past the sheet (as the Add sheet's amount).
      child: SizedBox(
        key: const Key('convertAmount'),
        // 64 dp at 200 % text (the spec's large-text figure).
        height: _isLarge(context) ? 72 : _lineHeight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 2, top: 6),
                child: SizedBox(
                  width: signWidth,
                  child: TurningFigure(
                    state.source.symbol,
                    style: sign,
                    turns: _swapped,
                    delay: () => _motion.figuresDelay,
                    atEnd: true,
                  ),
                ),
              ),
              Text(_entry.display, style: figure),
            ],
          ),
        ),
      ),
    );
    // Why a pad key did nothing shows in the line under the amount.
    return RefusedKeyNote(
      controller: _refused,
      figure: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(child: amount),
            const SizedBox(width: 12),
            _pill(state, from: true),
          ],
        ),
      ),
    );
  }

  /// Between "is about" and its figure, and before the line's pill.
  static const double _wordsGap = 10;
  static const double _pillGap = 12;

  static double _textWidth(
    BuildContext context,
    String text,
    TextStyle style,
  ) => _textSize(context, text, style, maxLines: 1).width;

  static Size _textSize(
    BuildContext context,
    String text,
    TextStyle style, {
    double maxWidth = double.infinity,
    int? maxLines,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);
    final size = Size(painter.width.ceilToDouble(), painter.height);
    painter.dispose();
    return size;
  }

  /// Swap, then a hairline: a 48 dp circle whose icon turns a half-turn
  /// (200 ms) on each swap, and back when the pills are turned round.
  Widget _swapRow(BuildContext context, CurrencyConverterState state) {
    final line = context.line;
    final ink = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.l10n.converterSwapSpoken(
              state.target.code,
              state.source.code,
            ),
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: AppSizes.touchTarget,
              child: OutlinedButton(
                key: const Key('convertSwap'),
                onPressed: _swap,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                  foregroundColor: ink,
                  side: BorderSide(color: ink, width: 1.5),
                  minimumSize: const Size.square(AppSizes.touchTarget),
                  splashFactory: NoSplash.splashFactory,
                ),
                child: AnimatedRotation(
                  turns: _motion.turns,
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.standard,
                  ),
                  curve: _motion.turnedRound
                      ? AppMotion.lineOut
                      : AppMotion.lineInOut,
                  child: const Icon(Icons.swap_vert_rounded, size: 22),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Container(height: 1, color: line.hair)),
        ],
      ),
    );
  }

  List<Widget> _answer(BuildContext context, CurrencyConverterState state) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    // A retry keeps the failure on screen (the button says it is trying)
    // so the sheet does not collapse and regrow.
    final retrying = state.rateStatus == RateStatus.loading;
    final failure = state.rateStatus == RateStatus.error || retrying
        ? state.rateFailure
        : null;

    if (state.rate == null && failure != null) {
      final offline = failure.isOffline;
      return [
        const SizedBox(height: 6),
        _answerLine(
          state,
          kind: 'noRate',
          words: Text(
            offline
                ? ConverterCopy.noRateTitle(
                    state.source.name,
                    state.source.code,
                  )
                : ConverterCopy.failureTitle(failure),
            key: const Key('convertNoRate'),
            style: LineType.word.copyWith(color: ink),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          offline
              ? ConverterCopy.noRateBody
              : ConverterCopy.failureMessage(
                  failure,
                  base: state.source.code,
                  quote: state.target.code,
                ),
          style: LineType.meta.copyWith(color: muted),
        ),
        if (failure != ExchangeRateFailure.unsupportedCurrency) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              key: const Key('convertGetRate'),
              label: retrying
                  ? context.l10n.converterGettingRate
                  : context.l10n.converterGetRate,
              icon: Icons.refresh_rounded,
              onPressed: retrying
                  ? null
                  : () => context.read<CurrencyConverterBloc>().add(
                      const CurrencyConverterRetried(),
                    ),
            ),
          ),
        ],
      ];
    }

    final large = _isLarge(context);
    // A swap keeps the last answer until its own is here (see [_held]).
    final shown = state.rate == null && _swapped ? _held ?? state : state;
    final lookup = shown.rate;
    final amount = shown.amount;
    final result = shown.result;
    final hasFigure = lookup != null && amount != null && result != null;
    final answer = lookup == null
        ? context.l10n.converterGettingRate
        : hasFigure
        ? ConvertSheet.money(result, shown.target)
        : context.l10n.converterTypeAmount;
    final figureStyle = AppTypography.figureAt(
      context.appTypography.moneyBody,
      size: 28,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -0.56);
    final figure = hasFigure
        ? TurningFigure(
            answer,
            style: figureStyle,
            turns: _swapped,
            delay: () => _motion.figuresDelay,
          )
        : null;
    final wordStyle = LineType.bodyLarge.copyWith(
      color: muted,
      fontWeight: hasFigure ? FontWeight.w600 : null,
    );
    final words = Text(
      hasFigure ? context.l10n.converterIsAbout : answer,
      style: wordStyle,
    );
    // Whether [figures] fit beside "is about" at their asked size.
    bool fit(double width, List<String> figures) {
      final code = theme.textTheme.labelLarge ?? const TextStyle();
      final taken =
          _textWidth(context, context.l10n.converterIsAbout, wordStyle) +
          _wordsGap +
          _pillGap +
          _Pill.widthFor(
            math.max(
              _textWidth(context, state.source.code, _Pill.words(code)),
              _textWidth(context, state.target.code, _Pill.words(code)),
            ),
          );
      return figures.every(
        (f) => _textWidth(context, f, figureStyle) <= width - taken,
      );
    }

    bool ownLine(double width) {
      if (large) return true;
      // Getting the rate: as it was, so the sheet stays still.
      if (lookup == null) return _ownLine;
      if (!hasFigure) return _ownLine = false;
      // A swap keeps the lines as they are, so typing makes room for the
      // answer the other way round too.
      if (_swapped) return _ownLine = _ownLine || !fit(width, [answer]);
      return _ownLine = !fit(width, [
        answer,
        if (!lookup.rate.rate.isZero)
          ConvertSheet.money(
            amount * lookup.rate.inverted().rate,
            shown.source,
          ),
      ]);
    }

    final budget = _budgetCurrency;
    // From already in the budget's currency: the amount can be recorded
    // as it is, so there is nothing to bring back. Said whether or not the
    // answer is here yet, so the sheet keeps its height.
    final otherCurrency =
        _targetSet &&
        budget != null &&
        state.target.code != budget &&
        state.source.code != budget;
    final budgetEntity = budget == null ? null : _entity(state, budget);

    return [
      const SizedBox(height: 6),
      LayoutBuilder(
        builder: (context, constraints) => _answerLine(
          state,
          kind: hasFigure ? 'figure' : answer,
          words: words,
          figure: figure,
          figureLine: !ownLine(constraints.maxWidth)
              ? null
              // Of both signs, so a swap keeps it.
              : _textSize(
                  context,
                  '0${shown.source.symbol}${shown.target.symbol}',
                  figureStyle,
                ).height,
          spoken: hasFigure
              ? context.l10n.converterIsAboutSpoken(
                  ConvertSheet.sourceText(amount, shown.source),
                  answer,
                )
              : answer,
        ),
      ),
      const SizedBox(height: 6),
      _rateLine(context, shown, large: large),
      if (otherCurrency && budgetEntity != null) ...[
        const SizedBox(height: 8),
        Text(
          large
              ? _cantGoInto(state, budgetEntity)
              : context.l10n.converterBudgetIsIn(
                  ConverterCopy.currencyWords(budgetEntity.name, budget),
                  ConverterCopy.currencyWord(
                    state.target.name,
                    state.target.code,
                  ),
                ),
          key: const Key('convertWhy'),
          textAlign: TextAlign.center,
          style: LineType.body.copyWith(
            color: ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        Center(
          child: _TextLink(
            key: const Key('convertShowInBudget'),
            label: context.l10n.converterShowIn(
              ConverterCopy.currencyWords(budgetEntity.name, budget),
            ),
            onPressed: () => context.read<CurrencyConverterBloc>().add(
              CurrencyConverterTargetSelected(budget),
            ),
          ),
        ),
      ],
    ];
  }

  /// The second line: [words] ("is about", or why there is no answer) and
  /// the [figure], with the To pill at its end. With [figureLine] (large
  /// text, or a figure that doesn't fit beside the words) the figure has a
  /// line of its own under them, that high, kept whether or not there is
  /// one: more text or a longer amount never makes it smaller. Words of
  /// another [kind] cross-fade (120 ms); [spoken] is said when it changes.
  Widget _answerLine(
    CurrencyConverterState state, {
    required String kind,
    required Widget words,
    Widget? figure,
    double? figureLine,
    String? spoken,
  }) {
    final ownLine = figureLine != null;
    Widget live(Widget child) => spoken == null
        ? child
        : Semantics(
            key: const Key('convertAnswer'),
            liveRegion: true,
            label: spoken,
            excludeSemantics: true,
            child: child,
          );
    Widget swaps(Widget child) => AnimatedSwitcher(
      duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      // Unkeyed, unlike the default: going back mid-fade shows a child twice.
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey((kind, ownLine)), child: child),
    );
    // One line at any amount: a long figure is fitted down, never wrapped.
    Widget? fitted = figure == null
        ? null
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: figure,
          );
    // Keyed around the fade, not in it: two answers can be fading at once.
    final beside = KeyedSubtree(
      key: _motion.answer,
      child: swaps(
        fitted == null || ownLine
            ? words
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  words,
                  const SizedBox(width: _wordsGap),
                  Flexible(child: fitted),
                ],
              ),
      ),
    );
    final line = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _lineHeight),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ownLine ? ExcludeSemantics(child: beside) : live(beside),
            ),
          ),
          const SizedBox(width: _pillGap),
          _pill(state, from: false),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line,
        AppAnimatedSize(
          duration: AppMotion.crossFade,
          alignment: AlignmentDirectional.topStart,
          child: !ownLine
              ? const SizedBox(width: double.infinity)
              : live(
                  SizedBox(
                    height: figureLine,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: swaps(fitted ?? const SizedBox.shrink()),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  /// "US dollars can’t go into a rupee budget."
  String _cantGoInto(CurrencyConverterState state, CurrencyEntity budget) =>
      context.l10n.converterCantGoInto(
        _capital(
          ConverterCopy.currencyWords(state.target.name, state.target.code),
        ),
        ConverterCopy.currencyWord(budget.name, budget.code),
      );

  /// What stands in the Use button's place when the answer is in another
  /// currency than the budget's; null when the sheet says it above.
  String? _noUse(CurrencyConverterState state) {
    final budget = _budgetCurrency;
    if (!_targetSet || budget == null) return null;
    if (state.source.code != budget || state.target.code == budget) return null;
    return _cantGoInto(state, _entity(state, budget));
  }

  /// The rate, its date and when it was checked. Two lines are kept for it,
  /// empty while there is none, so the sheet never resizes under it.
  Widget _rateLine(
    BuildContext context,
    CurrencyConverterState shown, {
    required bool large,
  }) {
    final scaler = MediaQuery.textScalerOf(context);
    final has = shown.rate != null;
    final state = has ? shown : _answered;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight:
            2 * scaler.scale(LineType.meta.fontSize!) * LineType.meta.height!,
      ),
      child: state == null
          ? const SizedBox(width: double.infinity)
          : ExcludeSemantics(
              excluding: !has,
              child: AnimatedOpacity(
                opacity: has ? 1 : 0,
                duration: AppMotion.respectReducedMotion(
                  context,
                  AppMotion.micro,
                ),
                child: _rateWords(context, state, state.rate!, large: large),
              ),
            ),
    );
  }

  Widget _rateWords(
    BuildContext context,
    CurrencyConverterState state,
    RateLookup lookup, {
    required bool large,
  }) {
    final theme = Theme.of(context);
    String line(ExactDecimal rate, CurrencyEntity of, CurrencyEntity one) =>
        ConverterCopy.rateLine(
          context,
          lookup,
          rate: context.l10n.converterRateFor(
            CurrencyFormatter.formatRate(
              rate,
              symbol: of.symbol,
              code: of.code,
            ),
            ConvertSheet.sourceText(ExactDecimal.one, one),
          ),
          now: widget.clock(),
          short: large,
        );
    final rate = lookup.rate.rate;
    final text = line(rate, state.target, state.source);
    // The line the other way round, whose room is kept: it can wrap once
    // more, and a swap must not resize the sheet.
    final turned = rate.isZero
        ? text
        : line(lookup.rate.inverted().rate, state.source, state.target);
    final saved = lookup.isFallback;
    final style = LineType.meta.copyWith(
      color: saved
          ? theme.colorScheme.onSurface
          : theme.colorScheme.onSurfaceVariant,
      fontWeight: saved ? FontWeight.w600 : null,
    );
    final words = Text(
      text,
      key: const Key('convertRate'),
      textAlign: saved ? TextAlign.start : TextAlign.center,
      style: style,
    );
    // Two small lines on top of each other can't be read: the old ones are
    // gone in 60 ms, before the new ones come (100 ms).
    final shown = AnimatedSwitcher(
      duration: AppMotion.respectReducedMotion(context, AppMotion.crossFade),
      switchInCurve: const Interval(60 / 160, 1),
      switchOutCurve: const Interval(100 / 160, 1),
      // Unkeyed, unlike the default: going back mid-fade shows a child twice.
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final child in [...previous, ?current])
            ExcludeSemantics(
              key: child.key,
              excluding: !identical(child, current),
              child: child,
            ),
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey(text),
        child: !saved
            ? words
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.cloud_off_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: words),
                ],
              ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: _textSize(
            context,
            turned,
            style,
            maxWidth: constraints.maxWidth - (saved ? 22 : 0),
          ).height,
        ),
        child: shown,
      ),
    );
  }

  static CurrencyEntity _entity(CurrencyConverterState state, String code) {
    for (final c in [state.source, state.target, ...state.currencies]) {
      if (c.code == code) return c;
    }
    for (final c in availableCurrencies) {
      if (c.code == code) return c;
    }
    return CurrencyEntity(
      code: code,
      symbol: CurrencyFormatter.resolveSymbol(code),
      name: code,
    );
  }

  static String _capital(String word) =>
      word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}';
}

/// The number pad and "Use … in a new expense" (the Add sheet's dock, spec
/// §3.2.7): on `nav-bg` under a `hair` line. The button's place is always
/// kept, so the pad never moves: without [onUse] it is empty, or says why
/// ([noUse]).
class _PadDock extends StatelessWidget {
  final bool showDecimal;
  final ValueChanged<AmountPadKey> onKey;
  final VoidCallback onClear;
  final String? useLabel;
  final String? noUse;
  final VoidCallback? onUse;

  const _PadDock({
    required this.showDecimal,
    required this.onKey,
    required this.onClear,
    required this.useLabel,
    required this.noUse,
    required this.onUse,
  });

  /// The button's sides, inside its label.
  static const double _inset = 16;

  @override
  Widget build(BuildContext context) {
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
            AppAmountPad(
              showDecimal: showDecimal,
              onKey: onKey,
              onClear: onClear,
            ),
            const SizedBox(height: 6),
            _use(context),
          ],
        ),
      ),
    );
  }

  /// The button's place: 52 dp, or two lines of its words at large text.
  Widget _use(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final label = useLabel;
    final why = noUse;
    final style = (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
      fontSize: 17,
      fontWeight: FontWeight.w700,
    );
    final whyStyle = LineType.meta.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final height = math.max(
      52.0,
      (2 * scaler.scale(17) * (style.height ?? 1.4)).ceilToDouble(),
    );
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          children: [
            KeptPlace(
              child: why == null || label != null
                  ? null
                  : _fitted(
                      context,
                      text: why,
                      style: whyStyle,
                      room: box.biggest,
                      child: Center(
                        child: Text(
                          why,
                          key: const Key('convertNoUse'),
                          textAlign: TextAlign.center,
                          style: whyStyle,
                        ),
                      ),
                    ),
            ),
            KeptPlace(
              child: label == null
                  ? null
                  : _fitted(
                      context,
                      text: label,
                      style: style,
                      room: Size(box.maxWidth - 2 * _inset, height),
                      child: Theme(
                        data: theme.copyWith(
                          filledButtonTheme: FilledButtonThemeData(
                            style: FilledButton.styleFrom(
                              backgroundColor: line.action,
                              foregroundColor: line.onBrand,
                              minimumSize: const Size.fromHeight(52),
                              padding: const EdgeInsets.symmetric(
                                horizontal: _inset,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  LineShapes.save,
                                ),
                              ),
                              textStyle: style,
                            ),
                          ),
                        ),
                        child: PrimaryButton(
                          buttonKey: const Key('convertUse'),
                          label: label,
                          pressedScale: 0.96,
                          onPressed: onUse,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// [child] at the largest text size, up to the phone's, at which [text]
  /// fits [room]: long words give way instead of moving the pad.
  static Widget _fitted(
    BuildContext context, {
    required String text,
    required TextStyle style,
    required Size room,
    required Widget child,
  }) {
    final phone = MediaQuery.textScalerOf(context).scale(1);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textAlign: TextAlign.center,
      textDirection: Directionality.of(context),
    );
    var scale = phone;
    while (scale > 0.6) {
      painter
        ..textScaler = TextScaler.linear(scale)
        ..layout(maxWidth: room.width);
      if (painter.height <= room.height) break;
      scale -= 0.1;
    }
    painter.dispose();
    if (scale == phone) return child;
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child,
    );
  }
}

/// The Convert pill for an app bar (Activity): 48 dp, outlined, "Convert"
/// with the exchange icon; at large text the icon alone. Opens
/// [ConvertSheet].
class ConvertPill extends StatelessWidget {
  const ConvertPill({super.key});

  @override
  Widget build(BuildContext context) {
    void open() => ConvertSheet.show(context);
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return IconButton(
        key: const Key('convertPill'),
        tooltip: ConvertSheet.title,
        icon: const Icon(Icons.currency_exchange_rounded),
        onPressed: open,
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: _Pill(
        key: const Key('convertPill'),
        label: context.l10n.converterConvert,
        semanticLabel: ConvertSheet.title,
        leading: Icons.currency_exchange_rounded,
        onPressed: open,
      ),
    );
  }
}

/// A text link (spec §3.1.8): 48 dp, fg 700, underlined 2 dp in `brand`.
class _TextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _TextLink({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        foregroundColor: ink,
        splashFactory: NoSplash.splashFactory,
      ),
      child: Text(
        label,
        style: LineType.action.copyWith(
          color: ink,
          decoration: TextDecoration.underline,
          decorationColor: context.line.brand,
          decorationThickness: 2,
        ),
      ),
    );
  }
}

/// A quiet pill: 48 dp, fully round, a 1.5 dp `track` border, fg 700,
/// a chevron after the code. Its label cross-fades (160 ms) when it
/// changes, unless [labelFades] is off.
class _Pill extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final IconData? leading;
  final bool labelFades;

  /// Behind the words, for a pill that passes over others.
  final Color? ground;
  final VoidCallback onPressed;

  const _Pill({
    super.key,
    required this.label,
    required this.semanticLabel,
    this.leading,
    this.labelFades = true,
    this.ground,
    required this.onPressed,
  });

  static const double _start = 14;
  static const double _end = 10;
  static const double _arrow = 18;
  static const double _arrowGap = 4;

  /// The words' style, from the theme's button text so it keeps the app's
  /// font.
  static TextStyle words(TextStyle button) =>
      button.copyWith(fontSize: 15, fontWeight: FontWeight.w700);

  /// How wide a pill is around a code [words] wide.
  static double widthFor(double words) => math.max(
    AppSizes.touchTarget,
    _start + words + _arrowGap + _arrow + _end,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final line = context.line;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: ink,
              minimumSize: const Size(
                AppSizes.touchTarget,
                AppSizes.touchTarget,
              ),
              padding: EdgeInsetsDirectional.only(
                start: leading == null ? _start : 12,
                end: leading == null ? _end : 14,
              ),
              shape: const StadiumBorder(),
              textStyle: words(theme.textTheme.labelLarge ?? const TextStyle()),
              splashFactory: NoSplash.splashFactory,
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.focused)
                    ? BorderSide(
                        color: line.focus,
                        width: LineShapes.focusWidth,
                      )
                    : BorderSide(color: line.track, width: 1.5),
              ),
              backgroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.pressed) ? line.raised : ground,
              ),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              Icon(leading, size: 18),
              const SizedBox(width: 6),
            ],
            if (labelFades)
              AnimatedSwitcher(
                duration: AppMotion.respectReducedMotion(
                  context,
                  AppMotion.crossFade,
                ),
                child: Text(label, key: ValueKey(label)),
              )
            else
              Text(label),
            if (leading == null) ...[
              const SizedBox(width: _arrowGap),
              const Icon(Icons.expand_more_rounded, size: _arrow),
            ],
          ],
        ),
      ),
    );
  }
}
