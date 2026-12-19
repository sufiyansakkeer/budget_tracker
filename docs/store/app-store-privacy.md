# App Store privacy: nutrition label and privacy manifest

Answers for **App Store Connect → App Privacy**, and what the iOS build still needs in
`PrivacyInfo.xcprivacy`. Code references are from `feature/tab-extra-charge` on 2026-12-18.

Sources (checked 2026-12-18):

- App privacy details: <https://developer.apple.com/app-store/app-privacy-details/>
- Required reason API: <https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api>
  (codes from the `NSPrivacyAccessedAPIType` reference page)
- SDKs that need a privacy manifest: <https://developer.apple.com/support/third-party-SDK-requirements/>

---

## Part 1: App Privacy answers

Apple's definition: data is **collected** when it is sent off the device and kept for longer
than it takes to answer the request in real time. Data processed only on the device is not
collected.

| Question | Answer | Why |
| --- | --- | --- |
| Do you or your third-party partners collect data from this app? | **No, we do not collect data from this app** | Everything is stored locally (see below). The only request a store build makes is to Frankfurter: two currency codes over HTTPS, answered in real time. Frankfurter says it keeps no request logs. |
| Tracking | **No** | No ad or analytics SDKs, no identifiers, no IDFA. There is no `NSUserTrackingUsageDescription` in `ios/Runner/Info.plist`. |

The label then reads **"Data Not Collected"**.

### Evidence per data category

| Apple category | In Monivo | Collected? | Evidence |
| --- | --- | --- | --- |
| Financial Info | Budgets, expenses, bills, tabs | No, local SQLite only | `lib/core/database/app_database.dart:918-919` |
| Contact Info | Optional free-text "contact" on a Pay later tab | No, local only | `app_database.dart:225` |
| User Content: Photos | Receipt photos | No, saved in the app's `receipts/` folder | `lib/features/expenses/data/services/receipt_storage_service.dart:11, 25` |
| User Content: Other | Notes, tags, backup and export files | No. Files leave only when the user saves or shares them. | `lib/core/files/file_delivery_service.dart:66, 78` |
| Identifiers, Usage Data, Diagnostics, Location, Contacts, Health, Purchases, Browsing, Search | None | No | No such SDKs in `pubspec.yaml:30-78`; no matching usage strings in `Info.plist` |
| Sensitive Info | None | No | Face ID is checked by iOS. `local_auth` returns only a yes or no. |

### Network calls in an iOS store build

| Endpoint | When | Sent |
| --- | --- | --- |
| `api.frankfurter.dev/v2/...` | Converter, rate not cached | Currency codes and an `Accept` header (`lib/core/constants/frankfurter_config.dart:12, 24, 27`) |
| `api.github.com/...releases/latest` | **Never** with `STORE_BUILD=true` (`lib/core/constants/build_flags.dart:9-12`, `lib/main.dart:381`) | n/a |

**TO CONFIRM:** that the iOS archive is built with `--dart-define=STORE_BUILD=true`. Without
it, the app checks GitHub and points to an APK download page, which App Review would reject.

---

## Part 2: Privacy manifest (PrivacyInfo.xcprivacy)

### Status: added 2026-12-19

`ios/Runner/PrivacyInfo.xcprivacy` and `ios/MonivoWidget/PrivacyInfo.xcprivacy` exist, and
each is in its own target's Copy Bundle Resources phase in `project.pbxproj` (`plutil -lint`
passes on both files and on the project). An `xcodebuild` simulator build (arm64) succeeds
and copies the app's manifest into `Runner.app`. Apple says an upload that uses a
required-reason API without declaring it is not accepted (since 1 May 2024), and each bundle
with an executable that calls one needs its own manifest, so the widget extension has one
too. It ships only once the extension is embedded (`release-checklist.md`, blocker 2).

Reason codes were checked against Apple's `NSPrivacyAccessedAPIType` reference on
2026-12-19:

| Code | Meaning |
| --- | --- |
| `CA92.1` | UserDefaults only this app reads and writes |
| `1C8F.1` | UserDefaults shared only within the app's App Group |
| `C617.1` | Timestamps, size or metadata of files inside the app or App Group container |
| `35F9.1` | Boot time to measure elapsed time between events in the app |

Both files declare `NSPrivacyTracking` false, no tracking domains and an empty
`NSPrivacyCollectedDataTypes`, matching Part 1.

### Required-reason APIs in Monivo's own native code

| Bundle | API | Where | Reason code |
| --- | --- | --- | --- |
| Runner (app) | `UserDefaults.standard` | `ios/Runner/NotificationCategories.swift:104` | `CA92.1`: data only this app reads |
| Runner (app) | `UserDefaults(suiteName: appGroup)` | `ios/Runner/RecordAgainIntent.swift:64` | `1C8F.1`: shared only within the App Group |
| MonivoWidget (extension) | `UserDefaults(suiteName: "group.com.sufiyan.monivo") ?? .standard` | `ios/MonivoWidget/MonivoWidget.swift:36` | `1C8F.1`, plus `CA92.1` for the `.standard` fallback |

No use was found of `systemUptime`, `mach_absolute_time`, disk-space keys or
`activeInputModes` in `ios/Runner/*.swift` or `ios/MonivoWidget/*.swift`.

### Plugins and pods (read from the installed versions)

| Dependency (version) | Own manifest? | Declares |
| --- | --- | --- |
| Flutter.framework (3.32.8) | Yes | FileTimestamp `0A2A.1`, `C617.1`; SystemBootTime `35F9.1` |
| shared_preferences_foundation 2.5.4 | Yes | UserDefaults `1C8F.1` |
| flutter_local_notifications 19.5.0 | Yes | UserDefaults `CA92.1` |
| path_provider_foundation 2.4.2, local_auth_darwin 1.6.0, image_picker_ios 0.8.13, file_picker 8.3.7, share_plus 10.1.4, url_launcher_ios 6.3.4, package_info_plus 8.3.1, flutter_timezone 5.1.0 | Yes | No API types, no data collected |
| DKImagePickerController 4.3.9, DKPhotoGallery 0.0.19 (from file_picker) | Yes | FileTimestamp `3B52.1` |
| SDWebImage 5.21.7 (from file_picker) | Yes | FileTimestamp `C617.1` |
| SwiftyGif 5.4.5 (from file_picker) | Yes | No API types |
| **home_widget 0.9.2+1** | **No** | Uses `UserDefaults(suiteName:)` (`HomeWidgetPlugin.swift:102, 131, 199`; `HomeWidgetBackgroundWorker.swift:40, 89`). It isn't on Apple's list of SDKs that must ship a manifest. |
| **sqlite3 pod 3.52.0 / sqlite3_flutter_libs 0.5.42** | **No** | SQLite opens its database files in the app container, so file-metadata calls are likely. Not on Apple's list. |

Of these, Flutter, file_picker, DKImagePickerController, DKPhotoGallery, SDWebImage,
SwiftyGif, image_picker_ios, package_info_plus, path_provider, share_plus,
flutter_local_notifications, url_launcher and url_launcher_ios are on Apple's list of SDKs
that need a manifest and a signature. All of them ship one. Signatures apply to binary SDKs;
these plugins are compiled from source by CocoaPods. **TO CONFIRM:** that App Store Connect
raises no ITMS-91061 / ITMS-91065 warning on the first upload.

### What was added

**`ios/Runner/PrivacyInfo.xcprivacy`** (Runner target, Copy Bundle Resources):

- `NSPrivacyTracking`: `false`
- `NSPrivacyTrackingDomains`: empty
- `NSPrivacyCollectedDataTypes`: empty
- `NSPrivacyAccessedAPITypes`:
  - `NSPrivacyAccessedAPICategoryUserDefaults`: `CA92.1`, `1C8F.1`
  - `NSPrivacyAccessedAPICategoryFileTimestamp`: `C617.1`. Covers SQLite and the Dart code's
    file checks on receipts and exports inside the container, since sqlite3 ships no
    manifest. TO CONFIRM whether the upload asks for it.
  - `NSPrivacyAccessedAPICategorySystemBootTime`: `35F9.1`. Dart's `Stopwatch`
    (`lib/core/platform/system_ui_session.dart:31`, `coming_up_sheet.dart:183`) measures
    elapsed time through the engine's monotonic clock. Flutter.framework declares it too.
  - No disk space or active keyboard APIs are used.

**`ios/MonivoWidget/PrivacyInfo.xcprivacy`** (MonivoWidget target, Copy Bundle Resources):

- `NSPrivacyTracking`: `false`, no collected data
- `NSPrivacyAccessedAPICategoryUserDefaults`: `1C8F.1`, `CA92.1`

**home_widget's own use** (`UserDefaults(suiteName:)`, App Group): Apple wants each SDK to
declare its own use, but this plugin has none. The safe step is to cover `1C8F.1` in the
app's manifest, which the list above already does. TO CONFIRM by the upload e-mail
(ITMS-91053 lists any undeclared API category).

---

### Newer plugin versions (checked 2026-12-19, nothing upgraded)

| Package | In use | Newest | Ships a manifest? | Usable here? |
| --- | --- | --- | --- | --- |
| home_widget | 0.9.2+1 | 0.11.0 | No: none of 0.9.3, 0.9.4, 0.10.0, 0.11.0 has one | No: all need Dart 3.10 / Flutter 3.38; the app is on Flutter 3.32.8 (Dart 3.8.1) |
| sqlite3_flutter_libs | 0.5.42 | 0.6.0+eol | No | 0.6.0+eol is end of life and needs Dart 3.10 |
| sqlite3 (Dart) | dev dependency, 2.x | 3.9.3 | No | Needs Dart 3.10; 3.x bundles SQLite through build hooks instead of the pod |

No newer version of either fixes the gap, so the app's manifest covers their use
(`1C8F.1` and `C617.1` above).

## Still missing (summary)

1. ~~`ios/Runner/PrivacyInfo.xcprivacy`~~ added 2026-12-19.
2. ~~`ios/MonivoWidget/PrivacyInfo.xcprivacy`~~ added 2026-12-19.
3. The widget extension isn't embedded in the app, so its manifest won't ship until it is
   (`release-checklist.md`, iOS).
4. Confirmation from the first TestFlight upload that no ITMS-91053/91061 warning appears.
