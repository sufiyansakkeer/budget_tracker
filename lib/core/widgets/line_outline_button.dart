import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../theme/line_tokens.dart';
import 'change_motion.dart';

/// The outline button (spec §1.4): 48 dp tall, fully round, a 1.5 dp `fg`
/// border, 15/700 `fg` words with an 18 dp icon. Pressed it fills `raised`
/// and settles to 0.96 over 120 ms (instant with reduced motion). Disabled,
/// words, icon and border all drop to 38 %.
///
/// Every screen keeps one filled action (the + in the dock); the actions
/// inside Plan's tabs ("Add bill", "Settle up", "New tab", "Edit budget")
/// are these.
class LineOutlineButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// What a screen reader says instead of [label], when several buttons
  /// share one ("Settle up, Ravi’s canteen").
  final String? semanticLabel;

  /// Cross-fades a changed [label] ([FadeSwap], 160 ms) instead of
  /// swapping it in one frame: for a label that carries a figure
  /// ("Settle up ₹1,240").
  final bool fadeLabel;

  /// Set to [TextAlign.center] where a long label can take two lines.
  final TextAlign? labelAlign;

  const LineOutlineButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.semanticLabel,
    this.fadeLabel = false,
    this.labelAlign,
  });

  @override
  State<LineOutlineButton> createState() => _LineOutlineButtonState();
}

class _LineOutlineButtonState extends State<LineOutlineButton> {
  bool _pressed = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final line = context.line;
    final reduced = AppMotion.isReduced(context);
    final style =
        OutlinedButton.styleFrom(
          foregroundColor: ink,
          disabledForegroundColor: ink.withValues(alpha: 0.38),
          minimumSize: const Size(AppSizes.touchTarget, AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const StadiumBorder(),
          textStyle: (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          splashFactory: NoSplash.splashFactory,
        ).copyWith(
          // Disabled (a retry in flight): the border dims with the words,
          // so the whole button reads as not tappable.
          side: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? BorderSide(color: ink.withValues(alpha: 0.38), width: 1.5)
                : s.contains(WidgetState.focused)
                ? BorderSide(color: line.focus, width: LineShapes.focusWidth)
                : BorderSide(color: ink, width: 1.5),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed) ? line.raised : null,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        );
    Widget label = Text(
      widget.label,
      semanticsLabel: widget.semanticLabel,
      textAlign: widget.labelAlign,
    );
    if (widget.fadeLabel) {
      label = FadeSwap(
        swapKey: widget.label,
        alignment: AlignmentDirectional.centerStart,
        child: label,
      );
    }
    final button = widget.icon == null
        ? OutlinedButton(
            onPressed: widget.onPressed,
            style: style,
            child: label,
          )
        : OutlinedButton.icon(
            onPressed: widget.onPressed,
            style: style,
            icon: Icon(widget.icon, size: 18),
            label: label,
          );
    return Listener(
      onPointerDown: (_) => _press(true),
      onPointerUp: (_) => _press(false),
      onPointerCancel: (_) => _press(false),
      child: AnimatedScale(
        scale: _pressed && !reduced && widget.onPressed != null ? 0.96 : 1,
        duration: reduced ? Duration.zero : AppMotion.micro,
        curve: AppMotion.lineOut,
        child: button,
      ),
    );
  }
}
