import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../constants/app_motion.dart';
import '../feedback/app_haptics.dart';

/// Tells a [RefusedKeyNote] that a pad key was refused, and why.
class RefusedKeyController extends ChangeNotifier {
  String? _message;
  int _times = 0;

  /// The reason on show, or null.
  String? get message => _message;

  /// Shows [message] under the figure and nudges it; the same reason twice
  /// in a row nudges again.
  void refuse(String message) {
    AppHaptics.reject();
    _message = message;
    _times++;
    notifyListeners();
  }

  void _clear() {
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }
}

/// An amount pad's figure with the line that says why a key did nothing
/// (onboarding's pattern, on every pad): the figure nudges sideways over
/// 180 ms (still with reduced motion) and the reason shows for 1.8 s in a
/// line kept under it, ink, 13 sp, no fill. The line is always there,
/// 20 dp at 100 % text and scaling with it, empty until a key is refused,
/// so nothing moves. A screen reader hears the reason.
class RefusedKeyNote extends StatefulWidget {
  final RefusedKeyController controller;
  final Widget figure;

  /// Shown in the line while nothing is refused (e.g. "tap to change").
  final Widget? idle;

  const RefusedKeyNote({
    super.key,
    required this.controller,
    required this.figure,
    this.idle,
  });

  /// How long a reason stays.
  static const Duration showFor = Duration(milliseconds: 1800);

  /// The nudge.
  static const Duration nudge = Duration(milliseconds: 180);

  @override
  State<RefusedKeyNote> createState() => _RefusedKeyNoteState();
}

class _RefusedKeyNoteState extends State<RefusedKeyNote>
    with SingleTickerProviderStateMixin {
  late final AnimationController _nudge = AnimationController(
    vsync: this,
    duration: RefusedKeyNote.nudge,
  );
  Timer? _timer;
  int _seen = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant RefusedKeyNote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _timer?.cancel();
    _nudge.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final controller = widget.controller;
    final message = controller.message;
    if (message != null && controller._times != _seen) {
      _seen = controller._times;
      _timer?.cancel();
      _timer = Timer(RefusedKeyNote.showFor, controller._clear);
      if (!AppMotion.isReduced(context)) _nudge.forward(from: 0);
      SemanticsService.announce(
        message,
        Directionality.maybeOf(context) ?? TextDirection.ltr,
      );
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = widget.controller.message;
    final reduced = AppMotion.isReduced(context);
    final style = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
      fontSize: 13,
      height: 20 / 13,
      color: theme.colorScheme.onSurface,
    );
    final idle = widget.idle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _nudge,
          builder: (context, child) {
            final v = _nudge.value;
            if (v <= 0 || v >= 1) return child!;
            const offsets = [0.0, -5.0, 4.0, -2.0, 0.0];
            final t = AppMotion.lineInOut.transform(v) * (offsets.length - 1);
            final i = t.floor().clamp(0, offsets.length - 2);
            final x = offsets[i] + (offsets[i + 1] - offsets[i]) * (t - i);
            return Transform.translate(offset: Offset(x, 0), child: child);
          },
          child: widget.figure,
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.textScalerOf(context).scale(20),
          ),
          child: AnimatedSwitcher(
            // Words in 120 ms, out 160 ms; in place with reduced motion.
            duration: reduced ? Duration.zero : AppMotion.micro,
            reverseDuration: reduced ? Duration.zero : AppMotion.crossFade,
            child: message != null
                ? ExcludeSemantics(
                    // Announced once when refused; not read again.
                    key: ValueKey(
                      'refused:$message:${widget.controller._times}',
                    ),
                    child: Text(
                      message,
                      key: const Key('refusedKeyNote'),
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  )
                : idle ?? const SizedBox.shrink(key: ValueKey('idle')),
          ),
        ),
      ],
    );
  }
}
