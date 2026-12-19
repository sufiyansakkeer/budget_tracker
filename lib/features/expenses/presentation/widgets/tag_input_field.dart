import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/expense_tag.dart';
import '../../domain/validators/expense_validator.dart';
import '../quick_add/add_parts.dart';

/// Allows adding/removing multiple tags as chips. A tag is added with +
/// or the keyboard's Done; a form that saves calls
/// [TagInputFieldState.commitPending] so a tag still being typed is kept.
///
/// A tag is tidied as it is added ([ExpenseTag.shown]: no leading "#",
/// spaces collapsed); one already there in any case isn't added again, the
/// note under the field names it ("Already added as #work") and its chip is
/// outlined in ink for 600 ms. A new tag stops at [ExpenseTag.maxLength]
/// characters; tags saved before keep their text.
class TagInputField extends StatefulWidget {
  final List<String> initialTags;
  final ValueChanged<List<String>> onTagsChanged;

  const TagInputField({
    super.key,
    this.initialTags = const [],
    required this.onTagsChanged,
  });

  @override
  State<TagInputField> createState() => TagInputFieldState();
}

class TagInputFieldState extends State<TagInputField> {
  /// How long the chip a duplicate was caught as stays outlined.
  static const Duration outlineFor = Duration(milliseconds: 600);

  late final List<String> _tags = List.of(widget.initialTags);
  final TextEditingController _controller = TextEditingController();

  /// The line under the field: why a tag wasn't added. Ink, not crimson.
  String? _note;

  /// The tag a duplicate was caught as, outlined for [outlineFor].
  String? _outlined;
  Timer? _outlineTimer;

  @override
  void dispose() {
    _outlineTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Adds the text still in the field as a tag, as + would. Returns why
  /// it couldn't be added (it is then shown under the field), or null.
  /// Text that is already a tag is simply cleared: nothing is lost.
  String? commitPending() {
    final text = ExpenseTag.shown(_controller.text);
    if (text.isEmpty) return null;
    if (_tags.any((t) => ExpenseTag.same(t, text))) {
      setState(() {
        _controller.clear();
        _note = null;
      });
      return null;
    }
    return _addTag();
  }

  String? _addTag() {
    final text = ExpenseTag.shown(_controller.text);
    if (text.isEmpty) return null;

    if (_tags.length >= ExpenseValidator.maxTags) {
      return _say(context.l10n.expenseTagLimit(ExpenseValidator.maxTags));
    }
    final existing = _tags.where((t) => ExpenseTag.same(t, text)).firstOrNull;
    if (existing != null) {
      // The first spelling stays; its chip is pointed out, once.
      if (!AppMotion.isReduced(context)) {
        _outlineTimer?.cancel();
        _outlineTimer = Timer(outlineFor, () {
          if (mounted) setState(() => _outlined = null);
        });
        setState(() => _outlined = existing);
      }
      return _say(context.l10n.expenseTagAlready(ExpenseTag.label(existing)));
    }
    final tooLong = ExpenseValidator.validateNewTag(text);
    if (tooLong != null) return _say(tooLong);

    setState(() {
      _tags.add(text);
      _controller.clear();
      _note = null;
    });
    widget.onTagsChanged(List.unmodifiable(_tags));
    return null;
  }

  /// Shows [note] under the field; a screen reader hears it.
  String _say(String note) {
    setState(() => _note = note);
    return note;
  }

  /// Stops a new tag at [ExpenseTag.maxLength] characters (a typed "#"
  /// isn't counted) and says so.
  TextEditingValue _capLength(TextEditingValue old, TextEditingValue value) {
    if (ExpenseValidator.validateNewTag(value.text) == null) return value;
    final runes = value.text.runes.toList();
    while (runes.isNotEmpty &&
        ExpenseValidator.validateNewTag(String.fromCharCodes(runes)) != null) {
      runes.removeLast();
    }
    final text = String.fromCharCodes(runes);
    _say(ExpenseValidator.tagTooLong);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _changed(String text) {
    // The cap's note stays while the tag is at the cap; any other note
    // goes with the next edit.
    final atCap = ExpenseTag.shown(text).runes.length >= ExpenseTag.maxLength;
    if (_note == null || (_note == ExpenseValidator.tagTooLong && atCap)) {
      return;
    }
    setState(() => _note = null);
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
      _note = null;
    });
    widget.onTagsChanged(List.unmodifiable(_tags));
  }

  @override
  Widget build(BuildContext context) {
    // Tags as removable ink chips ("#work ×"), then the underline field
    // that adds one (spec: underline fields, ink chips).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_tags.isNotEmpty) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tag in _tags)
                AddChip(
                  key: Key('tag_$tag'),
                  label: ExpenseTag.label(tag),
                  semanticsLabel: context.l10n.expenseRemoveTag(
                    ExpenseTag.shown(tag),
                  ),
                  icon: null,
                  trailingIcon: Icons.close_rounded,
                  outlined: tag == _outlined,
                  onTap: () => _removeTag(tag),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        TextFormField(
          key: const Key('tagInputField'),
          controller: _controller,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.none,
          inputFormatters: [TextInputFormatter.withFunction(_capLength)],
          decoration: InputDecoration(
            hintText: context.l10n.expenseAddTagHint,
            suffixIcon: IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: _addTag,
              tooltip: context.l10n.activityFilterAddTag,
            ),
          ),
          onChanged: _changed,
          onFieldSubmitted: (_) => _addTag(),
        ),
        if (_note case final note?) _noteLine(context, note),
      ],
    );
  }

  /// "ⓘ Already added as #work" under the field, in ink.
  Widget _noteLine(BuildContext context, String note) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Padding(
      key: const Key('tagNote'),
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(Icons.info_outline_rounded, size: 16, color: ink),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                note,
                style: theme.textTheme.bodySmall?.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
