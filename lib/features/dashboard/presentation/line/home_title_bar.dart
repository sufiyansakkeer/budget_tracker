import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import 'home_copy.dart';

/// Home's first line: the active budget's name, "2 budgets" when there are
/// more running today, and ▾, as one button that opens the budget switcher;
/// today's date at the other end. It replaces the row of budget chips,
/// which cut the second chip off at the screen's edge. The other budgets'
/// amounts a day are in the switcher.
class HomeTitleBar extends StatefulWidget {
  final String budgetName;

  /// Budgets running today, the active one included.
  final int budgetCount;
  final DateTime today;

  /// Opens the switcher. Null when there is no budget to switch to: the
  /// name is then a plain heading ("No budget yet").
  final VoidCallback? onOpen;

  /// Said instead of "{name}, one of {n} budgets. Switch budget".
  final String? semanticsLabel;

  const HomeTitleBar({
    super.key,
    required this.budgetName,
    required this.budgetCount,
    required this.today,
    required this.onOpen,
    this.semanticsLabel,
  });

  @override
  State<HomeTitleBar> createState() => _HomeTitleBarState();
}

class _HomeTitleBarState extends State<HomeTitleBar> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    final n = widget.budgetCount;
    const shape = StadiumBorder();
    final nameStyle = LineType.word.copyWith(
      fontWeight: FontWeight.w700,
      color: ink,
    );
    final countStyle = LineType.meta.copyWith(
      fontWeight: FontWeight.w600,
      color: muted,
    );
    // At large text the name may take two lines, with ▾ after its last
    // word, and "2 budgets" moves onto the date line.
    final large = AppSizes.isLargeText(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // "2 budgets" gives way to the name: shown only when the name, the
        // count and ▾ fit on one line (the label still says the count).
        final showCount =
            !large &&
            n > 1 &&
            _width(context, widget.budgetName, nameStyle) +
                    _width(context, HomeCopy.budgetCount(n), countStyle) +
                    _chrome <=
                constraints.maxWidth;
        return _bar(
          context,
          shape,
          reduced,
          line,
          n,
          nameStyle: nameStyle,
          countStyle: countStyle,
          showCount: showCount,
          large: large,
        );
      },
    );
  }

  /// The button's padding (12 + 10), the gaps (6 + 4) and ▾ (20).
  static const double _chrome = 52;

  static double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  Widget _bar(
    BuildContext context,
    ShapeBorder shape,
    bool reduced,
    LineTokens line,
    int n, {
    required TextStyle nameStyle,
    required TextStyle countStyle,
    required bool showCount,
    required bool large,
  }) {
    final dateStyle = LineType.body.copyWith(
      fontWeight: FontWeight.w600,
      color: countStyle.color,
    );
    final date = AppDates.weekdayMonth(widget.today);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          // The button's padding sits outside the page's start edge, so the
          // name lines up with everything under it.
          if (widget.onOpen == null)
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                child: Semantics(
                  header: true,
                  child: Text(widget.budgetName, style: nameStyle),
                ),
              ),
            )
          else
            Transform.translate(
              offset: Offset(
                Directionality.of(context) == TextDirection.rtl ? 12 : -12,
                0,
              ),
              child: Semantics(
                button: true,
                label:
                    widget.semanticsLabel ??
                    HomeCopy.titleBarSemantics(widget.budgetName, n),
                excludeSemantics: true,
                onTap: widget.onOpen,
                child: AnimatedScale(
                  scale: _pressed && !reduced ? 0.97 : 1,
                  duration: reduced ? Duration.zero : AppMotion.micro,
                  curve: AppMotion.lineOut,
                  child: Material(
                    type: MaterialType.transparency,
                    shape: shape,
                    child: InkWell(
                      key: const Key('homeTitleBar'),
                      onTap: widget.onOpen,
                      onHighlightChanged: (v) => setState(() => _pressed = v),
                      customBorder: shape,
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: line.raised,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSizes.touchTarget,
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            12,
                            0,
                            10,
                            0,
                          ),
                          child: large
                              ? _wrappingName(context, nameStyle, countStyle)
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        widget.budgetName,
                                        overflow: TextOverflow.ellipsis,
                                        style: nameStyle,
                                      ),
                                    ),
                                    if (showCount) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        HomeCopy.budgetCount(n),
                                        style: countStyle,
                                      ),
                                    ],
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.expand_more_rounded,
                                      size: 20,
                                      color: countStyle.color,
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Text(
            large && n > 1 ? '$date · ${HomeCopy.budgetCount(n)}' : date,
            style: dateStyle,
          ),
        ],
      ),
    );
  }

  /// The name over at most two lines, cut only after the second, with ▾
  /// after its last word, sized with the text (up to 24 dp).
  Widget _wrappingName(
    BuildContext context,
    TextStyle nameStyle,
    TextStyle countStyle,
  ) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: widget.budgetName),
          // A no-break space keeps ▾ with the last word.
          const TextSpan(text: '\u00A0'),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(
              Icons.expand_more_rounded,
              size: AppSizes.inlineIcon(context, 20),
              color: countStyle.color,
            ),
          ),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: nameStyle,
    );
  }
}
