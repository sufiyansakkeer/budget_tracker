import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_track.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../domain/services/loan_ledger.dart';
import '../loan_copy.dart';

/// [words] in [style], its loud part in [loud].
class LoudText extends StatelessWidget {
  final LoudWords words;
  final TextStyle style;
  final TextStyle loud;
  final TextAlign? textAlign;

  const LoudText(
    this.words, {
    super.key,
    required this.style,
    required this.loud,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    // At large text a date never breaks across lines.
    final text = AppSizes.isLargeText(context)
        ? AppDates.keepTogether(words.text)
        : words.text;
    final stressed = words.loud;
    final at = stressed == null ? -1 : text.indexOf(stressed);
    if (at < 0) return Text(text, style: style, textAlign: textAlign);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, at)),
          TextSpan(text: stressed, style: loud),
          TextSpan(text: text.substring(at + stressed!.length)),
        ],
      ),
      style: style,
      textAlign: textAlign,
    );
  }
}

/// How much of a loan is repaid: an outlined 10 dp bar that fills as money
/// comes back. The words beside it carry the figures.
class LoanBar extends StatelessWidget {
  final LoanLedger ledger;

  const LoanBar(this.ledger, {super.key});

  @override
  Widget build(BuildContext context) {
    final ink = context.line.spent;
    return ExcludeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: ink, width: 1.5),
        ),
        child: AppTrack(
          value: ledger.repaidShare,
          color: ink,
          trackColor: Colors.transparent,
          height: 10,
        ),
      ),
    );
  }
}

/// Fades its child in once, when it mounts after the page has settled: a
/// loan just added, or a row a filter brings back. The rows around it glide
/// to make room. With reduced motion it is simply there.
class LoanArrival extends StatefulWidget {
  /// Whether this one arrives; read once, on mount.
  final bool animate;
  final Widget child;

  const LoanArrival({super.key, required this.animate, required this.child});

  @override
  State<LoanArrival> createState() => _LoanArrivalState();
}

class _LoanArrivalState extends State<LoanArrival>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
    value: widget.animate ? 0 : 1,
  );
  late final CurvedAnimation _opacity = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
  );
  bool _begun = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    if (AppMotion.isReduced(context) || !TickerMode.of(context)) {
      _c.value = 1;
    } else if (widget.animate) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}

/// A part of a row that is there only sometimes: one that comes later
/// fades in at its place. Takes no room while [child] is null.
class LoanSometimes extends StatefulWidget {
  final Widget? child;

  const LoanSometimes({super.key, required this.child});

  @override
  State<LoanSometimes> createState() => _LoanSometimesState();
}

class _LoanSometimesState extends State<LoanSometimes> {
  bool _arrives = false;

  @override
  void didUpdateWidget(LoanSometimes old) {
    super.didUpdateWidget(old);
    if (old.child == null && widget.child != null) _arrives = true;
  }

  @override
  Widget build(BuildContext context) => switch (widget.child) {
    null => const SizedBox.shrink(),
    final child => LoanArrival(animate: _arrives, child: child),
  };
}

/// One piece of a list that changes in place: it glides when [token]
/// changes and moves it, and fades in when it [arrives] later.
class LoanMoving extends StatelessWidget {
  final Object token;
  final bool arrives;
  final Widget child;

  const LoanMoving({
    super.key,
    required this.token,
    required this.arrives,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Glide(
    token: token,
    child: LoanArrival(animate: arrives, child: child),
  );
}

/// A tappable row: pressed it settles to 98 % over a soft fill, and a
/// screen reader hears [semantics] as one button.
class LoanPressRow extends StatefulWidget {
  final String semantics;
  final VoidCallback? onTap;
  final Widget child;

  const LoanPressRow({
    super.key,
    required this.semantics,
    required this.onTap,
    required this.child,
  });

  @override
  State<LoanPressRow> createState() => _LoanPressRowState();
}

class _LoanPressRowState extends State<LoanPressRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.onTap != null,
    label: widget.semantics,
    excludeSemantics: true,
    onTap: widget.onTap,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (v) => setState(() => _pressed = v),
        splashFactory: NoSplash.splashFactory,
        highlightColor: context.line.raised,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedScale(
          scale: _pressed && !AppMotion.isReduced(context)
              ? AppMotion.pressedScale
              : 1,
          duration: AppMotion.respectReducedMotion(context, AppMotion.micro),
          curve: AppMotion.lineOut,
          child: widget.child,
        ),
      ),
    ),
  );
}

/// The amount style of a loan's rows: 16/800, tabular.
TextStyle loanAmountStyle(BuildContext context, {double size = 16}) =>
    AppTypography.figureAt(
      context.appTypography.moneyBody,
      size: size,
      weight: FontWeight.w800,
    ).copyWith(color: Theme.of(context).colorScheme.onSurface);

/// Words over an end-aligned amount; at large text the amount goes under
/// the words.
class LoanWordsAndAmount extends StatelessWidget {
  final Widget words;
  final Widget amount;

  const LoanWordsAndAmount({
    super.key,
    required this.words,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) => AppSizes.isLargeText(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [words, amount],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: words),
            const SizedBox(width: 12),
            amount,
          ],
        );
}
