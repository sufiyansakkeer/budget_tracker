import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'home_copy.dart';
import 'line_labels.dart';
import '../../../../core/theme/line_type.dart';

/// The end of Home (option A): tomorrow's amount (not when over: the
/// strip's sentence says it), the forecast when it is reliable, and "How
/// it’s worked out". The parts of the
/// budget are named by the money map above it; the change since yesterday
/// is in the working sheet.
class TheSum extends StatelessWidget {
  final SafeToSpendEntity entity;
  final VoidCallback? onWorking;

  const TheSum({super.key, required this.entity, this.onWorking});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final e = entity;
    final tomorrow = e.overToday > 0 ? null : HomeCopy.tomorrowValue(e);
    final bodyMuted = LineType.body.copyWith(color: muted);

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: inReadingOrder([
          if (tomorrow != null)
            MergeSemantics(
              child: _Tomorrow(
                label: Text(HomeCopy.tomorrowLabel, style: bodyMuted),
                value: tomorrow,
                valueStyle: AppTypography.figureAt(
                  type.moneyBody,
                  size: 17,
                  weight: FontWeight.w700,
                ).copyWith(color: ink),
              ),
            ),
          if (HomeCopy.endForecast(e) case final forecast?)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                forecast,
                semanticsLabel: CurrencyFormatter.speechLabel(forecast),
                style: bodyMuted,
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: LineTextLink(
              key: const Key('whyTarget'),
              label: HomeCopy.howWorkedOut,
              onTap: onWorking,
              quiet: true,
            ),
          ),
        ]),
      ),
    );
  }
}

/// "Tomorrow, if nothing more is spent today … About ₹895.23": the value
/// right-aligned beside the words, or on its own line under them when it
/// would take more than half the width (large text).
class _Tomorrow extends StatelessWidget {
  final Widget label;
  final String value;
  final TextStyle valueStyle;

  const _Tomorrow({
    required this.label,
    required this.value,
    required this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    // Tomorrow's figure is set, then fades 0.25 → 1 (spec §5 demos 1, 7).
    final valueText = FadeOnChange(
      changeKey: value,
      from: 0.25,
      child: Text(
        value,
        semanticsLabel: CurrencyFormatter.speechLabel(value),
        style: valueStyle,
        softWrap: false,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            text: value,
            style: DefaultTextStyle.of(context).style.merge(valueStyle),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final wide = painter.width > constraints.maxWidth * 0.5;
        painter.dispose();
        if (wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              label,
              Align(alignment: Alignment.centerRight, child: valueText),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: label),
            const SizedBox(width: 12),
            valueText,
          ],
        );
      },
    );
  }
}

/// A text button: 48 dp tall, underlined 2 dp in `brand` a few dp below the
/// words (spec §1.4, "How it’s worked out", "Try again").
class LineTextLink extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final double offset;
  final EdgeInsets padding;

  /// A plain link: a 1.5 dp `track` underline instead of the 2 dp `brand`
  /// one, which reads as a selected tab (Home's "How it’s worked out").
  final bool quiet;

  const LineTextLink({
    super.key,
    required this.label,
    required this.onTap,
    this.offset = 5,
    this.padding = EdgeInsets.zero,
    this.quiet = false,
  });

  @override
  State<LineTextLink> createState() => _LineTextLinkState();
}

class _LineTextLinkState extends State<LineTextLink> {
  final FocusNode _node = FocusNode(debugLabel: 'text link');

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _tap() {
    _node.requestFocus();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap == null ? null : _tap,
      child: InkWell(
        focusNode: _node,
        onTap: widget.onTap == null ? null : _tap,
        borderRadius: BorderRadius.circular(6),
        highlightColor: line.raised,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.touchTarget,
            minWidth: AppSizes.touchTarget,
          ),
          child: Padding(
            padding: widget.padding,
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.label,
                      style: LineType.action.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: widget.offset - 2),
                    Container(
                      height: widget.quiet ? 1.5 : 2,
                      color: widget.quiet ? line.track : line.brand,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bills could not load (spec §3.1 item 6): a raised pill with a warning,
/// "Bills couldn’t load." and a "Try again" text button; read as an alert
/// with the full sentence.
class BillsUnavailableNotice extends StatelessWidget {
  final VoidCallback? onRetry;

  const BillsUnavailableNotice({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: HomeCopy.noticeAlert,
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        Icon(Icons.warning_rounded, size: 18, color: ink),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            HomeCopy.noticeText,
                            style: LineType.rowTitle.copyWith(color: ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              LineTextLink(
                key: const Key('homeTryAgain'),
                label: HomeCopy.tryAgain,
                onTap: onRetry,
                offset: 4,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A bill no budget sets aside that the line does not show (due today, or
/// the stops could not be built): the existing "Bills not linked" notice in
/// the C4 notice look (a `raised` pill, radius 14), with "Link bills".
class NotLinkedNotice extends StatelessWidget {
  final String message;
  final VoidCallback? onLinkBills;

  const NotLinkedNotice({super.key, required this.message, this.onLinkBills});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      key: const Key('notLinkedNotice'),
      padding: const EdgeInsets.only(top: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: MoneyShape(kind: MoneyShapeKind.branch),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            HomeCopy.notLinkedTitle,
                            style: LineType.rowTitle.copyWith(color: ink),
                          ),
                          Text(
                            message,
                            semanticsLabel: CurrencyFormatter.speechLabel(
                              message,
                            ),
                            style: LineType.body.copyWith(color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (onLinkBills != null)
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: LineTextLink(
                    key: const Key('notLinkedLinkBills'),
                    label: HomeCopy.linkBills,
                    onTap: onLinkBills,
                    offset: 4,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
