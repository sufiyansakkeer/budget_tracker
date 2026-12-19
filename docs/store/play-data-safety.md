# Google Play Data safety form: Monivo

These answers are for the Play Console **App content → Data safety** form, with the code that
supports each one. Line numbers are from `feature/tab-extra-charge` on 2026-12-18.

Rules applied (checked 2026-12-18,
<https://support.google.com/googleplay/android-developer/answer/10787469>):

- **Collect** means sending data off the user's device. Data processed only on the device
  doesn't need to be disclosed.
- **Share** means transferring collected data to a third party. A transfer the user starts
  themselves, where they expect the data to go (for example the share sheet), is not sharing.
- Every app must fill in the form and give a privacy policy link, even one that collects
  nothing.

---

## Summary of answers

| Question | Answer |
| --- | --- |
| Does your app collect or share any of the required user data types? | **No** |
| Is all user data collected encrypted in transit? | Not asked when the answer above is No. If the form asks: **Yes**. The only request a store build makes is HTTPS (see below). |
| Do you provide a way for users to request deletion? | Not asked when the answer above is No. There are no accounts. Data is deleted in the app, or by uninstalling. |
| Privacy policy URL | `TO CONFIRM`: the hosted copy of `privacy-policy.md` |

This holds only for a **store build** with `--dart-define=STORE_BUILD=true`. Without that flag
the app also calls GitHub (see "Network calls").

---

## Where the data lives

| Data | Where it is stored | Evidence |
| --- | --- | --- |
| Budgets, expenses (amount, category, note, tags, date and time), bills, bill payments, categories, settings | Local SQLite database `smart_monivo_db` (Drift). No remote data source exists for these. | `lib/core/database/app_database.dart:918-919` (`driftDatabase(name: 'smart_monivo_db')`); tables at lines 12-283; schema v13 at line 343 |
| Pay later tabs, including an optional free-text **contact** field | Same local database | `lib/core/database/app_database.dart:216-243` (`contact` at line 225) |
| Receipt photos | App documents folder `receipts/`. Only the local path goes in the database. | `lib/features/expenses/data/services/receipt_storage_service.dart:11` ("never uploads anywhere"), `:25` |
| Exchange-rate cache | Local tables `exchange_rates` and `converter_currencies` | `lib/core/database/app_database.dart:189-208` |
| Preferences (theme, active budget, haptics, notification times) | SharedPreferences, on the device | e.g. `lib/core/constants/preference_keys.dart` |
| Widget, tile and shortcut figures | home_widget shared preferences (Android) or App Group defaults (iOS), on the device | `lib/features/widgets/home_widget_service.dart`; `ios/MonivoWidget/MonivoWidget.swift:36` |

**On-device features that send nothing:** notifications are scheduled locally
(`AndroidScheduleMode.inexactAllowWhileIdle` in
`lib/features/settings/domain/services/notification_service.dart:729`;
`android/app/src/main/kotlin/com/example/monivo/MorningScheduler.kt:62`). The
Home insights, the forecast and Today's Safe Spending are computed on the device.

---

## Network calls

| Call | When | What is sent | Evidence |
| --- | --- | --- | --- |
| `https://api.frankfurter.dev/v2/rate/{base}/{quote}` and `/v2/currencies` | Only when the user opens the currency converter and needs a rate it hasn't cached | Two ISO currency codes in the URL path and an `Accept` header. No key, no identifiers, no budget data. HTTPS only (`Uri.https`). | `lib/core/constants/frankfurter_config.dart:12, 24, 27`; `lib/features/currency_converter/data/datasources/frankfurter_remote_datasource_impl.dart` (`_getJson` sends only `Accept: application/json`) |
| `https://api.github.com/repos/sufiyansakkeer/budget_tracker/releases/latest` | **Never in a store build.** GitHub builds check for updates on launch. | No user data | `lib/core/constants/github_config.dart:11-12`; gated by `lib/core/constants/build_flags.dart:9-12` and `lib/main.dart:381` |

**Why the converter is not "collection":** the request carries currency codes, which are not
one of Play's user data types, and nothing that identifies the user. The response is a public
rate. Frankfurter says its API "doesn't collect or log personal data, IP addresses, or request
URLs" (<https://frankfurter.dev/>, read 2026-12-18). **TO CONFIRM:** whether you treat the IP
address the device exposes to any server as collection. Google's guidance doesn't name it, and
the usual reading for a keyless public API like this is No.

---

## User-initiated transfers (not "sharing")

| Action | How | Evidence |
| --- | --- | --- |
| Back up, export CSV/JSON, export a report (CSV/PDF) | The user picks a folder in the system save dialog, or an app in the share sheet | `lib/core/files/file_delivery_service.dart:66` (`FilePicker.platform.saveFile`), `:78` (`Share.shareXFiles`) |
| Restore, import | The user picks a file | `lib/features/settings/presentation/widgets/restore_backup_flow.dart:125`; `lib/features/settings/presentation/pages/settings_screen.dart:139` |

Each one starts with the user's tap, and the user chooses where the file goes. That matches
Play's "user-initiated action" exception.

---

## Android Auto Backup: decide before release

`android:allowBackup` is not set (`android/app/src/main/AndroidManifest.xml:13`), so Android
backs up the app's files, database and preferences to the user's Google account. The
developer can't read that copy. Google's Data safety article doesn't mention system backup.

- **TO CONFIRM:** whether to leave it on (users keep their data when they change phones) or
  turn it off or narrow it with `android:dataExtractionRules`.
- The security audit kept the App lock setting out of Monivo's own backup file
  (`DeviceOnlySettings`). System Auto Backup may still copy SharedPreferences. Check this
  together with the decision above.

---

## Third-party SDKs (none collect data)

There are no analytics, ads, crash-reporting or sign-in SDKs. Dependencies are from
`pubspec.yaml:30-78`.

| SDK | What it does in Monivo | Data off the device |
| --- | --- | --- |
| drift, drift_flutter, sqlite3_flutter_libs | Local database | None |
| shared_preferences, path_provider | Local settings and file paths | None |
| flutter_local_notifications, timezone, flutter_timezone | Local reminders in the device's time zone | None |
| local_auth | App lock (biometrics or device credential) | None. The OS checks the biometric; the app only gets yes or no. |
| image_picker | Receipt photo from camera or gallery | None |
| file_picker, share_plus | Save and pick files, share sheet | Only where the user sends it |
| csv, pdf | Build export files | None |
| home_widget (+ androidx.work) | Home-screen widget, background saves from the widget | None |
| http | Frankfurter requests (and GitHub in non-store builds) | See "Network calls" |
| url_launcher | Opens system settings on iOS (`app-settings:`) and the GitHub release page in non-store builds | None |
| package_info_plus, intl, fl_chart, uuid, go_router, flutter_bloc, get_it, equatable | App internals | None |
| Google Play services module metadata | Merged from image_picker's Android photo-picker backport (`com.google.android.gms.metadata.ModuleDependencies`, disabled service) | None from Monivo. TO CONFIRM against the release merged manifest. |

---

## Permissions in the merged manifest

From the **profile** build merged on 2026-12-18
(`build/app/intermediates/merged_manifest/profile/processProfileMainManifest/AndroidManifest.xml`).
The release merged manifest on disk is from 2026-12-06 and older than the latest native
changes. Re-check it after the next release build.

| Permission | Source | Purpose |
| --- | --- | --- |
| `INTERNET` | `AndroidManifest.xml:3` | Converter (and the update check in non-store builds) |
| `CAMERA` | `:5` | Receipt photos |
| `USE_BIOMETRIC`, `USE_FINGERPRINT` | `:7-8` | App lock |
| `POST_NOTIFICATIONS` | `:10` | Morning, evening, bill and tab reminders |
| `VIBRATE` | `:11` | Notifications and haptics |
| `RECEIVE_BOOT_COMPLETED` | `:12` | Re-arm reminders after a restart (`MorningBootReceiver`, flutter_local_notifications) |
| `WAKE_LOCK`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE` | Merged from androidx.work (WorkManager) | Background queue for widget saves. No `FOREGROUND_SERVICE_<TYPE>` permission and no service with a `foregroundServiceType`. |
| `com.sufiyan.monivo.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | androidx.core | Internal, signature-level |

**Not declared:** `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM` (alarms are inexact:
`MorningScheduler.kt:17-18, 62`), `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE`, location,
contacts, SMS, call log, `REQUEST_INSTALL_PACKAGES`.
