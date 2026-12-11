import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/theme/app_theme.dart';

/// A route built from the theme (a plain MaterialPageRoute) moves as the
/// app's own pages do: never the 800 ms fade-forwards, nothing over 300 ms.
void main() {
  for (final (name, theme) in [
    ('light', AppTheme.lightTheme),
    ('dark', AppTheme.darkTheme),
  ]) {
    test('$name theme: page transitions are the app routes\' builders', () {
      final builders = theme.pageTransitionsTheme.builders;
      expect(
        builders,
        AppPageTransitions.platformTransitions.builders,
        reason: name,
      );
      expect(
        builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );
      expect(
        builders[TargetPlatform.iOS],
        isA<CupertinoPageTransitionsBuilder>(),
      );
      for (final builder in builders.values) {
        expect(builder, isNot(isA<FadeForwardsPageTransitionsBuilder>()));
        expect(builder.transitionDuration, AppMotion.page);
        expect(builder.reverseTransitionDuration, AppMotion.standard);
      }
    });
  }
}
