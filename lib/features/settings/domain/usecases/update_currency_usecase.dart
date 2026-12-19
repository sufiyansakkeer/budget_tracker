import '../entities/settings_failure.dart';
import '../repository/settings_repository.dart';
import '../../../../l10n/l10n.dart';

/// Updates the application currency code.
class UpdateCurrencyUseCase {
  final SettingsRepository repository;

  UpdateCurrencyUseCase({required this.repository});

  Future<SettingsResult<void>> call(String code, String symbol) async {
    if (code.isEmpty) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.invalidData,
          message: L10n.current.currencyCodeEmpty,
        ),
      );
    }
    try {
      await repository.setCurrency(code, symbol);
      return const SettingsSuccess(null);
    } catch (e) {
      return SettingsError(
        SettingsFailure(
          type: SettingsErrorType.saveFailure,
          message: 'Failed to save currency preference: ${e.toString()}',
        ),
      );
    }
  }
}
