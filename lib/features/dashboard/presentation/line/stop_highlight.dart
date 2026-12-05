import 'package:flutter/widgets.dart';

/// Which day's stop is lit on Home's line: the day of the Coming up row
/// that is pressed or focused, so the row and its stop read as one
/// (option A). Owns the notifier; the painter repaints from it.
class StopHighlightScope extends StatefulWidget {
  final Widget child;

  const StopHighlightScope({super.key, required this.child});

  @override
  State<StopHighlightScope> createState() => _StopHighlightScopeState();
}

class _StopHighlightScopeState extends State<StopHighlightScope> {
  final ValueNotifier<DateTime?> _lit = ValueNotifier(null);

  @override
  void dispose() {
    _lit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      StopHighlight(lit: _lit, child: widget.child);
}

/// Hands the lit day down to the line and the Coming up rows. Never
/// rebuilds its dependants: listeners read [lit] directly.
class StopHighlight extends InheritedWidget {
  final ValueNotifier<DateTime?> lit;

  const StopHighlight({super.key, required this.lit, required super.child});

  /// The notifier, or null outside a [StopHighlightScope].
  static ValueNotifier<DateTime?>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StopHighlight>()?.lit;

  @override
  bool updateShouldNotify(StopHighlight old) => !identical(old.lit, lit);
}
