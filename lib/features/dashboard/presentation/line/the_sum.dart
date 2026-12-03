import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'home_copy.dart';
import 'line_labels.dart';

/// Below today (spec §3.1 items 7–12): Left in this budget − set aside now
/// = Free to spend, "How it’s worked out", (bills unavailable) the bills
/// not in the sum, the days left, tomorrow (not when over: the strip's
/// sentence says it), and the change since yesterday.
class TheSum extends StatelessWidget {
  final SafeToSpendEntity entity;
  final ({double delta, double yesterdayResult})? change;
  final VoidCallback? onWorking;

  const TheSum({
    super.key,
    required this.entity,
    required this.change,
    this.onWorking,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final e = entity;
    final figure = AppTypography.figureAt(
      type.moneyBody,
      size: 17,
      weight: FontWeight.w800,
    ).copyWith(color: ink, letterSpacing: -0.17);
    final label = TextStyle(fontSize: 13, height: 1.3, color: muted);

    // The sum's figures are set, then fade 0.25 → 1 together when any of
    // them changes (spec §5 demo 1); the words beside them stay.
    final sumKey = (
      HomeCopy.sumLeft(e),
      HomeCopy.sumAside(e),
      HomeCopy.sumFree(e),
    );
    Widget column(String value, String words, {Color? color}) => MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeOnChange(
            changeKey: sumKey,
            from: 0.25,
            child: Text(
              value,
              semanticsLabel: CurrencyFormatter.speechLabel(value),
              style: color == null ? figure : figure.copyWith(color: color),
              softWrap: false,
            ),
          ),
          Text(words, style: label),
        ],
      ),
    );

    final tomorrow = e.overToday > 0 ? null : HomeCopy.tomorrowValue(e);
    final c = change;
    final changeLine = c == null
        ? null
        : HomeCopy.change(
            delta: c.delta,
            yesterdayResult: c.yesterdayResult,
            yesterday: e.today.dateOnly.addDays(-1),
            currency: e.currency,
          );
    final bodyMuted = TextStyle(fontSize: 14, height: 1.45, color: muted);

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: inReadingOrder([
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: line.hair)),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                key: const Key('theSum'),
                container: true,
                explicitChildNodes: true,
                label: HomeCopy.sumLabel,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    column(HomeCopy.sumLeft(e), HomeCopy.sumLeftLabel),
                    column(HomeCopy.sumAside(e), HomeCopy.sumAsideLabel),
                    column(
                      HomeCopy.sumFree(e),
                      HomeCopy.sumFreeLabel,
                      color: line.brandInk,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: LineTextLink(
              key: const Key('whyTarget'),
              label: HomeCopy.howWorkedOut,
              onTap: onWorking,
            ),
          ),
          if (!e.commitmentsAvailable)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: MergeSemantics(
                  child: Row(
                    children: [
                      const MoneyShape(kind: MoneyShapeKind.branch),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          HomeCopy.billsNotInSum,
                          style: TextStyle(fontSize: 15, color: ink),
                        ),
                      ),
                      Text(
                        HomeCopy.unavailable,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Text(HomeCopy.daysLeft(e), style: bodyMuted),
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
          if (c != null)
            Padding(
              key: const Key('changeLine'),
              padding: const EdgeInsets.only(top: 6),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        c.delta < 0
                            ? Icons.south_east_rounded
                            : Icons.north_east_rounded,
                        size: 15,
                        color: ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 34 * 13),
                        child: Text(
                          changeLine!,
                          semanticsLabel: CurrencyFormatter.speechLabel(
                            changeLine,
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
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

  const LineTextLink({
    super.key,
    required this.label,
    required this.onTap,
    this.offset = 5,
    this.padding = EdgeInsets.zero,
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
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: widget.offset - 2),
                    Container(height: 2, color: line.brand),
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
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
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
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
                          ),
                          Text(
                            message,
                            semanticsLabel: CurrencyFormatter.speechLabel(
                              message,
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: muted,
                            ),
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
