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

/// A conversion to record as an expense: the amount in the budget's
/// currency (rounded up) and its note, "$25 at ₹88.42".
typedef ConvertedExpense = ({double amount, String note, String currency});

/// "Convert a price" (spec, P-15): the one place the app converts, a
/// sheet that opens from Activity's Convert pill, Plan → Tools' row and a
/// long-press on the dock's +.
///
/// It answers and nothing more: the amount on its own pad with the From
/// pill (the last currency used), a 48 dp Swap, "is about ₹442.10" with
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

class _ConvertSheetState extends State<ConvertSheet> {
  String? _budgetCurrency;
  bool _budgetRead = false;

  /// The To pill starts at the budget's currency once per opening.
  bool _targetSet = false;

  late AmountEntry _entry;

  /// Says why a pad key did nothing.
  final RefusedKeyController _refused = RefusedKeyController();

  @override
  void dispose() {
    _refused.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _entry = _entryFrom(context.read<CurrencyConverterBloc>().state);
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
      _entry = switch (key) {
        DigitKey(:final digit) => _entry.digit(digit),
        DecimalKey() => _entry.decimal(),
        BackspaceKey() => _entry.backspace(),
      };
    });
    _sendAmount();
  }

  void _onClear() {
    setState(() => _entry = _entry.clear());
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
                    child: Column(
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

  /// The amount as typed (46 / 800, its symbol at half size) and the From
  /// pill.
  Widget _amountRow(BuildContext context, CurrencyConverterState state) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final figure = AppTypography.figureAt(
      context.appTypography.moneyBody,
      size: 46,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -1.38, height: 1.1);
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
        height: MediaQuery.textScalerOf(context).scale(1) >= 1.5 ? 72 : 56,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 2, top: 6),
                child: Text(
                  state.source.symbol,
                  style: AppTypography.figureAt(
                    context.appTypography.moneyBody,
                    size: 23,
                    weight: FontWeight.w700,
                  ).copyWith(color: muted),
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
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            amount,
            _Pill(
              key: const Key('convertFrom'),
              label: state.source.code,
              semanticLabel: context.l10n.converterCurrencySpoken(
                state.source.name,
              ),
              onPressed: () => _pick(state, from: true),
            ),
          ],
        ),
      ),
    );
  }

  /// Swap between two hairlines: a 48 dp circle whose icon turns a
  /// half-turn (200 ms) on each swap.
  Widget _swapRow(BuildContext context, CurrencyConverterState state) {
    final line = context.line;
    final ink = Theme.of(context).colorScheme.onSurface;
    final hair = Expanded(child: Container(height: 1, color: line.hair));
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          hair,
          const SizedBox(width: 8),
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
                  turns: state.swapCount * 0.5,
                  duration: AppMotion.respectReducedMotion(
                    context,
                    AppMotion.standard,
                  ),
                  curve: AppMotion.enter,
                  child: const Icon(Icons.swap_vert_rounded, size: 22),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          hair,
        ],
      ),
    );
  }

  List<Widget> _answer(BuildContext context, CurrencyConverterState state) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final large = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final lookup = state.rate;
    // A retry keeps the failure on screen (the button says it is trying)
    // so the sheet does not collapse and regrow.
    final retrying = state.rateStatus == RateStatus.loading;
    final failure = state.rateStatus == RateStatus.error || retrying
        ? state.rateFailure
        : null;
    final toPill = _Pill(
      key: const Key('convertTo'),
      label: state.target.code,
      semanticLabel: state.target.code == _budgetCurrency
          ? context.l10n.converterIntoBudgetSpoken(state.target.name)
          : context.l10n.converterIntoSpoken(state.target.name),
      onPressed: () => _pick(state, from: false),
    );

    if (lookup == null && failure != null) {
      final offline = failure.isOffline;
      return [
        const SizedBox(height: 12),
        Text(
          offline
              ? ConverterCopy.noRateTitle(state.source.name, state.source.code)
              : ConverterCopy.failureTitle(failure),
          key: const Key('convertNoRate'),
          textAlign: TextAlign.center,
          style: LineType.word.copyWith(color: ink),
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
          textAlign: TextAlign.center,
          style: LineType.meta.copyWith(color: muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            toPill,
            if (failure != ExchangeRateFailure.unsupportedCurrency)
              LineOutlineButton(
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
          ],
        ),
      ];
    }

    final amount = state.amount;
    final result = state.result;
    final String answer;
    if (lookup == null) {
      answer = context.l10n.converterGettingRate;
    } else if (amount == null || result == null) {
      answer = context.l10n.converterTypeAmount;
    } else {
      answer = ConvertSheet.money(result, state.target);
    }
    final hasFigure = lookup != null && amount != null && result != null;
    final figure = AnimatedSwitcher(
      duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      layoutBuilder: (current, previous) =>
          Stack(alignment: Alignment.center, children: [...previous, ?current]),
      child: Text(
        answer,
        key: ValueKey(answer),
        style: hasFigure
            ? AppTypography.figureAt(
                context.appTypography.moneyBody,
                size: 28,
                weight: FontWeight.w800,
              ).copyWith(color: ink, letterSpacing: -0.56)
            : LineType.bodyLarge.copyWith(color: muted),
      ),
    );
    final budget = _budgetCurrency;
    // From already in the budget's currency: the amount can be recorded
    // as it is, so there is nothing to bring back.
    final otherCurrency =
        hasFigure &&
        budget != null &&
        state.target.code != budget &&
        state.source.code != budget;
    final budgetEntity = budget == null ? null : _entity(state, budget);

    return [
      const SizedBox(height: 6),
      Semantics(
        liveRegion: true,
        label: hasFigure
            ? context.l10n.converterIsAboutSpoken(
                ConvertSheet.sourceText(amount, state.source),
                answer,
              )
            : answer,
        excludeSemantics: true,
        child: Wrap(
          key: const Key('convertAnswer'),
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 4,
          children: [
            if (hasFigure)
              Text(
                context.l10n.converterIsAbout,
                style: LineType.bodyLarge.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            figure,
          ],
        ),
      ),
      const SizedBox(height: 4),
      Center(child: toPill),
      if (lookup != null) ...[
        const SizedBox(height: 6),
        _rateLine(context, state, lookup, large: large),
      ],
      if (otherCurrency && budgetEntity != null) ...[
        const SizedBox(height: 8),
        Text(
          large
              ? context.l10n.converterCantGoInto(
                  _capital(
                    ConverterCopy.currencyWords(
                      state.target.name,
                      state.target.code,
                    ),
                  ),
                  ConverterCopy.currencyWord(budgetEntity.name, budget),
                )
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

  Widget _rateLine(
    BuildContext context,
    CurrencyConverterState state,
    RateLookup lookup, {
    required bool large,
  }) {
    final theme = Theme.of(context);
    final rate = context.l10n.converterRateFor(
      ConvertSheet.rateText(lookup, state.target),
      ConvertSheet.sourceText(ExactDecimal.one, state.source),
    );
    final text = ConverterCopy.rateLine(
      context,
      lookup,
      rate: rate,
      now: widget.clock(),
      short: large,
    );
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
    if (!saved) return words;
    return Row(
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
/// §3.2.7): on `nav-bg` under a `hair` line. Without [onUse] it is the pad
/// alone.
class _PadDock extends StatelessWidget {
  final bool showDecimal;
  final ValueChanged<AmountPadKey> onKey;
  final VoidCallback onClear;
  final String? useLabel;
  final VoidCallback? onUse;

  const _PadDock({
    required this.showDecimal,
    required this.onKey,
    required this.onClear,
    required this.useLabel,
    required this.onUse,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final label = useLabel;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: line.navBg,
        border: Border(top: BorderSide(color: line.hair)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 6, 16, label == null ? 20 : 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppAmountPad(
              showDecimal: showDecimal,
              onKey: onKey,
              onClear: onClear,
            ),
            if (label != null) ...[
              const SizedBox(height: 6),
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
                child: PrimaryButton(
                  buttonKey: const Key('convertUse'),
                  label: label,
                  pressedScale: 0.96,
                  onPressed: onUse,
                ),
              ),
            ],
          ],
        ),
      ),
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
/// changes, as the codes do on Swap.
class _Pill extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final IconData? leading;
  final VoidCallback onPressed;

  const _Pill({
    super.key,
    required this.label,
    required this.semanticLabel,
    this.leading,
    required this.onPressed,
  });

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
                start: leading == null ? 14 : 12,
                end: leading == null ? 10 : 14,
              ),
              shape: const StadiumBorder(),
              // From the theme, so the pill keeps the app's font.
              textStyle: (theme.textTheme.labelLarge ?? const TextStyle())
                  .copyWith(fontSize: 15, fontWeight: FontWeight.w700),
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
                (s) => s.contains(WidgetState.pressed) ? line.raised : null,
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
            AnimatedSwitcher(
              duration: AppMotion.respectReducedMotion(
                context,
                AppMotion.crossFade,
              ),
              child: Text(label, key: ValueKey(label)),
            ),
            if (leading == null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}
