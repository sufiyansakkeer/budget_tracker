import 'package:equatable/equatable.dart';

import '../../../../core/domain/entities/budget_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/usecases/rank_categories_by_use_usecase.dart';
import '../../domain/usecases/rank_descriptions_by_use_usecase.dart';

enum ExpenseBlocStatus {
  initial,
  loading,
  loaded,
  creating,
  updating,
  deleting,
  success,
  error,
}

/// Which mutation produced the latest [ExpenseBlocStatus.success].
enum ExpenseAction { none, created, updated, deleted, restored }

/// Progress of the quick-add sheet's data ([ExpenseLoadQuickAdd]). [failed]
/// means the budget or the categories could not be read.
enum QuickAddLoad { idle, loading, loaded, failed }

class ExpenseState extends Equatable {
  final ExpenseBlocStatus status;
  final List<ExpenseCategory> categories;

  /// The latest [ExpenseLoadCategories] couldn't read the categories.
  final bool categoriesFailed;
  final ExpenseEntity? expense;
  final String? message;

  /// The mutation behind the latest success, so the UI can offer the right
  /// follow-up (e.g. "Undo" after a delete).
  final ExpenseAction lastAction;

  /// The expense removed by the latest delete, kept until it is restored or
  /// another mutation happens, so a SnackBar "Undo" can bring it back.
  final ExpenseEntity? lastDeleted;

  /// The tab link [lastDeleted] had, so "Undo" puts it back on its tab;
  /// null when it was on no tab.
  final TabLinkSnapshot? lastDeletedLink;

  /// After an add dated today in a running period: that budget's Today's
  /// Safe Spending with the expense counted, for "₹627 left today"; after a
  /// move ([ExpenseUpdate.movedFrom]) of one dated today, the budget it
  /// left. Null otherwise, or when it couldn't be read.
  final SafeToSpendEntity? afterAdd;

  /// Default date captured once when the Add Expense form is initialized.
  final DateTime? initialDate;

  /// Default time captured once when the Add Expense form is initialized.
  final DateTime? initialTime;

  /// Quick add: whether its budget and shortcuts have loaded.
  final QuickAddLoad quickAddLoad;

  /// Quick add: the active budget the expense goes to (null when there is
  /// none, or it could not be read).
  final BudgetEntity? quickAddBudget;

  /// Quick add: the engine's input for that budget today, so the sheet can
  /// show what the amount does to today before saving
  /// (`SafeToSpendCalculator.preview`). Null when it couldn't be read.
  final SafeToSpendInput? quickAddInput;

  /// Quick add: the category shortcuts, most used first.
  final List<ExpenseCategory> frequentCategories;

  /// Every category that can be picked, most used first, then the ones not
  /// used yet: what "Choose a category" lists in both ways of adding.
  final CategoryRanking categoryRanking;

  /// Quick add: today's expenses in [quickAddBudget], oldest first, bill
  /// payments left out: the preview platform's pieces (spec §2.11).
  final List<ExpenseEntity> quickAddToday;

  /// Quick add: every budget running today (not archived), so the sheet
  /// can name where it saves and offer the others when there are several.
  final List<BudgetEntity> quickAddRunning;

  /// Descriptions written before, most used first, each with the category
  /// it was last saved in: what the Description field offers.
  final List<PastDescription> pastDescriptions;

  const ExpenseState({
    this.status = ExpenseBlocStatus.initial,
    this.categories = const [],
    this.categoriesFailed = false,
    this.expense,
    this.message,
    this.lastAction = ExpenseAction.none,
    this.lastDeleted,
    this.lastDeletedLink,
    this.afterAdd,
    this.initialDate,
    this.initialTime,
    this.quickAddLoad = QuickAddLoad.idle,
    this.quickAddBudget,
    this.quickAddInput,
    this.frequentCategories = const [],
    this.categoryRanking = const CategoryRanking(),
    this.quickAddToday = const [],
    this.quickAddRunning = const [],
    this.pastDescriptions = const [],
  });

  bool get isBusy =>
      status == ExpenseBlocStatus.creating ||
      status == ExpenseBlocStatus.updating ||
      status == ExpenseBlocStatus.deleting;

  ExpenseState copyWith({
    ExpenseBlocStatus? status,
    List<ExpenseCategory>? categories,
    bool? categoriesFailed,
    ExpenseEntity? expense,
    bool clearExpense = false,
    String? message,
    bool clearMessage = false,
    ExpenseAction? lastAction,
    ExpenseEntity? lastDeleted,
    TabLinkSnapshot? lastDeletedLink,

    /// Clears [lastDeleted] and [lastDeletedLink] together.
    bool clearLastDeleted = false,
    bool clearLastDeletedLink = false,
    SafeToSpendEntity? afterAdd,
    bool clearAfterAdd = false,
    DateTime? initialDate,
    DateTime? initialTime,
    QuickAddLoad? quickAddLoad,
    BudgetEntity? quickAddBudget,
    bool clearQuickAddBudget = false,
    SafeToSpendInput? quickAddInput,
    bool clearQuickAddInput = false,
    List<ExpenseCategory>? frequentCategories,
    CategoryRanking? categoryRanking,
    List<ExpenseEntity>? quickAddToday,
    List<BudgetEntity>? quickAddRunning,
    List<PastDescription>? pastDescriptions,
  }) {
    return ExpenseState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      categoriesFailed: categoriesFailed ?? this.categoriesFailed,
      expense: clearExpense ? null : (expense ?? this.expense),
      message: clearMessage ? null : (message ?? this.message),
      lastAction: lastAction ?? this.lastAction,
      lastDeleted: clearLastDeleted ? null : (lastDeleted ?? this.lastDeleted),
      lastDeletedLink: clearLastDeleted || clearLastDeletedLink
          ? null
          : (lastDeletedLink ?? this.lastDeletedLink),
      afterAdd: clearAfterAdd ? null : (afterAdd ?? this.afterAdd),
      initialDate: initialDate ?? this.initialDate,
      initialTime: initialTime ?? this.initialTime,
      quickAddLoad: quickAddLoad ?? this.quickAddLoad,
      quickAddBudget: clearQuickAddBudget
          ? null
          : (quickAddBudget ?? this.quickAddBudget),
      quickAddInput: clearQuickAddInput
          ? null
          : (quickAddInput ?? this.quickAddInput),
      frequentCategories: frequentCategories ?? this.frequentCategories,
      categoryRanking: categoryRanking ?? this.categoryRanking,
      quickAddToday: quickAddToday ?? this.quickAddToday,
      quickAddRunning: quickAddRunning ?? this.quickAddRunning,
      pastDescriptions: pastDescriptions ?? this.pastDescriptions,
    );
  }

  @override
  List<Object?> get props => [
    status,
    categories,
    categoriesFailed,
    expense,
    message,
    lastAction,
    lastDeleted,
    lastDeletedLink,
    afterAdd,
    initialDate,
    initialTime,
    quickAddLoad,
    quickAddBudget,
    quickAddInput,
    frequentCategories,
    categoryRanking,
    quickAddToday,
    quickAddRunning,
    pastDescriptions,
  ];
}
