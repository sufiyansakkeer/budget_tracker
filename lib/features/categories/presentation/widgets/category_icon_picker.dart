import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/category_icons/category_glyph.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../l10n/l10n.dart';
import '../../../expenses/presentation/widgets/category_visuals.dart';
import '../../domain/entities/category_catalog.dart';
import '../../domain/services/category_icon_matcher.dart';

/// The icon a category takes, chosen from every icon in the set, each
/// listed once (spec: one radio group). The icons that fit [name] come
/// first, under "Fits “…”"; the kinds follow without them. [query] (the
/// Find field) narrows the group to the icons whose name or words match.
///
/// One tab stop: the checked icon, else the first. Arrow keys walk the
/// whole group and check as they go, Home and End jump to its ends. A tap
/// presses the cell to 0.96 over 160 ms and swaps it to the solid at once
/// (spec §5 demo 3); keys move without the press. When the icons that fit
/// change, they fade up (opacity and 6 dp, 160 ms, 30 ms apart). Reduced
/// motion: every change is instant.
class CategoryIconPicker extends StatefulWidget {
  /// The category's name as typed so far.
  final String name;

  /// What the Find field holds; empty shows the whole group.
  final String query;

  /// The checked icon key; [CategoryCatalog.noIcon] when none is.
  final String selected;
  final ValueChanged<String> onPick;

  const CategoryIconPicker({
    super.key,
    required this.name,
    required this.query,
    required this.selected,
    required this.onPick,
  });

  /// What a cell calls an icon.
  static String labelOf(String key) => CategoryVisuals.iconLabel(key);

  /// A kind's heading.
  static String kindTitle(CategoryIconKind kind) {
    final t = L10n.current;
    return switch (kind) {
      CategoryIconKind.travel => t.categoryIconKindTravel,
      CategoryIconKind.food => t.categoryIconKindFood,
      CategoryIconKind.home => t.categoryIconKindHome,
      CategoryIconKind.shopping => t.categoryIconKindShopping,
      CategoryIconKind.health => t.categoryIconKindHealth,
      CategoryIconKind.money => t.categoryIconKindMoney,
    };
  }

  /// The icons [query] finds, in the catalogue's order: by the icon's
  /// name, or by the matcher's words (gym finds Fitness).
  static List<String> find(String query) {
    final q = CategoryIconMatcher.fold(query.trim());
    if (q.isEmpty) return const [];
    final byWords = {
      for (final m in CategoryIconMatcher.match(query, typing: true)) m.key,
    };
    return [
      for (final key in CategoryCatalog.iconNames)
        if (CategoryIconMatcher.fold(labelOf(key)).contains(q) ||
            byWords.contains(key))
          key,
    ];
  }

  @override
  State<CategoryIconPicker> createState() => _CategoryIconPickerState();
}

class _CategoryIconPickerState extends State<CategoryIconPicker> {
  final Map<String, FocusNode> _nodes = {
    for (final key in CategoryCatalog.iconNames)
      key: FocusNode(debugLabel: 'categoryIcon $key'),
  };

  /// The icons in the order shown, which the arrow keys follow.
  List<String> _order = const [];

  @override
  void dispose() {
    for (final n in _nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  void _pick(String key, {bool byKey = false}) {
    if (key != widget.selected) AppHaptics.selection();
    widget.onPick(key);
    if (byKey) _nodes[key]?.requestFocus();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final focused = _order.indexWhere((k) => _nodes[k]!.hasPrimaryFocus);
    if (focused < 0 || _order.isEmpty) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final k = event.logicalKey;
    final int? to;
    if (k == LogicalKeyboardKey.arrowDown ||
        k ==
            (rtl
                ? LogicalKeyboardKey.arrowLeft
                : LogicalKeyboardKey.arrowRight)) {
      to = focused + 1;
    } else if (k == LogicalKeyboardKey.arrowUp ||
        k ==
            (rtl
                ? LogicalKeyboardKey.arrowRight
                : LogicalKeyboardKey.arrowLeft)) {
      to = focused - 1;
    } else if (k == LogicalKeyboardKey.home) {
      to = 0;
    } else if (k == LogicalKeyboardKey.end) {
      to = _order.length - 1;
    } else if (k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.numpadEnter) {
      _pick(_order[focused]);
      return KeyEventResult.handled;
    } else {
      to = null;
    }
    if (to == null) return KeyEventResult.ignored;
    _pick(_order[(to + _order.length) % _order.length], byKey: true);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final t = context.l10n;
    final name = widget.name.trim();
    final query = widget.query.trim();

    final sections = <(String?, List<String>, bool)>[];
    String? status;
    if (query.isNotEmpty) {
      final found = CategoryIconPicker.find(query);
      status = found.isEmpty
          ? t.categoryIconNoneFound(query)
          : t.categoryIconFound(found.length, CategoryCatalog.iconNames.length);
      sections.add((null, found, false));
    } else {
      final fits = name.isEmpty
          ? const <String>[]
          : CategoryIconMatcher.suggest(name);
      if (fits.isNotEmpty) sections.add((t.categoryIconFits(name), fits, true));
      for (final (kind, keys) in CategoryCatalog.iconKinds) {
        final rest = [
          for (final k in keys)
            if (!fits.contains(k)) k,
        ];
        if (rest.isNotEmpty) {
          sections.add((CategoryIconPicker.kindTitle(kind), rest, false));
        }
      }
    }
    _order = [for (final s in sections) ...s.$2];
    final tabStop = _order.contains(widget.selected)
        ? widget.selected
        : (_order.isEmpty ? null : _order.first);
    final fitsSignature = sections.isNotEmpty && sections.first.$3
        ? sections.first.$2.join(',')
        : '';

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: LineType.meta.copyWith(
            color: muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );

    return Focus(
      onKeyEvent: _onKey,
      skipTraversal: true,
      canRequestFocus: false,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: t.categoryIcon,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (status != null)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    status,
                    key: const Key('categoryIconFound'),
                    style: LineType.meta.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            for (final (title, keys, fits) in sections) ...[
              if (title != null) heading(title),
              _Grid(
                children: [
                  for (final (i, key) in keys.indexed)
                    _FadeUp(
                      // A new set of fits fades up; the rest stay put.
                      key: ValueKey(fits ? '$fitsSignature/$key' : key),
                      play: fits,
                      delay: Duration(milliseconds: 30 * i.clamp(0, 3)),
                      child: _Cell(
                        key: Key('categoryIcon_$key'),
                        iconKey: key,
                        label: CategoryIconPicker.labelOf(key),
                        checked: key == widget.selected,
                        focusNode: _nodes[key]!,
                        tabStop: key == tabStop,
                        onTap: () => _pick(key),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Four across at the default text size (each at least 72 dp wide, which
/// grows with the text), so the labels never shrink: two across at 200 %.
class _Grid extends StatelessWidget {
  final List<Widget> children;
  const _Grid({required this.children});

  static const double gap = 4;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return LayoutBuilder(
      builder: (context, box) {
        final min = 72 * scale;
        final cols = ((box.maxWidth + gap) / (min + gap)).floor().clamp(1, 8);
        final width = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final c in children) SizedBox(width: width, child: c),
          ],
        );
      },
    );
  }
}

/// Fades its child up once, from 6 dp below, when it first builds.
class _FadeUp extends StatefulWidget {
  final bool play;
  final Duration delay;
  final Widget child;

  const _FadeUp({
    super.key,
    required this.play,
    required this.delay,
    required this.child,
  });

  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null || !widget.play || AppMotion.isReduced(context)) return;
    final total = widget.delay + AppMotion.crossFade;
    _c = AnimationController(vsync: this, duration: total)..forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return widget.child;
    final start = widget.delay.inMicroseconds / c.duration!.inMicroseconds;
    final t = CurvedAnimation(
      parent: c,
      curve: Interval(start, 1, curve: AppMotion.lineOut),
    );
    return FadeTransition(
      opacity: t,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 6 / 72),
          end: Offset.zero,
        ).animate(t),
        child: widget.child,
      ),
    );
  }
}

/// One icon: 22 dp over its name, at least 72 dp tall. Checked, the cell
/// is ink with the icon's solid in the ground (the chip grammar).
class _Cell extends StatefulWidget {
  final String iconKey;
  final String label;
  final bool checked;
  final FocusNode focusNode;
  final bool tabStop;
  final VoidCallback onTap;

  const _Cell({
    super.key,
    required this.iconKey,
    required this.label,
    required this.checked,
    required this.focusNode,
    required this.tabStop,
    required this.onTap,
  });

  @override
  State<_Cell> createState() => _CellState();
}

class _CellState extends State<_Cell> {
  bool _pressed = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final ground = theme.colorScheme.surface;
    final on = widget.checked;
    final fg = on ? ground : ink;
    final reduced = AppMotion.isReduced(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: on,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Focus(
        focusNode: widget.focusNode,
        // One tab stop for the whole group; arrows reach the rest.
        skipTraversal: !widget.tabStop,
        child: Builder(
          builder: (context) {
            final focused = Focus.of(context).hasFocus;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _press(true),
              onTapUp: (_) => _press(false),
              onTapCancel: () => _press(false),
              onTap: widget.onTap,
              child: AnimatedScale(
                scale: _pressed && !reduced ? AppMotion.buttonPressedScale : 1,
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                curve: AppMotion.lineOut,
                // The fill and the solid change at once (colours never
                // animate).
                child: Container(
                  constraints: const BoxConstraints(minHeight: 72),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: on ? ink : null,
                    borderRadius: BorderRadius.circular(14),
                    // The spec's focus: a 3 dp ring outside, so nothing
                    // moves.
                    border: focused
                        ? Border.all(
                            color: context.line.focus,
                            width: 3,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CategoryIcon(
                        widget.iconKey,
                        size: CategoryIcon.row,
                        color: fg,
                        selected: on,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LineType.meta.copyWith(
                          fontSize: 12,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
