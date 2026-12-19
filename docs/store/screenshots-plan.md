# Store screenshots plan: Monivo

8 phone screenshots and 4 tablet screenshots, one set for each store. Each entry gives the
screen, its state, the caption, and how to produce it.

---

## Sizes each store requires (checked 2026-12-18)

### Google Play
Source: <https://support.google.com/googleplay/android-developer/answer/9866151>

| Asset | Rule |
| --- | --- |
| Phone | 2–8 screenshots, PNG or JPEG, ≤ 8 MB, each side 320–3,840 px, long side ≤ 2.3 × short side |
| Phone, to be eligible for promotion | At least 4 screenshots, **9:16 portrait at least 1080 × 1920** (or 16:9 at least 1920 × 1080) |
| 7" and 10" tablets | At least 4 screenshots, sides 1,080–7,680 px, **16:9 or 9:16** |
| Text on screenshots | Optional tagline, under 20% of the image; no calls to action |
| Alt text | ≤ 140 characters each |

### App Store
Source: <https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications>

| Asset | Rule |
| --- | --- |
| iPhone (required) | "iPhone with Dynamic Island (medium display)": **1179 × 2556** or **1206 × 2622** portrait |
| iPad (required: the app supports iPad, `TARGETED_DEVICE_FAMILY = "1,2"`) | 13-inch iPad: **2064 × 2752** or **2048 × 2732** portrait |
| Count | 1–10 per size |
| Format | PNG or JPEG, **no alpha channel** |

### Why the goldens can't be uploaded as they are

- Phone goldens are 720 px wide at a device pixel ratio of 2 (`test/goldens/golden_harness.dart:146-150`).
  That is below Play's 1,080 px for promotion and matches no Apple size.
- Many are taller than one screen (`home.light.1x.png` 720 × 1500, `reports` 720 × 4000).
- Tablet goldens are 16:10 (`bills_tablet`, `expenses_tablet` 2560 × 1600) or 1024 × 1300 logical
  (`home_tablet`). None is 16:9 or 9:16, and none is an Apple iPad size.
- Every golden PNG has an alpha channel (PNG colour type 6), which Apple rejects.
- The native surfaces (Android widget, notification, Quick Settings tile, iOS widget,
  Control Center) have no goldens at all.

---

## How to produce them

### Route A: render from the golden scenarios (in-app screens)

Re-use the golden test scenarios with a store-sized frame. Add a separate, untagged
screenshot test (it must not change the goldens) that calls the same builders with:

| Target | Logical size | Pixel ratio | Output |
| --- | --- | --- | --- |
| Play phone (9:16) | 360 × 640 | 3.0 | 1080 × 1920 |
| iPhone medium Dynamic Island | 393 × 852 | 3.0 | 1179 × 2556 |
| Play tablet landscape (16:9) | 1280 × 720 | 2.0 | 2560 × 1440 |
| Play tablet portrait (9:16) | 900 × 1600 | 2.0 | 1800 × 3200 |
| iPad 13" portrait | 1032 × 1376 | 2.0 | 2064 × 2752 |

- The harness fixes the ratio at 2.0 (`golden_harness.dart:149`), so the screenshot test needs
  its own ratio parameter.
- Render light mode at 100% text. The golden fixtures are dated **Wed 9 Dec** with the
  README's worked example (₹868.18 today, ₹568.18 left), so every screen tells the same story.
- Remove the alpha channel before upload, e.g.
  `magick in.png -background "#F4F5F8" -alpha remove -alpha off out.png`
  (use the screen's own ground colour; TO CONFIRM the porcelain hex in `lib/core/theme/`).

### Route B: capture from a seeded device (native surfaces)

1. Devices: an Android emulator with a **1080 × 1920** screen (custom AVD, 420 dpi), a Pixel
   tablet emulator, the **iPhone 16** simulator (1179 × 2556), and the **iPad Pro 13-inch**
   simulator (2064 × 2752).
2. Install a **store build** (`--dart-define=STORE_BUILD=true`).
3. Seed: create the README example budget (₹30,000, 1–30 of the month; the ₹2,200 electricity
   bill linked; ₹1,000 kept aside; ₹2,000 savings goal). Record Lunch ₹120, Auto to office
   ₹120, and Chai and samosa ₹60 on two different days so Record again offers them. Save a
   backup, then **Restore** it on each device. TO CONFIRM: no ready-made seed file exists in
   the repo.
4. Set the device clock so "today" sits mid-period, and use a clean status bar
   (Android: `adb shell settings put global sysui_demo_allowed 1` plus demo mode;
   iOS: `xcrun simctl status_bar booted override --time 9:41`).
5. Capture with `adb exec-out screencap -p` or `xcrun simctl io booted screenshot`.

---

## Phone set (8)

Captions are plain and specific. Use them as the overlay tagline (≤ 20% of the image) or as
alt text.

| # | Screen and state | Caption | Source |
| --- | --- | --- | --- |
| 1 | **Home**, On track, ₹868.18 today, ₹568.18 left, three expenses, Coming up | "₹568.18 left today. Fixed until midnight." | Route A: `home` scenario (`test/goldens/home_golden_test.dart`) |
| 2 | **Quick add**, ₹250 Dinner typed, preview shows ₹318.18 left | "See what's left before you save." | Route A: `quick_add` |
| 3 | **Home-screen widget** 4×2 with Record again: Auto to office, Lunch, Chai and samosa | "Record your usual lunch in one tap, from the home screen." | Route B (Android widget; iOS medium widget for the App Store set) |
| 4 | **Bills**: Overdue, Due soon, Later, with one bill linked to the budget | "Link a bill and it's set aside before today's figure." | Route A: `bills_list` |
| 5 | **Pay later tab**: Ravi's canteen, what is owed, settle-up date | "Know what you owe the canteen, and when to settle up." | Route A: `tab_detail` (crop to the first screen) |
| 6 | **Reports**: spent vs the days before, categories ranked | "Where it went: categories ranked, day by day." | Route A: `reports` (first screen only) |
| 7 | **Outside the app**: notification shade with the morning notification (Record again rows) and the Quick Settings tile | "Today's amount in the morning, without opening the app." | Route B. App Store set: use the Control Center control (iOS 18) and the notification. |
| 8 | **Your data**: Settings data section (Back up, Restore, Export, App lock) | "No account. Your data stays on your phone." | Route A: `settings` (crop to the data section) or Route B |

Optional swap for #8 if privacy shows better in the description: **dark mode Home**
(`home` dark) with "Six palettes, light and dark."

## Tablet set (4)

| # | Screen and state | Caption | Source |
| --- | --- | --- | --- |
| 1 | **Home, two columns**: today and the line on the left, the breakdown beside it | "Today and the whole budget, side by side." | Route A: `home_tablet` scenario at the tablet sizes above |
| 2 | **Spending list**, landscape with the navigation rail | "Every expense, searchable and filtered." | Route A: `expenses_tablet` (1280 × 720 for Play; 1376 × 1032 → rotate or render portrait for iPad) |
| 3 | **Bills**, tablet layout | "Bills grouped by when they're due." | Route A: `bills_tablet` |
| 4 | **Reports** on a tablet | "Reports that lead with the answer." | Route A with a new tablet size. TO CONFIRM how Reports lays out at tablet width (it has no tablet golden). |

---

## Checklist before upload

- [ ] Every image is the exact size for its slot, with no alpha (Apple) and ≤ 8 MB (Play).
- [ ] At least 4 Play phone images are 1080 × 1920 or larger, 9:16.
- [ ] The figures agree across all images (the same 9 Dec story).
- [ ] No device frames on the Play feature graphic. Device frames on screenshots are optional.
- [ ] Alt text added for each Play image (≤ 140 characters).
- [ ] Native-surface shots (#3, #7) come from a store build on a real device or emulator, not
      a mock-up.
