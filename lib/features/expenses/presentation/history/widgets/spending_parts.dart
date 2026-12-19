import 'package:flutter/material.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/dates/calendar_dates.dart';
import '../../../../../core/dates/date_range_format.dart';
import '../../../../../core/theme/line_tokens.dart';
import '../../../../../core/theme/line_type.dart';
import '../../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../../plan/presentation/pages/plan_screen.dart'
    show PlanTabIndicator;
import '../../../../../l10n/l10n.dart';
import '../activity_copy.dart';
import '../spending_view.dart';

/// Spending's two tabs, By day and By category, drawn like Plan's: 48 dp,
/// the selected one `fg` 700 over a 4 dp `brand` bar ([PlanTabIndicator]),
/// the other `muted` 600. When both labels don't fit side by side (large
/// text) the tabs scroll instead of cutting a label.
class SpendingTabs extends StatelessWidget {
  final TabController controller;

  const SpendingTabs({super.key, required this.controller});

  /// Room each side of a label.
  static const double labelPadding = 12;

  static bool _fit(BuildContext context, TextStyle style, double width) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final each = width / SpendingView.values.length;
    for (final view in SpendingView.values) {
      final painter = TextPainter(
        text: TextSpan(text: view.label, style: base),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      if (w + labelPadding * 2 > each) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = context.line;
    final label = (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
      fontSize: 15,
      letterSpacing: 0,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final fits = _fit(
          context,
          label.copyWith(fontWeight: FontWeight.w700),
          constraints.maxWidth - 24,
        );
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: TabBar(
            key: const Key('spendingTabs'),
            controller: controller,
            isScrollable: !fits,
            tabAlignment: fits ? TabAlignment.fill : TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            labelPadding: const EdgeInsets.symmetric(horizontal: labelPadding),
            indicator: PlanTabIndicator(color: line.brand),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: line.hair,
            dividerHeight: 1,
            labelColor: scheme.onSurface,
            unselectedLabelColor: scheme.onSurfaceVariant,
            labelStyle: label.copyWith(fontWeight: FontWeight.w700),
            unselectedLabelStyle: label.copyWith(fontWeight: FontWeight.w600),
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? line.raised
                  : Colors.transparent,
            ),
            tabs: [
              for (final view in SpendingView.values)
                Tab(
                  key: Key('spendingTab_${view.id}'),
                  height: 48,
                  text: view.label,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// "Day by day", folded above the list: one 48 dp button with the days
/// that went over in words ("Over on 1 and 3 Dec") and a chevron; open, it
/// shows [child] (the chart and its table).
///
/// It opens over 200 ms on [AppMotion.lineOut] and closes over 160 ms on
/// [AppMotion.lineIn], clipping and fading, and turns round when tapped
/// mid-way; reduced motion opens and closes at once. The chart is only
/// built while open.
class DayByDayFold extends StatefulWidget {
  final bool open;
  final ValueChanged<bool> onChanged;

  /// What the closed fold says about the days ([DayByDayFold.overDays]).
  final String summary;
  final Widget child;

  const DayByDayFold({
    super.key,
    required this.open,
    required this.onChanged,
    required this.summary,
    required this.child,
  });

  /// "Over on 1 and 3 Dec", "Over on 30 Nov and 1 Dec", "Over on 6 days",
  /// or "Not over on any day so far". Today is still going, so it is left
  /// out.
  static String overDays(Iterable<DayTarget> days, DateTime? today) {
    final over = [
      for (final d in days)
        if (d.result < 0 &&
            (today == null || calendarDaysBetween(d.date, today) != 0))
          d.date,
    ]..sort();
    final t = L10n.current;
    if (over.isEmpty) return t.spendingNotOverYet;
    if (over.length > 4) return t.spendingOverOnDays(over.length);
    final oneMonth = over.every(
      (d) => d.year == over.last.year && d.month == over.last.month,
    );
    final names = [
      for (var i = 0; i < over.length; i++)
        oneMonth && i < over.length - 1
            ? '${over[i].day}'
            : AppDates.dayMonth(over[i]),
    ];
    return t.spendingOverOn(ActivityCopy.and(names));
  }

  @override
  State<DayByDayFold> createState() => _DayByDayFoldState();
}

class _DayByDayFoldState extends State<DayByDayFold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fold = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
    duration: AppMotion.standard,
    reverseDuration: AppMotion.crossFade,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _fold,
    curve: AppMotion.lineOut,
    reverseCurve: AppMotion.lineIn,
  );

  @override
  void didUpdateWidget(covariant DayByDayFold old) {
    super.didUpdateWidget(old);
    if (widget.open == old.open) return;
    if (AppMotion.isReduced(context)) {
      _fold.value = widget.open ? 1 : 0;
    } else if (widget.open) {
      _fold.forward();
    } else {
      _fold.reverse();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _fold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final open = widget.open;
    final button = Semantics(
      button: true,
      expanded: open,
      label: context.l10n.spendingDayByDayLabel(widget.summary),
      excludeSemantics: true,
      onTap: () => widget.onChanged(!open),
      child: InkWell(
        key: const Key('dayByDayFold'),
        onTap: () => widget.onChanged(!open),
        splashFactory: NoSplash.splashFactory,
        highlightColor: line.raised,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.l10n.spendingDayByDay,
                        style: LineType.rowTitle.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      Text(
                        widget.summary,
                        style: LineType.meta.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                RotationTransition(
                  turns: Tween<double>(begin: 0, end: 0.5).animate(_curve),
                  child: Icon(Icons.expand_more_rounded, size: 20, color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: line.hair)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          button,
          AnimatedBuilder(
            animation: _fold,
            builder: (context, child) => _fold.isDismissed
                ? const SizedBox.shrink()
                : ClipRect(
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      heightFactor: _curve.value,
                      child: child,
                    ),
                  ),
            child: FadeTransition(
              opacity: _curve,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
