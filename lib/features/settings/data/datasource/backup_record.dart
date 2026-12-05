import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/preference_keys.dart';

/// When a backup last reached the user (saved to a folder or shared), so
/// the Tools tab can say "Last backed up Thu 3 Dec" or "Never backed up".
class BackupRecord {
  final SharedPreferences prefs;
  final DateTime Function() clock;

  BackupRecord(this.prefs, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  /// Null until the first backup that reached the user.
  DateTime? get lastBackupAt {
    final ms = prefs.getInt(PreferenceKeys.lastBackupAt);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Records a backup made now; returns its time.
  Future<DateTime> markNow() async {
    final now = clock();
    await prefs.setInt(PreferenceKeys.lastBackupAt, now.millisecondsSinceEpoch);
    return now;
  }
}
