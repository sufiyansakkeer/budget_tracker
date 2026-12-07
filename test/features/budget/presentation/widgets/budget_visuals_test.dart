import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/contrast.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_visuals.dart';

/// Budget colours are role-free (audit P-19): none may read as a kind of
/// money (the line, spent, bills, kept aside, savings or over).
void main() {
  test('every budget colour stands apart from the money colours', () {
    for (final t in [LineTokens.light, LineTokens.dark]) {
      final money = {
        'line': t.brand,
        'spent': t.spent,
        'bills': t.bills,
        'kept': t.kept,
        'savings': t.savings,
        'over': t.over,
      };
      for (final (hex, name) in BudgetVisuals.colorOptions) {
        final colour = BudgetVisuals.rawColor(hex);
        for (final MapEntry(key: role, value: c) in money.entries) {
          expect(
            Contrast.deltaE(colour, c),
            greaterThanOrEqualTo(30),
            reason: '$name is close to $role',
          );
        }
      }
    }
  });

  test('retired colours are drawn as the choice that replaced them', () {
    final offered = {for (final (hex, _) in BudgetVisuals.colorOptions) hex};
    for (final retired in [
      '0xFF2196F3',
      '0xFF4CAF50',
      '0xFFFF9800',
      '0xFFF44336',
      '0xFF9C27B0',
      '0xFF009688',
    ]) {
      expect(offered, contains(BudgetVisuals.canonical(retired)));
    }
    expect(BudgetVisuals.canonical(null), isNull);
    expect(BudgetVisuals.canonical('0xFF8E3B9E'), '0xFF8E3B9E');
  });
}
