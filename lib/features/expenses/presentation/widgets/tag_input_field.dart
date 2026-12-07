import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../domain/validators/expense_validator.dart';
import '../quick_add/add_parts.dart';

/// Allows adding/removing multiple tags as chips. A tag is added with +
/// or the keyboard's Done; a form that saves calls
/// [TagInputFieldState.commitPending] so a tag still being typed is kept.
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
  late final List<String> _tags = List.of(widget.initialTags);
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Adds the text still in the field as a tag, as + would. Returns why
  /// it couldn't be added (it is then shown on the field), or null. Text
  /// that is already a tag is simply cleared: nothing is lost.
  String? commitPending() {
    final text = _controller.text.trim();
    if (text.isEmpty) return null;
    if (_tags.contains(text)) {
      setState(() {
        _controller.clear();
        _error = null;
      });
      return null;
    }
    return _addTag();
  }

  String? _addTag() {
    final text = _controller.text.trim();
    if (text.isEmpty) return null;

    if (_tags.length >= ExpenseValidator.maxTags) {
      final error = 'You can add up to ${ExpenseValidator.maxTags} tags';
      setState(() => _error = error);
      return error;
    }
    if (_tags.contains(text)) {
      final error = '"$text" is already added';
      setState(() => _error = error);
      return error;
    }

    setState(() {
      _tags.add(text);
      _controller.clear();
      _error = null;
    });
    widget.onTagsChanged(List.unmodifiable(_tags));
    return null;
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
      _error = null;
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
                  label: '#$tag',
                  semanticsLabel: 'Remove tag $tag',
                  icon: null,
                  trailingIcon: Icons.close_rounded,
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
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Add a tag',
            suffixIcon: IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: _addTag,
              tooltip: 'Add tag',
            ),
            errorText: _error,
          ),
          onFieldSubmitted: (_) => _addTag(),
        ),
      ],
    );
  }
}
