import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/exact_decimal.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../../../settings/presentation/widgets/currency_selector.dart';
import '../../domain/entities/exchange_rate_failure.dart';
import '../../domain/entities/rate_lookup.dart';
import '../bloc/currency_converter_bloc.dart';
import 'converter_amount_field.dart';
import 'converter_copy.dart';

/// A conversion to record as an expense: the amount in the budget's
/// currency (rounded up) and its note, "$25 at ₹88.42".
typedef ConvertedExpense = ({double amount, String note, String currency});

/// The converter, working in place on Plan's Tools tab: the amount and its
/// currency, "$25 is about ₹2,210.50" with the rate and its time, Swap, and
/// "Add as an expense" when the answer is in the budget's currency.
///
/// It reads the [CurrencyConverterBloc] above it; whoever creates the bloc
/// dispatches `CurrencyConverterStarted`, never this widget.
class ConverterCard extends StatefulWidget {
  /// The active budget's currency; "Add as an expense" shows only when the
  /// converter's answer is in it. Null hides it.
  final String? budgetCurrency;

  final ValueChanged<ConvertedExpense> onAddExpense;

  /// "Now", for the rate's "today 12:00 PM".
  final DateTime Function() clock;

  const ConverterCard({
    super.key,
    required this.budgetCurrency,
    required this.onAddExpense,
    this.clock = DateTime.now,
  });

  /// What "Add as an expense" saves: `amount × rate` rounded up to the
  /// target's minor unit, so spending is never understated (₹265.281 is
  /// saved as ₹265.29). The answer on screen keeps the receipt rounding.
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

  /// The rate as the card shows it: "₹88.42".
  static String rateText(RateLookup lookup, CurrencyEntity target) =>
      CurrencyFormatter.formatRate(
        lookup.rate.rate,
        symbol: target.symbol,
        code: target.code,
      );

  @override
  State<ConverterCard> createState() => _ConverterCardState();
}

class _ConverterCardState extends State<ConverterCard> {
  final _amount = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The saved amount usually arrives after the first frame (the listener
    // below copies it); when it is already there, take it now.
    final state = context.read<CurrencyConverterBloc>().state;
    if (state.isRestored) _amount.text = state.amountText;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickSource(CurrencyConverterState state) async {
    final bloc = context.read<CurrencyConverterBloc>();
    final currencies = state.currencies.isEmpty
        ? availableCurrencies
        : state.currencies;
    FocusScope.of(context).unfocus();
    final currency = await CurrencySelector.show(
      context,
      title: 'Convert from',
      subtitle: state.currencyListIsPartial
          ? 'Connect to the internet to see every currency.'
          : '${currencies.length} currencies',
      selectedCode: state.source.code,
      currencies: currencies,
    );
    if (currency != null) {
      bloc.add(CurrencyConverterSourceSelected(currency.code));
    }
  }

  void _swap() {
    AppHaptics.selection();
    context.read<CurrencyConverterBloc>().add(const CurrencyConverterSwapped());
  }

  void _add(CurrencyConverterState state) {
    final amount = state.amount;
    final lookup = state.rate;
    if (amount == null || lookup == null) return;
    final saved = ConverterCard.expenseAmount(
      amount,
      lookup.rate.rate,
      state.target.code,
    );
    widget.onAddExpense((
      amount: saved.toDouble(),
      note:
          '${ConverterCard.sourceText(amount, state.source)} at '
          '${ConverterCard.rateText(lookup, state.target)}',
      currency: state.target.code,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final line = context.line;
    return MultiBlocListener(
      listeners: [
        BlocListener<CurrencyConverterBloc, CurrencyConverterState>(
          listenWhen: (a, b) => !a.isRestored && b.isRestored,
          listener: (_, state) => _amount.text = state.amountText,
        ),
        BlocListener<CurrencyConverterBloc, CurrencyConverterState>(
          listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
          listener: (context, state) {
            AppSnack.show(
              context,
              state.notice == ConverterNotice.rateUpdated
                  ? ConverterCopy.refreshSucceeded
                  : ConverterCopy.refreshFailed,
            );
            context.read<CurrencyConverterBloc>().add(
              const CurrencyConverterNoticeCleared(),
            );
          },
        ),
      ],
      child: Semantics(
        container: true,
        label: 'Currency converter',
        explicitChildNodes: true,
        // The spec's card: surface, a hairline, radius 16, no shadow.
        child: DecoratedBox(
          key: const Key('toolsConverterCard'),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: line.hair),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: BlocBuilder<CurrencyConverterBloc, CurrencyConverterState>(
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _from(context, state),
                  const SizedBox(height: 10),
                  ..._answer(context, state),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The amount field and the source-currency pill.
  Widget _from(BuildContext context, CurrencyConverterState state) {
    final bloc = context.read<CurrencyConverterBloc>();
    final field = ConverterAmountField(
      controller: _amount,
      symbol: state.source.symbol,
      currencyCode: state.source.code,
      error: state.amountError,
      onChanged: (text) => bloc.add(CurrencyConverterAmountChanged(text)),
    );
    final pill = _Pill(
      key: const Key('toolsConverterSource'),
      label: '${state.source.symbol} ${state.source.code}',
      semanticLabel: 'From ${state.source.name}. Change',
      trailing: Icons.expand_more_rounded,
      onPressed: () => _pickSource(state),
    );
    // At large text the field needs the whole width: the pill goes under it.
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [field, const SizedBox(height: 8), pill],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: field),
        const SizedBox(width: 10),
        Padding(padding: const EdgeInsets.only(top: 4), child: pill),
      ],
    );
  }

  List<Widget> _answer(BuildContext context, CurrencyConverterState state) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final lookup = state.rate;
    final failure = state.rateStatus == RateStatus.error
        ? state.rateFailure
        : null;

    if (lookup == null && failure != null) {
      final offline = failure.isOffline;
      return [
        Text(
          offline
              ? ConverterCopy.noRateTitle(state.source.name, state.source.code)
              : ConverterCopy.failureTitle(failure),
          key: const Key('toolsConverterNoRate'),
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
          style: LineType.meta.copyWith(color: muted),
        ),
        if (failure != ExchangeRateFailure.unsupportedCurrency)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: LineOutlineButton(
                key: const Key('toolsConverterGetRate'),
                label: "Get today's rate",
                icon: Icons.refresh_rounded,
                onPressed: () => context.read<CurrencyConverterBloc>().add(
                  const CurrencyConverterRetried(),
                ),
              ),
            ),
          ),
      ];
    }

    if (lookup == null) {
      return [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            "Getting today's rate…",
            style: LineType.body.copyWith(color: muted),
          ),
        ),
      ];
    }

    final amount = state.amount;
    final result = state.result;
    final canAdd =
        amount != null &&
        result != null &&
        result.compareTo(ExactDecimal.zero) > 0 &&
        widget.budgetCurrency != null &&
        state.target.code == widget.budgetCurrency;

    return [
      Semantics(
        liveRegion: true,
        child: amount == null || result == null
            ? Text(
                'Type an amount to see it in ${state.target.code}',
                style: LineType.bodyLarge.copyWith(color: muted),
              )
            : Text.rich(
                key: const Key('toolsConverterResult'),
                TextSpan(
                  text:
                      '${ConverterCard.sourceText(amount, state.source)} is about ',
                  children: [
                    TextSpan(
                      text: CurrencyFormatter.formatDecimal(
                        result,
                        symbol: state.target.symbol,
                        decimalDigits: CurrencyFormatter.decimalDigitsFor(
                          state.target.code,
                        ),
                      ),
                      style: AppTypography.figureAt(
                        context.appTypography.moneyBody,
                        size: 24,
                        weight: FontWeight.w800,
                      ).copyWith(color: ink, letterSpacing: -0.48),
                    ),
                  ],
                ),
                style: LineType.bodyLarge.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
      const SizedBox(height: 2),
      Text(
        _smallPrint(context, lookup, state.target),
        key: const Key('toolsConverterRate'),
        style: LineType.meta.copyWith(color: muted),
      ),
      const SizedBox(height: 4),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          _Pill(
            key: const Key('toolsConverterSwap'),
            label: 'Swap',
            semanticLabel:
                'Swap. Convert ${state.target.code} to ${state.source.code}',
            leading: Icons.swap_horiz_rounded,
            onPressed: _swap,
          ),
          if (canAdd)
            ToolsLink(
              key: const Key('toolsConverterAddExpense'),
              label: 'Add as an expense',
              onPressed: () => _add(state),
            ),
        ],
      ),
    ];
  }

  /// "At ₹88.42, today 12:00 PM. Not a bank rate."; an offline or stale
  /// rate says so first.
  String _smallPrint(
    BuildContext context,
    RateLookup lookup,
    CurrencyEntity target,
  ) {
    if (lookup.origin == RateOrigin.identity) return 'Same currency.';
    final when = ConverterCopy.fetchedWhen(context, lookup, widget.clock());
    final why = lookup.fallbackReason == null
        ? ''
        : '${ConverterCopy.sourceLabel(lookup)}. ';
    return '${why}At ${ConverterCard.rateText(lookup, target)}, $when. '
        'Not a bank rate.';
  }
}

/// A text link (spec §3.1.8): 48 dp, fg 700, underlined 2 dp in `brand`.
class ToolsLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const ToolsLink({super.key, required this.label, required this.onPressed});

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

/// A quiet pill: 48 dp, fully round, a 1.5 dp `track` border, fg 600.
class _Pill extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final IconData? leading;
  final IconData? trailing;
  final VoidCallback onPressed;

  const _Pill({
    super.key,
    required this.label,
    required this.semanticLabel,
    this.leading,
    this.trailing,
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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: const StadiumBorder(),
              // From the theme, so the pill keeps the app's font.
              textStyle: (theme.textTheme.labelLarge ?? const TextStyle())
                  .copyWith(fontSize: 15, fontWeight: FontWeight.w600),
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
              const SizedBox(width: 8),
            ],
            Text(label),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              Icon(trailing, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}
