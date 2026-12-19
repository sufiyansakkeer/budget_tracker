# Release checklist: Google Play and App Store

Step by step for Monivo's first store release. Items marked **YOU** need your accounts, keys
or a decision. Code facts are from `feature/tab-extra-charge` on 2026-12-18.

Requirements checked 2026-12-18:

- Play target API: <https://developer.android.com/google/play/requirements/target-sdk>
- Play 16 KB pages: <https://developer.android.com/guide/practices/page-sizes>
- Play testing for new personal accounts: <https://support.google.com/googleplay/android-developer/answer/14151465>
- Play foreground service declaration: <https://support.google.com/googleplay/android-developer/answer/13392821>
- Play Financial features declaration: <https://support.google.com/googleplay/android-developer/answer/13849271>
- Apple SDK minimum: <https://developer.apple.com/support/upcoming-requirements/>

---

## Blockers found

| # | Blocker | Store |
| --- | --- | --- |
| 1 | ~~**targetSdk is 35.**~~ **Done 2026-12-19:** `compileSdk = 36` and `targetSdk = 36` in `android/app/build.gradle.kts`. Since 31 Aug 2026, new apps and updates must target **API 36**; Flutter 3.32.8's default is 35. | Play |
| 2 | **The iOS widget extension isn't embedded.** The Runner target has no dependency on `MonivoWidget` and no "Embed Foundation Extensions" phase (`ios/Runner.xcodeproj/project.pbxproj:253-276`). The widget, Record again and the Control Center control don't ship. | App Store |
| 3 | ~~**No `PrivacyInfo.xcprivacy`**~~ **Done 2026-12-19:** `ios/Runner/PrivacyInfo.xcprivacy` and `ios/MonivoWidget/PrivacyInfo.xcprivacy`, each in its target's Copy Bundle Resources. The widget's ships once blocker 2 is fixed. See `app-store-privacy.md`. | App Store |
| 4 | **Store builds must set `STORE_BUILD=true`.** Without it the app checks GitHub and points to an APK download (`lib/core/constants/build_flags.dart:9-12`). Play's policy bars updates outside Play, and App Review would reject the same. `release.yml` builds without the flag for GitHub Releases, which is correct for GitHub, so don't upload its AAB to Play. | Both |

---

## 1. Decisions (YOU)

- [ ] **Version.** `pubspec.yaml:19` is `1.0.5+6`. Pick the store version, for example keep
      1.0.5 or start the stores at 1.0.0 (TO CONFIRM). Play's `versionCode` (the `+N`) must
      only go up, and so must iOS `CFBundleVersion`.
- [ ] **Android Auto Backup**: keep the default or turn it off (`play-data-safety.md`).
- [ ] **Privacy policy URL**: host `privacy-policy.md` (for example GitHub Pages) and fill in
      the `TO CONFIRM` lines.
- [ ] **Support e-mail and website** for both listings.
- [ ] **Target audience**: adults, or 13+. Don't select under-13 age groups; that brings in
      the Families policy. TO CONFIRM.

## 2. Before either store

- [ ] Device QA not done yet: typed **New** in the notification, App lock on the widget,
      notification, shortcuts and tile, and widget Added / Undo at 200% text (Android).
      Nothing outside the app has run on an iPhone yet.
- [ ] Security audit: `docs/security/` is empty on this branch, but the 2026-12-05 audit
      report belongs there. Find it (TO CONFIRM) and decide on the findings not yet fixed
      (SEC-04 onward) before launch.
- [ ] `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test`
      all pass on the release commit.
- [ ] Store text: `play-listing.md`, `app-store-listing.md`. Screenshots: `screenshots-plan.md`.

---

## 3. Google Play

### Build and signing
- [ ] **YOU**: create the upload keystore if there isn't one. Put `android/key.properties`
      (git-ignored) beside it. Without it, release builds fall back to the **debug key**
      (`android/app/build.gradle.kts:49-57`), and Play rejects that.
- [ ] **YOU**: enrol in Play App Signing when you create the app. Back up the upload key
      somewhere safe.
- [ ] Application ID `com.sufiyan.monivo` (`build.gradle.kts:38`). The Kotlin namespace stays
      `com.example.monivo`, which is fine: Play reads the application ID.

### Target API 36 (blocker 1)
- [x] **Done 2026-12-19.** `compileSdk = 36` and `targetSdk = 36` in
      `android/app/build.gradle.kts`. `flutter build apk --debug` passes with AGP 8.7.3 and
      Kotlin 2.1.10; `aapt2 dump badging` shows `compileSdkVersion='36'`,
      `targetSdkVersion:'36'`. Plugins still compile their own modules against 34 or 35,
      which is normal and doesn't affect the app's target. AGP 8.7 is tested up to API 35,
      so a newer AGP is worth it later, but it isn't needed to build.
- [x] Android 16 behaviour changes checked against
      <https://developer.android.com/about/versions/16/behavior-changes-16> and
      `behavior-changes-all` (2026-12-19). None needed a code change:
      - **Edge to edge opt-out removed:** no `windowOptOutEdgeToEdgeEnforcement` anywhere.
        The app already targeted 35, so it was already drawn edge to edge.
      - **Predictive back on, `onBackPressed` and `KEYCODE_BACK` no longer delivered:**
        `enableOnBackInvokedCallback="true"` is already set on `<application>`, and no
        Kotlin file overrides `onBackPressed` or handles `KEYCODE_BACK`.
      - **Orientation and resizing ignored on screens ≥ sw600dp:** no `screenOrientation`,
        `resizeableActivity`, aspect-ratio attributes or `setPreferredOrientations` calls.
        Tablets already got the full window; how Home looks on a tablet is a design question
        (see the 2026-12-16 critique), not a break.
      - **JobScheduler / WorkManager quota** (all apps on Android 16, not tied to target):
        the widget's and notification's saves are short one-off WorkManager jobs, not
        expedited, so they fit the quota.
      - **Intent redirection hardening** (all apps): no component launches an `Intent` taken
        from another intent's extras. Incoming extras are read only as strings and booleans.
      - **TileService, notifications, alarms:** no change for API 36. `MonivoTileService`
        already uses `startActivityAndCollapse(PendingIntent)` on 34+; `MorningScheduler`
        uses inexact `setAndAllowWhileIdle`; `RecordAgainReceiver`, `OutsideActivity` and
        `ShortcutPublisher` use explicit intents and immutable PendingIntents (the one
        mutable one is the notification's inline reply, which needs it).
      - `elegantTextHeight` is ignored from API 36; the app never sets it.
- [ ] Device QA on an Android 16 phone and a tablet or foldable: back gesture from Home and
      from the outside window, the tile, the widget and the morning notification.

### 16 KB pages
- [ ] Play: apps targeting API 35+ must support 16 KB pages on 64-bit devices. From
      **1 Feb 2027**, updates without it can't be released.
- [ ] Verify the final AAB:
      `bundletool dump config --bundle=app-release.aab | grep alignment` → `PAGE_ALIGNMENT_16K`.
      Run `llvm-readelf -l` on every 64-bit `.so` (LOAD align `0x4000`) and
      `zipalign -c -P 16 -v 4` on a universal APK. Recipe: README, "16 KB page-size compatibility".
- [ ] Run once on a 16 KB emulator (`adb shell getconf PAGE_SIZE` → 16384).
- [ ] NDK is r29 (`build.gradle.kts:21`), which aligns to 16 KB by default.

### Build
- [ ] `flutter build appbundle --release --dart-define=STORE_BUILD=true --build-name=<v> --build-number=<n>`
- [ ] Re-check the **release** merged manifest
      (`build/app/intermediates/merged_manifest/release/...`). The copy on disk dates from
      2026-12-06.

### Permission declarations (App content)
- [ ] **Exact alarms**: none. No `SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM`. All alarms are
      inexact (`MorningScheduler.kt:17-18, 62`; `AndroidScheduleMode.inexactAllowWhileIdle`).
      No declaration.
- [ ] **Foreground service**: none of Monivo's own. WorkManager merges `FOREGROUND_SERVICE`
      and `SystemForegroundService` with no `foregroundServiceType` and no
      `FOREGROUND_SERVICE_<TYPE>` permission. If the Console asks anyway, say none is used.
      TO CONFIRM in the Console.
- [ ] **Photo and video permissions**: none (no `READ_MEDIA_*`; image_picker uses the system
      photo picker).
- [ ] **Camera**: runtime permission, no form.

### App content forms
- [ ] Privacy policy URL
- [ ] App access: all features work without sign-in
- [ ] Ads: **No**
- [ ] Content rating (IARC questionnaire): no violence, sexual content, gambling or drugs; no
      user-to-user interaction or content sharing; no location sharing; no digital purchases.
      TO CONFIRM the category choice in the questionnaire.
- [ ] Target audience: see Decisions
- [ ] Data safety: `play-data-safety.md`
- [ ] **Financial features**: must be completed for every app. Monivo is a personal budgeting
      tool with no banking, loans, payments or trading. Pick the matching option (likely "no
      financial features" or "Other"). TO CONFIRM against the live form.
- [ ] News, Health, Government: No

### Testing tracks
- [ ] Internal testing: upload the AAB, install from Play, and read the **pre-launch report**.
- [ ] **YOU**: if your developer account is a **personal account created after 13 Nov 2023**,
      run a **closed test with at least 12 testers opted in for 14 days in a row**, then
      apply for production access. TO CONFIRM the account type.
- [ ] Production: staged rollout (for example 20%), then 100%.

---

## 4. App Store

### Toolchain
- [ ] Since 28 Apr 2026, uploads must be built with **Xcode 26 or later** and the iOS 26 SDK.
      Note: on this Mac, `flutter build ios --simulator` failed on Xcode 27 (`lipo`), so
      archive with `xcodebuild` or upgrade Flutter. TO CONFIRM a working
      `flutter build ipa` / `xcodebuild archive` path.
- [ ] Swift Package Manager: the project expects it **off**
      (`flutter config --no-enable-swift-package-manager`), but `project.pbxproj` lists
      `FlutterGeneratedPluginSwiftPackage` (line 272). TO CONFIRM a clean archive with the
      setting the project needs.

### Embed the widget extension (blocker 2)
> **To do later (deferred 2026-12-19).** Not the priority now; the App Store build still
> needs it. Until it's done, iOS ships without the home-screen widget, Record again and the
> Control Center control.

- [ ] Runner target → Build Phases → **Target Dependencies**: add `MonivoWidget`.
- [ ] Runner target: add an **Embed Foundation Extensions** copy phase (destination PlugIns)
      containing `MonivoWidget.appex`.
- [ ] MonivoWidget build settings: set `PRODUCT_NAME`, plus a version that matches the app.
      `ios/MonivoWidget/Info.plist` reads `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)`,
      which only Runner's xcconfig defines today. Give the extension Flutter's
      `Generated.xcconfig`, or set the same values. App Store Connect rejects an extension
      whose version differs from the app's.
- [ ] `DEVELOPMENT_TEAM` on both targets.
- [ ] Check which target owns `RecordAgainIntent.swift` and `OpenQuickAddIntent.swift`. The
      widget's Record again button and the Control Center control need their intents
      available where the system runs them. TO CONFIRM on a device.

### App Group and signing (YOU)
- [ ] Apple Developer portal: create App IDs `com.sufiyan.monivo` and
      `com.sufiyan.monivo.MonivoWidget`, enable **App Groups** on both, and register
      `group.com.sufiyan.monivo`. Both entitlements files already name it
      (`ios/Runner/Runner.entitlements`, `ios/MonivoWidget/MonivoWidget.entitlements`).
- [ ] Distribution certificate and App Store provisioning profiles for both IDs.

### Info.plist and manifests
- [x] Both `PrivacyInfo.xcprivacy` files added (`app-store-privacy.md`), blocker 3. An
      `xcodebuild` simulator build (arm64) succeeds and `Runner.app` contains the manifest.
- [ ] Export compliance: the app uses only HTTPS through the system. Add
      `ITSAppUsesNonExemptEncryption = NO` to `ios/Runner/Info.plist`, or answer in App Store
      Connect. TO CONFIRM.
- [ ] Usage strings exist for camera, photos and Face ID (`ios/Runner/Info.plist:48-53`).

### Build and upload
- [ ] `flutter build ipa --release --dart-define=STORE_BUILD=true --build-name=<v> --build-number=<n>`
- [ ] Upload with Xcode Organizer or Transporter. Read the processing e-mail for ITMS-91053
      (missing API reason) or ITMS-91061 (SDK manifest) warnings.

### TestFlight
- [ ] Internal testers first. Then external testers, which needs Beta App Review.
- [ ] Test on a real iPhone: add the widget (small, medium, large), Record again on medium
      (iOS 17+), the Control Center control (iOS 18+), quick actions, the morning
      notification, and App lock.

### App Store Connect
- [ ] App Privacy: "Data Not Collected" (`app-store-privacy.md`)
- [ ] Age rating questionnaire: answer None or No throughout. TO CONFIRM the result.
- [ ] Category Finance. Listing text from `app-store-listing.md`. Screenshots at
      1179 × 2556 (or 1206 × 2622) and iPad 13" 2064 × 2752.
- [ ] App Review notes: "No sign-in. The currency converter needs a network connection; all
      other features work offline. Widgets: touch and hold the Home Screen → Edit → Add
      Widget → Monivo."
- [ ] Submit for review. Release manually.

---

## 5. What only you can do

- Hold the Play developer and Apple Developer Program accounts, and accept their agreements.
- Create, keep and back up the Android upload key and the Apple certificates. Register the
  App Group.
- Host the privacy policy and own the support e-mail.
- Choose the version, target audience and Auto Backup setting.
- Recruit the 12 closed testers (Play, if it applies) and TestFlight testers.
- Run the device QA listed above.
- Press upload, submit and release. Merging to `main` also stays your call: `release.yml`
  publishes a GitHub Release on every push to `main`.
