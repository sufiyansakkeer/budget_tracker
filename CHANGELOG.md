# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Lending and borrowing.** Plan has a fourth tab, Loans, for money between
  you and someone else. It never counts as spending or income, but it does
  change what is left in the budget it came from or went into. Rules:
  `lib/features/budget/CALCULATION_RULES.md`, "Loans".
  - **Lend or borrow** from a budget, or from no budget for old debts and
    money held elsewhere. The form shows today's amount before and after.
  - **Repayments** in full or in part, into any budget in the same currency
    that covers the date. More than what is owed is refused. When someone
    won't repay the rest, let it go: the loan settles without money moving.
  - **Borrowed money can be set aside to pay it back.** When it is due before
    the budget ends, what you still owe is held back like a bill, so it doesn't
    look free to spend. It is on by default and can be turned off per loan.
  - **Money you are owed is counted when it arrives**, not when it is due.
  - **Cancel** takes a loan out of every figure, keeps its history and can be
    undone. Only a loan without repayments can be deleted.
  - Home shows what you are owed and what you owe while a loan is open, and a
    repayment you set aside is a stop on its line. "How it's worked out" has a
    "Lent and borrowed" row.
  - **Loan reminders**, off by default: before the due date, on the day, and
    once more if it is a day late. They never show the amount.
  - Loans are part of backup and restore, and of the JSON export and import.
  - In English, Arabic and Hindi.

### Changed
- The database is now schema 15, with three new tables and no change to
  existing data. A backup made with this version can't be restored in an older
  one.
- When lending, not spending, takes a budget below zero, it reads "short"
  instead of "over budget".
- **Five new colour palettes** in place of Iris, Delft, Lagoon, Gilt and Jade:
  Lilac, Butter, Pool, Pistachio and Rose. The page itself is the colour, and
  the line, spent and over change with it. If you use one of
  the old five, you get the new one in its place.
- **Default in dark mode** has a brighter line: the same tangerine as in light
  mode, with spent in a quieter blue, so what you can still spend stands out.
- **Settings → Colour palette** shows each palette on its own page colour, and
  the check stays on the one in use while you try another. The button names
  the palette ("Use Lilac"), and a notice offers Undo for 4 seconds.

### Fixed
- **Restore could not see a backup sent from another phone.** The file picker
  asked Android for JSON files only, and Android goes by the type stored with
  the file: a backup that arrived as text or as unknown data was left out, so
  the list looked empty. Restore now shows every file and checks what is in
  the one you pick. A photo or any other wrong file is refused as "not a
  Monivo backup", and nothing changes.
- **Import data had the same problem**, and now shows every file too. It tells
  a data file from a spreadsheet by what is in it, so a file renamed on the
  way (`.json.txt`) still imports.
- The GitHub release text read "Version: 1.0.1\nBuild: 2" with a literal
  `\n`, and the app's "What's new" showed it that way. A release now publishes
  `RELEASE_NOTES.md` when its heading names the version being released, and
  otherwise "Version" and "Build" on two lines (the workflow part of UX-026).
- The iOS development build failed at `pod install --deployment`:
  `ios/Podfile.lock` still listed `rive_common`, whose package was removed
  before 1.0.0. The lock was regenerated with Swift Package Manager off, as
  the iOS build requires.

## [1.0.0] - 2026-10-11

The first release of Monivo. On top of everything listed here it brings the
premium redesign — the design system, Home, Expenses, Budgets and Bills,
Reports, Settings and a final polish (direction and plan:
`docs/design/monivo-design-direction.html`) — redesigned palettes, a rebuilt
home-screen widget, the Omani rial sign and the critical fixes from the UX
audit of 2026-10-10 (UX-001 to UX-012: `docs/design/ux-audit-2026-10-10.md`,
progress in `docs/ux-remediation-progress.md`). Earlier version numbers were
retired, including the 1.0.1 that CI published on 2026-10-10; everything they
shipped is part of this entry.

### Added
- **A large home-screen widget on iOS**, next to the small and medium ones:
  the budget and days left, today's figure and status, spent and left today,
  the budget left with its track, and Add expense.
- **The Omani rial sign.** OMR amounts use the sign the Central Bank of Oman
  introduced in November 2025 (U+20C4), to the left of the figures with a
  space, as its guidelines ask: "⃄ 7.600". No phone font has it yet, so the
  app bundles it, and the iOS widget registers the same font. Notifications
  and the Android widget are drawn by the system, so they show "ر.ع." until
  system fonts include the sign; screen readers say "OMR".
- **Smart Safe-to-Spend.** Today's Safe Spending now protects the money a
  budget still needs before it says what can be spent today:
  `max(0, (A − B − C − D + today's discretionary spending) ÷ remaining days)`.
  - A is what is left in the budget.
  - B is the unpaid bills linked to it that are due by its end, overdue ones
    included.
  - C is an optional "Kept aside" amount.
  - D is an optional "Savings goal".

  The figure still stays fixed for the whole day. With none of these set it
  is exactly the old figure. Formulas:
  `lib/features/budget/CALCULATION_RULES.md`. Design:
  `docs/architecture/safe_spending.md`.
  - **Bills link to a budget.** The bill form has a new "Paid from" picker,
    with "Not linked" as the default. Bill cards and bill details show "Paid
    from {budget}" or "Not linked", and the bills list has a "Not linked"
    filter. Picking a budget in another currency switches the bill to that
    currency; when editing a bill, this asks for confirmation first.
  - **"Mark paid & record expense".** One transaction writes the payment
    record, advances the bill (or marks it paid) and records the expense. The
    expense goes to the bill's budget if it is running today and in the same
    currency; otherwise to the active budget under the same conditions;
    otherwise nothing is written and the user is told why. If the money had
    been set aside in that budget, paying it does not lower today's amount.
  - **"Paid outside this budget"** is a separate action for linked bills. It
    explains that the budget's safe-to-spend will go up when that budget is
    setting the bill aside; otherwise it asks with the plain "Mark as paid"
    wording. "Mark as unpaid" now names the recorded expense it removes, and
    removes it, found by the bill it paid rather than its date.
  - **"Set aside (optional)" on the budget form.** "Keep aside" and "Savings
    goal" fields, each between 0 and the budget amount. Saving is not
    blocked, but a warning appears when together they leave nothing free to
    spend. An empty field means "Not set", which is different from 0.
  - **Dashboard.**
    - The hero has a status chip (On track, Spend carefully, Over today's
      amount, At risk, Overcommitted, Over budget, Not started, Ended) and
      one explanation line.
    - A new "Free to spend" breakdown card shows: Remaining in budget −
      Bills due (an expandable list of exactly the deducted bills) − Kept
      aside − Savings goal = Free to spend. It also has a forecast: average
      a day, projected spending, projected balance, and when the free money
      runs out at the current pace.
    - Notices cover bills that could not be read (with a retry), bills not
      linked to any budget (with a **Link bills** sheet), and linked bills
      in another currency.
  - **One number everywhere.** The hero, "Other budgets today", the morning
    notification and the home-screen widget all read the same engine result
    (`GetSafeToSpendUseCase`). Budgets are never pooled.
- `MoneyMath` (integer-unit money arithmetic),
  `CurrencyFormatter.floorToDigits` / `floorForDisplay` / `formatFloored`, and
  `BudgetCalculationService.calendarDaysBetween`.
- **Display rounding.** Safe amounts (today's amount, left today, free to
  spend) are floored to the digits shown, so they are never displayed higher
  than they are. For example, OMR 7.6 shows as "⃄ 7.600", not "8".
- **Currency converter** (Settings → Expenses & tools → Currency converter). Converts any
  amount between the ~160 currencies published by
  [Frankfurter](https://frankfurter.dev/) (`https://api.frankfurter.dev/v2/`,
  HTTPS, no API key). Frankfurter serves daily *reference* rates from central
  banks and official sources, and the screen says so; it never claims live
  market pricing.
  - **Cache-first rates.** The exchange rate itself (never a converted amount)
    is stored per pair (`OMR_INR`) with the provider's rate date, the local
    fetch time and the provider name. A rate whose reference day is today
    (UTC) is used without a request; an older one is re-checked at most every
    6 hours (weekends and holidays keep yesterday's rate as the latest). The
    amount is converted locally, so typing 1 → 10 → 50 → 100 never calls the
    API, and neither do swapping back and forth, reopening the screen or
    theme changes. Concurrent requests for one pair share a single call.
  - **Offline.** When a fetch fails, the newest saved rate is used and labelled
    ("Offline — using saved rate from …" / "Couldn't update. Using saved
    rate from …"). With nothing saved, the screen explains that an internet
    connection is needed for that pair instead of a generic error, and offers
    a retry.
  - **Refresh rate** forces a fetch; a failed refresh keeps the saved rate.
  - **Reverse pairs** (INR → OMR from a saved OMR → INR) are derived as
    `1 / rate` and marked "Calculated from the OMR → INR rate". Only rates of
    1 or more are inverted: Frankfurter quotes those to about five significant
    digits (249.33) but rounds rates below 1 to about five decimal places
    (0.00401), so 1 / 249.33 is *more* precise than the provider's own reverse
    rate, while inverting 0.00401 would give 249.38.
  - **Exact money arithmetic.** Rates are stored as exact decimal text and the
    conversion runs on a new `ExactDecimal` (BigInt-backed, no new package),
    rounding once, half away from zero, to the target currency's ISO 4217
    decimals (OMR 3, INR 2, JPY 0). 24,933 INR converts back to exactly
    100.000 OMR.
  - Searchable currency picker with code, name and symbol; the supported list
    is cached for 7 days and falls back to the saved list (or the app's ten
    built-in currencies) when offline. The last pair and amount are restored
    on the next visit (first launch: OMR → INR).
  - Input validation (empty, zero, negative, above 1 trillion, more than 8
    decimals, invalid characters), subtle swap and result animations that
    respect Reduce Motion, and no animation per keystroke.
- `CurrencyFormatter.resolveSymbol`, `decimalDigitsFor`, `formatDecimal` and
  `formatRate` format any ISO currency exactly. `symbolFor` still falls back
  to ₹ for app-wide amounts; the converter never uses that fallback, so an
  unknown currency shows its code, not a rupee sign.
- Migration tests for the first-v5-build schema (`test/fixtures/
  schema_v5_pre_category_archive.sql`, captured from a real device), a schema
  parity check that fails when a column is added without a migration step, and
  a file-backed persistence suite (`test/integration/persistence_test.dart`)
  that closes and reopens the database between steps like an app restart.
- **Category management.** Settings → Expenses & tools → Categories creates, renames and
  restyles categories from a catalogue of 43 icons and 16 colours, archives ones
  you no longer use, and deletes custom categories that no expense references.
  Built-in categories can be renamed and restyled but not deleted. Archived
  categories disappear from pickers and quick filters while history keeps its
  labels. New `isArchived` column on `categories`.
- **Undo after deleting an expense.** Swiping a row deletes it immediately and
  offers Undo in a snackbar for a few seconds; undoing restores the same row, so
  budgets, reports and the widget stay consistent either way. The confirmation
  dialog on swipe is gone; the details screen still confirms.
- **Press and hold an expense** for Edit, Duplicate, Move to another budget and
  Delete. Duplicate opens the form pre-filled from that expense, dated now.
- **Date presets** — Today, Yesterday, This week, Last week, This month, Last
  month, This year — as quick chips and in the filter sheet. A custom range now
  reads as one chip ("12 Mar – 15 Mar") instead of a From/To pair.
- **Animated bottom navigation** using Rive icons on the Material 3 bar. The
  selected tab plays a short one-shot animation while the bar draws the steady
  selected state from the current index, so it is correct after navigating,
  after returning from a screen and after a restart. Nothing loops, the icon
  falls back to its Material glyph if the asset cannot load, and reduced motion
  skips the animation. New `lib/core/navigation/` module and `rive` dependency.
- **Categories vs previous period** report card: which categories moved most
  against the equal-length window before the selected range, with the change in
  money and percent and a "New" marker.
- **A weekly line on the safe-spending hero** — what has been spent against this
  week's share of the budget.
- **Database health check** in Settings → Data, which runs the previously unwired
  `DatabaseIntegrityService` and reports orphaned rows, impossible date ranges and
  invalid amounts in a sheet.
- **Architecture documentation** in `docs/architecture/`: why Drift, BLoC, Clean
  Architecture and GetIt; how safe spending is calculated; how multiple budgets
  work; how the Rive navigation works; the offline-first data contract; the
  notification architecture; and what backup, restore, export and import cover.
- **Integration tests** (`test/integration/`) that wire the real datasources,
  repositories, use cases and BLoCs against an in-memory database and drive whole
  flows end to end, plus a v4 → v5 schema migration test against a captured
  schema fixture.
- Eight selectable colour palettes (Default, Blossom Vapor, Mahogany Blaze,
	Ocean, Forest, Sunset, Violet, Rose) with a dedicated palette selection
	screen in Settings. The palette is persisted and applies to both light and
	dark themes.
- A shared motion system: central motion tokens (`AppMotion`), consistent page
	transitions (`AppPageTransitions`), animated dialogs (`AppDialog`), an
	animated floating action button (`AppFab`), chart reveal animations
	(`ChartReveal`) and staggered list entrances (`FadeSlideIn`). Every
	animation honours the platform's reduced-motion setting.
- A dedicated monochrome notification icon and brand accent colour for Android
	notifications, applied to both budget and bill reminder channels.
- Combined expense history mode that lets users view and compare expenses
	across multiple budgets in a single unified list, with budget name chips
	on each expense tile.
- Budget selection sheet for choosing which budgets to include in combined
	mode, with support for selecting, deselecting, and searching budgets.
- Sort-by-amount support in expense history for ordering expenses
	ascending or descending by amount.
- Home-screen widget for Android and iOS with the active budget's Today's
	Safe Spending and an Add expense button.
- `HomeWidgetService` for managing widget data updates and lifecycle events.
- `WidgetRefreshListener` to keep widget data in sync with app state changes.
- Database Integrity Service for comprehensive data integrity checks,
	including orphaned record detection, referential integrity validation,
	and automatic repair capabilities.
- Per-budget daily spending limits with individual daily and weekly targets for
	each active budget, displayed in a dedicated dashboard section.
- Bill management improvements for tracking due dates, payment status, recurring
	bills, and payment reminders.
- An app update checker that reports new GitHub releases and opens their release
	page from the Settings screen.
- Explanations for analytics cards so users can see how each metric is
	calculated.
- Notification management with morning reminders, evening summaries,
	overspending alerts, no-expense reminders, and quiet hours.
- Currency selection when creating or editing a budget.
- The project is released under the MIT License (`LICENSE`).

### Changed
- **The home-screen widget is rebuilt.** It uses the space it is given: on
  Android it picks one of eleven layouts as you resize it, from just the
  amount in the smallest slot to the budget, today's progress, what is left
  and Add expense at 4×3; on iOS each size steps down the same way. Larger
  text and display sizes switch to a simpler layout instead of cutting text
  off, and the amount is never truncated.
  - It shows exactly what Home shows: the same amount (₹852.34, not ₹852),
    the same status words ("At risk", not "Spend carefully") and each
    currency's own symbol and decimals.
  - It is drawn in your palette and follows the system's light and dark mode.
  - After midnight it says "Tap to update" instead of showing yesterday's
    amount as today's.
  - On Android it can be resized from 2×1 upwards (it could not go below 4×2).
- **The eight palettes are redesigned.** Calmer, with every colour readable
  as it ships (AA contrast by construction) and the same status colours (on
  track, caution, over) in every palette. Light pages are neutral instead of
  tinted pink or peach, and Settings → Appearance → Color palette shows each
  palette in light and dark.
- **Onboarding asks for the currency before the amount**, so the amount step
  shows the right symbol and decimals. The last step leads with the first
  day's Today's Safe Spending, then the budget's facts.
- **The lock screen has no spinner.** While the system prompt is open the
  screen stays still with the Unlock button resting; dismissing the prompt
  says "Not unlocked. Tap Unlock to try again." instead of "Authentication
  failed".
- **Errors say what didn't happen and what to do.** Messages such as "Failed
  to save expense: Exception: …" or "Corrupted JSON file: FormatException …"
  are replaced by sentences like "Couldn't save the expense. Try again."
  (the details still go to the log). Validation messages are shown as they
  were. A failed first load no longer shows its error twice, and a record
  that can't be read offers Try again instead of saying it was not found.
- **Skeletons appear only after 300 ms** on every screen, so quick loads
  don't flash a placeholder.
- **Home uses two columns on tablets** (840 dp and wider): today's figure and
  what it depends on on the left, pace, insights, other budgets and recent
  expenses on the right.
- **Snackbars on the tabs float above the Add expense button** instead of
  covering it.
- **Dark palettes are calmer:** dark surfaces keep each palette's hue at no
  more than 30% saturation (Violet's cards were vivid purple).
- **Haptics** use one vocabulary everywhere and now also mark chip, theme,
  palette and swap choices and paid bills.
- Sentence case for buttons and titles ("Try again", "Check for updates",
  "Clear filters").
- **Settings opens with your current choices**: currency, theme and palette,
  reminder times and the app lock, at a glance. Below, every group is one
  borderless list and every row has the same shape: icon, name, a line of
  help, the current value and a chevron where it opens something.
- **Theme is a segmented control** (System, Light, Dark) and each palette is
  previewed as two small screens, in light and dark.
- **Export and Import open a sheet that explains each format** (a spreadsheet
  to open in Excel or Google Sheets, or a data file for other apps or Monivo)
  instead of bare "CSV" and "JSON" buttons. **Restore from backup** is styled
  as destructive, and the data rows wait while an export or restore runs.
- **Reminder times use the device's time format everywhere**; the 24-hour time
  pills next to 12-hour text are gone.
- **Categories** is a dense list; **the currency converter** puts from, the
  amount, swap, to and the answer on one surface, with the rate and where it
  came from below.
- The privacy note in About now also names the converter's exchange-rate
  requests, which it left out.
- **Reports leads with the answer**: what was spent, and how that compares with
  the same number of days just before. Then planned vs actual for the new
  **This Budget** period (the active budget from its start to today), every
  category ranked by amount (tap one to see its expenses), daily columns with
  an average line (tap a day for its total), the weekly rhythm, and only the
  insights that say something new. Export moved to the menu. The report is
  one flat page instead of a stack of cards.
- **Dates are chosen in one place** on Reports: the period chips and range.
  The filter sheet there no longer offers dates.
- **Budgets screen.** The active budget leads as the one raised card: what is
  left, a bar with a tick for today, the day of the period and "Home, Expenses
  and Reports follow this budget". Other budgets are compact rows grouped by
  where they are in their period. "Total remaining" moved to a quiet footer
  with one figure per currency.
- **A budget's screen** is one surface (left, the bar, % used and day of the
  period, spent, spent today, expenses). Bars are neutral and turn red only
  once a budget is overspent; they no longer change colour at 80% used.
- **Bills** are grouped as Overdue, Due soon (the next 7 days), Later and Paid,
  each with a count and its total per currency, as compact rows. The status
  tiles and the "Next up" card are gone. A bill's screen puts the bill and its
  facts on one surface with the pay actions together right under it; their
  wording and confirmations are unchanged.
- **Forms:** icon, colour and notes (budgets) and category, repeat, reminder
  and note (bills) sit under "More options", folded for a new item and open
  when editing.
- **Quick add.** The Add expense button on Home, Expenses and Reports opens a
  sheet with a number pad, your five most used categories and Today,
  Yesterday or another day. "More details" opens the full form with what was
  entered. The home-screen widget still opens the full form.
- **Expenses is one scrolling page.** The title, budget menu, search and chips
  scroll away with the list. "Combined view" moved from a permanent switch
  into the budget menu under the title, next to "Switch budget". The summary
  is a line of type, day headers read "Spent ₹570 · 2 items", and rows are
  the same as Home's. The Add expense button shrinks to an icon while you
  scroll down.
- **Forms check on save, not while typing.** Leaving the full form with
  unsaved input asks first. A save closes the form at once with a short
  confirmation instead of holding the screen for half a second.
- **An expense's own screen** is one surface (amount, budget, date, time,
  tags, receipt) with Duplicate, Move and Delete below. Delete no longer asks
  for confirmation: the screen closes and Undo is offered, as in the list.
- **Category chips** use a neutral selection; the selected chip no longer
  turns the category's colour (red for Food).
- **Home is rebuilt around Today's Safe Spending.** One raised surface holds
  the figure (whole units large, the symbol and paise small), its status, a
  bar for how much of today's amount is used, and Spent today with Left today
  (or Over by). Under it is the budget behind the figure: what is left of it,
  the days left and the day of the period, with a marker for where in the
  period today falls.
- **Going over today's amount says what it costs** ("That's about ₹21.76 less
  on each of the next 30 days.") instead of a general warning.
- **"Free to spend"** is one row under the hero: what the budget has left
  after bills, money kept aside and the savings goal. Tapping it, or "How it's
  worked out", opens the full working as a receipt, ending with today's
  amount and what tomorrow's would be if nothing more is spent today.
- **Coming up** lists the next bills as compact rows that say when each is
  due and who pays it: "Set aside" for the budget on screen, "Paid from
  {budget}" for another budget, "Not linked" otherwise.
- **Spending pace** chart on Home: spending so far against an even pace for
  the period, shown from the third day once there is spending.
- **Insights on Home** show at most two, and never repeat what the hero,
  Coming up or Other budgets already say.
- **Header** shows a greeting and the date, the budget name (tap to switch
  budgets) and its dates. **Recent** shows each expense's time, or its day
  when it was not today. **Add expense** shrinks to an icon while you scroll
  down.
- **Loading and errors.** The loading placeholder mirrors the Home layout and
  appears only if loading takes longer than 300 ms. A failed load shows a
  short message with the details one tap away.
- **Forecast not ready** reads "Ready after 3 more days of spending" under the
  Forecast heading.
- **New typeface.** Manrope is bundled with the app (no download, works
  offline) and used for all text. Every amount is set in tabular figures, so
  digits line up in lists and a figure no longer shifts width when it changes.
- **Calmer status colours.** Each status now maps to one tone. Red is kept for
  money that is already gone (over budget, or bills exceeding what is left).
  Going over today's amount is shown in amber, because tomorrow's amount
  absorbs it.
- **Dark mode for the Default palette** uses near-neutral surfaces instead of
  navy, so cards, sheets and charts no longer share one blue cast. Brand
  colours are unchanged.
- **Navigation icons** are Material icons that cross-fade from outlined to
  filled and pulse once when a tab is selected.
- **Shapes.** Cards, sheets and dialogs use a 20 dp radius, object cards
  14 dp, and buttons, fields and menus 10 dp.
- **Reduced motion** now also follows iOS Settings → Accessibility → Motion →
  Reduce Motion.
- **Database schema v8.** Adds four nullable columns:
  - `bills.budget_id` (`REFERENCES budgets(id)`, indexed by
    `index_bills_budget`);
  - `expenses.bill_id` (no foreign key);
  - `budgets.reserved_amount`;
  - `budgets.savings_target`.

  Each column is added only when it is missing. No existing row is changed.
  A v7 fixture (`test/fixtures/schema_v7.sql`), a v3 fixture
  (`test/fixtures/schema_v3.sql`) and the schema-parity test in
  `test/core/database/app_database_migration_test.dart` prove an upgraded
  database matches a fresh install, including the `bills → budgets` foreign
  key.
- **Per-budget daily figures come from the engine.** The dashboard tiles, the
  notification and the widget now:
  - read period totals from SQL instead of the stored `remaining_amount`
    column;
  - count only discretionary spending as "Spent today";
  - never show a negative daily amount.
- **Smart Insights.** When the safe-to-spend result is available, the old
  pace, projection and daily or weekly target insights are replaced by one
  that is based on the forecast.
- **The weekly line on the hero is gone** for budgets with a safe-to-spend
  result.
- **Morning notification when nothing is free.** If the daily amount is 0,
  the notification says why: over budget, overcommitted, or everything set
  aside.
- **Budget lifecycle and bills.**
  - Deleting a budget unlinks its bills in the same transaction.
  - Duplicating a budget copies its kept-aside amount and savings goal, but
    not its bills.
  - "Start new budget period" moves the archived budget's unpaid linked
    bills, kept-aside amount and savings goal to the new budget.
  - The delete, archive and new-period dialogs say what happens to linked
    bills.
- **Backups and data checks.**
  - Backup, restore, and JSON export and import carry the new fields.
  - On restore, a bill whose budget is not in the backup is unlinked.
  - JSON import updates existing budgets and expenses in place, so fields
    missing from the file are kept.
  - Database health has four new checks: bills linked to a missing budget,
    negative kept-aside or savings amounts, linked bills in another currency,
    and unpaid one-time bills that still have a bill-payment expense without
    its payment record.
- **Bills copy.** "Bills are kept separately from your budgets" and "shared
  across all budgets" are removed.
- **Database schema v7.** Adds the `exchange_rates` and `converter_currencies`
  cache tables. The migration only creates tables; no existing row is read,
  changed or removed. A v6 fixture (`test/fixtures/schema_v6.sql`) and a
  parity test prove an upgraded database matches a fresh install.
- **Tab switching is a real fade-through.** The bottom-navigation container
  no longer cross-dissolves and shrinks both tabs at once (which let the
  background show through as a flash). The outgoing tab fades during the
  first third, then the incoming tab fades and settles from 96 % to full
  size; only those two tabs are painted and every other one is off stage.
  Rapid taps continue from the tabs' current opacity instead of snapping,
  tabs are never remounted, and reduced motion switches instantly. The
  Expenses, Reports and Settings branches are preloaded so a first visit
  fades in with data rather than a skeleton.
- **Biometric lock keeps the app alive.** The gate used to replace the whole
  `MaterialApp.router` with its own `MaterialApp`, so every lock (including
  the notification shade or a share sheet) threw away all tabs, scroll
  positions and route-scoped BLoCs, and unlocking replayed the cold-start
  skeletons. The app now stays mounted off stage under the gate and the
  gate fades out on unlock. Cold start shows a plain themed surface while
  the lock state is decided instead of flashing the fingerprint screen, and
  the saved theme is read before the first frame so it no longer animates
  in from the defaults.
- **Consistent route structure.** Add/edit/details expense screens and the
  palette picker are pushed on the root navigator (full screen, over the
  bottom bar, like bill and budget forms), so opening them from Home no
  longer switches the shell to the Expenses tab underneath. Onboarding and
  the shell use the app's fade-through instead of the platform default.
  Bottom sheets open on the root navigator so they cover the bottom bar.
  Form fields take focus after the page transition, not during it.
- **Fewer stacked animations.** Entrance and state cross-fades are skipped
  when a tab is hidden, so changes made from another tab do not play on top
  of the tab transition when the user returns. Report cards stay mounted
  across period changes and animate to the new values in place. The
  dashboard FAB, active-budget selector and pressed cards no longer double
  up or stay shrunk while scrolling. A second tap on a card or button while
  its screen is animating in no longer pushes the page twice.
- **Android release builds are 16 KB page-size compatible** (Android 15+
  devices with 16 KB memory pages, and Google Play's 16 KB requirement). The
  only 4 KB-aligned native library was `librive_text.so`, which `rive_common`
  0.4.15 compiles from source with NDK 25 unless told otherwise; the Android
  project now sets `rive.ndk.version=29.0.14206865` and uses NDK r29 for the
  app module, so every 64-bit library (`libapp.so`, `libflutter.so`,
  `libsqlite3.so`, `libdatastore_shared_counter.so`, `librive_text.so`) carries
  16 KB-aligned ELF `LOAD` segments. `android.ndk.suppressMinSdkVersionError=21`
  lets NDK r28+ build `rive_common`'s `minSdkVersion 19` module against API 21
  (the app's `minSdk` is 23). No compatibility mode (`android:pageSizeCompat`)
  is used, no dependency versions changed, and the CI workflows install the NDK
  explicitly. Verified with `llvm-readelf`, `zipalign -c -P 16 -v 4`, `bundletool
  dump config` (`PAGE_ALIGNMENT_16K`) and a 16 KB Pixel 9 Pro emulator
  (`getconf PAGE_SIZE` = 16384) running the release build over existing data.
  See the README's "16 KB page-size compatibility" section.
- **Budget statistics and bill totals are computed in SQL** (`SUM`/`COUNT` over
  the indexed columns) instead of loading every row into Dart, with a new
  composite `(budget_id, date)` index behind the hottest query.
- **One refresh bus implementation** (`lib/core/events/refresh_bus.dart`) replaces
  three copy-pasted ones; `RefreshBuses.expenses`, `.budgets` and `.bills`.
- **One place owns each shared key and value.** `PreferenceKeys` holds the
  active-budget id and first-launch flag, previously declared in three files; the
  default category list has a single definition used by both the database and the
  expenses feature; onboarding uses the shared currency and budget entities
  instead of its own copies.
- `ResetBudgetUseCase` goes through `BudgetRepository` instead of writing to Drift
  directly, so remaining amounts are derived in one place.
- The two near-identical app-update dialogs were merged into one.
- Settings shows the configured morning and evening times on the notifications
  row.
- Audited and rewrote all user-facing explanations (info sheets, empty states,
	onboarding, Settings descriptions, notifications, widget descriptions) to
	match the current implementation: multiple independent budgets, flexible
	start/end dates, per-budget Today's Safe Spending that is never combined,
	and rule-based (non-AI) Smart Insights.
- Standardised terminology across the app around Today's Safe Spending, Spent
	today, budget period, active budget and Combined Expenses, so the same figure
	is not called different things on different screens.
- Merged the separate Remaining Budget and Budget Timeline cards on the
	Dashboard into a single budget overview card, so the same facts are not
	repeated. It shows what is left (or how far over), the percentage used, and
	the position in the budget period.
- Reworded the Settings budget section so each action says what it does:
	"Budgets" (create, switch, edit and archive), "Start new budget period"
	(archive the active budget and start a fresh 31-day one with the same amount)
	and "Change active budget amount" (dates and expenses stay as they are).
- Removed the Overspending Alerts, No-Expense Reminder and Quiet Hours toggles
	from Settings because no notification logic implements them.
- Home-screen widget now shows the active budget's Today's Safe Spending
	instead of a sum across budgets.
- Smart Insights and report insights no longer refer to a "monthly" budget or
	use combined daily targets; the over-budget insight reports the actual
	overspend.
- The app is now consistently called "Monivo" (matching the installed app
	label) in the onboarding, About card, widget and README instead of a mix of
	"Smart Monivo", "Smart Budget Tracker" and "Monivo".
- Rewrote README, CHANGELOG and release notes against the source. Removed
	unverifiable claims (line counts, coverage figures, performance benchmarks, a
	`logger` dependency that is not used, an MIT licence with no `LICENSE` file)
	and corrected an earlier home-screen widget description, which described
	behaviour that never shipped. Added a Known Limitations section covering the
	unwired database integrity service, the unused `recurring_expenses` and
	`savings_goals` tables, the vestigial notification preference fields, the
	orphaned `ResetMonthUseCase` and the declared-but-unused dependencies.
- Theme mode and palette changes now interpolate every colour in place instead
	of switching abruptly, and the system status-bar style follows the active
	theme brightness on screens without an app bar.
- Bottom-navigation branches cross-fade when switching tabs, and re-selecting
	the current tab plays a single icon pulse.
- Refactored the Settings screen components for consistent spacing, contrast
	and semantics.
- Reworked the Reports and notification copy for accuracy about what each
	figure measures.
- Refactored expense history screen and BLoC to support a combined view
	mode alongside the existing single-budget mode.
- Enhanced expense grouping and sorting use cases to work across multiple
	budgets in combined mode.
- Refactored UI components across dashboard, expenses, and reports screens
	to use centralized color schemes from `AppTheme` and improve accessibility.
- Refactored navigation routes for expenses and budgets with updated
	routing configuration and improved screen transitions.
- Enhanced backup and import services with integrity-aware validation.
- Updated widget routing logic for expense-related URIs.
- Refactored dashboard spending target implementation to separate hero card
	and spending target widgets for better maintainability.
- Improved AppBottomSheet and InfoIcon components with enhanced bottom sheet
	behavior and state management.
- Morning notifications now dynamically calculate the safe spending amount
	based on each budget's daily limit.
- Added a dedicated Settings screen with links to expenses and bills, along
	with appearance, currency, notification, security, data, and update options.
- Budget forms now use selectable currency codes and symbols from the supported
	currency list.
- Expense history groups entries by the device's local calendar date.
- Expense history now groups expenses according to the device's local date.
- Updated the notification dependency and Android configuration to improve
	reminder handling.
- Added automated Android and iOS build and release workflows.
- The Android and iOS development builds run on every pull request into
  `main`, and on demand, instead of on pushes to a `developer` branch that
  did not exist. `ci.yml` runs on pull requests only.
- `release.yml` releases the version in `pubspec.yaml` as written when it has
  no tag yet (the first release, or a version set by hand), and bumps the
  patch only when that version is already tagged. Before, it always bumped,
  so `1.0.0+1` could only ever ship as `1.0.1+2`.
- **Icons**: Updated app icons for better visual consistency and clarity. Optimized for all device resolutions and themes.

### Fixed
- **Home and the widget kept yesterday's figures** after the app was left
  open overnight or resumed on a new day. Home, the widget, Reports and
  Expenses now reload on resume when the day has changed, and at midnight
  while the app is open (UX-001).
- **Back up made a file nobody could reach.** It wrote to the app's private
  folder and said "Backup created." Back up now asks where the file goes:
  "Save to this device" (the system save dialog) or "Share". The message says
  what actually happened, and a cancelled save is never reported as saved
  (UX-002).
- **Restore called an export "damaged".** Exports are now marked and named as
  exports (`monivo_export_*.json`, "Monivo export"). Restore recognises one,
  including older unmarked exports, says it is not a backup and points to
  Import, and changes nothing (UX-003).
- **Changing a budget's currency silently relabelled its expenses.** With
  expenses in the budget, the form warns that nothing is converted and asks
  before saving ("₹500 will read ⃄ 500"). A budget with no expenses changes
  without asking (UX-004).
- **Moving an expense to a budget in another currency kept the number.** The
  move sheet shows each budget's currency and won't move across currencies.
  The editor, where the amount can be corrected in the same edit, asks first
  (UX-005).
- **Overdue bills disappeared from Home.** "Coming up" now lists unpaid
  overdue bills first, longest overdue at the top, says how many there are and
  shows "N days overdue" in the critical tone (UX-006).
- **₹ appeared above rows in another currency** in the combined Expenses view.
  When the selected budgets mix currencies but every visible row shares one,
  that one is used (UX-007).
- **Importing the same CSV twice doubled the expenses**, and unreadable rows
  vanished without a word. Rows whose id is already on the phone, or repeats
  in the file, are skipped. A row in a currency its budget doesn't use is
  skipped, and rows that name no budget go to one in their currency. Import
  then says what it added and what it skipped, and why (UX-008).
- **A JSON import failed on any expense with tags.** Tags are accepted as a
  list, the stored JSON text or comma-separated text, and anything else is
  rejected before anything is written. Comma tags from a spreadsheet CSV now
  show in the app (UX-009).
- **The PDF report used the wrong currency and printed boxes.** It uses the
  report's own currency and embeds Manrope with the Omani rial font, so ₹, €,
  the rial sign and punctuation draw. OMR keeps its fils; a symbol the fonts
  can't draw is written as its ISO code ("AED 10.50") (UX-010).
- **Turning the app lock on or off needed a restart.** It takes effect at
  once, and the setting is read again on every resume, so a restored backup is
  honoured (UX-011).
- **The app lock could open without confirming anyone.** With no fingerprint
  or face enrolled the gate never appeared, and any error unlocked it. Now only
  a confirmed unlock opens the app. The lock works with the phone's PIN,
  pattern or password as well as biometrics, and each failure explains how to
  recover. The app's own save, share, import, restore and receipt-camera
  screens don't re-lock it behind them (up to 5 minutes) (UX-012).
- Production releases build again on CI. `android/gradle.properties` pinned
  `org.gradle.java.home` to a JDK path that exists only on one Mac, so every
  Android release build on the runner failed before compiling. JDK selection
  now stays out of the repository (CI: `actions/setup-java`; locally:
  `flutter config --jdk-dir`).
- Restoring a backup cleared the bill payments table twice. Harmless, now
  once.
- **Release builds crashed whenever a reminder fired** ("no valid small
  icon"): shrinking the app removed the notification icon. It is now kept.
- **Symbols written in Arabic script appeared after the amount in
  sentences**, for example in the budget line on Home ("1,000د.إ"). Every
  amount now keeps its symbol in front.
- **The home-screen widget cut off its own content** at its default size,
  and more so with larger text.
- **The widget showed OMR amounts in rupees and without fils** ("₹4" for 4.250
  rials), rounded amounts that Home shows with decimals, used different
  status words from Home, and kept showing yesterday's amount after midnight.
- **The iOS widget did not build for iOS 15 and 16**, and the small widget's
  "Add Expense" button only opened Home (iOS sends every tap on a small
  widget to one link).
- **The widget used the Default palette** when the app was slow to start.
- A JSON import said "Imported 8 items." using the file's schema version as
  the count; it now says "Import complete." (CSV imports still give the
  number of expenses added).
- Retry on a failed load of the expense form saved the form instead of
  loading it again.
- Moving an expense when the budgets couldn't be read said "There is no
  other budget to move to".
- The converter's amount field could stay empty when the saved amount was
  restored before the screen opened, and its "From" label broke mid-word at
  large text sizes.
- The Updates section showed "Current version —" before a check; the
  version is in About.
- **A failed Reports refresh replaced the whole screen** with raw error text.
  The last report now stays, with "Couldn't update the report" and Retry.
- **Reports could show one range and use another**: dates set in the filter
  sheet silently overrode the selected period. Dates now come from the period
  only.
- **Custom ranges over 62 days drew monthly bars labelled "week".** The label
  now follows the bars.
- **Report insights outside the current month labelled amounts in ₹** whatever
  the budget's currency.
- **Bars no longer change colour at 80% used**, so Reports can't call a budget
  "on track" while Home says "at risk": the threshold colour helper is gone.
- **Amounts in Omani rials could not be entered to the fils.** Every amount
  field and its check (expenses, quick add, bills, budgets, set-aside
  amounts, onboarding) stopped at two decimals. Each now follows its
  currency's minor units, never fewer than two: OMR takes three (7.125), INR
  two, and JPY keeps the two it had. Editing shows every saved decimal
  instead of rounding 7.125 to 7.13, and amounts on screens not yet redesigned
  show the fils too.
- **"Add expense" on a budget's screen recorded into the active budget**, not
  the budget on screen. It now appears only on the active budget; any other
  budget offers "Make active" instead.
- **The bills summary added amounts in different currencies** under the first
  bill's symbol. Each group now totals each currency separately.
- **Expenses showed every amount in ₹.** The list now uses the active
  budget's currency, so an OMR budget's expenses read in rials.
- **A combined view of budgets in different currencies added them up** under
  one symbol. It now gives one total per currency.
- **Recent expenses on Home all showed "12:00 AM".** They now show the time
  each expense was recorded for, and expenses on the same day are listed by
  time.
- **The evening summary defaulted to 9:00 AM** on an install that had never
  saved notification settings. It now defaults to 8:00 PM, as intended.
- **Reports outside the current month showed amounts in ₹** whatever the
  budget's currency. Every period now uses the active budget's currency.
- **"Mark paid & add expense" was not atomic and could count a bill twice.**
  - It marked the bill paid and then added the expense in a separate step,
    through a new `ExpenseBloc` that was never closed.
  - It showed "Expense added" even when the write failed.
  - It always used the active budget, even for a bill in another currency.

  It now uses the single-transaction payment described above.
- **"Mark as unpaid" left the payment behind.** It kept the payment record
  and the expense, so a later payment was counted twice. It now removes the
  newest payment record and the expense recorded for it.
- **Day counts ignore daylight saving and time of day.** Days in the period,
  days passed, days remaining and the `BudgetEntity` equivalents now compare
  calendar dates. Before, a period stored as 1 Aug 12:00 → 31 Aug 00:00
  counted 30 days, and a 23-hour DST day could count as 0.
- **Weekly bills no longer move a day early** across a daylight-saving
  change. The next due date is computed with calendar arithmetic.
- **An active budget that has not started or has ended showed the dashboard
  error screen.** It now shows when the budget starts, including the bills
  due in it, or how it ended. A running budget whose daily figures fail to
  load now shows "isn't available" with Try again, instead of "This budget
  period has ended".
- **Starting a new budget period and restoring a backup now refresh the
  app.** They notify the dashboard, budgets, bills, widget and notifications
  to reload. Before, neither one notified anything.
- **The iOS widget failed to compile** in its "over" branch
  (`.flatMap(Double.init)` on a String).
- **The budget summary and analytics caches are keyed separately**, and by
  currency, so one can no longer be returned for the other.
- **Expense list jumped and flickered.** The search debounce re-armed itself
  every 300 ms for the life of the screen, resetting the list to its first
  page; every refresh also threw away pages the user had scrolled through.
  Refreshes now keep the loaded rows, only genuinely new rows slide in, day
  groups are keyed so their totals never animate across dates, a swiped row
  leaves the list the moment its exit animation ends, filter chips grow and
  shrink smoothly, the controls stay put while the list loads, and the
  empty state no longer flashes to a blank list on background refreshes.
- **Dashboard pull-to-refresh** could spin for 8 s when nothing had changed
  (an unchanged state is never re-emitted). A failed background refresh no
  longer replaces the loaded dashboard with the error screen, overlapping
  loads can no longer publish stale data last, and insight and other-budget
  rows are keyed by id.
- Settings pull-to-refresh on default settings no longer swaps in a skeleton
  and now waits for the reload; the version line no longer blanks on theme
  changes; the biometric availability message is shown. Reports no longer
  show two spinners on pull-to-refresh. Deleting a budget no longer flashes
  "Budget not found" while the screen pops, and the duplicate-budget dialog
  no longer disposes its controller mid-animation. Onboarding no longer
  repeats its error SnackBar on every emit. Bill details and expense details
  now reflect edits and "mark paid" made on the screens they open.
- **Existing data failed to load on databases upgraded by the first v5 build.**
  `categories.is_archived` was added to the table definition after schema v5
  had already been applied, inside the v5 migration step, so a database that
  was already at version 5 never received the column. Every category read then
  failed with a null-check error: the dashboard stayed on its loading skeleton,
  history and the expense form reported "Failed to load categories", and
  existing expenses could not be shown. Schema v6 adds the column when it is
  missing. Nothing is deleted or reset; existing rows are kept as they are.
- **Budgets migrated from a 1.x install landed in the year 57,000.** The v3
  migration every 1.x release shipped stored budget dates in milliseconds where
  Drift reads seconds; the repair that copies those columns now converts the
  unit, and month/year budgets from before v3 are given local-midnight
  boundaries instead of UTC midnight.
- **A stale active-budget id no longer empties the app.** When the id stored in
  preferences no longer matches a budget (after deleting the active budget or
  restoring a backup with different ids), the most recently started
  non-archived budget is made active instead of the dashboard, history, reports
  and widget all reporting "no budget" while the budgets list shows the rows.
- **The dashboard and budget screens now report storage failures** with the
  real error and a retry, instead of an unhandled exception that left them on
  the loading state with nothing in the log.
- **Budget periods are judged by calendar day everywhere.** A budget whose
  stored dates carry a time of day (onboarding stores the creation instant) was
  reported as outside its period for part of its first and last day.
- **Moving an expense to another budget left the budget it came from short.**
  Only the destination budget's remaining amount was recomputed, so the source
  budget stayed reduced by the amount for good. Both budgets are now recomputed
  inside the same transaction.
- **Foreign keys were declared but never enforced.** `PRAGMA foreign_keys` is now
  on for every connection, so an expense can no longer reference a budget or
  category that does not exist. The v5 migration repairs existing databases
  first: it re-points dangling references, seeds missing categories and fixes
  databases whose v3 migration wrote camelCase column names.
- **Three different formulas for Today's Safe Spending.** The dashboard added
  today's spending back before dividing while `CalculateDailyAllowanceUseCase`
  and one branch of the spending targets did not, so the same figure could differ
  between screens. There is now one implementation,
  `BudgetCalculationService.calculateTodaySafeSpending`, and the rules document
  matches it.
- **CSV exports could not be re-imported.** The exporter and importer disagreed
  on columns, and the importer split on commas, so any quoted field broke it. The
  export is now one spreadsheet-friendly expense table and the importer matches
  columns by header name, tolerates rearranged files, and falls back to "Others"
  for unknown categories rather than failing.
- **The morning notification showed a stale safe-spending figure**, because a
  repeating notification stores its text when it is scheduled. It is now
  re-scheduled after expense and budget changes, debounced.
- **Upcoming bills on the dashboard were not sorted by due date**, despite the
  section presenting them as what is next.
- **Recurring bill totals ignored the interval**, so a bill due every two months
  counted as monthly.
- The backup file's recorded app version was hard-coded and had drifted from the
  real one; it now comes from the package metadata.
- The expense list briefly published a "loaded" state with an empty list before
  filtering, which could flash the empty state.
- Skeleton shimmer kept a ticker running when the platform asked for reduced
  motion.
- Today's Safe Spending on the Dashboard cards, notifications and widget now
	uses the same formula as the budget engine: (remaining + spent today) ÷
	remaining days. Previously the per-budget cards shrank the amount as you
	spent, so spending exactly the safe amount showed as "Over limit".
- Bill and budget-list tests that hard-coded August 2026 dates now use dates
	relative to today, so they no longer fail once that month has passed.
- Reports growth rate and week-over-week comparison now receive the expenses
	from the preceding period, so they no longer always compare against zero.
- "Category" sort in the expense history now keeps expenses ordered by
	category within each day group.
- Changing the active budget's amount from Settings now keeps existing
	expenses reflected in the remaining amount.
- The "Create Budget" button shown on the Dashboard when no budget covers
	today now opens the budget form.
- Removed unused dashboard widgets that still described combined daily limits.
- Added missing INTERNET permission to AndroidManifest for GitHub release
	checks.
- Improved widget routing to correctly handle expense-related deep links.
- Improved test formatting for BillEntity `dueToday` status checks and
	enhanced BillBloc test coverage.
- Updated `.gitignore` to include Android keystore files.
- Updated CI/CD release workflow configuration.
- Improved notification recovery and reliability, including handling after
	device restarts.
- **Notifications**: Resolved bugs related to notifications not displaying correctly or triggering unexpectedly. Improved reliability for notification handling.

### Accessibility
- **Screen-reader activation worked on almost nothing.** Fifteen controls used
  `Semantics(button: true)` wrapped around `ExcludeSemantics`, which publishes
  a node that says "button" but carries no tap action, so TalkBack and
  VoiceOver "activate" did nothing (pointer taps still worked, which is why it
  went unnoticed). Expense rows, budget cards, recent expenses, insights, the
  active-budget selector, date/time/colour pickers, theme and palette tiles,
  bill cards and the onboarding date step are now activatable.
- A bill's "Mark as paid" button was swallowed by the merged card node and was
  unreachable; it is exposed as a custom action.
- **Contrast**: the app's muted supporting-text colour measured 3.7:1, so
  every piece of secondary text failed AA. Text tokens are now guaranteed AA
  in all eight palettes, category colours are contrast-driven rather than
  lightness-clamped (several catalogue hues were below 2:1), and status chips,
  status cards, progress labels, budget tags, tag chips, the combined-mode
  banner, report trend text and the safe-spending metrics derive a legible
  variant of their accent instead of drawing it raw. The destructive dialog
  button, the category error snackbar and the amount hint were 3.8:1, 1.4:1
  and 1.5:1.
- **Touch targets**: four controls had density overrides that took them to
  40×40, including the info icon used in thirteen places.
- **Text scaling**: the navigation bar clamps scaling the way Material's own
  bar does, and fixed-height boxes that clipped at large font sizes are now
  minimums.
- **Reduced motion**: onboarding page slides, scroll-to-error and
  swipe-to-delete now honour the setting.
- New `test/accessibility/guidelines_test.dart` runs Flutter's tap-target,
  labelling and contrast guidelines over representative screens; it found the
  navigation-label and hero-metric contrast failures above.

### Performance
- `runApp` no longer waits for notification initialisation, which parses the
  time-zone database, crosses several platform channels and shows the
  permission dialog — an unbounded, user-gated delay on the splash screen.
- Loading settings was one query per key, and four layers loaded them in full
  at startup: roughly sixty round-trips before the first frame, now one.
- Today's spending is a single indexed `SUM` instead of re-reading the budget
  row and summing the whole period to discard both; it runs once per budget on
  every dashboard load, widget refresh and notification reschedule.
- Expense queries take a date range served by the `(budget_id, date)` index.
  A report reads only its window, and reads it once instead of twice.
- The dashboard's upcoming bills come from an ordered, limited query.
- The integrity check is anti-joins instead of three full table reads folded
  on the UI isolate.
- Narrower rebuilds: typing in the expense search rebuilt every visible row
  per keystroke, a report status flip rebuilt all three charts, and every
  snackbar rebuilt the settings list twice.
- Each Rive navigation icon sits behind a repaint boundary so its per-frame
  repaint cannot escape into the rest of the bar.

### Removed
- The `rive` dependency, `assets/rive/` and the two NDK overrides in
  `android/gradle.properties` that only its native library needed.
- The budget overview card and the quick actions on Home. Their content is in
  the hero, Coming up and the Add expense button.
- The Active budget / Combined switch on Expenses (now in the budget menu)
  and the delete confirmation on an expense's screen (now Undo).
- The budget card grid, the bill status tiles and "Next up" card, and the
  80%-used colour change on budget bars.
- On Reports: the pie chart, the smoothed daily line, the week-over-week
  card, the time analytics card, the budget utilisation card and the export
  buttons; `AppProgress` and the unused `InsightCard`.
- The orphaned `ResetMonthUseCase`, which was not registered anywhere and would
  have created a zero-amount budget.
- Two dead dashboard widgets, the onboarding re-export files, and the empty
  placeholder `create_budget_usecase.dart` in the budget feature.
- Unused dependencies: `freezed`, `freezed_annotation`, `json_serializable`,
  `json_annotation`, `printing`, `collection`, `cupertino_icons`, and four
  misplaced `: any` entries that were nested under `flutter_launcher_icons` and
  had no effect.

### Technical
- From the UX audit fixes: `RefreshBuses.day`, fed by `DayChangeWatcher`
  (`lib/core/events/`); `SystemUiSession` (`lib/core/platform/`), which every
  picker, share and camera call goes through so the lock doesn't re-lock
  behind it; `FileDeliveryService` and `BackupDestinationSheet`;
  `ImportReport`; `LockAuthResult` (only `success` unlocks);
  `SettingsErrorType.wrongFileKind`; `BillRepository.getOverdueBills`; and
  `PdfFonts`, the fonts the PDF report embeds.
- `HomeWidgetPayload`: the widget's whole state as one JSON string, worded
  and formatted by `AppMoney` and `SafeToSpendCopy`, so native code never
  formats money. `HomeWidgetService` waits for the saved palette and runs
  updates one at a time.
- Android widget: `MonivoWidgetRenderer` measures every layout in-process at
  the current font and display size and gives the launcher a size map
  (Android 12+) plus the richest layout for each size it reports. Drawing runs
  on its own thread; one inexact alarm a day redraws it after midnight. Debug
  builds include `WidgetPreviewActivity`, which renders every layout at many
  sizes and font scales and flags clipped or cut-off text. Test plan:
  `docs/home_screen_widget_test_plan.md`.
- `MonivoOmaniRial` (`assets/fonts/omani_rial/`, built by `build_font.py`
  from the Central Bank's public-domain artwork, with Manrope's metrics) as
  `AppTypography.fontFamilyFallback`; `CurrencyFormatter.omaniRialSign`,
  `forSystemText` and `forSpeech`. `CurrencyFormatter.format` adds the
  left-to-right mark after Arabic-script symbols itself.
- `android/app/src/main/res/raw/keep.xml` keeps resources that the Dart side
  names only as strings.
- The palette design contract in `test/core/theme/color_palette_test.dart`
  and the `omani_rial` golden test.
- `AppTypography` (money roles with tabular figures), `AppTone` and tone
  container tokens, and the components `AppMoney`, `AppMetric`, `AppSection`,
  `AppListRow`/`AppGroupedList`, `AppTrack`, `StatusChip.tone` and
  `AppHaptics`.
- Golden tests in `test/goldens/` (light and dark, 1.0 and 2.0 text scale),
  run on macOS only.
- `SafeToSpendEntity.tomorrowIfNoMoreSpending` and
  `overTodayPerRemainingDay`, computed by `SafeToSpendCalculator` with the
  same single division as today's amount. Both are informational and change
  no figure.
- `GetSpendingPaceUseCase` with `SpendingPaceBuilder` and
  `DashboardRepository.getDailyDiscretionarySpending` (bill payments
  excluded), feeding `DashboardLoaded.spendingPace`.
- `AppSurface` (raised and sunken), `AppNotice`, `DelayedReveal` and
  `AppAnimatedSize` (skips animating under reduced motion).
- `RankCategoriesByUseUseCase` (read-only ranking for the quick-add
  shortcuts), `ExpenseLoadQuickAdd`, `AppAmountPad`, `TransactionRow` (shared
  by Home and Expenses), `ExpenseUndo`, `ExpensePrefill` and
  `ExpenseHistoryState.budgetCurrency` / `summaryByCurrency`.
- `ActiveBudgetCard`, `BudgetRow`, `BudgetUsageTrack`, `BudgetPeriodCopy`,
  `BillVisuals.totalsByCurrency` / `isDueSoon` and `AppDisclosure`.
- `ReportsBudgetPeriodSelected` and `ReportsState.followsBudget` / `budget`
  ("This Budget" is a custom range the bloc re-reads from the active budget on
  every load); `ReportTotal`, `PlannedVsActual`, `CategoryRanking`,
  `DailyColumnsChart`, `WeekdayRhythm`, `ReportExport`, `ReportCopy`;
  `FilterBottomSheet(showDates:)`.
- `MoneyInput` (`lib/core/currency/money_input.dart`): the decimals an amount
  may have per currency, the typing pattern, the decimals message and
  unrounded edit text. `ExpenseValidator.validateAmount` and
  `BillValidator.validateAmount` take an optional `currency`.
- `initDependencyInjection(database:)` lets a widget test use an in-memory
  database; the app smoke test now does, which fixes its intermittent failure.
- Budget amount updates now run inside a database transaction and recompute the
	stored remaining amount from the persisted expenses within that same
	transaction, so a concurrent write cannot leave a stale balance.
- Added regression tests for budget amount changes and for editing a budget
	from the Dashboard.
- Added combined-mode tests covering budget selection, expense filtering,
	search, category filtering, date filtering, and state persistence.
- Added combined-mode widget tests for ExpenseHistoryItem, BudgetInfoBottomSheet,
	and BudgetSelectionSheet.
- Added integration tests for sorting expenses by amount in expense history.
- Enhanced test coverage for expense history BLoC, use cases, and data sources.
- Added Database Integrity Service tests covering orphan detection,
	referential integrity validation, and repair workflows.
- Added data integrity validator tests for backup and restore operations.
- Added expense transaction safety tests for concurrent modification
	scenarios.
- Enhanced sort integration tests for expense history.
- Updated navigation and backup validation tests.
