/// outside: P5 — Settings → Privacy → "Add from the lock screen" (tile A).
///
/// Off by default, Android only (iOS asks for Face ID before a control
/// opens an app, so there is nothing to opt into). It can't be turned on
/// while App lock is on: the switch rests and says why. Turning App lock on
/// turns it off, so it never comes back by itself when App lock goes off.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_motion.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../settings/presentation/widgets/settings_tile.dart';
import '../data/lock_screen_add.dart';
import '../outside_copy.dart';

class LockScreenAddTile extends StatefulWidget {
  /// App lock is on: the switch rests, off.
  final bool appLockOn;

  final LockScreenAddStore store;

  /// The platform; Android shows the row, any other shows nothing.
  final TargetPlatform? platform;

  const LockScreenAddTile({
    super.key,
    required this.appLockOn,
    this.store = const LockScreenAdd(),
    this.platform,
  });

  @override
  State<LockScreenAddTile> createState() => _LockScreenAddTileState();
}

class _LockScreenAddTileState extends State<LockScreenAddTile> {
  bool _on = false;

  bool get _android =>
      (widget.platform ?? defaultTargetPlatform) == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_android) unawaited(_load());
  }

  Future<void> _load() async {
    final on = await widget.store.read();
    if (!mounted) return;
    setState(() => _on = on);
    _offUnderAppLock();
  }

  @override
  void didUpdateWidget(LockScreenAddTile old) {
    super.didUpdateWidget(old);
    if (widget.appLockOn && !old.appLockOn) _offUnderAppLock();
  }

  /// App lock wins: the opt-in is turned off, not just hidden.
  void _offUnderAppLock() {
    if (!widget.appLockOn || !_on) return;
    setState(() => _on = false);
    unawaited(widget.store.save(false));
  }

  void _set(bool on) {
    AppHaptics.toggle(on);
    setState(() => _on = on);
    unawaited(widget.store.save(on));
  }

  @override
  Widget build(BuildContext context) {
    if (!_android) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final blocked = widget.appLockOn;
    final on = _on && !blocked;
    final note = blocked
        ? OutsideCopy.lockScreenAddBlocked
        : on
        ? OutsideCopy.lockScreenAddOn
        : OutsideCopy.lockScreenAddOff;
    return SwitchListTile(
      key: const Key('settingsLockScreenAdd'),
      contentPadding: EdgeInsets.zero,
      secondary: const SettingsIcon(Icons.lock_open_outlined),
      title: Text(
        OutsideCopy.lockScreenAddTitle,
        style: theme.textTheme.titleSmall,
      ),
      // The line under it says what the switch does now; it cross-fades
      // when that changes (in place with reduced motion).
      subtitle: AnimatedSwitcher(
        duration: AppMotion.isReduced(context)
            ? Duration.zero
            : AppMotion.crossFade,
        switchInCurve: AppMotion.lineOut,
        switchOutCurve: AppMotion.lineOut,
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.topStart,
          children: [...previous, ?current],
        ),
        child: Text(note, key: ValueKey(note)),
      ),
      value: on,
      onChanged: blocked ? null : _set,
    );
  }
}
