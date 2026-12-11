import 'package:flutter/material.dart';

import '../constants/app_copy.dart';
import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../currency/currency_formatter.dart';
import '../currency/money_input.dart';
import '../currency/money_input_formatter.dart';
import '../currency/pasted_amount.dart';
import 'app_money.dart';

/// The app's one money input (UX-110): every amount the user types goes
/// through it.
///
/// * Typing follows [MoneyInput]: [MoneyInputFormatter] with the currency's
///   minor units (never fewer than two), so a form never rejects what its
///   field let through, and a pasted "1,250.00" keeps its thousands.
/// * The currency symbol is the prefix once [currency] is known. While it
///   is null there is no prefix at all, never a stand-in ₹ (UX-082). An
///   unknown code shows the code itself.
/// * The decoration is the theme's [InputDecorationTheme]; the amount uses
///   tabular figures and the symbol the muted text colour (spec: tangerine
///   is a fill, never text).
/// * Each screen keeps its own rules through [validator] (checked by the
///   enclosing [Form]) or [errorText] (set by the screen after a save).
/// * A paste with words or signs around its amount ("Rs. 1,200.50", a bank
///   SMS) puts the amount in. When it can't, a line under the field says
///   why, or offers a bank SMS's two or three amounts as buttons named by
///   its own words ("₹1,200.50 debited"); nothing is ever guessed. The
///   line shows only right after such a paste and clears on the next edit.
///
/// [hero] is the larger look for a screen whose main input is the amount
/// (the expense form, a payment, onboarding): bigger figures, a soft glow
/// while focused and a clear button.
class AppAmountField extends StatefulWidget {
  final TextEditingController controller;

  /// The ISO code the amount is in, or null while it is not known yet.
  final String? currency;

  /// Shown instead of [currency]'s own symbol, for a symbol resolved
  /// elsewhere (the converter's provider symbols, onboarding's choice).
  final String? symbol;

  /// Decimals the amount may have. Defaults to
  /// [MoneyInput.maxDecimals] for [currency].
  final int? decimals;

  final String label;

  /// Defaults to zero at the currency's own decimals ("0.00", OMR "0.000",
  /// JPY "0").
  final String? hintText;
  final String? helperText;

  /// An error the screen sets itself, for example after Save.
  final String? errorText;

  /// The screen's own rules (limits, required), checked by its [Form].
  /// Without one, the field reports [errorText] to the form.
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final IconData? prefixIcon;
  final bool hero;

  /// Whether a pasted fraction in a currency with no decimals (yen) rounds
  /// down, as for a budget, which never holds more than was given. A
  /// spending rounds up.
  final bool roundsDown;

  /// The Add sheet's big figure, for a screen that draws no field around
  /// it (the full expense form): no box and no label, the amount centred
  /// in [bare]'s figure style, the symbol before it in its symbol style.
  /// Typing and errors work as in the other looks.
  final ({TextStyle figure, TextStyle symbol})? bare;

  const AppAmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.symbol,
    this.decimals,
    this.label = 'Amount',
    this.hintText,
    this.helperText,
    this.errorText,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.focusNode,
    this.textInputAction = TextInputAction.done,
    this.prefixIcon,
    this.hero = false,
    this.roundsDown = false,
    this.bare,
  });

  /// The prefix for [currency], or null while it is unknown.
  static String? symbolFor(String? currency) =>
      currency == null || currency.isEmpty
      ? null
      : CurrencyFormatter.resolveSymbol(currency);

  /// Zero written with [currency]'s own decimals: "0.00", "0.000", "0".
  static String zeroFor(String? currency) {
    final digits = currency == null || currency.isEmpty
        ? 2
        : CurrencyFormatter.decimalDigitsFor(currency);
    return digits <= 0 ? '0' : '0.${'0' * digits}';
  }

  @override
  State<AppAmountField> createState() => _AppAmountFieldState();
}

class _AppAmountFieldState extends State<AppAmountField> {
  FocusNode? _ownedNode;
  bool _focused = false;

  /// What the last paste couldn't put in, or rounded; null otherwise.
  PastedAmount? _paste;

  /// Set while a rounded paste is being put in, so that edit keeps its line.
  bool _keepPaste = false;

  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocusChanged);
    _focused = _node.hasFocus;
  }

  @override
  void didUpdateWidget(covariant AppAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedNode)?.removeListener(_onFocusChanged);
      _node.addListener(_onFocusChanged);
      _focused = _node.hasFocus;
    }
  }

  void _onFocusChanged() {
    if (!mounted || _focused == _node.hasFocus) return;
    setState(() => _focused = _node.hasFocus);
  }

  @override
  void dispose() {
    _node.removeListener(_onFocusChanged);
    _ownedNode?.dispose();
    super.dispose();
  }

  MoneyInputFormatter _formatter(int decimals) => MoneyInputFormatter(
    decimals,
    currency: widget.currency,
    roundsUp: !widget.roundsDown,
    onPaste: _onPaste,
  );

  void _onPaste(PastedAmount paste) {
    if (!mounted) return;
    if (paste is PastedRounded) {
      _keepPaste = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _keepPaste = false);
    }
    setState(() => _paste = paste);
  }

  void _onChanged(String value) {
    if (!_keepPaste && _paste != null) setState(() => _paste = null);
    widget.onChanged?.call(value);
  }

  /// Puts one of a bank SMS's amounts in, as if it had been pasted alone.
  void _choose(String digits, int decimals) {
    setState(() => _paste = null);
    final value = _formatter(decimals).formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: digits,
        selection: TextSelection.collapsed(offset: digits.length),
      ),
    );
    widget.controller.value = value;
    widget.onChanged?.call(value.text);
  }

  /// The line under the field after a paste it couldn't put in as is.
  Widget _pasteLine(String? symbol, int decimals, ThemeData theme) {
    final paste = _paste;
    if (paste == null) return const SizedBox.shrink();
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurface);
    final currency = widget.currency;
    double amountOf(String digits) =>
        double.tryParse(
          _formatter(decimals)
              .formatEditUpdate(
                TextEditingValue.empty,
                TextEditingValue(text: digits),
              )
              .text,
        ) ??
        0;
    final Widget line = switch (paste) {
      PastedChoices(:final choices) => Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final choice in choices)
            OutlinedButton(
              key: ValueKey('pastedChoice_${choice.digits}'),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.onSurface,
                minimumSize: const Size(48, 48),
                textStyle: theme.textTheme.labelLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              onPressed: () => _choose(choice.digits, decimals),
              child: Text(
                [
                  AppMoney.format(amountOf(choice.digits), currency: currency),
                  if (choice.word != null) choice.word!,
                ].join(' '),
              ),
            ),
        ],
      ),
      _ => Text(switch (paste) {
        PastedRounded(:final digits) => ValidationCopy.pastedWhole(
          MoneyInput.wholeName(currency),
          AppMoney.format(double.parse(digits), currency: currency),
        ),
        PastedOtherCurrency(:final name) => ValidationCopy.pastedOtherCurrency(
          name,
          symbol == null || symbol.isEmpty ? (currency ?? '') : symbol,
        ),
        PastedTooMany() => ValidationCopy.pastedTooMany,
        _ => ValidationCopy.pastedNothing,
      }, style: style),
    };
    return Padding(
      key: const Key('pastedAmountLine'),
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Semantics(liveRegion: true, child: line),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hero = widget.hero;
    final amountStyle =
        (hero ? theme.textTheme.displaySmall : theme.textTheme.titleLarge)
            ?.copyWith(
              color: scheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
    final symbol = widget.symbol ?? AppAmountField.symbolFor(widget.currency);
    final decimals = widget.decimals ?? MoneyInput.maxDecimals(widget.currency);
    final bare = widget.bare;
    if (bare != null) {
      // As wide as what is typed, so the symbol and the figure are centred
      // together ("₹220"), never the symbol pinned to the start.
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: IntrinsicWidth(
              child: _bareField(bare, symbol, decimals, scheme),
            ),
          ),
          _pasteLine(symbol, decimals, theme),
        ],
      );
    }

    final field = TextFormField(
      controller: widget.controller,
      focusNode: _node,
      autofocus: widget.autofocus,
      keyboardType: TextInputType.numberWithOptions(decimal: decimals > 0),
      textInputAction: widget.textInputAction,
      // The iOS decimal pad has no Done key: a tap anywhere else closes it.
      onTapOutside: (_) => _node.unfocus(),
      inputFormatters: [_formatter(decimals)],
      style: amountStyle,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hintText ?? AppAmountField.zeroFor(widget.currency),
        // A hint still has to be readable; 20% opacity is ~1.5:1.
        hintStyle: amountStyle?.copyWith(color: scheme.onSurfaceVariant),
        helperText: widget.helperText,
        helperMaxLines: 2,
        prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon),
        prefixText: symbol == null || symbol.isEmpty ? null : '$symbol ',
        prefixStyle:
            (hero ? theme.textTheme.headlineSmall : theme.textTheme.titleLarge)
                ?.copyWith(color: scheme.onSurfaceVariant),
        // Taller, never inset: the label and the amount keep the page's
        // one start edge, as every other underlined field does.
        contentPadding: hero
            ? const EdgeInsets.symmetric(vertical: AppSpacing.mlg)
            : null,
        errorText: widget.errorText,
        suffixIcon: hero ? _clearButton() : null,
      ),
      autovalidateMode: widget.autovalidateMode,
      validator: widget.validator ?? (_) => widget.errorText,
      onChanged: _onChanged,
      onFieldSubmitted: widget.onSubmitted,
    );
    final line = _pasteLine(symbol, decimals, theme);
    if (!hero) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [field, line],
      );
    }

    // The amount is the screen's main input: a soft primary glow while
    // focused makes that unmistakable. Nothing animates while typing.
    // The glow fades by opacity alone (spec §5: transform and opacity).
    final glow = _focused && widget.errorText == null;
    final glowing = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: glow ? 1 : 0,
              duration: AppMotion.respectReducedMotion(context, AppMotion.fast),
              curve: AppMotion.lineOut,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppSpacing.borderRadiusSm,
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.16),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        field,
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [glowing, line],
    );
  }

  Widget _bareField(
    ({TextStyle figure, TextStyle symbol}) bare,
    String? symbol,
    int decimals,
    ColorScheme scheme,
  ) {
    return TextFormField(
      controller: widget.controller,
      focusNode: _node,
      autofocus: widget.autofocus,
      keyboardType: TextInputType.numberWithOptions(decimal: decimals > 0),
      textInputAction: widget.textInputAction,
      onTapOutside: (_) => _node.unfocus(),
      inputFormatters: [_formatter(decimals)],
      style: bare.figure,
      decoration: InputDecoration(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        hintText: widget.hintText ?? AppAmountField.zeroFor(widget.currency),
        hintStyle: bare.figure.copyWith(color: scheme.onSurfaceVariant),
        prefixText: symbol == null || symbol.isEmpty ? null : symbol,
        prefixStyle: bare.symbol,
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        errorText: widget.errorText,
        errorMaxLines: 2,
      ),
      autovalidateMode: widget.autovalidateMode,
      validator: widget.validator ?? (_) => widget.errorText,
      onChanged: _onChanged,
      onFieldSubmitted: widget.onSubmitted,
    );
  }

  Widget _clearButton() => ValueListenableBuilder<TextEditingValue>(
    valueListenable: widget.controller,
    builder: (context, value, _) => AnimatedSwitcher(
      duration: AppMotion.respectReducedMotion(context, AppMotion.fast),
      switchInCurve: AppMotion.lineOut,
      switchOutCurve: AppMotion.lineIn,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: value.text.isEmpty
          ? const SizedBox.shrink(key: ValueKey('noClear'))
          : IconButton(
              key: const ValueKey('clear'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                widget.controller.clear();
                _onChanged('');
              },
              tooltip: 'Clear amount',
            ),
    ),
  );
}
