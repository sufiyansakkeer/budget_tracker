import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../domain/entities/pay_later_tab.dart';
import 'tab_branch_line.dart';
import 'tab_visuals.dart';
import '../../../../l10n/l10n.dart';

/// One answer in the tab form's Settle up list (spec: the common rhythms,
/// each with its next date): a radio, the rhythm and the date it gives.
/// With [more] it is "Something else", a button that opens a sheet, with a
/// chevron instead of a selected state.
class SettleRhythmRow extends StatelessWidget {
  final String title;
  final String sub;
  final bool selected;
  final bool more;

  /// The first row has no hairline above it.
  final bool first;
  final VoidCallback onTap;

  const SettleRhythmRow({
    super.key,
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
    this.more = false,
    this.first = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: line.hair)),
      ),
      child: Semantics(
        inMutuallyExclusiveGroup: more ? null : true,
        checked: more ? null : selected,
        button: more,
        label: title,
        value: CurrencyFormatter.forSpeech(sub),
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          highlightColor: line.raised,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: _Radio(selected: selected && !more),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: LineType.rowTitle.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(sub, style: LineType.meta.copyWith(color: muted)),
                      ],
                    ),
                  ),
                  if (more) ...[
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A 22 dp radio: a 2 dp `track` ring, or a 7 dp `fg` ring when selected.
/// The fill changes at once (spec: the radio fill is instant).
class _Radio extends StatelessWidget {
  final bool selected;

  const _Radio({required this.selected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.scaffoldBackgroundColor,
        border: Border.all(
          color: selected ? theme.colorScheme.onSurface : context.line.track,
          width: selected ? 7 : 2,
        ),
      ),
    );
  }
}

/// The tab as Plan → Pay later will draw it (spec §3.6): its header (icon,
/// name, "Food and dining, settles every 15 days") and the stop its branch
/// ends at, the settle-up with its date (and what is owed, when editing),
/// or the dashed "Owed, no settle-up day".
class TabBranchPreview extends StatelessWidget {
  final String name;
  final PayLaterTabCategory category;

  /// "Food and dining, settles every 15 days".
  final String kind;

  /// The stop the branch ends at ([BranchRow.isEnd]).
  final BranchRow end;

  const TabBranchPreview({
    super.key,
    required this.name,
    required this.category,
    required this.kind,
    required this.end,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final type = context.appTypography;
    final label = CurrencyFormatter.forSpeech(
      end.value.isEmpty
          ? _t.payLaterPreview(name, kind, end.title, end.subtitle)
          : _t.payLaterPreviewValue(
              name,
              kind,
              end.title,
              end.subtitle,
              end.value,
            ),
    );
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: line.hair)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        child: Icon(
                          tabCategoryIcon(category),
                          size: 22,
                          color: ink,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: LineType.rowTitle.copyWith(color: ink),
                            ),
                            Text(
                              kind,
                              style: LineType.meta.copyWith(color: muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // The branch: a 3 dp `spent` line from under the icon
                  // down to the stop's middle.
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ElbowPainter(
                        color: line.spent,
                        rtl: Directionality.of(context) == TextDirection.rtl,
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 2,
                    top: 0,
                    bottom: 0,
                    width: 19,
                    child: Center(
                      child: BranchDot(
                        mark: end.mark,
                        size: 19,
                        overdue: end.overdue,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 36,
                        top: 6,
                        bottom: 6,
                      ),
                      child: AppFadeSwap(
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          key: ValueKey(
                            '${end.mark}|${end.title}|${end.subtitle}|'
                            '${end.value}',
                          ),
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    end.title,
                                    style: LineType.rowTitle.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                  Text(
                                    end.subtitle,
                                    style: LineType.meta.copyWith(
                                      color: end.overdue ? line.over : muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (end.value.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Text(
                                end.value,
                                style: AppTypography.figureAt(
                                  type.moneyBody,
                                  size: 17,
                                  weight: FontWeight.w800,
                                ).copyWith(color: ink),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The 3 dp line from just under the header icon (18 dp above the stop
/// row) down to the stop's middle, 10 dp in from the start (under the
/// icon's middle).
class _ElbowPainter extends CustomPainter {
  final Color color;
  final bool rtl;

  const _ElbowPainter({required this.color, required this.rtl});

  @override
  void paint(Canvas canvas, Size size) {
    const start = 10.0;
    final left = rtl ? size.width - start - 3 : start;
    canvas.drawRect(
      Rect.fromLTRB(left, -18, left + 3, size.height / 2),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ElbowPainter old) => old.color != color || old.rtl != rtl;
}

/// A row with a bold title and a muted line under it, a hairline above,
/// at least 64 dp: the locked currency ("Fixed: this tab has purchases.")
/// and the like.
class TabFormInfoRow extends StatelessWidget {
  final String title;
  final String sub;
  final IconData? icon;

  const TabFormInfoRow({
    super.key,
    required this.title,
    required this.sub,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.line.hair)),
      ),
      child: MergeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: LineType.rowTitle.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        sub,
                        semanticsLabel: CurrencyFormatter.speechLabel(sub),
                        style: LineType.meta.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 12),
                  ExcludeSemantics(child: Icon(icon, size: 18, color: muted)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Remind me row (spec): a switch whose line names the reminder's day,
/// or, turned off, says why there is nothing to remind about.
class TabReminderRow extends StatelessWidget {
  final bool value;
  final String sub;

  /// Null disables the switch ([sub] then says why).
  final ValueChanged<bool>? onChanged;

  const TabReminderRow({
    super.key,
    required this.value,
    required this.sub,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.line.hair)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Center(
          child: SwitchListTile(
            key: const Key('tabReminderSwitch'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              _t.payLaterRemindMe,
              style: LineType.rowTitle.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            subtitle: Text(
              sub,
              style: LineType.meta.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            value: value,
            onChanged: onChanged == null
                ? null
                : (v) {
                    AppHaptics.toggle(v);
                    onChanged!(v);
                  },
          ),
        ),
      ),
    );
  }
}

/// The Type chips on one scrolling row from edge to edge (spec): the row
/// fades at its end while more chips lie that way, and the picked chip is
/// scrolled clear of the fade when the form opens.
class TabTypeChips extends StatefulWidget {
  final PayLaterTabCategory selected;
  final ValueChanged<PayLaterTabCategory> onSelected;
  final String Function(PayLaterTabCategory) labelOf;

  /// The page's side padding: the row starts and ends at the screen edge,
  /// its first chip lined up with the fields above.
  final double startPadding;
  final double endPadding;

  const TabTypeChips({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    required this.startPadding,
    required this.endPadding,
  });

  @override
  State<TabTypeChips> createState() => _TabTypeChipsState();
}

class _TabTypeChipsState extends State<TabTypeChips> {
  static const double _fade = 64;
  final _controller = ScrollController();
  final _selectedKey = GlobalKey();
  bool _moreAfter = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateFade);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _revealSelected();
      _updateFade();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateFade() {
    if (!_controller.hasClients) return;
    final more = _controller.position.extentAfter > 0.5;
    if (more != _moreAfter) setState(() => _moreAfter = more);
  }

  /// Scrolls the picked chip clear of the end fade, never past the row's
  /// start.
  void _revealSelected() {
    final chip = _selectedKey.currentContext?.findRenderObject() as RenderBox?;
    final row = context.findRenderObject() as RenderBox?;
    if (chip == null || row == null || !_controller.hasClients) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final chipLeft = chip.localToGlobal(Offset.zero, ancestor: row).dx;
    final chipRight = chipLeft + chip.size.width;
    final width = row.size.width;
    final double past = rtl ? (_fade - chipLeft) : chipRight - (width - _fade);
    final double room = rtl
        ? (width - widget.startPadding) - chipRight
        : chipLeft - widget.startPadding;
    final d = past < room ? past : room;
    if (d <= 0) return;
    final position = _controller.position;
    _controller.jumpTo(
      (position.pixels + d).clamp(0.0, position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final row = SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsetsDirectional.only(
        start: widget.startPadding,
        end: widget.endPadding,
      ),
      child: Row(
        children: [
          for (final (i, c) in PayLaterTabCategory.values.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            KeyedSubtree(
              key: c == widget.selected ? _selectedKey : null,
              child: ChoiceChip(
                key: Key('tabCategory_${c.key}'),
                selected: c == widget.selected,
                showCheckmark: false,
                avatar: Icon(
                  tabCategoryIcon(c),
                  size: 18,
                  color: AppTheme.chipInk(
                    context,
                    selected: c == widget.selected,
                  ),
                ),
                label: Text(widget.labelOf(c)),
                onSelected: (_) => widget.onSelected(c),
              ),
            ),
          ],
        ],
      ),
    );
    // Always a mask, so the scroll view keeps its place when the fade
    // comes and goes; with nothing more that way it is fully opaque.
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        final stop = rect.width <= _fade ? 0.0 : 1 - _fade / rect.width;
        return LinearGradient(
          begin: rtl ? Alignment.centerRight : Alignment.centerLeft,
          end: rtl ? Alignment.centerLeft : Alignment.centerRight,
          colors: [
            Colors.black,
            Colors.black,
            _moreAfter ? Colors.transparent : Colors.black,
          ],
          stops: [0, stop, 1],
        ).createShader(rect);
      },
      child: row,
    );
  }
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
