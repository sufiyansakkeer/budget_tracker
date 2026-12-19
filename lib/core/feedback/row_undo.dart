import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../../l10n/l10n.dart';

/// While an Undo notice is on screen, the row it can undo offers "Undo" to
/// screen readers as a custom action, so Undo is reachable from the row
/// itself and not only from the notice at the foot of the screen.
///
/// One notice shows at a time (each replaces the last), so there is one
/// [current] offer. It ends when its notice closes, however that happens.
abstract final class RowUndo {
  /// The label screen readers give the action.
  static String get label => L10n.current.commonUndo;

  /// Equal to every other action with the same label, so a new one per
  /// read is the same action to the semantics tree.
  static CustomSemanticsAction get action =>
      CustomSemanticsAction(label: label);

  /// The row that can be undone now, and how; null when no notice offers
  /// Undo.
  static final ValueNotifier<RowUndoOffer?> current = ValueNotifier(null);

  /// Offers Undo on the row [rowId] while [notice] is up. [undo] is what
  /// the notice's own Undo does; the row's action runs it, closes the
  /// notice and says "Undone".
  static void offer({
    required String rowId,
    required ScaffoldFeatureController<SnackBar, SnackBarClosedReason> notice,
    required ScaffoldMessengerState messenger,
    required VoidCallback undo,
  }) {
    final offer = RowUndoOffer._(rowId, () {
      final direction = Directionality.maybeOf(messenger.context);
      undo();
      if (messenger.mounted) {
        messenger.hideCurrentSnackBar(reason: SnackBarClosedReason.action);
      }
      SemanticsService.announce(
        L10n.current.coreUndone,
        direction ?? TextDirection.ltr,
      );
    });
    current.value = offer;
    notice.closed.whenComplete(() {
      if (identical(current.value, offer)) current.value = null;
    });
  }

  /// The row's custom semantics actions with Undo added while it is on
  /// offer for [rowId]; [others] are the row's own actions.
  static Map<CustomSemanticsAction, VoidCallback>? actionsFor(
    String rowId, [
    Map<CustomSemanticsAction, VoidCallback>? others,
  ]) {
    final offer = current.value;
    if (offer == null || offer.rowId != rowId) return others;
    return {...?others, action: offer._run};
  }

  /// Clears the offer; tests start each case from nothing.
  @visibleForTesting
  static void reset() => current.value = null;
}

/// One row's Undo, while its notice is up.
final class RowUndoOffer {
  final String rowId;
  final VoidCallback _run;

  const RowUndoOffer._(this.rowId, this._run);
}

/// Rebuilds [builder] when the Undo offer changes, handing it the row's
/// custom semantics actions ([RowUndo.actionsFor]) for [rowId].
class RowUndoSemantics extends StatelessWidget {
  final String rowId;
  final Map<CustomSemanticsAction, VoidCallback>? actions;
  final Widget Function(
    BuildContext context,
    Map<CustomSemanticsAction, VoidCallback>? actions,
  )
  builder;

  const RowUndoSemantics({
    super.key,
    required this.rowId,
    this.actions,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RowUndoOffer?>(
      valueListenable: RowUndo.current,
      builder: (context, _, _) =>
          builder(context, RowUndo.actionsFor(rowId, actions)),
    );
  }
}
