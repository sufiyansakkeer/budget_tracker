import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/refused_key_note.dart';

import '../../helpers/haptics_recorder.dart';

void main() {
  testWidgets('a refused key is felt as a refusal', (tester) async {
    final haptics = recordHaptics(tester);
    final controller = RefusedKeyController();
    addTearDown(controller.dispose);
    controller.refuse('Two decimals at most');
    await tester.pump();
    expect(haptics, [rejectHaptic]);
  });
}
