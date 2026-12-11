import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/navigation/app_nav_destinations.dart';
import 'package:monivo/core/navigation/nav_glide.dart';

/// The dock's one pill as painted ([GlidePainter]).
GlidePainter dockPillPainter(WidgetTester tester) =>
    tester.widget<CustomPaint>(find.byKey(const Key('nav_pill'))).painter!
        as GlidePainter;

/// The dock's pill at full height, in global coordinates.
Rect dockPillRect(WidgetTester tester) {
  final painter = dockPillPainter(tester);
  final origin = tester.getTopLeft(find.byKey(const Key('nav_pill')));
  return Rect.fromLTRB(
    origin.dx + painter.span.left,
    origin.dy + painter.top,
    origin.dx + painter.span.right,
    origin.dy + painter.top + GlideSpan.height,
  );
}

/// The id of the dock tab the pill rests on (56 dp wide, centred on the
/// tab's icon), or null while it is between tabs.
String? dockPillOn(WidgetTester tester) {
  final pill = dockPillRect(tester);
  if ((pill.width - GlideSpan.width).abs() > 0.01) return null;
  for (final d in appNavDestinations) {
    final icon = find.descendant(
      of: find.byKey(d.key),
      matching: find.byType(Icon),
    );
    if (icon.evaluate().isEmpty) continue;
    if ((tester.getCenter(icon.first) - pill.center).distance < 0.01) {
      return d.id;
    }
  }
  return null;
}

/// The id of the dock tab drawn lit (its label at 700).
String? dockLitTab(WidgetTester tester) {
  for (final d in appNavDestinations) {
    final style = tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.descendant(
                  of: find.byKey(d.key),
                  matching: find.text(d.label),
                ),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style;
    if (style.fontWeight == FontWeight.w700) return d.id;
  }
  return null;
}
