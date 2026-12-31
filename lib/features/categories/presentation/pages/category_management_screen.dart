import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/category_icons/category_glyph.dart';
import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_content.dart';
import '../../../../core/widgets/info_icon.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../dashboard/presentation/line/the_sum.dart' show LineTextLink;
import '../../../expenses/domain/entities/expense_category.dart';
import '../bloc/category_bloc.dart';
import '../bloc/category_event.dart';
import '../bloc/category_state.dart';
import '../widgets/category_form_sheet.dart';
import '../widgets/category_ink_row.dart';
import '../../../../l10n/l10n.dart';

/// Settings → Categories (spec: categories are ink, as Activity draws
/// them; colour is kept for money). A to Z: Available, then Archived with
/// Restore. Each available row opens its sheet (Name, Icon, and the one way
/// out it allows); archiving offers Undo. "New category" is an outline
/// button; the only filled button is Save, in the sheet.
class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  static InfoContent get _info {
    final t = L10n.current;
    return InfoContent(
      title: t.commonCategories,
      whatIsThis: t.categoriesInfoWhat,
      howIsItCalculated: t.categoriesInfoHow,
      additionalNotes: t.categoriesInfoNotes,
    );
  }

  /// The category being archived from its sheet, so its notice offers Undo.
  ExpenseCategory? _archiving;

  @override
  void initState() {
    super.initState();
    context.read<CategoryBloc>().add(const CategoryLoad());
  }

  Future<void> _open(BuildContext context, {ExpenseCategory? category}) async {
    final bloc = context.read<CategoryBloc>();
    final result = await CategoryFormSheet.show(
      context,
      category: category,
      existing: bloc.state.categories,
      usage: category == null ? null : bloc.state.usage[category.id],
    );
    if (result == null || !context.mounted) return;
    switch (result) {
      case CategoryDraft(:final id, :final name, :final icon, :final colorHex):
        // Its row waits for the sheet to drop before it arrives.
        if (id == null && !AppMotion.isReduced(context)) {
          MotionHold.hold(AppMotion.sheetExit);
        }
        bloc.add(
          CategorySave(id: id, name: name, icon: icon, colorHex: colorHex),
        );
      case CategoryArchiveRequest(category: final c):
        _archiving = c;
        bloc.add(CategorySetArchived(c.id, archived: true));
      case CategoryDeleteRequest(category: final c, :final discardsChanges):
        final confirmed = await ConfirmationDialog.show(
          context: context,
          title: context.l10n.categoryDeleteTitle(c.name),
          message: discardsChanges
              ? '${context.l10n.categoryDeleteMessage} '
                    '${context.l10n.categoryDeleteDiscards}'
              : context.l10n.categoryDeleteMessage,
          confirmLabel: context.l10n.commonDelete,
        );
        if (confirmed && context.mounted) bloc.add(CategoryDelete(c.id));
    }
  }

  void _onMessage(BuildContext context, CategoryState state) {
    final archived = _archiving;
    _archiving = null;
    final bloc = context.read<CategoryBloc>();
    // "Coffee archived" with Undo for 4 s and its countdown; the sheet
    // already said its expenses keep it.
    final added = state.added;
    if (added != null && state.message != null) {
      // "Commute added. It's now in New expense's categories." with Undo
      // for 4 s; its icon draws in, the one moment an icon animates.
      AppSnack.presentUndo(
        ScaffoldMessenger.of(context),
        key: const Key('categoryAddedSnack'),
        message: TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Builder(
                  builder: (context) => CategoryIconDrawIn(
                    added.icon,
                    name: added.name,
                    color: DefaultTextStyle.of(context).style.color,
                  ),
                ),
              ),
            ),
            TextSpan(text: context.l10n.categoryIconAdded(added.name)),
          ],
        ),
        onUndo: () => bloc.add(CategoryDelete(added.id)),
      );
    } else if (archived != null && state.message != null) {
      AppSnack.presentUndo(
        ScaffoldMessenger.of(context),
        key: const Key('categoryArchivedSnack'),
        message: TextSpan(text: context.l10n.categoryArchived(archived.name)),
        onUndo: () =>
            bloc.add(CategorySetArchived(archived.id, archived: false)),
      );
    } else {
      AppSnack.show(context, state.message ?? state.errorMessage!);
    }
    bloc.add(const CategoryClearMessage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.commonCategories),
        actions: [InfoIcon(content: _info)],
      ),
      body: BlocConsumer<CategoryBloc, CategoryState>(
        listenWhen: (prev, curr) =>
            curr.message != null && curr.message != prev.message ||
            curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
        listener: (context, state) {
          if (state.message == null && state.errorMessage == null) return;
          // A failed first load is the error view's to show.
          if (state.status == CategoryBlocStatus.error &&
              state.categories.isEmpty) {
            return;
          }
          _onMessage(context, state);
        },
        builder: (context, state) {
          final Widget child;
          if (state.status == CategoryBlocStatus.loading ||
              state.status == CategoryBlocStatus.initial) {
            child = Padding(
              key: const ValueKey('loading'),
              padding: AppSpacing.pagePadding,
              child: Shimmer(
                semanticsLabel: context.l10n.categoriesLoading,
                child: const Column(
                  children: [
                    SkeletonListTile(),
                    SkeletonListTile(),
                    SkeletonListTile(),
                    SkeletonListTile(),
                  ],
                ),
              ),
            );
          } else if (state.status == CategoryBlocStatus.error &&
              state.categories.isEmpty) {
            child = ErrorState(
              key: const ValueKey('error'),
              title: context.l10n.categoriesLoadFailedTitle,
              message: context.l10n.categoriesLoadFailedMessage,
              onRetry: () =>
                  context.read<CategoryBloc>().add(const CategoryLoad()),
            );
          } else {
            child = _CategoryList(
              key: const ValueKey('loaded'),
              state: state,
              onNew: () => _open(context),
              onEdit: (c) => _open(context, category: c),
              onRestore: (c) => context.read<CategoryBloc>().add(
                CategorySetArchived(c.id, archived: false),
              ),
            );
          }
          return AppStateSwitcher(child: child);
        },
      ),
    );
  }
}

/// The two lists. Archiving or unarchiving moves a row between them in
/// three steps rather than in one frame: the row fades out where it was
/// (160 ms, ease-in), then its list closes up and the other opens
/// ([AppAnimatedSize], 200 ms) as the row fades in at its new place
/// (160 ms, ease-out, once the rows it moves have made room). The counts
/// cross-fade, and the Archived section fades in or out with its first or
/// last row. A move back while the row is leaving brings it back where it
/// was. A category just added arrives the same way once its sheet has
/// dropped, and the list scrolls to it if it is out of sight. The rows
/// under a change glide ([Glide], 200 ms). Reduced motion: at once.
class _CategoryList extends StatefulWidget {
  final CategoryState state;
  final VoidCallback onNew;
  final ValueChanged<ExpenseCategory> onEdit;
  final ValueChanged<ExpenseCategory> onRestore;

  const _CategoryList({
    super.key,
    required this.state,
    required this.onNew,
    required this.onEdit,
    required this.onRestore,
  });

  /// One step of a move: the fade out, the fade in.
  static const Duration step = AppMotion.crossFade;

  @override
  State<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<_CategoryList> {
  /// Rows fading out of the list they left, as they were there.
  final Map<String, ExpenseCategory> _leaving = {};

  /// Rows that join their new list once their old copy has gone.
  final Set<String> _waiting = {};

  /// Rows that fade in as they join their new list.
  final Set<String> _arriving = {};

  /// The category just added, to scroll to once its row is laid out.
  String? _revealing;

  /// Whether the lists have been drawn: the Archived heading fades in only
  /// when it appears later.
  bool _drawn = false;

  @override
  void didUpdateWidget(_CategoryList old) {
    super.didUpdateWidget(old);
    final before = {for (final c in old.state.categories) c.id: c};
    // By its id: the state's own `added` goes with the notice, which is
    // taken before this frame. The first load adds nothing.
    final added = before.isEmpty
        ? null
        : widget.state.categories
              .where((c) => !before.containsKey(c.id))
              .firstOrNull
              ?.id;
    if (added != null) _revealing = added;
    if (AppMotion.isReduced(context)) {
      _leaving.clear();
      _waiting.clear();
      _arriving.clear();
      return;
    }
    if (added != null) _arrive(added);
    for (final c in widget.state.categories) {
      final was = before[c.id];
      if (was == null || was.isArchived == c.isArchived) continue;
      final ghost = _leaving[c.id];
      if (ghost != null && ghost.isArchived == c.isArchived) {
        // Moved back while leaving: it stays where it is.
        _leaving.remove(c.id);
        _waiting.remove(c.id);
        continue;
      }
      _leaving[c.id] = was;
      _waiting.add(c.id);
      _arriving.remove(c.id);
    }
    // Gone altogether (deleted): nothing is left to arrive.
    final ids = {for (final c in widget.state.categories) c.id};
    _waiting.retainAll(ids);
    _leaving.removeWhere((id, _) => !ids.contains(id));
  }

  /// The new category's row joins the list, once its sheet has dropped.
  void _arrive(String id) {
    if (!MotionHold.active) {
      _arriving.add(id);
      return;
    }
    _waiting.add(id);
    MotionHold.after(() {
      if (!mounted || !_waiting.contains(id)) return;
      setState(() {
        _waiting.remove(id);
        _arriving.add(id);
      });
    });
  }

  /// Scrolls to [row], just added, if it isn't in sight above its notice.
  /// [opening]: its space is still opening, so the list will be longer.
  void _reveal(BuildContext row, {required bool opening}) {
    final box = row.findRenderObject();
    final viewport = RenderAbstractViewport.maybeOf(box);
    final position = Scrollable.maybeOf(row)?.position;
    if (box is! RenderBox || viewport == null || position == null) return;
    final top = viewport.getOffsetToReveal(box, 0).offset;
    final bottom = viewport.getOffsetToReveal(box, 1).offset + _noticeRoom;
    if (position.pixels >= bottom && position.pixels <= top) return;
    final end = position.maxScrollExtent + (opening ? box.size.height : 0);
    final to = viewport
        .getOffsetToReveal(box, 0.5)
        .offset
        .clamp(position.minScrollExtent, end);
    if (opening) {
      position.animateTo(
        to,
        duration: Glide.duration,
        curve: AppMotion.lineOut,
      );
    } else {
      position.jumpTo(to);
    }
  }

  /// What the "added" notice covers at the foot of the list.
  static const double _noticeRoom = 96;

  /// The old copy has faded out: the row joins its new list.
  void _left(String id) {
    if (!mounted || !_leaving.containsKey(id)) return;
    setState(() {
      _leaving.remove(id);
      if (_waiting.remove(id)) _arriving.add(id);
    });
  }

  /// [shown] in name order, with the rows leaving this list where they
  /// were.
  List<(ExpenseCategory, bool)> _rows(
    List<ExpenseCategory> shown, {
    required bool archived,
  }) {
    final rows = [
      for (final c in shown)
        if (!_waiting.contains(c.id)) (c, true),
    ];
    for (final ghost in _leaving.values) {
      if (ghost.isArchived != archived) continue;
      final name = ghost.name.toLowerCase();
      final at = rows.indexWhere(
        (r) => r.$1.name.toLowerCase().compareTo(name) > 0,
      );
      rows.insert(at < 0 ? rows.length : at, (ghost, false));
    }
    return rows;
  }

  /// A row's fade. An arriving row's fade-in is read once, when it is
  /// built at its new place, so its id is used up here.
  Widget _fade(ExpenseCategory c, bool shown, Widget row, Object order) {
    final appear = shown && _arriving.remove(c.id);
    final reveal = _revealing == c.id;
    if (reveal) _revealing = null;
    return Glide(
      key: ValueKey(c.id),
      token: order,
      child: _RowFade(
        shown: shown,
        appear: appear,
        onShown: reveal ? (row) => _reveal(row, opening: appear) : null,
        onHidden: () => _left(c.id),
        child: row,
      ),
    );
  }

  /// Changes when rows join, leave or change places.
  static Object _orderOf(List<(ExpenseCategory, bool)> rows) =>
      Object.hashAll([for (final (c, _) in rows) c.id]);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final state = widget.state;
    final active = _rows(state.active, archived: false);
    final archived = _rows(state.archived, archived: true);
    final activeOrder = _orderOf(active);
    final archivedOrder = _orderOf(archived);
    final archivedShown = archived.any((r) => r.$2);
    final drawn = _drawn;
    _drawn = true;
    return AppPageBody(
      // The list ends with room for the Undo notice, so nothing sits under it.
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          // No sentence above the list (the spec): each row's pencil says
          // what a tap does, and the ⓘ says the rest.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              key: const Key('newCategoryButton'),
              label: context.l10n.categoriesNew,
              icon: Icons.add_rounded,
              onPressed: widget.onNew,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(
            title: context.l10n.categoriesAvailable,
            count: state.active.length,
          ),
          const SizedBox(height: AppSpacing.xs),
          AppAnimatedSize(
            duration: Glide.duration,
            curve: AppMotion.lineOut,
            alignment: AlignmentDirectional.topStart,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (c, shown)) in active.indexed)
                  _fade(
                    c,
                    shown,
                    CategoryInkRow(
                      key: Key('category_row_${c.id}'),
                      category: c,
                      first: i == 0,
                      sub: CategoryInkRow.usedBy(state.usage[c.id]),
                      hint: context.l10n.categoryEditNameAndIcon,
                      trailing: const CategoryEditMark(),
                      onTap: () => widget.onEdit(c),
                    ),
                    activeOrder,
                  ),
              ],
            ),
          ),
          AppAnimatedSize(
            duration: Glide.duration,
            curve: AppMotion.lineOut,
            alignment: AlignmentDirectional.topStart,
            child: archived.isEmpty
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RowFade(
                        key: const ValueKey('archivedHeading'),
                        shown: archivedShown,
                        appear: drawn,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: AppSpacing.lg),
                            _Heading(
                              title: context.l10n.categoriesArchived,
                              count: state.archived.length,
                            ),
                            Text(
                              context.l10n.categoriesArchivedNote,
                              style: LineType.body.copyWith(color: muted),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                        ),
                      ),
                      for (final (i, (c, shown)) in archived.indexed)
                        _fade(
                          c,
                          shown,
                          _archivedRow(c, first: i == 0),
                          archivedOrder,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _archivedRow(ExpenseCategory c, {required bool first}) => Row(
    key: Key('category_row_${c.id}'),
    children: [
      Expanded(
        child: CategoryInkRow(
          category: c,
          first: first,
          quiet: true,
          sub: CategoryInkRow.usedBy(widget.state.usage[c.id]),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Semantics(
        label: context.l10n.categoryUnarchiveNamed(c.name),
        excludeSemantics: true,
        button: true,
        onTap: () => widget.onRestore(c),
        child: LineTextLink(
          key: Key('restore_${c.id}'),
          label: context.l10n.categoryUnarchive,
          onTap: () => widget.onRestore(c),
        ),
      ),
    ],
  );
}

/// A row that fades in (160 ms, ease-out) while [shown] and out (160 ms,
/// ease-in) once not, then calls [onHidden]; out of reach while it goes.
/// With [appear] it fades in when it is first built, [_makeRoom] later.
/// [onShown] is told once its first frame is laid out. A change mid-fade
/// turns round from where it is. At once with reduced motion.
class _RowFade extends StatefulWidget {
  final bool shown;
  final bool appear;
  final VoidCallback? onHidden;
  final ValueChanged<BuildContext>? onShown;
  final Widget child;

  /// How long an arriving row waits for the rows it moves to clear its
  /// place.
  static const Duration _makeRoom = Duration(milliseconds: 60);

  const _RowFade({
    super.key,
    required this.shown,
    this.appear = false,
    this.onShown,
    this.onHidden,
    required this.child,
  });

  @override
  State<_RowFade> createState() => _RowFadeState();
}

class _RowFadeState extends State<_RowFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final CurvedAnimation _opacity;

  @override
  void initState() {
    super.initState();
    final wait = widget.appear ? _RowFade._makeRoom : Duration.zero;
    final total = wait + _CategoryList.step;
    _c = AnimationController(
      vsync: this,
      duration: total,
      reverseDuration: _CategoryList.step,
      value: widget.shown && !widget.appear ? 1 : 0,
    )..addStatusListener(_onStatus);
    _opacity = CurvedAnimation(
      parent: _c,
      curve: Interval(
        wait.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppMotion.lineOut,
      ),
      reverseCurve: AppMotion.lineIn,
    );
    if (widget.onShown case final onShown?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onShown(context);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.value == 0 && widget.shown && !_c.isAnimating) {
      // Arriving: fades in, or shows at once with reduced motion.
      if (AppMotion.isReduced(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void didUpdateWidget(_RowFade old) {
    super.didUpdateWidget(old);
    if (old.shown == widget.shown) return;
    if (AppMotion.isReduced(context)) {
      _c.value = widget.shown ? 1 : 0;
      // Not mid-build: the list changes after this frame.
      final onHidden = widget.onHidden;
      if (!widget.shown && onHidden != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onHidden());
      }
    } else if (widget.shown) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  /// Faded out: the list moves on in this frame (a tick, not a build).
  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !widget.shown) {
      widget.onHidden?.call();
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !widget.shown,
    child: ExcludeSemantics(
      excluding: !widget.shown,
      child: FadeTransition(opacity: _opacity, child: widget.child),
    ),
  );
}

/// A section's h2 with its count at the end ("Available 14").
class _Heading extends StatelessWidget {
  final String title;
  final int count;

  const _Heading({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      label: '$title${context.l10n.commonListSeparator}$count',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              title,
              style: LineType.heading.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          // The count cross-fades as a row moves in or out (160 ms).
          FadeSwap(
            swapKey: count,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              '$count',
              style: LineType.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
