import '../entities/category_catalog.dart';
import '../../../../l10n/l10n.dart';

/// Pure validation rules for category input. Returns a message or null.
abstract final class CategoryValidator {
  static const int maxNameLength = 40;

  static final RegExp _hex = RegExp(r'^#[0-9A-Fa-f]{6}$');

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return L10n.current.categoryNameEmpty;
    if (name.length > maxNameLength) {
      return L10n.current.categoryNameTooLong(maxNameLength);
    }
    return null;
  }

  /// An icon from the catalogue, or [CategoryCatalog.noIcon]: a category
  /// may be saved before one is chosen, and shows its first letter.
  static String? validateIcon(String? value) {
    if (value == null) return L10n.current.categoryChooseIcon;
    if (value == CategoryCatalog.noIcon) return null;
    if (!CategoryCatalog.isKnownIcon(value)) {
      return L10n.current.categoryUnknownIcon;
    }
    return null;
  }

  static String? validateColor(String? value) {
    if (value == null || value.isEmpty) {
      return L10n.current.categoryChooseColour;
    }
    if (!_hex.hasMatch(value.trim())) return L10n.current.categoryColourFormat;
    return null;
  }

  /// Two names collide when they match ignoring case and surrounding spaces.
  static bool sameName(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();
}
