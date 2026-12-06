import 'package:equatable/equatable.dart';

import '../../domain/entities/pay_later_overview.dart';

enum PayLaterOverviewStatus { initial, loading, loaded, error }

class PayLaterOverviewState extends Equatable {
  final PayLaterOverviewStatus status;
  final PayLaterOverview? overview;

  /// What a failed first load says.
  final String? errorMessage;

  const PayLaterOverviewState({
    this.status = PayLaterOverviewStatus.initial,
    this.overview,
    this.errorMessage,
  });

  PayLaterOverviewState copyWith({
    PayLaterOverviewStatus? status,
    PayLaterOverview? overview,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return PayLaterOverviewState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, overview, errorMessage];
}
