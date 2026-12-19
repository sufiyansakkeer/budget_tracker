import 'package:flutter/material.dart';

import '../../../../core/widgets/money_shape.dart';
import '../../../plan/presentation/plan_copy.dart';

/// "● Already counted when bought" (the spec): under the amount a tab
/// owes, with the filled dot the line uses for spent money, so the shape
/// says it too. Tab purchases came out of the budget on the day they were
/// bought; paying the tab later doesn't change today's amount, which the
/// settle-up shows when it happens.
class AlreadyCountedLabel extends StatelessWidget {
  const AlreadyCountedLabel({super.key});

  static const double _size = 15;
  static const double _height = 1.4;
  static const double _dot = 12;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    // The dot centres on the first line, whatever the text scale.
    final lineHeight = MediaQuery.textScalerOf(context).scale(_size) * _height;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: (lineHeight - _dot) / 2),
          child: const MoneyShape(kind: MoneyShapeKind.spent, size: _dot),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            PlanCopy.alreadyCountedWhenBought,
            style: TextStyle(
              fontSize: _size,
              height: _height,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
      ],
    );
  }
}
