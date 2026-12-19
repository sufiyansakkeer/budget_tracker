import '../entities/category_failure.dart';
import '../repository/category_repository.dart';
import '../../../../l10n/l10n.dart';

/// Permanently removes a custom category that no expense references.
///
/// System categories and categories in use cannot be deleted — archive them
/// instead, so history keeps its labels and the database foreign key holds.
class DeleteCategoryUseCase {
  final CategoryRepository repository;

  const DeleteCategoryUseCase({required this.repository});

  /// How many expenses use category [id]: more than none and [call]
  /// refuses, so the screen offers to archive it instead.
  Future<int> usage(String id) => repository.countExpenses(id);

  Future<CategoryResult<void>> call(String id) async {
    try {
      final current = await repository.getCategoryById(id);
      if (current == null) {
        return CategoryError(
          CategoryFailure(
            type: CategoryErrorType.notFound,
            message: L10n.current.categoryNotFound,
          ),
        );
      }
      if (current.isSystem) {
        return CategoryError(
          CategoryFailure(
            type: CategoryErrorType.systemCategory,
            message: L10n.current.categoryBuiltInNoDelete,
          ),
        );
      }
      final count = await repository.countExpenses(id);
      if (count > 0) {
        return CategoryError(
          CategoryFailure(
            type: CategoryErrorType.inUse,
            message: L10n.current.categoryInUse(count, current.name),
          ),
        );
      }
      await repository.deleteCategory(id);
      return const CategorySuccess(null);
    } catch (e) {
      return CategoryError(
        CategoryFailure(
          type: CategoryErrorType.databaseFailure,
          message: 'Failed to delete category: $e',
        ),
      );
    }
  }
}
