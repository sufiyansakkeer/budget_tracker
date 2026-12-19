# Google Play listing: Monivo

Draft store text for the Play Console **Main store listing**. Every feature named here is in
the code on `feature/tab-extra-charge` (2026-12-18). Limits checked 2026-12-18:

- Title 30 characters: <https://support.google.com/googleplay/android-developer/answer/9898842>
- Short description 80 characters; graphic specs: <https://support.google.com/googleplay/android-developer/answer/9866151>
- Full description 4,000 characters: shown in the Play Console field counter. TO CONFIRM in the Console (the help page above doesn't state it).

Things the metadata policy rules out: rankings or "#1" claims, unattributed testimonials,
emojis in the title, and repeated or unrelated keywords.

---

## App name (≤ 30)

**Monivo: Daily Budget** (20 characters)

Alternatives: `Monivo: Safe to Spend` (21), `Monivo` (6).

## Short description (≤ 80)

```
Know what you can spend today. A budget that works offline, with no account.
```

76 characters. No emojis or line breaks, and only one full stop, at the end.

## Full description (≤ 4,000)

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
• Home-screen widget: today's figure, plus "Record again" for the things you buy often, in one tap.
• Morning notification with today's amount, and "Record again" right in it.
• Long-press the app icon for your usual purchases.
• Quick Settings tile: see what's left today, tap to add an expense.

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

YOUR DATA STAYS ON YOUR PHONE
• No account, no ads, no analytics.
• Your budgets, expenses and receipts are stored on your device.
• The only time Monivo goes online is when you use the currency converter, to fetch daily exchange rates.
• Back up to a file you choose and restore it later. Export and import as CSV or JSON.
• Optional app lock with your fingerprint, face or screen lock.

MADE TO BE EASY TO READ
• Light, dark or system theme, and six colour palettes, all meeting WCAG AA contrast.
• Layouts hold at large text sizes, and motion follows your reduced-motion setting.
• Works with screen readers.
• Two-column layout on tablets.

Monivo does arithmetic on the figures you enter. It doesn't give financial advice.
```

The draft is 2,902 characters (counted 2026-12-18). Count again after any edit.

### Claims to confirm before publishing

- "The only time Monivo goes online…": true only for a **store build** (`--dart-define=STORE_BUILD=true`). Without it the app also calls `api.github.com` to check for updates (`lib/core/constants/build_flags.dart:9-12`, `lib/main.dart:381`). See `release-checklist.md`.
- "Record again" on the widget, notification and shortcuts, and the Quick Settings tile: built on 2026-12-18 and checked on the emulator. Typed **New** in the notification, App lock on these surfaces, and the widget at 200% text haven't been checked on a device yet. TO CONFIRM on a real device before release.
- "Six colour palettes": `lib/features/settings/domain/entities/color_palette_entity.dart:8-14`. (README and RELEASE_NOTES say six and eight; the code has six.)
- "Ten currencies": confirmed in `lib/features/settings/domain/entities/currency_entity.dart:21-33`.
- Languages: English only. The l10n base (Arabic, Hindi) is in progress. Add translated listings only after it ships.

---

## Category and tags

| Field | Value |
| --- | --- |
| App or game | App |
| Category | **Finance** |
| Tags (up to 5, picked from Play's list) | Candidates: Budgeting, Expense tracker, Personal finance, Money management. TO CONFIRM: the tag list exists only in the Console. |

## Contact details (placeholders)

| Field | Value |
| --- | --- |
| Email (required, public) | `TO CONFIRM: support@<your-domain>` |
| Website | `TO CONFIRM: https://<your-site>` (the GitHub repo works: `https://github.com/sufiyansakkeer/budget_tracker`) |
| Phone | Optional. Leave empty. |
| Privacy policy URL | `TO CONFIRM: the hosted copy of privacy-policy.md` |

---

## Feature graphic brief (1024 × 500)

**Spec** (from the page above): 1024 × 500 px, JPEG or 24-bit PNG, no alpha. Keep key
elements away from the edges, which may be cropped. No device frames, no store badges, no
ranking claims.

**Content**

- Left half: the wordmark **Monivo** in Bricolage Grotesque ExtraBold, with the tagline
  "Know what you can spend today." below it in Regular. Keep it short: Play may overlay a
  play button or crop the graphic.
- Right half: the Home line on its own, with no phone frame. The thick tangerine "today" platform
  shows **₹568.18 left today**, then the thin line runs on to the end of the period with one
  bill stop. The figure comes from the README's worked example, so it matches the screenshots.
- Ground: the Default palette's light porcelain. Tangerine marks the line only, never text
  (the brand rule: a darker ink carries text).
- No people, no coins, no charts that aren't in the app.

**Source material:** `docs/design/design-spec.md` (line grammar, colours) and
`assets/icon/` (mark). Export from a design tool at exactly 1024 × 500.

**Alt text** (≤ 140 characters, not starting with "image of"):
`Monivo: today's spending line showing ₹568.18 left today, with the tagline Know what you can spend today.`
