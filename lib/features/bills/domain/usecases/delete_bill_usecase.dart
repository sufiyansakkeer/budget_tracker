import '../entities/bill_failure.dart';
import '../repository/bill_repository.dart';
import '../../../../l10n/l10n.dart';

/// Deletes a bill by id.
class DeleteBillUseCase {
  final BillRepository repository;

  DeleteBillUseCase({required this.repository});

  Future<BillResult<void>> call(String id) async {
    if (id.isEmpty) {
      return BillError(
        BillFailure(
          type: BillErrorType.invalidInput,
          message: L10n.current.billIdEmpty,
        ),
      );
    }

    try {
      final existing = await repository.getBillById(id);
      if (existing == null) {
        return BillError(
          BillFailure(
            type: BillErrorType.notFound,
            message: L10n.current.billNotFound,
          ),
        );
      }
      await repository.deleteBill(id);
      return const BillSuccess(null);
    } catch (e) {
      return BillError(
        BillFailure(
          type: BillErrorType.databaseFailure,
          message: 'Failed to delete bill: ${e.toString()}',
        ),
      );
    }
  }
}
