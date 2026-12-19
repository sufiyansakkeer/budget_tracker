/// What Monivo's outside window reads and writes, behind one interface so
/// the card can be tested without a database.
library;

import 'dart:developer' as developer;

import '../../../core/currency/money_math.dart';
import '../../../core/di/injection.dart';
import '../../budget/domain/entities/budget_error.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../../dashboard/domain/usecases/get_today_expenses_usecase.dart';
import '../../dashboard/presentation/line/line_copy.dart';
import '../../pay_later/domain/entities/pay_later_failure.dart';
import '../../pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import '../domain/get_outside_snapshot_usecase.dart';
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../outside_background.dart';

/// Today as the card finds it, before it records anything.
class OutsideCardStart {
  final OutsideState state;

  /// Today's figures before the save; null unless [state] is ready.
  final SafeToSpendEntity? today;

  /// Today's spending as the line's pieces, oldest first.
  final List<LineExpense> pieces;

  /// More than one budget runs today: the card says where it went.
  final bool severalRunning;

  /// The active budget, for the not-running words.
  final String? budgetName;
  final DateTime? budgetStart;
  final DateTime? budgetEnd;

  const OutsideCardStart({
    required this.state,
    this.today,
    this.pieces = const [],
    this.severalRunning = false,
    this.budgetName,
    this.budgetStart,
    this.budgetEnd,
  });
}

/// A Pay later tab once a purchase is on it: "Ravi’s canteen", ₹1,300 owed.
typedef OutsideTabTotal = ({String name, double owed, String currency});

abstract interface class OutsideWindowSource {
  /// Today's figures and pieces, read before the save.
  Future<OutsideCardStart> start();

  /// Records through the one outside path (handed to the app when alive).
  Future<OutsideOutcome> record(OutsideRequest request);

  /// Takes it back through the same path.
  Future<OutsideOutcome> undo(OutsideUndo undo);

  /// [budgetId]'s figures today, read again after a save or undo.
  Future<SafeToSpendEntity?> figures(String budgetId);

  /// Tab [tabId]'s name and what it owes now; null when unreadable.
  Future<OutsideTabTotal?> tab(String tabId);
}

/// The window's source in the outside engine: the slim graph's use cases
/// and `recordFromOutside`.
class AppOutsideWindowSource implements OutsideWindowSource {
  final DateTime Function() _clock;

  AppOutsideWindowSource({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  @override
  Future<OutsideCardStart> start() async {
    final snapshot = await getIt<GetOutsideSnapshotUseCase>()(now: _clock());
    final today = snapshot.today;
    var pieces = const <LineExpense>[];
    if (snapshot.state == OutsideState.ready && today != null) {
      try {
        final todays = await getIt<GetTodayExpensesUseCase>()(
          budgetId: today.budgetId,
          day: snapshot.day,
        );
        pieces = [
          for (final e in todays)
            if (e.billId == null)
              (
                id: e.id,
                title: (e.note?.trim().isNotEmpty ?? false)
                    ? e.note!.trim()
                    : e.categoryName,
                amount: e.amount,
              ),
        ];
      } catch (error) {
        developer.log(
          '[Outside] Could not read today’s expenses: $error',
          name: 'Outside',
        );
      }
    }
    return OutsideCardStart(
      state: snapshot.state,
      today: today,
      pieces: today == null ? const [] : linePieces(today, pieces),
      severalRunning: snapshot.severalRunning,
      budgetName: snapshot.budgetName,
      budgetStart: snapshot.budgetStart,
      budgetEnd: snapshot.budgetEnd,
    );
  }

  @override
  Future<OutsideOutcome> record(OutsideRequest request) =>
      recordFromOutside(request);

  @override
  Future<OutsideOutcome> undo(OutsideUndo undo) => undoFromOutside(undo);

  @override
  Future<SafeToSpendEntity?> figures(String budgetId) async {
    try {
      final now = _clock();
      final result = await getIt<GetSafeToSpendUseCase>()(
        budgetId: budgetId,
        referenceDate: DateTime(now.year, now.month, now.day),
      );
      if (result case BudgetSuccess(:final data) when data.isRunning) {
        return data;
      }
    } catch (error) {
      developer.log(
        '[Outside] Could not read figures: $error',
        name: 'Outside',
      );
    }
    return null;
  }

  @override
  Future<OutsideTabTotal?> tab(String tabId) async {
    try {
      final result = await getIt<GetPayLaterOverviewUseCase>()();
      if (result case PayLaterSuccess(:final data)) {
        for (final ledger in data.tabs) {
          if (ledger.tab.id == tabId) {
            return (
              name: ledger.tab.name,
              owed: ledger.owed,
              currency: ledger.tab.currency,
            );
          }
        }
      }
    } catch (error) {
      developer.log(
        '[Outside] Could not read the tab: $error',
        name: 'Outside',
      );
    }
    return null;
  }
}

/// Today's pieces as Home and Quick add draw them: the expenses, or one
/// piece for all of today when they don't add up to what the engine
/// counted (some couldn't be read).
List<LineExpense> linePieces(
  SafeToSpendEntity today,
  List<LineExpense> listed,
) {
  final money = MoneyMath.forCurrency(today.currency);
  final sum = money.sumUnits([for (final e in listed) e.amount]);
  if (sum == money.toUnits(today.todayDiscretionary)) return listed;
  if (today.todayDiscretionary <= 0) return const [];
  return [(id: 'today', title: '', amount: today.todayDiscretionary)];
}
