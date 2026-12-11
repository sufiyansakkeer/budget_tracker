import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/feedback/app_haptics.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_history_filter.dart';
import '../activity_copy.dart';
import 'activity_chip.dart';

export '../../../domain/entities/quick_date_preset.dart';

/// Activity's chips (spec §3.3 item 3): "All" and the top five categories
/// by spend, one group "Filter by category" and nothing else; the kind, the
/// dates and the rest live in the Sort and filter sheet. A chip changes
/// only the category, so it never wipes what the sheet set.
///
/// The chosen category is always in sight: one outside the top five sits
/// right after All, and the row scrolls the chosen chip into view when it
/// is built and whenever the choice changes.
class QuickFilterChips extends StatefulWidget {
  final ExpenseHistoryFilter current;
  final ValueChanged<ExpenseHistoryFilter> onSelected;

  /// Categories to offer as shortcuts.
  final List<ExpenseCategory> categories;

  /// What was spent in each category (by id), to rank the shortcuts; empty
  /// keeps the categories' own order.
  final Map<String, double> spentByCategory;

  const QuickFilterChips({
    super.key,
    required this.current,
    required this.onSelected,
    this.categories = const [],
    this.spentByCategory = const {},
  });

  static const int maxCategoryChips = 5;

  @override
  State<QuickFilterChips> createState() => _QuickFilterChipsState();
}

class _QuickFilterChipsState extends State<QuickFilterChips> {
  /// The row's side padding; a revealed chip stops this far from the edge.
  static const double _edge = 20;
  final _controller = ScrollController();
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealAfterLayout(animate: false);
  }

  @override
  void didUpdateWidget(covariant QuickFilterChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current.categoryId != widget.current.categoryId) {
      _revealAfterLayout(animate: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _revealAfterLayout({required bool animate}) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealSelected(animate: animate);
    });
  }

  /// Scrolls the chosen chip fully into view (as the Pay later tab type
  /// chips do), back towards the start if it is cut there, never past the
  /// row's start.
  void _revealSelected({required bool animate}) {
    final chip = _selectedKey.currentContext?.findRenderObject() as RenderBox?;
    final row = context.findRenderObject() as RenderBox?;
    if (chip == null || row == null || !_controller.hasClients) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final left = chip.localToGlobal(Offset.zero, ancestor: row).dx;
    final right = left + chip.size.width;
    final width = row.size.width;
    // Room between the row's start and the chip (negative: cut at the
    // start), and how far the chip runs past the row's end.
    final before = rtl ? (width - _edge) - right : left - _edge;
    final past = rtl ? _edge - left : right - (width - _edge);
    final double d = before < 0
        ? before
        : (past > 0 ? math.min(past, before) : 0);
    if (d == 0) return;
    final position = _controller.position;
    final to = (position.pixels + d).clamp(0.0, position.maxScrollExtent);
    if (animate && !AppMotion.isReduced(context)) {
      _controller.animateTo(
        to,
        duration: AppMotion.standard,
        curve: AppMotion.lineOut,
      );
    } else {
      _controller.jumpTo(to);
    }
  }

  /// The shortcuts: the top [QuickFilterChips.maxCategoryChips] categories
  /// by spend (ties keep the categories' order), and the chosen one, if it
  /// isn't among them, right after All, so a choice is never out of sight.
  List<ExpenseCategory> _shortcuts() {
    final categories = widget.categories;
    final spentByCategory = widget.spentByCategory;
    final current = widget.current;
    final live = categories.where((c) => !c.isArchived).toList();
    final order = {for (var i = 0; i < live.length; i++) live[i].id: i};
    if (spentByCategory.isNotEmpty) {
      live.sort((a, b) {
        final bySpend = (spentByCategory[b.id] ?? 0).compareTo(
          spentByCategory[a.id] ?? 0,
        );
        return bySpend != 0 ? bySpend : order[a.id]!.compareTo(order[b.id]!);
      });
    }
    final top = live.take(QuickFilterChips.maxCategoryChips).toList();
    final chosen = current.categoryId;
    if (chosen != null && !top.any((c) => c.id == chosen)) {
      final match = categories.where((c) => c.id == chosen);
      if (match.isNotEmpty) top.insert(0, match.first);
    }
    return top;
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.current;
    final onSelected = widget.onSelected;
    final allOn = current.categoryId == null;
    // The chosen chip (All included) carries the key the reveal finds.
    Widget gap(Widget chip, {required bool chosen}) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: chosen ? KeyedSubtree(key: _selectedKey, child: chip) : chip,
    );
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(_edge, 8, _edge, 4),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: ActivityCopy.filterByCategory,
        child: Row(
          children: [
            gap(
              ActivityChip(
                key: const Key('kindFilter_All'),
                label: ActivityCopy.all,
                selected: allOn,
                onTap: () {
                  if (allOn) return;
                  AppHaptics.selection();
                  onSelected(current.copyWithCategory(null));
                },
              ),
              chosen: allOn,
            ),
            for (final category in _shortcuts())
              gap(
                ActivityChip(
                  key: Key('quickFilter_${category.name}'),
                  label: category.name,
                  selected: current.categoryId == category.id,
                  onTap: () {
                    AppHaptics.selection();
                    onSelected(
                      current.copyWithCategory(
                        current.categoryId == category.id ? null : category.id,
                      ),
                    );
                  },
                ),
                chosen: current.categoryId == category.id,
              ),
          ],
        ),
      ),
    );
  }
}
