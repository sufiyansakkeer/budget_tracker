/// Keys for values stored in `SharedPreferences`.
///
/// Every key lives here so that two features can never disagree on the
/// spelling of a shared preference (the active-budget id used to be declared
/// in three separate files).
abstract final class PreferenceKeys {
  /// Id of the budget the dashboard, reports, notifications and the
  /// home-screen widget are scoped to.
  static const String activeBudgetId = 'active_budget_id';

  /// Id of a budget made active by hand after it had ended ("Make
  /// active"): the period set up to follow it doesn't take over from it.
  static const String activeBudgetPinned = 'active_budget_pinned';

  /// `true` until onboarding has completed once.
  static const String isFirstLaunch = 'isFirstLaunch';

  /// Currency converter: last source currency code (e.g. `OMR`).
  static const String converterSourceCurrency = 'converter_source_currency';

  /// Currency converter: last target currency code (e.g. `INR`).
  static const String converterTargetCurrency = 'converter_target_currency';

  /// Currency converter: last valid amount the user entered, as typed.
  static const String converterAmount = 'converter_amount';

  /// When a backup last reached the user, in milliseconds since the epoch.
  static const String lastBackupAt = 'last_backup_at';

  /// The Vibration setting: `false` turns the app's haptics off.
  static const String hapticsEnabled = 'haptics_enabled';

  /// The dock's one-time hint ("Drag along the dock to switch") has been
  /// shown, or the user already dragged the dock.
  static const String dockDragHintShown = 'dock_drag_hint_shown';
}
