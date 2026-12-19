/// Quick add in Monivo's outside window (tile A, the widget's +, New
/// expense, Change on the card, the lock paths): the app's own
/// [QuickAddSheet], unchanged, over the app you were in.
///
/// Motion is the sheet's own (IMPLEMENT.md §3.5): it rises 200 ms lineOut
/// over its scrim and drops 160 ms lineIn; after Add the notice rises 40 ms
/// later with its 4 s countdown and Undo, then the window closes. Back, a
/// swipe down or the scrim closes it from wherever it is. Reduced motion:
/// the sheet and notice appear in place, the countdown still runs.
///
/// Where the sheet would go on in the app (More details, setting up a
/// budget, the next period, a new tab), Monivo itself opens there.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_motion.dart';
import '../../../core/navigation/add_success_signal.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_snack.dart';
import '../../dashboard/presentation/line/home_set_up_focus.dart';
import '../../expenses/presentation/bloc/expense_bloc.dart';
import '../../expenses/presentation/quick_add/quick_add_sheet.dart';

class OutsideQuickAdd extends StatefulWidget {
  /// What the sheet starts with (Change on the card); empty otherwise.
  final double? initialAmount;
  final String? initialNote;
  final String? currency;

  /// A new bloc for the sheet.
  final ExpenseBloc Function() createBloc;

  /// The sheet (and its notice) are done: the window closes.
  final VoidCallback onClosed;

  /// The sheet asked for a place in the app.
  final ValueChanged<String> onOpenApp;

  // outside: P5
  /// Over the lock screen (the tile's opt-in): the sheet's locked view,
  /// which shows no more than the widget does and marks what it adds
  /// "Added while locked".
  final bool lockedView;

  const OutsideQuickAdd({
    super.key,
    this.initialAmount,
    this.initialNote,
    this.currency,
    required this.createBloc,
    required this.onClosed,
    required this.onOpenApp,
    this.lockedView = false, // outside: P5
  });

  /// How long the window stays after an add: the sheet's drop, the
  /// notice's 40 ms lag, its countdown and exit, and a beat.
  static final Duration noticeTime =
      AppMotion.addSheetExit +
      const Duration(milliseconds: 40) +
      AppSnack.undoDuration +
      AppSnack.undoExit +
      const Duration(milliseconds: 100);

  @override
  State<OutsideQuickAdd> createState() => _OutsideQuickAddState();
}

class _OutsideQuickAddState extends State<OutsideQuickAdd> {
  bool _added = false;
  bool _done = false;
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    AddSuccessSignal.instance.addListener(_onAdded);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_open());
    });
  }

  @override
  void dispose() {
    AddSuccessSignal.instance.removeListener(_onAdded);
    _closeTimer?.cancel();
    super.dispose();
  }

  // Rebuilt so the tap-outside-closes area turns on.
  void _onAdded() {
    if (mounted) setState(() => _added = true);
  }

  Future<void> _open() async {
    final route = await AppBottomSheet.show<String>(
      context: context,
      showDragHandle: false,
      enter: AppMotion.addSheet,
      exit: AppMotion.addSheetExit,
      builder: (_) => BlocProvider<ExpenseBloc>(
        create: (_) => widget.createBloc(),
        child: QuickAddSheet(
          initialAmount: widget.initialAmount,
          initialNote: widget.initialNote,
          currency: widget.currency,
          lockedView: widget.lockedView, // outside: P5
        ),
      ),
    );
    if (!mounted) return;
    if (route != null) {
      widget.onOpenApp(route == HomeSetUpFocus.route ? '/app/home' : route);
      return;
    }
    if (!_added) return _close();
    // The notice runs its countdown over the app below, then the window
    // goes. With TalkBack on it stays until it is answered or closed.
    if (MediaQuery.accessibleNavigationOf(context)) return;
    _closeTimer = Timer(OutsideQuickAdd.noticeTime, _close);
  }

  void _close() {
    if (_done) return;
    _done = true;
    widget.onClosed();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        key: const Key('outsideQuickAdd'),
        backgroundColor: Colors.transparent,
        // After the sheet: a tap outside the notice closes the window
        // (the expense stays).
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _added ? _close : null,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
