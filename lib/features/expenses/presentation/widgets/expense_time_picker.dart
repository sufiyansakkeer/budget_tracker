import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../l10n/l10n.dart';

/// Time picker field.
class ExpenseTimePicker extends StatelessWidget {
  final TimeOfDay? time;
  final ValueChanged<TimeOfDay> onChanged;

  const ExpenseTimePicker({
    super.key,
    required this.time,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: time ?? TimeOfDay.now(),
      helpText: context.l10n.expenseTimeHelp,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.l10n;
    final display = time == null ? t.expenseSelectTime : time!.format(context);

    return Semantics(
      button: true,
      label: t.expenseTimeLabel(display),
      onTap: () => _pick(context),
      excludeSemantics: true,
      child: InkWell(
        key: const Key('expenseTimePicker'),
        onTap: () => _pick(context),
        borderRadius: AppSpacing.borderRadiusMd,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: t.activityTime,
            prefixIcon: const Icon(Icons.access_time_rounded),
          ),
          child: Text(
            display,
            style: theme.textTheme.bodyLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
