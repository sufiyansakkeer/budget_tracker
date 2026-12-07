import 'package:equatable/equatable.dart';

import '../../../expenses/domain/entities/expense_category.dart';
import '../../domain/entities/pay_later_tab.dart';
import '../../domain/entities/tab_ledger.dart';

enum TabFormStatus { loading, ready, notFound, loadFailed }

class TabFormState extends Equatable {
  final TabFormStatus status;

  /// The tab being edited; null when creating.
  final PayLaterTab? original;

  /// The tab has purchases or payments, so its currency is fixed.
  final bool hasActivity;

  /// The tab being edited with what it owes, for the settle-up dates and
  /// the branch preview; null when creating.
  final TabLedger? ledger;

  /// Currency a new tab starts with.
  final String defaultCurrency;
  final List<ExpenseCategory> categories;
  final bool saving;

  /// Set once after a successful save.
  final PayLaterTab? saved;

  /// Message for a failed save, shown once.
  final String? saveError;

  const TabFormState({
    this.status = TabFormStatus.loading,
    this.original,
    this.hasActivity = false,
    this.ledger,
    this.defaultCurrency = 'INR',
    this.categories = const [],
    this.saving = false,
    this.saved,
    this.saveError,
  });

  TabFormState copyWith({
    TabFormStatus? status,
    PayLaterTab? original,
    bool? hasActivity,
    TabLedger? ledger,
    String? defaultCurrency,
    List<ExpenseCategory>? categories,
    bool? saving,
    PayLaterTab? saved,
    String? saveError,
    bool clearSaveError = false,
  }) => TabFormState(
    status: status ?? this.status,
    original: original ?? this.original,
    hasActivity: hasActivity ?? this.hasActivity,
    ledger: ledger ?? this.ledger,
    defaultCurrency: defaultCurrency ?? this.defaultCurrency,
    categories: categories ?? this.categories,
    saving: saving ?? this.saving,
    saved: saved ?? this.saved,
    saveError: clearSaveError ? null : (saveError ?? this.saveError),
  );

  @override
  List<Object?> get props => [
    status,
    original,
    hasActivity,
    ledger,
    defaultCurrency,
    categories,
    saving,
    saved,
    saveError,
  ];
}
