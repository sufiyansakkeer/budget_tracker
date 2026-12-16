import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/change_motion.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/pay/bill_pay_sheet.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

final _now = DateTime(2026, 12, 9, 10);
DateTime _day(int d) => DateTime(2026, 12, d);

final _december = BudgetEntity(
  id: 'december',
  name: 'December',
  monthlyAmount: 30000,
  remainingAmount: 24000,
  currency: 'INR',
  startDate: _day(1),
  endDate: _day(30),
  createdAt: _day(1),
  updatedAt: _day(1),
);

final _power = BillEntity(
  id: 'power',
  title: 'Electricity',
  amount: 1850,
  currency: 'INR',
  category: BillCategory.utilities,
  dueDate: _day(15),
  budgetId: 'december',
  recurrenceType: RecurrenceType.monthly,
  reminderEnabled: false,
  createdAt: _day(1),
  updatedAt: _day(1),
);

/// Offers December; a payment would never answer (the bloc is closed
/// before one is asked for).
class _NeverAnswers extends FakePayBillUseCase {
  _NeverAnswers()
    : super(
        const BillError(
          BillFailure(type: BillErrorType.databaseFailure, message: 'unset'),
        ),
        target: BillSuccess(_december),
        budgets: [_december],
      );

  @override
  Future<BillResult<BillPaymentOutcome>> call(
    String billId, {
    double? amount,
    DateTime? date,
    String? budgetId,
    String? categoryId,
  }) => Completer<BillResult<BillPaymentOutcome>>().future;
}

void main() {
  late DateTime Function() sheetClock;
  late _NeverAnswers pay;

  setUp(() async {
    await getIt.reset();
    sheetClock = BillPaySheet.clock;
    BillPaySheet.clock = () => _now;
    pay = _NeverAnswers();
    getIt.registerSingleton<PayBillUseCase>(pay);
  });

  tearDown(() async {
    BillPaySheet.clock = sheetClock;
    MotionHold.hold(Duration.zero);
    await getIt.reset();
  });

  testWidgets('the screen behind has gone when Save is tapped: the hold on '
      "its motion is let go at once and the sheet says it wasn't recorded", (
    tester,
  ) async {
    final bills = SafeSpendFakeBillRepository()..store[_power.id] = _power;
    final bloc = buildTestBillBloc(bills, payBill: pay);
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
    BillPaySheet.show(screen, _power, bloc: bloc).then((_) => returned = true);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('billPaySave')), findsOneWidget);

    // Home closes its bloc when its screen goes, the sheet still open.
    unawaited(bloc.close());
    await tester.pump();
    await tester.tap(find.byKey(const Key('billPaySave')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    expect(MotionHold.active, isFalse);
    expect(find.text("Couldn't record it. Try again."), findsOneWidget);

    await tester.tap(find.byKey(const Key('billPayClose')));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
  });
}
