import 'package:flutter/material.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/dates/date_range_format.dart';
import '../../../../../core/domain/entities/budget_entity.dart';
import '../../../../../core/feedback/app_haptics.dart';
import '../../../../../core/theme/line_type.dart';
import '../../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../../core/widgets/loading_skeleton.dart';
import '../../../../../l10n/l10n.dart';
import '../activity_copy.dart';

/// What the budget menu was closed with.
enum BudgetMenuAction {
  /// Show [BudgetMenuChoice.budgetId] alone and make it the active budget.
  pick,

  /// Show [BudgetMenuChoice.budgetIds] together.
  together,

  /// Open Reports: earlier periods and other dates.
  periods,

  /// Open the list of all budgets.
  manage,

  /// Explain budgets and the Spending list.
  about,
}

class BudgetMenuChoice {
  final BudgetMenuAction action;
  final String? budgetId;
  final List<String> budgetIds;

  const BudgetMenuChoice._(
    this.action, {
    this.budgetId,
    this.budgetIds = const [],
  });

  const BudgetMenuChoice.pick(String id)
    : this._(BudgetMenuAction.pick, budgetId: id);
  const BudgetMenuChoice.together(List<String> ids)
    : this._(BudgetMenuAction.together, budgetIds: ids);
  const BudgetMenuChoice.periods() : this._(BudgetMenuAction.periods);
  const BudgetMenuChoice.manage() : this._(BudgetMenuAction.manage);
  const BudgetMenuChoice.about() : this._(BudgetMenuAction.about);
}

/// The budgets the menu reads when it opens.
typedef BudgetMenuData = ({List<BudgetEntity> budgets, String? activeId});

/// Spending's budget menu, from the budget name under the title.
///
/// The budgets you would switch to (running now, or coming up) are the
/// sheet itself: one row each, a radio mark on the one Spending shows, and
/// one tap switches. The mark moves to the tapped row over
/// [AppMotion.move], then the sheet closes and the caller switches, with
/// Undo. Ended periods are not rows: looking back goes through "Earlier
/// periods", which never changes Today.
///
/// With several budgets shown together, that set is the marked row on top
/// and the single budgets follow under "Show one only". "View budgets
/// together" turns the same rows into checkboxes in place.
///
/// Below the budgets: View budgets together (hidden with one budget),
/// Earlier periods and other dates (when [showPeriods]), Manage budgets.
/// The info button explains budgets and the list. Close does not take
/// focus on open, so no focus ring shows on a touch.
class BudgetMenuSheet extends StatefulWidget {
  final Future<BudgetMenuData> Function() load;

  /// The budgets shown together now; null when Spending shows one.
  final List<String>? combined;

  final bool showPeriods;

  /// Today, for each budget's day count; the clock's by default.
  final DateTime? today;

  const BudgetMenuSheet({
    super.key,
    required this.load,
    this.combined,
    this.showPeriods = true,
    this.today,
  });

  static Future<BudgetMenuChoice?> show(
    BuildContext context, {
    required Future<BudgetMenuData> Function() load,
    List<String>? combined,
    bool showPeriods = true,
  }) => AppBottomSheet.show<BudgetMenuChoice>(
    context: context,
    builder: (_) => BudgetMenuSheet(
      load: load,
      combined: combined,
      showPeriods: showPeriods,
    ),
  );

  /// A row's line under the name: "Day 2 of 31, ends 9 Jan" while it runs,
  /// "Starts 18 Dec, runs 7 days" before, "Ended 9 Dec" after.
  static String describe(BudgetEntity b, DateTime today) {
    final t = L10n.current;
    if (b.isArchived) return t.activityMenuArchived;
    final n = b.totalDays;
    if (b.isActiveOn(today)) {
      return t.activityMenuDayOf(
        '${b.daysElapsed(today)}',
        '$n',
        AppDates.dayMonth(b.endDate),
      );
    }
    if (_day(today).isBefore(_day(b.startDate))) {
      return t.activityMenuStarts(n, AppDates.dayMonth(b.startDate));
    }
    return t.activityMenuEnded(AppDates.dayMonth(b.endDate));
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// "Dec–Jan and Household"; "A, B and C".
  static String names(List<String> names) =>
      names.length < 2 ? names.join() : ActivityCopy.and(names);

  @override
  State<BudgetMenuSheet> createState() => _BudgetMenuSheetState();
}

enum _Mode { pick, together }

/// The marked row's id while several budgets are shown together.
const _pairId = '\u0000together';

class _BudgetMenuSheetState extends State<BudgetMenuSheet> {
  bool _loading = true;
  bool _failed = false;
  List<BudgetEntity> _budgets = const [];
  String? _activeId;
  _Mode _mode = _Mode.pick;
  final Set<String> _ticked = {};

  /// The row the mark is on; moves first when a row is tapped.
  String? _marked;
  bool _closing = false;

  late final DateTime _today = widget.today ?? DateTime.now();

  // The travelling mark: placed over the marked row's ring after layout.
  final GlobalKey _stackKey = GlobalKey();
  final Map<String, GlobalKey> _rings = {};
  Offset? _mark;
  bool _markPlaced = false;

  bool get _combined => widget.combined != null;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final data = await widget.load();
      if (!mounted) return;
      setState(() {
        _budgets = data.budgets;
        _activeId = data.activeId;
        _marked = _combined ? _pairId : data.activeId;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[error] Loading budgets for the budget menu: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  /// The budgets you would switch to: running or coming up, not archived,
  /// running first; the active one always, whatever its state.
  List<BudgetEntity> get _live {
    final today = BudgetMenuSheet._day(_today);
    bool ended(BudgetEntity b) =>
        BudgetMenuSheet._day(b.endDate).isBefore(today);
    final running = <BudgetEntity>[];
    final soon = <BudgetEntity>[];
    for (final b in _budgets) {
      if (b.id != _activeId && (b.isArchived || ended(b))) continue;
      (b.isActiveOn(_today) || ended(b) || b.isArchived ? running : soon).add(
        b,
      );
    }
    running.sort((a, b) => a.startDate.compareTo(b.startDate));
    soon.sort((a, b) => a.startDate.compareTo(b.startDate));
    return [...running, ...soon];
  }

  /// Budgets that can be viewed together: the live ones, and any already
  /// shown together.
  List<BudgetEntity> get _combinable {
    final shown = widget.combined ?? const [];
    final live = _live.where((b) => !b.isArchived).toList();
    final liveIds = live.map((b) => b.id).toSet();
    return [
      ...live,
      for (final b in _budgets)
        if (shown.contains(b.id) && !liveIds.contains(b.id) && !b.isArchived) b,
    ];
  }

  String _name(String id) =>
      _budgets.where((b) => b.id == id).firstOrNull?.name ?? id;

  bool get _reduced => AppMotion.isReduced(context);

  void _pick(String id) {
    if (_closing) return;
    // Tapping what Spending already shows only closes the menu.
    if (id == _marked) {
      Navigator.of(context).pop();
      return;
    }
    AppHaptics.selection();
    _closing = true;
    setState(() => _marked = id);
    // The mark lands, then the sheet goes.
    Future<void>.delayed(
      _reduced ? const Duration(milliseconds: 60) : AppMotion.move,
      () {
        if (mounted) Navigator.of(context).pop(BudgetMenuChoice.pick(id));
      },
    );
  }

  void _close(BudgetMenuChoice choice) => Navigator.of(context).pop(choice);

  void _startTogether() {
    setState(() {
      _mode = _Mode.together;
      _ticked
        ..clear()
        ..addAll(widget.combined ?? [?_activeId]);
    });
  }

  // ── Layout ───────────────────────────────────────────────────────────

  /// Places the mark over the marked row's ring once the rows are laid
  /// out; it animates from there on.
  void _placeMark() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
      final ring =
          _rings[_marked]?.currentContext?.findRenderObject() as RenderBox?;
      Offset? next;
      if (stack != null && ring != null && ring.attached && stack.attached) {
        next = ring.localToGlobal(
          ring.size.center(Offset.zero),
          ancestor: stack,
        );
      }
      if (next == _mark ||
          (next != null && _mark != null && (next - _mark!).distance < 0.5)) {
        if (!_markPlaced && next != null) setState(() => _markPlaced = true);
        return;
      }
      setState(() => _mark = next);
      if (!_markPlaced && next != null) {
        // Placed without motion; later changes animate.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _markPlaced = true);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final together = _mode == _Mode.together;
    final body = together ? _togetherBody(context) : _pickBody(context);
    return AnimatedSize(
      duration: _reduced ? Duration.zero : AppMotion.standard,
      curve: AppMotion.lineOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: _reduced ? Duration.zero : AppMotion.crossFade,
        switchInCurve: AppMotion.lineOut,
        switchOutCurve: AppMotion.lineIn,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(key: ValueKey(_mode), child: body),
      ),
    );
  }

  Widget _header(BuildContext context, String title, String subtitle) =>
      AppSheetHeader(
        title: title,
        subtitle: subtitle,
        autofocusClose: false,
        trailing: _mode == _Mode.pick
            ? IconButton(
                key: const Key('budgetMenuAbout'),
                tooltip: context.l10n.activityMenuAbout,
                constraints: const BoxConstraints(
                  minWidth: AppSizes.touchTarget,
                  minHeight: AppSizes.touchTarget,
                ),
                icon: const Icon(Icons.info_outline_rounded, size: 22),
                onPressed: () => _close(const BudgetMenuChoice.about()),
              )
            : null,
      );

  Widget _pickBody(BuildContext context) {
    final theme = Theme.of(context);
    final shownTogether = widget.combined ?? const <String>[];
    final t = context.l10n;
    final title = _combined
        ? t.activityMenuShownTitle
        : t.activityMenuActiveTitle;
    final subtitle = _combined && _activeId != null && !_loading
        ? t.activityMenuShowsAll(shownTogether.length, _name(_activeId!))
        : t.activityMenuFollowIt;

    Widget list;
    if (_loading) {
      list = const _Skeleton();
    } else if (_failed) {
      list = _LoadError(onRetry: _read);
    } else {
      final live = _live;
      final mixed = live.map((b) => b.currency).toSet().length > 1;
      String line(BudgetEntity b) => [
        BudgetMenuSheet.describe(b, _today),
        if (mixed) b.currency,
      ].join(t.commonListSeparator);
      _placeMark();
      list = Stack(
        key: _stackKey,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_combined) ...[
                _BudgetRow(
                  key: const Key('budgetMenuShownTogether'),
                  ringKey: _rings.putIfAbsent(_pairId, GlobalKey.new),
                  icon: Icons.layers_outlined,
                  title: BudgetMenuSheet.names([
                    for (final id in shownTogether) _name(id),
                  ]),
                  line: t.activityMenuOneList,
                  selected: _marked == _pairId,
                  onTap: () => _pick(_pairId),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xxs,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      t.activityMenuShowOne,
                      style: LineType.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
              for (final b in live)
                _BudgetRow(
                  key: Key('budgetMenuRow_${b.id}'),
                  ringKey: _rings.putIfAbsent(b.id, GlobalKey.new),
                  title: b.name,
                  line: line(b),
                  selected: _marked == b.id,
                  onTap: () => _pick(b.id),
                ),
            ],
          ),
          if (_mark != null)
            AnimatedPositioned(
              duration: !_markPlaced || _reduced
                  ? Duration.zero
                  : AppMotion.move,
              curve: AppMotion.lineInOut,
              left: _mark!.dx - _RadioRing.dot / 2,
              top: _mark!.dy - _RadioRing.dot / 2,
              child: IgnorePointer(
                child: Container(
                  key: const Key('budgetMenuMark'),
                  width: _RadioRing.dot,
                  height: _RadioRing.dot,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    final blocked = _loading
        ? t.activityMenuLoading
        : _failed
        ? t.activityMenuNeedsBudgets
        : null;
    final oneBudget =
        !_loading &&
        !_failed &&
        _budgets.where((b) => !b.isArchived).length < 2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context, title, subtitle),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(child: list),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Divider(height: AppSpacing.lg),
                ),
                if (!oneBudget)
                  _ActionRow(
                    key: const Key('combineBudgets'),
                    icon: Icons.layers_outlined,
                    title: _combined
                        ? t.activityMenuChange
                        : t.activityMenuTogether,
                    line:
                        blocked ??
                        (_combined
                            ? t.activityMenuAddRemove
                            : t.activityMenuTwoOrMore),
                    onTap: blocked == null ? _startTogether : null,
                  ),
                if (widget.showPeriods)
                  _ActionRow(
                    key: const Key('spendingFullReport'),
                    icon: Icons.history_rounded,
                    title: t.activityMenuPeriods,
                    line: t.activityMenuPeriodsLine,
                    onTap: () => _close(const BudgetMenuChoice.periods()),
                  ),
                if (!_failed)
                  _ActionRow(
                    key: const Key('manageBudgets'),
                    icon: Icons.tune_rounded,
                    title: t.activityMenuManage,
                    line: t.activityMenuManageLine,
                    onTap: () => _close(const BudgetMenuChoice.manage()),
                  ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _togetherBody(BuildContext context) {
    final options = _combinable;
    final n = _ticked.length;
    final shown = widget.combined;
    final same =
        shown != null && shown.length == n && shown.every(_ticked.contains);
    final t = context.l10n;
    final String go;
    if (n < 2) {
      go = t.activityMenuTickOne;
    } else if (same) {
      go = t.activityMenuShowingThese(n);
    } else {
      go = t.activityMenuShowTogether(n);
    }
    final ready = n >= 2 && !same;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(
          context,
          t.activityMenuTogetherTitle,
          t.activityMenuTogetherSub,
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final b in options)
                  _CheckRow(
                    key: Key('budgetMenuCheck_${b.id}'),
                    title: b.name,
                    line: BudgetMenuSheet.describe(b, _today),
                    checked: _ticked.contains(b.id),
                    onChanged: (on) => setState(() {
                      AppHaptics.toggle(on);
                      on ? _ticked.add(b.id) : _ticked.remove(b.id);
                    }),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('budgetMenuShowTogether'),
                onPressed: ready
                    ? () => _close(
                        BudgetMenuChoice.together([
                          for (final b in options)
                            if (_ticked.contains(b.id)) b.id,
                        ]),
                      )
                    : null,
                child: Text(go),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: () => setState(() => _mode = _Mode.pick),
                child: Text(t.commonCancel),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The empty ring every budget row has; the filled dot is drawn once,
/// over the marked row, so it can travel.
class _RadioRing extends StatelessWidget {
  static const double size = 20;
  static const double dot = 10;
  final bool selected;

  const _RadioRing({super.key, required this.selected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: AppMotion.respectReducedMotion(context, AppMotion.move),
      curve: AppMotion.lineInOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          width: 2,
          color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One budget: the ring, its name and one line; the whole row one button.
class _BudgetRow extends StatelessWidget {
  final GlobalKey ringKey;
  final IconData? icon;
  final String title;
  final String line;
  final bool selected;
  final VoidCallback onTap;

  const _BudgetRow({
    super.key,
    required this.ringKey,
    this.icon,
    required this.title,
    required this.line,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: [title, line].join(context.l10n.commonListSeparator),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RadioRing(key: ringKey, selected: selected),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 18, color: scheme.onSurface),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Flexible(
                            child: Text(
                              title,
                              style: LineType.rowTitle.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        line,
                        style: LineType.meta.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A budget to tick in "View together".
class _CheckRow extends StatelessWidget {
  final String title;
  final String line;
  final bool checked;
  final ValueChanged<bool> onChanged;

  const _CheckRow({
    super.key,
    required this.title,
    required this.line,
    required this.checked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!checked),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.sm,
              AppSpacing.xxs,
              AppSpacing.lg,
              AppSpacing.xxs,
            ),
            child: Row(
              children: [
                Checkbox(
                  value: checked,
                  onChanged: (on) => onChanged(on ?? false),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: LineType.rowTitle.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        line,
                        style: LineType.meta.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the menu's other actions: icon, title, one line, chevron. With
/// no [onTap] it is shown disabled, its line saying why.
class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String line;
  final VoidCallback? onTap;

  const _ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.line,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final ink = enabled ? scheme.onSurface : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: enabled,
      label: [title, line].join(context.l10n.commonListSeparator),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 22, color: ink),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: LineType.rowTitle.copyWith(color: ink),
                      ),
                      Text(
                        line,
                        style: LineType.meta.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (enabled)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: scheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Shimmer(
    semanticsLabel: context.l10n.activityMenuLoadingBudgets,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 3; i++) ...const [
            SkeletonBox(width: 120, height: 16),
            SizedBox(height: AppSpacing.xs),
            SkeletonBox(width: 180, height: 12),
            SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    ),
  );
}

class _LoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: scheme.onSurface),
          const SizedBox(width: AppSpacing.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.activityMenuLoadFailed,
                  style: LineType.body.copyWith(color: scheme.onSurface),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('budgetMenuRetry'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(context.l10n.commonTryAgain),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
