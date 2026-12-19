import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';
import '../theme/app_colors_extension.dart';
import '../theme/app_typography.dart';
import '../theme/line_tokens.dart';
import '../../l10n/l10n.dart';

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

/// A number pad for entering an amount without the system keyboard
/// (spec §3.2).
///
/// Three columns: 1–9, then the decimal point (hidden when the currency has
/// no minor units), 0 and delete. Holding delete clears the amount. Keys
/// are clear, 48 dp tall with 22 dp / 600 figures, and take the `raised`
/// fill while pressed (radius 14); they are announced by name ("Decimal
/// point", "Delete digit"). Digits play no haptic, so typing stays quiet.
///
/// [filled] (onboarding's Amount screen; the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.2 item 6): keys at least
/// 52 dp tall (48 at large text) with 6 dp gaps both ways (4 at large
/// text), filled with `surface` (dark adds a `hair` inset), radius 14,
/// figures 22 sp capped at 30 dp. Pressed: `raised` fill, at once (colours
/// never animate, spec §5), and scale 0.96 over 120 ms (the fill only under
/// reduced motion). Holding delete for 550 ms
/// clears. The keys and their names are the same as the clear pad's.
class AppAmountPad extends StatelessWidget {
  final ValueChanged<AmountPadKey> onKey;
  final VoidCallback onClear;
  final bool showDecimal;

  /// The character for the decimal key ("." or ",").
  final String decimalSeparator;

  /// The filled look; see the class comment. Off by default (Quick add).
  final bool filled;

  const AppAmountPad({
    super.key,
    required this.onKey,
    required this.onClear,
    this.showDecimal = true,
    this.decimalSeparator = '.',
    this.filled = false,
  });

  /// From this text scale on, the filled pad takes its large-text sizes.
  static const double largeTextScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final large =
        filled && MediaQuery.textScalerOf(context).scale(1) >= largeTextScale;
    final gap = filled ? (large ? _largeFilledGap : _gap) : _gap;
    final rowGap = filled ? gap : _rowGap;
    final minHeight = filled
        ? (large ? _largeFilledKeyHeight : _filledKeyHeight)
        : _keyHeight;
    // The pad: three columns of keys, 6 apart; clear rows 2 apart, filled
    // rows as far apart as the columns.
    Widget row(List<Widget> keys, {bool last = false}) => Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : rowGap),
      child: Row(
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: keys[i]),
          ],
        ],
      ),
    );
    Widget key({
      required Key key,
      String? label,
      IconData? icon,
      String? semanticLabel,
      String? tooltip,
      required VoidCallback onTap,
      VoidCallback? onLongPress,
    }) => filled
        ? _FilledPadButton(
            key: key,
            label: label,
            icon: icon,
            semanticLabel: semanticLabel,
            tooltip: tooltip,
            minHeight: minHeight,
            onTap: onTap,
            onHold: onLongPress,
          )
        : _PadButton(
            key: key,
            label: label,
            icon: icon,
            semanticLabel: semanticLabel,
            tooltip: tooltip,
            onTap: onTap,
            onLongPress: onLongPress,
          );
    Widget digit(int d) => key(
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
              ? key(
                  key: const Key('amountPad_decimal'),
                  label: decimalSeparator,
                  semanticLabel: L10n.current.coreDecimalPoint,
                  onTap: () => onKey(const DecimalKey()),
                )
              : const SizedBox.shrink(),
          digit(0),
          key(
            key: const Key('amountPad_backspace'),
            icon: Icons.backspace_outlined,
            semanticLabel: L10n.current.coreDeleteDigit,
            tooltip: L10n.current.coreDeleteHold,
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
const double _keyHeight = 48;
const double _filledKeyHeight = 52;
const double _largeFilledKeyHeight = 48;
const double _largeFilledGap = 4;

/// How long delete is held before a filled pad clears.
const Duration _holdToClear = Duration(milliseconds: 550);

/// The filled keys' figures: 22 sp, never above 30 dp.
const double _filledFigure = 22;
const double _filledFigureMax = 30;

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
          // A key's tap is felt as it goes down, as on a keyboard.
          onTapDown: (_) => AppHaptics.key(),
          onTap: onTap,
          onLongPress: onLongPress,
          customBorder: shape,
          splashFactory: NoSplash.splashFactory,
          highlightColor: context.line.raised,
          hoverColor: Colors.transparent,
          focusColor: context.line.raised,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _keyHeight),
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

/// A key of the filled pad: `surface` fill, `raised` and 0.96 while pressed,
/// and [onHold] after [_holdToClear] (the tap is then cancelled).
class _FilledPadButton extends StatefulWidget {
  final String? label;
  final IconData? icon;
  final String? semanticLabel;
  final String? tooltip;
  final double minHeight;
  final VoidCallback onTap;
  final VoidCallback? onHold;

  const _FilledPadButton({
    super.key,
    this.label,
    this.icon,
    this.semanticLabel,
    this.tooltip,
    required this.minHeight,
    required this.onTap,
    this.onHold,
  });

  @override
  State<_FilledPadButton> createState() => _FilledPadButtonState();
}

class _FilledPadButtonState extends State<_FilledPadButton> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  void _down(TapDownDetails _) {
    AppHaptics.key();
    _press(true);
  }

  /// Hold to clear crossed its point of no return.
  void _hold() {
    AppHaptics.threshold();
    widget.onHold?.call();
  }

  void _up(TapUpDetails _) => _press(false);
  void _cancel() => _press(false);
  void _holdEnd(LongPressEndDetails _) => _press(false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final dark = theme.brightness == Brightness.dark;
    final reduced = AppMotion.isReduced(context);
    final scaler = MediaQuery.textScalerOf(context);
    final content = widget.icon != null
        ? Icon(widget.icon, size: 24, color: ink)
        : Text(
            widget.label!,
            textScaler: TextScaler.linear(
              math.min(scaler.scale(_filledFigure), _filledFigureMax) /
                  _filledFigure,
            ),
            style: AppTypography.figureAt(
              context.appTypography.moneyTitle,
              size: _filledFigure,
              weight: FontWeight.w600,
            ).copyWith(color: ink),
          );
    final onHold = widget.onHold;
    Widget button = RawGestureDetector(
      gestures: {
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (t) => t
                ..onTapDown = _down
                ..onTapUp = _up
                ..onTapCancel = _cancel
                ..onTap = widget.onTap,
            ),
        if (onHold != null)
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(duration: _holdToClear),
                (l) => l
                  ..onLongPress = _hold
                  ..onLongPressEnd = _holdEnd,
              ),
      },
      child: AnimatedScale(
        scale: _pressed && !reduced ? AppMotion.buttonPressedScale : 1,
        duration: reduced ? Duration.zero : AppMotion.micro,
        curve: AppMotion.lineOut,
        // The fill changes at once; only the scale moves.
        child: Container(
          constraints: BoxConstraints(minHeight: widget.minHeight),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _pressed ? line.raised : context.appColors.card,
            borderRadius: BorderRadius.circular(LineShapes.key),
            border: dark ? Border.all(color: line.hair) : null,
          ),
          child: content,
        ),
      ),
    );
    button = Semantics(
      button: true,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      onLongPress: onHold,
      child: button,
    );
    final tooltip = widget.tooltip;
    if (tooltip != null) {
      // Hover only: a touch hold is the key's own (it clears), so the
      // tooltip must not take the long press.
      button = Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        triggerMode: TooltipTriggerMode.manual,
        child: button,
      );
    }
    return button;
  }
}
