import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/core/widgets/pressable.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_continue_button.dart';

/// A blocked Continue looks inactive but still takes the tap that explains
/// why (the spec, `design-artifacts/onboarding/HANDOVER.md` §2.0 and 5a).
void main() {
  const key = Key('continue');

  Widget host(Widget button, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(20), child: button),
    ),
  );

  Material material(WidgetTester tester) => tester.widget<Material>(
    find.descendant(of: find.byKey(key), matching: find.byType(Material)),
  );

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets('blocked: tappable, calls onBlockedTap, the theme\'s '
        'disabled colours (${theme.brightness.name})', (tester) async {
      var pressed = 0;
      var blockedTaps = 0;
      await tester.pumpWidget(
        host(
          OnboardingContinueButton(
            buttonKey: key,
            blocked: true,
            blockedReason: 'Enter an amount.',
            onPressed: () => pressed++,
            onBlockedTap: () => blockedTaps++,
          ),
          theme: theme,
        ),
      );

      final button = tester.widget<FilledButton>(find.byKey(key));
      expect(button.onPressed, isNotNull);
      await tester.tap(find.byKey(key));
      await tester.pump();
      expect(blockedTaps, 1);
      expect(pressed, 0);

      final ink = theme.colorScheme.onSurface;
      expect(material(tester).color, ink.withValues(alpha: 0.12));
      expect(material(tester).textStyle!.color, ink.withValues(alpha: 0.5));
      expect(tester.widget<Pressable>(find.byType(Pressable)).pressedScale, 1);
    });
  }

  testWidgets('blocked: still a button, with the reason as its hint', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        OnboardingContinueButton(
          buttonKey: key,
          blocked: true,
          blockedReason: 'Enter an amount.',
          onPressed: () {},
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byKey(key)),
      containsSemantics(
        label: 'Continue',
        hint: 'Enter an amount.',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('not blocked: the action colours, the press scale and '
      'onPressed', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      host(
        OnboardingContinueButton(
          buttonKey: key,
          onPressed: () => pressed++,
          onBlockedTap: () => fail('not blocked'),
        ),
      ),
    );
    await tester.tap(find.byKey(key));
    expect(pressed, 1);
    expect(
      material(tester).color,
      AppTheme.lightTheme.extension<LineTokens>()!.action,
    );
    expect(
      tester.widget<Pressable>(find.byType(Pressable)).pressedScale,
      lessThan(1),
    );
  });

  testWidgets('becoming usable keeps the same button (and its focus)', (
    tester,
  ) async {
    Widget button(bool blocked) => host(
      OnboardingContinueButton(
        buttonKey: key,
        blocked: blocked,
        onPressed: () {},
      ),
    );
    await tester.pumpWidget(button(true));
    final before = tester.element(find.byKey(key));
    await tester.pumpWidget(button(false));
    expect(tester.element(find.byKey(key)), same(before));
  });
}
