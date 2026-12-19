@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/category_icons/category_glyph.dart';
import 'package:monivo/features/categories/domain/entities/category_catalog.dart';

import 'golden_harness.dart';

/// The drawn set as the spec gives it: every icon at 16 and 22 dp, and
/// selected on an 18 dp chip (its solid, details cut out to the chip's
/// ink), then a missing icon's first letter.
class _Specimen extends StatelessWidget {
  const _Specimen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final key in CategoryCatalog.iconNames)
              SizedBox(
                width: 104,
                height: 34,
                child: Row(
                  children: [
                    CategoryIcon(key, size: 16, color: ink),
                    const SizedBox(width: 6),
                    CategoryIcon(key, color: ink),
                    const SizedBox(width: 6),
                    Container(
                      width: 40,
                      height: 30,
                      decoration: BoxDecoration(
                        color: ink,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      alignment: Alignment.center,
                      child: CategoryIcon(
                        key,
                        size: CategoryIcon.chip,
                        selected: true,
                        color: theme.scaffoldBackgroundColor,
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: 104,
              height: 34,
              child: Row(
                children: [
                  CategoryIcon('', color: ink, name: 'commute'),
                  const SizedBox(width: 6),
                  CategoryIcon('gone', color: ink, name: 'Zumba'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets('category icons: the drawn set, outline and selected', (
    tester,
  ) async {
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 680) * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        goldenFrame(child: const _Specimen(), brightness: brightness),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_icons.${brightness.name}.png'),
      );
    }
  }, skip: goldenSkip);
}
