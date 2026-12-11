import 'package:flutter/foundation.dart';

/// Where Android's predictive back gesture is while it previews the way
/// home from a tab (the shell's back preview).
///
/// On the root of Activity, Reports or Plan, Back goes to Today. While the
/// user swipes back, `AppShell` claims the gesture and reports its progress
/// here. The page container shrinks the tab over Today, and the dock
/// stretches its pill toward Today, both in step with [progress].
///
/// * [phase] is [TabBackPhase.dragging] while the finger moves,
///   [TabBackPhase.settling] while a cancelled gesture eases back to 0, and
///   [TabBackPhase.idle] otherwise. A committed gesture goes straight to
///   idle as the shell switches to Today.
/// * [fromLeft] is true when the swipe started at the left edge; the page
///   shifts toward that side.
/// * [committed] is true from a commit until the next gesture starts, so
///   the container can carry the leaving page on from where the preview
///   left it.
class TabBackGesture extends ChangeNotifier {
  TabBackGesture._();

  /// A gesture of its own, for a test.
  @visibleForTesting
  TabBackGesture.forTest();

  /// The app's one gesture.
  static final TabBackGesture instance = TabBackGesture._();

  TabBackPhase _phase = TabBackPhase.idle;
  double _progress = 0;
  bool _fromLeft = true;
  bool _committed = false;

  TabBackPhase get phase => _phase;

  /// 0 at the start of the swipe, 1 at its furthest.
  double get progress => _progress;

  bool get fromLeft => _fromLeft;

  bool get committed => _committed;

  /// Whether the preview is on screen (dragging or settling back).
  bool get previewing => _phase != TabBackPhase.idle;

  /// The gesture started.
  void start({required bool fromLeft}) {
    _phase = TabBackPhase.dragging;
    _progress = 0;
    _fromLeft = fromLeft;
    _committed = false;
    notifyListeners();
  }

  /// The gesture moved, or a cancelled one eased back by one frame.
  void update(double progress) {
    if (_phase == TabBackPhase.idle) return;
    _progress = progress.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// The user let go to stay: the preview eases back from where it is.
  void settle() {
    if (_phase == TabBackPhase.idle) return;
    _phase = TabBackPhase.settling;
    notifyListeners();
  }

  /// The preview is over without going anywhere.
  void end() {
    _phase = TabBackPhase.idle;
    _progress = 0;
    notifyListeners();
  }

  /// The user let go to go home. Call before switching to Today, so the
  /// container and the dock can carry on from the preview's shape.
  void commit() {
    _committed = true;
    _phase = TabBackPhase.idle;
    notifyListeners();
  }

  /// The commit's motion has been picked up; forget it.
  void consumeCommit() {
    _committed = false;
    _progress = 0;
  }
}

enum TabBackPhase { idle, dragging, settling }
