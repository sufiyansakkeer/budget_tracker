import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_state.dart';
import 'package:monivo/features/bills/presentation/pay/bill_pay_sheet.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

final _gym = BillEntity(
  id: 'gym',
  title: 'Gym',
  amount: 200,
  currency: 'INR',
  category: BillCategory.other,
  dueDate: DateTime(2026, 12, 7),
  recurrenceType: RecurrenceType.weekly,
  reminderEnabled: false,
  createdAt: DateTime(2026, 11, 1),
  updatedAt: DateTime(2026, 11, 1),
);

void main() {
  late SafeSpendFakeBillRepository bills;
  late BillBloc bloc;

  setUp(() async {
    await getIt.reset();
    bills = SafeSpendFakeBillRepository()..store[_gym.id] = _gym;
    // No budget can take the payment: it is marked paid without one.
    getIt.registerSingleton<PayBillUseCase>(
      FakePayBillUseCase(
        const BillError(
          BillFailure(type: BillErrorType.databaseFailure, message: 'unused'),
        ),
      ),
    );
  });

  tearDown(() async {
    await bloc.close();
    await getIt.reset();
  });

  testWidgets('no budget can take it, from a screen with no BillBloc of its '
      'own (Home): it is marked paid on the bloc passed in, and show waits '
      'for its answer', (tester) async {
    // Made in the test, so its events run on the test's clock.
    bloc = buildTestBillBloc(bills);
    late BuildContext screen;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) {
            screen = context;
            return const Scaffold();
          },
        ),
      ),
    );

    var returned = false;
    final states = <BillState>[];
    final listening = bloc.stream.listen(states.add);
    addTearDown(listening.cancel);
    BillPaySheet.show(screen, _gym, bloc: bloc).then((_) => returned = true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Mark as paid?'), findsOneWidget);

    await tester.tap(find.text('Mark paid'));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(
      states.map((s) => s.status),
      contains(BillBlocStatus.success),
      reason: 'answered before show returned (Home then closes its bloc)',
    );
    expect(states.last.message, 'Bill marked as paid');
  });
}
