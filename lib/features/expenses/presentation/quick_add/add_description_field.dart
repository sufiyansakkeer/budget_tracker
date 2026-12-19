import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import '../../../../core/category_icons/category_glyph.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_animated_size.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/usecases/rank_descriptions_by_use_usecase.dart';
import '../../domain/validators/expense_validator.dart';
import 'add_copy.dart';

/// The Description field both ways of adding share (the New expense sheet
/// and the full form): an outlined box labelled "Description (optional)"
/// on its border, with what was written before close at hand.
///
/// - Empty and at rest: one line under the box offers the three
///   descriptions used most; one tap fills the box (and the category).
/// - While typing: the ones the letters point to open in a list under the
///   box, each with its category, pushing what is below down rather than
///   covering it. Arrow keys move through it, Enter takes one, Escape
///   closes it.
///
/// A past description picks its category only when none was tapped. That
/// category follows the words: it stays while they still start the same,
/// and goes, with a line saying so, when they don't. A category tapped by
/// hand is never changed; when the words spell a past description saved
/// elsewhere, a line offers to switch.
///
/// Only the person's own edits count: text the screen sets (an expense
/// being edited or copied) changes no category.
class AddDescriptionField extends StatefulWidget {
  final TextEditingController controller;
  final Key fieldKey;

  /// Descriptions used before, most used first.
  final List<PastDescription> past;

  /// Still reading [past]: the line under the box keeps its place.
  final bool loading;

  /// Every category, for names and icons.
  final List<ExpenseCategory> categories;

  /// The category chosen now, by hand or by this field.
  final String? categoryId;

  /// The field chose a category, or cleared the one it chose.
  final ValueChanged<String?> onCategory;

  /// The box gained or lost focus (the keyboard is up or down).
  final ValueChanged<bool>? onTypingChanged;

  const AddDescriptionField({
    super.key,
    required this.controller,
    this.fieldKey = const Key('quickAddNote'),
    required this.past,
    required this.loading,
    required this.categories,
    required this.categoryId,
    required this.onCategory,
    this.onTypingChanged,
  });

  @override
  State<AddDescriptionField> createState() => _AddDescriptionFieldState();
}

class _AddDescriptionFieldState extends State<AddDescriptionField> {
  late final FocusNode _focus = FocusNode(
    debugLabel: 'description',
    onKeyEvent: _onKey,
  );

  /// The words as last seen, to tell an edit from a caret move.
  late String _lastText;

  /// The description that chose the current category; null when it was
  /// tapped by hand (or there is none).
  String? _autoFrom;

  /// The category this field last chose, to tell a tap by hand apart.
  String? _chose;

  /// A category the words took away: its id and whether the box was
  /// emptied. Stays until a category is chosen or the box is emptied.
  ({String id, bool emptied})? _cleared;

  /// The words spell a past description saved in another category than
  /// the one tapped.
  PastDescription? _clash;

  /// The list row the arrow keys are on; -1 for none.
  int _hi = -1;

  /// Escape closed the list; the next letter opens it again.
  bool _shut = false;

  /// The person changed the words without the keyboard (a tap on a
  /// suggestion or on Clear).
  bool _byTap = false;

  bool _wasOpen = false;

  /// The keyboard's height as last seen.
  double _keyboard = 0;

  @override
  void initState() {
    super.initState();
    _lastText = widget.controller.text;
    widget.controller.addListener(_onText);
    _focus.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Back hides the keyboard but leaves the box focused: let it go, so
    // the pad comes back rather than leaving neither.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    if (_keyboard > 0 && keyboard == 0 && _focus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && MediaQuery.viewInsetsOf(context).bottom == 0) {
          _focus.unfocus();
        }
      });
    }
    _keyboard = keyboard;
  }

  @override
  void didUpdateWidget(AddDescriptionField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
      _lastText = widget.controller.text;
    }
    // A category chosen by hand (or set by the screen) ends what this
    // field was saying about the one before.
    if (widget.categoryId != old.categoryId && widget.categoryId != _chose) {
      _autoFrom = null;
      _chose = null;
      _cleared = null;
      _clash = null;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  bool get _typing => _focus.hasFocus;

  bool get _big => MediaQuery.textScalerOf(context).scale(1) >= 1.5;

  ExpenseCategory? _category(String? id) {
    if (id == null) return null;
    for (final c in widget.categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  bool _usable(String id) => !(_category(id)?.isArchived ?? true);

  void _onFocus() {
    if (!_typing) {
      _hi = -1;
      _shut = false;
    }
    widget.onTypingChanged?.call(_typing);
    setState(() {});
    _sayIfOpened();
  }

  void _onText() {
    final words = widget.controller.text;
    if (words == _lastText) return; // a caret move
    _lastText = words;
    if (!_typing && !_byTap) {
      // Set by the screen: shown, but it chooses no category.
      setState(() {});
      return;
    }
    _hi = -1;
    _shut = false;

    final q = words.trim().toLowerCase();
    var category = widget.categoryId;
    var from = _autoFrom;
    if (q.isEmpty) _cleared = null;
    if (from != null && category != null) {
      final source = from.toLowerCase();
      final same =
          q.isNotEmpty &&
          (source.startsWith(q) || q.startsWith(source.split(' ').first));
      if (!same) {
        _cleared = (id: category, emptied: q.isEmpty);
        category = null;
        from = null;
      }
    }
    _clash = null;
    final exact = RankDescriptionsByUseUseCase.exact(widget.past, words);
    if (exact != null && _usable(exact.categoryId)) {
      if (category == null || from != null) {
        category = exact.categoryId;
        from = exact.text;
        _cleared = null;
      } else if (category != exact.categoryId) {
        _clash = exact;
      }
    }
    _autoFrom = from;
    if (category != widget.categoryId) {
      _chose = category;
      widget.onCategory(category);
    }
    setState(() {});
    _sayIfOpened();
  }

  /// Fills the box with [p]; its category comes with it unless one was
  /// tapped. The keyboard goes, so the pad and Add are back.
  void _use(PastDescription p) {
    AppHaptics.selection();
    _byTap = true;
    widget.controller.value = TextEditingValue(
      text: p.text,
      selection: TextSelection.collapsed(offset: p.text.length),
    );
    _byTap = false;
    _focus.unfocus();
    _say(p.text);
  }

  void _clear() {
    _byTap = true;
    widget.controller.clear();
    _byTap = false;
    _say(AddCopy.descriptionCleared);
  }

  void _switchTo(PastDescription p) {
    AppHaptics.selection();
    _autoFrom = p.text;
    _chose = p.categoryId;
    _clash = null;
    widget.onCategory(p.categoryId);
    setState(() {});
  }

  void _say(String words) {
    if (!mounted || !MediaQuery.accessibleNavigationOf(context)) return;
    SemanticsService.announce(words, Directionality.of(context));
  }

  void _sayIfOpened() {
    final open = _list().isNotEmpty;
    if (open && !_wasOpen) _say(AddCopy.suggestionsShown(_list().length));
    _wasOpen = open;
  }

  /// What the list shows now: nothing at rest, while loading or after
  /// Escape.
  List<PastDescription> _list() {
    if (!_typing || _shut || widget.loading) return const [];
    final room = _big || _note(Theme.of(context)) != null ? 2 : 3;
    return RankDescriptionsByUseUseCase.matches(
      widget.past,
      widget.controller.text,
      limit: room,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final list = _list();
    if (list.isEmpty) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => _hi = (_hi + 1) % list.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() => _hi = (_hi <= 0 ? list.length : _hi) - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter && _hi >= 0 && _hi < list.length) {
      _use(list[_hi]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(() {
        _shut = true;
        _hi = -1;
      });
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final hasText = widget.controller.text.isNotEmpty;
    final reduced = AppMotion.isReduced(context);
    final quick = reduced ? Duration.zero : AppMotion.micro;
    OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

    final field = TextField(
      key: widget.fieldKey,
      controller: widget.controller,
      focusNode: _focus,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      keyboardType: TextInputType.text,
      minLines: 1,
      maxLines: 3,
      maxLength: ExpenseValidator.maxNoteLength,
      buildCounter:
          (_, {required currentLength, required isFocused, maxLength}) => null,
      // Room for the list under the box when the field scrolls into view.
      scrollPadding: const EdgeInsets.only(bottom: 200),
      style: (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      decoration: InputDecoration(
        label: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: AddCopy.descriptionLabel,
                style: TextStyle(color: ink, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: ' ${AddCopy.optional}',
                style: TextStyle(color: muted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: AddCopy.noteLabel,
        hintStyle: TextStyle(color: muted, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: theme.colorScheme.surface,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 16, 4, 14),
        border: outline(line.track, 1.5),
        enabledBorder: outline(line.track, 1.5),
        focusedBorder: outline(ink, 2),
        suffixIconConstraints: const BoxConstraints.tightFor(
          width: 48,
          height: 48,
        ),
        // Always there, so the words never reflow as it comes and goes.
        suffixIcon: IgnorePointer(
          ignoring: !hasText,
          child: ExcludeSemantics(
            excluding: !hasText,
            child: AnimatedOpacity(
              opacity: hasText ? 1 : 0,
              duration: quick,
              curve: AppMotion.lineOut,
              child: AnimatedScale(
                scale: hasText || reduced ? 1 : 0.6,
                duration: quick,
                curve: AppMotion.lineOut,
                child: IconButton(
                  key: const Key('descriptionClear'),
                  tooltip: AddCopy.clearDescription,
                  onPressed: _clear,
                  icon: Icon(Icons.cancel_outlined, size: 20, color: muted),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final below = _below(theme, line, muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        field,
        // What is under the box opens and closes; the rest moves with it.
        AppAnimatedSize(
          duration: AppMotion.standard,
          curve: AppMotion.lineOut,
          alignment: Alignment.topCenter,
          child: AppFadeSwap(
            child: KeyedSubtree(key: ValueKey(_typing), child: below),
          ),
        ),
      ],
    );
  }

  Widget _below(ThemeData theme, LineTokens line, Color muted) {
    final note = _note(theme);
    final left = ExpenseValidator.maxNoteLength - widget.controller.text.length;
    final list = _list();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (note != null) note,
        if (left <= 50)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4, start: 2),
            child: Text(
              AddCopy.charactersLeft(left, ExpenseValidator.maxNoteLength),
              style: LineType.meta.copyWith(
                color: left == 0 ? theme.colorScheme.error : muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (list.isNotEmpty)
          _SuggestionList(
            items: list,
            query: widget.controller.text,
            highlighted: _hi,
            category: _category,
            onPick: _use,
          )
        else if (!_typing && widget.controller.text.isEmpty)
          _UsedBefore(
            loading: widget.loading,
            items: widget.past.take(3).toList(),
            category: _category,
            onPick: _use,
          ),
      ],
    );
  }

  /// The line under the box about the category: a clash, a cleared one,
  /// or the one a description chose. Null when there is nothing to say.
  Widget? _note(ThemeData theme) {
    final muted = theme.colorScheme.onSurfaceVariant;
    final style = LineType.meta.copyWith(
      color: muted,
      fontWeight: FontWeight.w600,
    );
    Widget lineOf(Widget child, Object key) => Semantics(
      key: ValueKey(key),
      liveRegion: true,
      container: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: 4, start: 2),
        child: child,
      ),
    );

    final clash = _clash;
    if (clash != null && widget.controller.text.trim() == clash.text) {
      final name = _category(clash.categoryId)?.name ?? '';
      return lineOf(
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Text(AddCopy.usually(clash.text, name), style: style),
            LineTextLink(
              key: const Key('descriptionSwitch'),
              label: AddCopy.switchTo(name),
              onTap: () => _switchTo(clash),
            ),
          ],
        ),
        'clash',
      );
    }
    final cleared = _cleared;
    if (cleared != null) {
      final name = _category(cleared.id)?.name ?? '';
      return lineOf(
        Text(
          cleared.emptied
              ? AddCopy.clearedWithDescription(name)
              : AddCopy.clearedWords(name),
          style: style,
        ),
        'cleared',
      );
    }
    final from = _autoFrom;
    final chosen = _category(widget.categoryId);
    if (from != null &&
        chosen != null &&
        widget.controller.text.trim().toLowerCase().startsWith(
          from.toLowerCase(),
        )) {
      return lineOf(
        Text(AddCopy.asLastTime(chosen.name), style: style),
        'from',
      );
    }
    return null;
  }
}

/// Under the empty box at rest: a clock, then the three descriptions used
/// most, each with its category's icon. While loading, a placeholder of
/// the same height; with none yet, a line saying they will come.
class _UsedBefore extends StatelessWidget {
  final bool loading;
  final List<PastDescription> items;
  final ExpenseCategory? Function(String?) category;
  final ValueChanged<PastDescription> onPick;

  const _UsedBefore({
    required this.loading,
    required this.items,
    required this.category,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Shimmer(
          semanticsLabel: AddCopy.loadingUsedBefore,
          child: const Align(
            alignment: AlignmentDirectional.centerStart,
            child: SkeletonBox(width: 220, height: 20),
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(2, 8, 0, 4),
        child: Text(
          AddCopy.usedBeforeEmpty,
          style: LineType.meta.copyWith(
            color: muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AddCopy.usedBefore,
      child: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 2),
              child: Icon(Icons.history_rounded, size: 18, color: muted),
            ),
            for (final (i, p) in items.indexed)
              _QuickPick(
                key: Key('descriptionUsed_$i'),
                text: p.text,
                category: category(p.categoryId),
                ink: ink,
                muted: muted,
                onTap: () => onPick(p),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickPick extends StatelessWidget {
  final String text;
  final ExpenseCategory? category;
  final Color ink;
  final Color muted;
  final VoidCallback onTap;

  const _QuickPick({
    super.key,
    required this.text,
    required this.category,
    required this.ink,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = category;
    return Semantics(
      button: true,
      label: AddCopy.suggestion(text, c?.name ?? ''),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: context.line.raised,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 10, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (c != null) ...[
                  CategoryIcon(
                    c.icon,
                    size: CategoryIcon.chip,
                    color: muted,
                    name: c.name,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  text,
                  style: LineType.body.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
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

/// While typing: the past descriptions the letters point to, under the
/// box, each with its category. New rows rise in, 25 ms apart; rows that
/// stay don't move.
class _SuggestionList extends StatelessWidget {
  final List<PastDescription> items;
  final String query;
  final int highlighted;
  final ExpenseCategory? Function(String?) category;
  final ValueChanged<PastDescription> onPick;

  const _SuggestionList({
    required this.items,
    required this.query,
    required this.highlighted,
    required this.category,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: line.hair),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: AddCopy.usedBefore,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, p) in items.indexed)
                  FadeSlideIn(
                    key: ValueKey(p.text),
                    index: i,
                    offset: 8,
                    child: _SuggestionRow(
                      key: Key('descriptionSuggestion_$i'),
                      item: p,
                      query: query,
                      highlighted: i == highlighted,
                      category: category(p.categoryId),
                      onTap: () => onPick(p),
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

class _SuggestionRow extends StatelessWidget {
  final PastDescription item;
  final String query;
  final bool highlighted;
  final ExpenseCategory? category;
  final VoidCallback onTap;

  const _SuggestionRow({
    super.key,
    required this.item,
    required this.query,
    required this.highlighted,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final text = item.text;
    final at = RankDescriptionsByUseUseCase.matchAt(text, query);
    final q = query.trim().length;
    final base = LineType.bodyLarge.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );
    final words = at < 0
        ? TextSpan(text: text)
        : TextSpan(
            children: [
              TextSpan(text: text.substring(0, at)),
              TextSpan(
                text: text.substring(at, at + q),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              TextSpan(text: text.substring(at + q)),
            ],
          );
    final c = category;
    return Semantics(
      button: true,
      selected: highlighted,
      label: AddCopy.suggestion(text, c?.name ?? ''),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: highlighted ? line.raised : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: highlighted
              ? BorderSide(color: ink, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      words,
                      style: base,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (c != null) ...[
                    const SizedBox(width: 12),
                    CategoryIcon(
                      c.icon,
                      size: CategoryIcon.chip,
                      color: muted,
                      name: c.name,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      c.name,
                      style: LineType.meta.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w600,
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
