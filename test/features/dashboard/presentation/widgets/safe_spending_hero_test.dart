import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import 'package:monivo/features/dashboard/presentation/widgets/dashboard_info.dart';
import 'package:monivo/features/dashboard/presentation/widgets/safe_to_spend_copy.dart';

// The C4 Home replaced the old SafeSpendingHero; what stays here covers the
// copy and info sheet it shared with the live Home.
void main() {
  test('labels every status distinctly', () {
    final labels = SafeToSpendStatus.values
        .map(SafeToSpendCopy.statusLabel)
        .toSet();
    expect(labels, hasLength(SafeToSpendStatus.values.length));
    expect(labels, contains('Spend carefully'));
    expect(labels, contains("Over today's amount"));
  });

  test('the info sheet explains the bar', () {
    final notes = DashboardInfo.safeSpending('INR').additionalNotes!;
    expect(notes, contains("The bar is today's amount"));
    expect(notes, contains('the extra in amber'));
  });
}
