# App Store listing: Monivo

Draft text for App Store Connect. Every feature named here is in the code on
`feature/tab-extra-charge` (2026-12-18). Limits checked 2026-12-18:

- Name 2–30 characters, subtitle ≤ 30:
  <https://developer.apple.com/help/app-store-connect/reference/app-information/app-information>
- Promotional text ≤ 170, description ≤ 4,000, keywords ≤ 100 **bytes**, What's New ≤ 4,000:
  <https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information>
- Categories: <https://developer.apple.com/app-store/categories/>

> **The iOS widget and Control Center control don't ship yet.** The `MonivoWidget` extension
> is not embedded in the Runner target (no embed phase, no target dependency in
> `ios/Runner.xcodeproj/project.pbxproj`). Until it is embedded and signed with the App Group
> (`release-checklist.md`), cut the "Without opening the app" widget and Control Center lines
> from the description.

---

## Name (≤ 30)

**Monivo: Daily Budget** (20 characters)

## Subtitle (≤ 30)

**Know what you can spend today** (29 characters)

## Promotional text (≤ 170)

```
One number for today: what you can spend and still make the money last to payday, after bills and savings. No account, no ads. Your data stays on your iPhone.
```

158 characters. You can change this without a new review.

## Description (≤ 4,000)

```
Monivo answers one question: how much can I spend today?

Give a budget an amount and your own start and end dates, such as payday to payday. Monivo works out Today's Safe Spending: what you can spend today and still make the money last to the end of the period, after your bills, any money you keep aside and your savings goal are set aside first.

The figure stays the same all day. Recording a coffee lowers what is left today; it doesn't move the target. At midnight Monivo works it out again from what is really left, so money you didn't spend raises tomorrow's figure and overspending lowers it.

ONE NUMBER, EXPLAINED
• "How it's worked out" shows every step behind the figure.
• A status tells you where you stand: On track, Spend carefully, At risk or Over budget.
• Amounts are rounded down, so Monivo never shows more than is there.

ADD AN EXPENSE IN SECONDS
• A number pad with your most used categories, and Today, Yesterday or another day.
• Swipe an expense away to delete it, with Undo.
• Add a note, tags and a receipt photo when you want more detail.

WITHOUT OPENING THE APP
• Home Screen widgets in small, medium and large. On iOS 17 and later, the medium widget records the things you buy often in one tap.
• A Control Center control on iOS 18 and later shows what's left today and opens Quick add.
• Touch and hold the app icon for your usual purchases.
• A morning notification with today's amount.

BILLS AND TABS
• One-time or recurring bills, with reminders. Link a bill to a budget and Monivo sets it aside in the daily figure.
• "Mark paid and record expense" in one step.
• Pay later tabs keep track of what you owe a place that lets you pay later, like an office canteen or a corner shop, with settle-up reminders.

BUDGETS YOUR WAY
• As many budgets as you need, each with its own amount, currency and dates. Their money is never pooled.
• Ten currencies for budgets, including the new Omani rial sign.
• A currency converter that uses daily reference rates and keeps working offline with the last rate it saved.

REPORTS
• What you spent, compared with the days just before.
• Categories ranked, day-by-day columns and your weekly rhythm.
• Export a report as CSV or PDF.

YOUR DATA STAYS ON YOUR iPHONE
• No account, no ads, no analytics.
• Your budgets, expenses and receipts are stored on your device.
• The only time Monivo goes online is when you use the currency converter, to fetch daily exchange rates.
• Back up to a file you choose and restore it later. Export and import as CSV or JSON.
• Optional app lock with Face ID, Touch ID or your passcode.

MADE TO BE EASY TO READ
• Light, dark or system appearance, and six colour palettes, all meeting WCAG AA contrast.
• Layouts hold at large text sizes, and Reduce Motion is respected.
• Works with VoiceOver.
• Two-column layout on iPad.

Monivo does arithmetic on the figures you enter. It doesn't give financial advice.
```

### Claims to confirm before publishing

- "The only time Monivo goes online…" needs a **store build** (`--dart-define=STORE_BUILD=true`);
  see `release-checklist.md`.
- Widget sizes: `ios/MonivoWidget/MonivoWidget.swift:1461`. Record again on the medium widget
  (iOS 17+): `MonivoWidget.swift:233`, `ios/Runner/RecordAgainIntent.swift:200`. Control Center
  control (iOS 18+): `ios/MonivoWidget/MonivoControl.swift:27`. Quick actions:
  `ios/Runner/QuickActions.swift`. **TO CONFIRM on a real iPhone**: none of the outside surfaces
  has run on an iOS device yet.
- "Touch ID": `local_auth` supports it, but the only usage string is `NSFaceIDUsageDescription`
  (`ios/Runner/Info.plist:52`). Touch ID needs no usage string. TO CONFIRM on a Touch ID device.
- Morning notification actions (Record again) on iOS: categories are registered in
  `ios/Runner/NotificationCategories.swift`. TO CONFIRM on a device before naming them here.

## Keywords (≤ 100 bytes)

```
spending,expense,tracker,bills,money,planner,payday,allowance,offline,finance,saving,widget,salary
```

98 bytes, all ASCII. Commas without spaces. Words already in the name and subtitle
("Monivo", "daily", "budget", "spend", "today") are left out because they are indexed already.
TO CONFIRM: whether to swap a word for a local term (for example "kharcha") once translated
listings exist.

## What's New (first release)

```
The first App Store release of Monivo.

• Today's Safe Spending: one figure for today that already sets aside your bills, money kept aside and your savings goal.
• Quick add, swipe to delete with Undo, and receipts.
• Bills linked to budgets, Pay later tabs, reports with CSV and PDF export.
• A currency converter that works offline with saved rates.
• App lock, backups you control, and no account.
```

---

## Categories

| Field | Value |
| --- | --- |
| Primary | **Finance** |
| Secondary | Productivity (optional). TO CONFIRM |

## Other fields

| Field | Value |
| --- | --- |
| Support URL (required) | `TO CONFIRM` (the GitHub repo works: `https://github.com/sufiyansakkeer/budget_tracker`) |
| Marketing URL | Optional |
| Privacy Policy URL (required) | `TO CONFIRM`: hosted copy of `privacy-policy.md` |
| Copyright | `2026 Sufiyan Sakkeer` (matches `LICENSE`). TO CONFIRM |
| Age rating | Answer "None" or "No" throughout the questionnaire: no user content, no web access, no gambling, no medical content. Expected result is the lowest band. TO CONFIRM in App Store Connect. |
| Bundle ID | `com.sufiyan.monivo`; widget `com.sufiyan.monivo.MonivoWidget` (`project.pbxproj:524, 598`) |
| Languages | English only for now |
