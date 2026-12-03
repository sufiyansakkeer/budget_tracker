import 'package:flutter/material.dart';

import '../theme/app_typography.dart';
import '../theme/line_tokens.dart';

/// A key on [AppAmountPad].
sealed class AmountPadKey {
  const AmountPadKey();
}

final class DigitKey extends AmountPadKey {
  final int digit;
  const DigitKey(this.digit);
}

final class DecimalKey extends AmountPadKey {
  const DecimalKey();
}

final class BackspaceKey extends AmountPadKey {
  const BackspaceKey();
}

/// A number pad for entering an amount without the system keyboard (C4
/// spec §3.2).
///
/// Three columns: 1–9, then the decimal point (hidden when the currency has
/// no minor units), 0 and delete. Holding delete clears the amount. Keys
/// are clear, 48 dp tall with 22 dp / 600 figures, and take the `raised`
/// fill while pressed (radius 14); they are announced by name ("Decimal
/// point", "Delete digit"). Digits play no haptic, so typing stays quiet.
class AppAmountPad extends StatelessWidget {
  final ValueChanged<AmountPadKey> onKey;
  final VoidCallback onClear;
  final bool showDecimal;

  /// The character for the decimal key ("." or ",").
  final String decimalSeparator;

  const AppAmountPad({
    super.key,
    required this.onKey,
    required this.onClear,
    this.showDecimal = true,
    this.decimalSeparator = '.',
  });

  @override
  Widget build(BuildContext context) {
    // C4 .c-pad: three columns of clear keys, 6 apart, rows 2 apart.
    Widget row(List<Widget> keys, {bool last = false}) => Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : _rowGap),
      child: Row(
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: _gap),
            Expanded(child: keys[i]),
          ],
        ],
      ),
    );
    _PadButton digit(int d) => _PadButton(
      key: Key('amountPad_$d'),
      label: '$d',
      onTap: () => onKey(DigitKey(d)),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([digit(1), digit(2), digit(3)]),
        row([digit(4), digit(5), digit(6)]),
        row([digit(7), digit(8), digit(9)]),
        row(last: true, [
          showDecimal
              ? _PadButton(
                  key: const Key('amountPad_decimal'),
                  label: decimalSeparator,
                  semanticLabel: 'Decimal point',
                  onTap: () => onKey(const DecimalKey()),
                )
              : const SizedBox.shrink(),
          digit(0),
          _PadButton(
            key: const Key('amountPad_backspace'),
            icon: Icons.backspace_outlined,
            semanticLabel: 'Delete digit',
            tooltip: 'Delete (hold to clear)',
            onTap: () => onKey(const BackspaceKey()),
            onLongPress: onClear,
          ),
        ]),
      ],
    );
  }
}

const double _gap = 6;
const double _rowGap = 2;

class _PadButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final String? semanticLabel;
  final String? tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _PadButton({
    super.key,
    this.label,
    this.icon,
    this.semanticLabel,
    this.tooltip,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final content = icon != null
        ? Icon(icon, size: 24, color: ink)
        : Text(
            label!,
            style: AppTypography.figureAt(
              context.appTypography.moneyTitle,
              size: 22,
              weight: FontWeight.w600,
            ).copyWith(color: ink),
          );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LineShapes.key),
    );
    Widget button = Semantics(
      button: true,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Material(
        type: MaterialType.transparency,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          customBorder: shape,
          splashFactory: NoSplash.splashFactory,
          highlightColor: context.line.raised,
          hoverColor: Colors.transparent,
          focusColor: context.line.raised,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(child: content),
          ),
        ),
      ),
    );
    if (tooltip != null) {
      button = Tooltip(
        message: tooltip!,
        excludeFromSemantics: true,
        child: button,
      );
    }
    return button;
  }
}
