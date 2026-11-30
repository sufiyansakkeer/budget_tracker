import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/app_tone.dart';
import 'package:monivo/core/widgets/app_notice.dart';

void main() {
  testWidgets("the action starts on the text's edge and keeps 48dp height "
      '(review: "Link bills" sat 12px in)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AppNotice(
            tone: AppTone.info,
            icon: Icons.link_off_rounded,
            title: 'Bills not linked',
            message: '1 upcoming bill isn’t linked to a budget.',
            action: TextButton(
              onPressed: () {},
              child: const Text('Link bills'),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('Link bills')).dx,
      tester.getTopLeft(find.text('Bills not linked')).dx,
    );
    expect(
      tester.getSize(find.byType(TextButton)).height,
      greaterThanOrEqualTo(48),
    );
  });
}
