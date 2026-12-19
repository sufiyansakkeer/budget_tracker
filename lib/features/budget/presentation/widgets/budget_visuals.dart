import 'package:flutter/material.dart';

import '../../../../core/domain/entities/budget_entity.dart';
import '../../../expenses/presentation/widgets/category_visuals.dart';
import '../../../../l10n/l10n.dart';

/// Shared icon/colour mapping for budgets so the list, form and details
/// screens always draw a budget the same way.
class BudgetVisuals {
  BudgetVisuals._();

  /// Icon choices offered in the budget form, with accessible labels.
  static const List<(String, String, IconData)> iconOptions = [
    ('personal', 'Personal', Icons.person_rounded),
    ('family', 'Family', Icons.family_restroom_rounded),
    ('vacation', 'Vacation', Icons.beach_access_rounded),
    ('wedding', 'Wedding', Icons.favorite_rounded),
    ('business', 'Business', Icons.business_center_rounded),
    ('travel', 'Travel', Icons.flight_takeoff_rounded),
    ('home', 'Home', Icons.home_rounded),
  ];

  /// Colour choices offered in the budget form (stored as `0xAARRGGBB`).
  ///
  /// Role-free: none is near tangerine (free to spend), navy (spent),
  /// cobalt (bills), amber (kept aside), green (savings) or crimson (over),
  /// so a budget's colour never reads as a kind of money (each at least
  /// ΔE 30 from all of them, light and dark).
  static const List<(String, String)> colorOptions = [
    ('0xFF8E3B9E', 'Plum'),
    ('0xFFB0358C', 'Berry'),
    ('0xFF7B5A45', 'Brown'),
    ('0xFF5E6B3A', 'Moss'),
    ('0xFF1F6F78', 'Petrol'),
    ('0xFF5F7487', 'Slate'),
  ];

  /// The colours the form used to offer (raw Material blue, green, orange,
  /// red, purple and teal), each drawn as the role-free choice in its place.
  static const Map<String, String> _retired = {
    '0xFF2196F3': '0xFF1F6F78',
    '0xFF4CAF50': '0xFF5E6B3A',
    '0xFFFF9800': '0xFF7B5A45',
    '0xFFF44336': '0xFFB0358C',
    '0xFF9C27B0': '0xFF8E3B9E',
    '0xFF009688': '0xFF5F7487',
  };

  /// An icon choice's label in the app's language ([iconOptions]' own
  /// label is the English one).
  static String iconLabel(String id) {
    final t = L10n.current;
    return switch (id) {
      'personal' => t.budgetIconPersonal,
      'family' => t.budgetIconFamily,
      'vacation' => t.budgetIconVacation,
      'wedding' => t.budgetIconWedding,
      'business' => t.budgetIconBusiness,
      'travel' => t.budgetIconTravel,
      'home' => t.budgetIconHome,
      _ => id,
    };
  }

  /// A colour choice's name in the app's language ([colorOptions]' own
  /// name is the English one).
  static String colorName(String hex) {
    final t = L10n.current;
    return switch (hex) {
      '0xFF8E3B9E' => t.budgetColourPlum,
      '0xFFB0358C' => t.budgetColourBerry,
      '0xFF7B5A45' => t.budgetColourBrown,
      '0xFF5E6B3A' => t.budgetColourMoss,
      '0xFF1F6F78' => t.budgetColourPetrol,
      '0xFF5F7487' => t.budgetColourSlate,
      _ => hex,
    };
  }

  /// [hex] as one of [colorOptions]: a retired colour becomes the choice
  /// that replaced it, so an old budget still shows as chosen in the form.
  static String? canonical(String? hex) {
    if (hex == null) return null;
    return _retired[hex] ?? hex;
  }

  static IconData iconFor(String? name) {
    for (final option in iconOptions) {
      if (option.$1 == name) return option.$3;
    }
    return Icons.account_balance_wallet_rounded;
  }

  /// The budget's accent colour, adapted for contrast on the current theme,
  /// falling back to the palette primary.
  static Color colorFor(BuildContext context, BudgetEntity budget) {
    final hex = canonical(budget.color);
    if (hex == null || hex.isEmpty) {
      return Theme.of(context).colorScheme.primary;
    }
    return CategoryVisuals.adaptiveColor(context, hex);
  }

  /// Raw (un-adapted) colour for a stored hex, used for swatches.
  static Color rawColor(String hex) =>
      CategoryVisuals.colorFor(canonical(hex)!);
}

/// Lifecycle of a budget relative to today.
enum BudgetPhase { running, upcoming, ended, archived }

extension BudgetPhaseX on BudgetEntity {
  BudgetPhase phaseOn(DateTime now) {
    if (isArchived) return BudgetPhase.archived;
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (today.isBefore(start)) return BudgetPhase.upcoming;
    if (today.isAfter(end)) return BudgetPhase.ended;
    return BudgetPhase.running;
  }
}
