import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'home_copy.dart';
import 'line_copy.dart';
import 'line_labels.dart';
import '../../../../core/theme/line_type.dart';

/// The end of Home (the spec): "Tomorrow and every day after, about", then
/// the trade in two figures, "If nothing more today ₹895.23" and "With ₹100
/// more today ₹890.47" (not when over: the share sentence under the map
/// says it), the forecast when it is reliable, and "How it’s worked out".
/// The label says the figure holds for every later day and the second row
/// shows what spending more today does to it, so no sentence explains the
/// rule. A 2 dp rule above it closes the page.
class TheSum extends StatelessWidget {
  final SafeToSpendEntity entity;
  final VoidCallback? onWorking;

  /// A tablet's working beside it (the spec's tablet Home): Tomorrow's
  /// figure and its condition only, without the ₹100 row (the working
  /// beside it shows the sum), and no "How it’s worked out" link.
  final bool condition;

  const TheSum({
    super.key,
    required this.entity,
    this.onWorking,
    this.condition = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final e = entity;
    final tomorrow = e.overToday > 0 ? null : e.tomorrowIfNoMoreSpending;
    final per = tomorrow == null || condition ? null : HomeCopy.perMore(e);
    final more = per == null
        ? null
        : HomeCopy.tomorrowWithMoreAmount(e, per.step);
    final bodyMuted = LineType.body.copyWith(color: muted);
    final value = tomorrow == null
        ? null
        : LineCopy.safeFull(tomorrow, e.currency);
    final moreValue = more == null ? null : LineCopy.safeFull(more, e.currency);

    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: ink, width: 2)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: inReadingOrder([
              if (value != null) ...[
                Semantics(
                  header: true,
                  child: Text(
                    HomeCopy.tomorrowAbout,
                    key: const Key('tomorrowLabel'),
                    style: LineType.word.copyWith(color: ink),
                  ),
                ),
                const SizedBox(height: 4),
                _TradeRow(
                  key: const Key('tomorrowLine'),
                  label: HomeCopy.tomorrowIfNothingMore,
                  value: value,
                  labelStyle: LineType.rowTitle.copyWith(color: ink),
                  valueStyle: AppTypography.figureAt(
                    type.moneyBody,
                    size: 24,
                    weight: FontWeight.w800,
                  ).copyWith(color: ink, letterSpacing: -0.36),
                ),
                if (per != null && moreValue != null) ...[
                  Divider(height: 1, thickness: 1, color: context.line.hair),
                  _TradeRow(
                    key: const Key('tomorrowWithMore'),
                    label: HomeCopy.tomorrowWithMore(per.step, e.currency),
                    value: moreValue,
                    labelStyle: LineType.rowTitle.copyWith(
                      fontWeight: FontWeight.w500,
                      color: muted,
                    ),
                    valueStyle: AppTypography.figureAt(
                      type.moneyBody,
                      size: 17,
                      weight: FontWeight.w800,
                    ).copyWith(color: ink),
                  ),
                ],
              ],
              if (HomeCopy.endForecast(e) case final forecast?)
                Padding(
                  padding: EdgeInsets.only(top: value == null ? 0 : 10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 34 * 14),
                    child: Text(
                      forecast,
                      semanticsLabel: CurrencyFormatter.speechLabel(forecast),
                      style: bodyMuted,
                    ),
                  ),
                ),
              if (!condition)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LineTextLink(
                    key: const Key('whyTarget'),
                    label: HomeCopy.howWorkedOut,
                    onTap: onWorking,
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// One of Tomorrow's two figures: its label at the start, the figure at
/// the end, at least 44 dp tall; the two wrap onto two lines when large
/// text leaves no room beside each other. Read as one phrase ("If nothing
/// more today, ₹895.23"). Only the figure fades 0.25 → 1 when it changes
/// (spec §5 demos 1, 7), the new value set at once, so a screen reader only
/// ever hears the whole new figure.
class _TradeRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle labelStyle;
  final TextStyle valueStyle;

  const _TradeRow({
    super.key,
    required this.label,
    required this.value,
    required this.labelStyle,
    required this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 4,
            children: [
              Text(
                label,
                semanticsLabel: CurrencyFormatter.speechLabel(label),
                style: labelStyle,
              ),
              FadeOnChange(
                changeKey: value,
                from: 0.25,
                child: Text(
                  value,
                  semanticsLabel: CurrencyFormatter.speechLabel(value),
                  softWrap: false,
                  style: valueStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A text button: 48 dp tall, underlined 2 dp in `brand` a few dp below the
/// words (spec §1.4, "How it’s worked out", "Try again").
class LineTextLink extends StatefulWidget {
  final String label;

  /// Before the words, not underlined ("+ Lend").
  final IconData? icon;

  /// What a screen reader says instead of [label].
  final String? semanticLabel;
  final VoidCallback? onTap;
  final double offset;
  final EdgeInsetsGeometry padding;

  const LineTextLink({
    super.key,
    required this.label,
    this.icon,
    this.semanticLabel,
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
      label: widget.semanticLabel ?? widget.label,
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
              child: _withIcon(
                context,
                IntrinsicWidth(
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
                      Container(height: 2, color: line.brand),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _withIcon(BuildContext context, Widget words) {
    final icon = widget.icon;
    if (icon == null) return words;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: AppSizes.inlineIcon(context, 18),
          color: Theme.of(context).colorScheme.onSurface,
        ),
        const SizedBox(width: 6),
        Flexible(child: words),
      ],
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
    final large = AppSizes.isLargeText(context);
    final sentence = Semantics(
      container: true,
      liveRegion: true,
      label: HomeCopy.noticeAlert,
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: large
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.warning_rounded,
              size: large ? AppSizes.inlineIcon(context, 18) : 18,
              color: ink,
            ),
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
    );
    final link = LineTextLink(
      key: const Key('homeTryAgain'),
      label: HomeCopy.tryAgain,
      onTap: onRetry,
      offset: 4,
      padding: large
          ? const EdgeInsetsDirectional.only(end: 10)
          : const EdgeInsets.symmetric(horizontal: 10),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: 12,
            end: 4,
            top: large ? 10 : 0,
          ),
          // At large text "Try again" takes its own line under the
          // sentence, so neither is squeezed into a narrow column.
          child: large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [sentence, link],
                )
              : Row(
                  children: [
                    Expanded(child: sentence),
                    link,
                  ],
                ),
        ),
      ),
    );
  }
}

/// A bill no budget sets aside that the line does not show (due today, or
/// the stops could not be built): the existing "Bills not linked" notice in
/// the notice look (a `raised` pill, radius 14), with "Link bills".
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
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 0),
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
                  padding: const EdgeInsetsDirectional.only(start: 24),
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
