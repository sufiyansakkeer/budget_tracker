/// What a today post's actions do, and the background entry the plugin
/// starts for them ([notificationBackgroundHandler]).
///
/// ```dart
/// final result = await actions.handle(response); // NotificationResponse
/// ```
///
/// Each background action records, undoes or reads a typed reply through
/// the one outside path (`recordFromOutside` / `undoFromOutside`: handed to
/// the app when it is alive, else written alone), keeps what came of it
/// ([TodayResult]) and re-posts. Actions that open the app (Other, Check,
/// Convert, Add expense while locked) are the main isolate's
/// (`NotificationService.handleNotificationResponse`).
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/di/injection.dart' show getIt;
import '../../expenses/domain/entities/expense_category.dart';
import '../../expenses/domain/entities/expense_entity.dart';
import '../../expenses/domain/repository/expense_repository.dart';
import '../../expenses/domain/usecases/rank_categories_by_use_usecase.dart';
import '../../expenses/domain/usecases/rank_descriptions_by_use_usecase.dart';
import '../data/outside_channel.dart';
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../domain/typed_expense_parser.dart';
import '../outside_background.dart';
import 'today_notification.dart';
import 'today_post.dart';

/// The plugin's background entry: an action on a today post with the app
/// not in front (Android's `ActionBroadcastReceiver` engine, iOS's
/// background engine, started with the plugin registrant AppDelegate
/// sets). iOS gets background time first (`monivo/outside`), since the
/// plugin hands the system its completion right after starting the engine.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  final task = await OutsideChannel.beginBackgroundTask('monivo.notification');
  try {
    await ensureOutsideReady();
    await getIt<TodayActions>().handle(response);
  } catch (error, stackTrace) {
    developer.log(
      '[Today] Action ${response.actionId} failed',
      name: 'Outside',
      error: error,
      stackTrace: stackTrace,
    );
  } finally {
    await OutsideChannel.endBackgroundTask(task);
  }
}

/// What a typed reply is matched against: descriptions used before and
/// the categories, most used first.
typedef TypedContext = ({
  List<PastDescription> past,
  List<ExpenseCategory> ranked,
  Map<String, ExpenseCategory> categories,
});

/// Reads [TypedContext] as Quick add does (the last 90 days, all budgets).
Future<TypedContext> readTypedContext(
  ExpenseRepository expenses, {
  DateTime? now,
}) async {
  final at = now ?? DateTime.now();
  final categories = await expenses.getCategories();
  List<ExpenseEntity> recent;
  try {
    recent = await expenses.getExpenses(
      from: DateTime(at.year, at.month, at.day - 90),
      to: at,
    );
  } catch (_) {
    recent = const [];
  }
  return (
    past: const RankDescriptionsByUseUseCase()(
      categories: categories,
      expenses: recent,
    ),
    ranked: const RankCategoriesByUseUseCase()
        .rank(categories: categories, expenses: recent)
        .all,
    categories: {for (final c in categories) c.id: c},
  );
}

class TodayActions {
  final Future<OutsideOutcome> Function(OutsideRequest request) _record;
  final Future<OutsideOutcome> Function(OutsideUndo undo) _undo;
  final Future<OutsideSnapshot> Function() _snapshot;
  final TodayNotification _notification;
  final Future<TypedContext> Function() _typed;
  final DateTime Function() _clock;

  TodayActions({
    required Future<OutsideOutcome> Function(OutsideRequest request) record,
    required Future<OutsideOutcome> Function(OutsideUndo undo) undo,
    required Future<OutsideSnapshot> Function() snapshot,
    required TodayNotification notification,
    required Future<TypedContext> Function() typed,
    DateTime Function()? clock,
  }) : _record = record,
       _undo = undo,
       _snapshot = snapshot,
       _notification = notification,
       _typed = typed,
       _clock = clock ?? DateTime.now;

  /// A swipe on an iOS today post (its category has `.customDismissAction`;
  /// the plugin sends it to the background engine with no action id). A
  /// tap has an empty id too, but comes as `selectedNotification`.
  static bool isDismissal(NotificationResponse response) =>
      (response.actionId ?? '').isEmpty &&
      response.notificationResponseType ==
          NotificationResponseType.selectedNotificationAction;

  /// Runs [response]'s action and re-posts. Returns what came of it (null
  /// when nothing new is said); does nothing for a tap or an action that
  /// opens the app.
  Future<TodayResult?> handle(NotificationResponse response) async {
    final payload = TodayPayload.decode(response.payload);
    final id = response.actionId;
    if (payload == null) return null;
    if (isDismissal(response)) {
      await _notification.dismissed(payload.day);
      return null;
    }
    if (todayOpenFor(id) != null) return null;
    final result = await _run(payload, id!, response.input);
    final snapshot = await _snapshot();
    if (result == null) {
      // Nothing new to say (a stale day, no budget): the post shows the
      // state as it is now, without the old result.
      await _notification.results.clear();
    }
    await _notification.repost(snapshot, result: result, force: true);
    return result;
  }

  Future<TodayResult?> _run(TodayPayload p, String id, String? input) async {
    final slot = TodayIds.slotOf(id);
    if (slot != null) {
      final item = p.items.where((i) => i.slot == slot).firstOrNull;
      if (item == null) return null;
      final outcome = await _record(
        OutsideRequest(
          source: OutsideSource.notification,
          key: '${p.nonce}:$id',
          title: item.title,
          note: item.note,
          amount: item.amount,
          categoryId: item.categoryId,
          tabId: item.tabId,
          day: p.day,
        ),
      );
      return _recorded(
        outcome,
        title: item.title,
        amount: item.amount,
        category: item.categoryName,
        tab: item.tabName,
        slot: slot,
        today: item.today + 1,
      );
    }
    switch (id) {
      case TodayIds.undo:
        final undo = p.undo;
        if (undo == null) return null;
        final outcome = await _undo(
          OutsideUndo(source: OutsideSource.notification, expenseId: undo.id),
        );
        return outcome.ok
            ? TodayUndone(at: _clock(), title: undo.title, amount: undo.amount)
            : TodayFailed(at: _clock(), title: undo.title);
      case TodayIds.typed:
        return _typedReply(p, input ?? '');
      case TodayIds.category0 || TodayIds.category1:
        final ask = p.ask;
        final index = id == TodayIds.category0 ? 0 : 1;
        if (ask == null || index >= ask.choices.length) return null;
        final choice = ask.choices[index];
        final title = ask.title.isEmpty ? choice.name : ask.title;
        final outcome = await _record(
          OutsideRequest(
            source: OutsideSource.notification,
            key: '${p.nonce}:$id',
            title: title,
            note: ask.title.isEmpty ? null : ask.title,
            amount: ask.amount,
            categoryId: choice.id,
            day: p.day,
          ),
        );
        return _recorded(
          outcome,
          title: title,
          amount: ask.amount,
          category: choice.name,
        );
      default:
        return null;
    }
  }

  Future<TodayResult?> _typedReply(TodayPayload p, String input) async {
    final parse = TypedExpenseParser.parse(input, currency: p.currency);
    if (parse is! TypedAmount) return TodayRefused.of(parse, _clock());
    final context = await _typed();
    switch (TypedExpenseParser.resolve(
      parse,
      past: context.past,
      ranked: context.ranked,
    )) {
      case TypedNewWord(:final title, :final choices):
        return TodayAsking(
          at: _clock(),
          amount: parse.amount,
          title: title,
          choices: [for (final c in choices) (id: c.id, name: c.name)],
        );
      case TypedKnown(:final title, :final categoryId):
        final outcome = await _record(
          OutsideRequest(
            source: OutsideSource.notification,
            key: '${p.nonce}:${TodayIds.typed}',
            title: title,
            note: title,
            amount: parse.amount,
            categoryId: categoryId,
            day: p.day,
          ),
        );
        return _recorded(
          outcome,
          title: title,
          amount: parse.amount,
          category: context.categories[categoryId]?.name,
        );
    }
  }

  TodayResult? _recorded(
    OutsideOutcome outcome, {
    required String title,
    required double amount,
    String? category,
    String? tab,
    int? slot,
    int today = 1,
  }) {
    final id = outcome.expenseId;
    switch (outcome.status) {
      case OutsideStatus.saved || OutsideStatus.alreadySaved when id != null:
        return TodayRecorded(
          at: _clock(),
          expenseId: id,
          title: title,
          amount: amount,
          category: category,
          tab: tab,
          slot: slot,
          today: today,
        );
      case OutsideStatus.staleDay ||
          OutsideStatus.noBudget ||
          OutsideStatus.notRunning:
        return null;
      default:
        return TodayFailed(at: _clock(), title: title);
    }
  }
}
