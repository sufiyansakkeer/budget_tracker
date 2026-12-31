import 'dart:async';

import 'package:monivo/core/dates/date_range_format.dart';

/// Runs before every test file. The tests' world is 2026 ("9 Dec" has no
/// year in it), so the year dates are written against is fixed too: on the
/// real clock those expectations would fail from 1 January 2027.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppDates.yearClock = () => DateTime(2026, 12, 9, 10);
  await testMain();
}
