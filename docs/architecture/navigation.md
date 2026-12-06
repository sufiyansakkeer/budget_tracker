# Bottom navigation

The bottom bar is the dock (`docs/design/design-spec.md` §3, decision D3):
**Today**, **Activity**, a raised **+**, **Reports** and **Plan**. It lives in
`lib/core/navigation/`.

```
animated_bottom_navigation.dart  the dock: layout, active pill, labels,
                                 press, haptics, semantics, reduced motion
nav_add_button.dart              the + in the middle slot and its
                                 success tick
add_success_signal.dart          tells the + that an expense was added
recorded_expense.dart            the expense just added (RecordedExpense)
                                 and its one-shot slot, for the "recorded"
                                 note Plan → Budget or Reports says
app_nav_destinations.dart        the four tabs, their icon pairs and
                                 AppShellBranch (tab index = branch index)
nav_destination.dart             one tab: id, label, icons
push_unique.dart                 context.pushUnique, which ignores a second
                                 push of the same route
```

## Division of responsibility

- **The router navigates.** `AppShell` (`lib/core/router/app_shell.dart`)
  owns `StatefulNavigationShell`: it passes `currentIndex` down and calls
  `goBranch` on tap. Re-selecting the current tab pops that branch to its
  root. Tab i opens branch i (`AppShellBranch`).
- **The dock draws.** It knows nothing about routes and only reports taps,
  including a tap on the current tab.
- **The + is an action, not a tab.** It opens New expense
  (`QuickAddSheet.show`, decision D4) over whatever is on screen. There is
  no press-and-hold and no Add menu: a new bill is added from Plan → Bills
  ("Add bill") and a tab is paid from Pay later ("Settle up"). Tab
  positions ("Tab 2 of 4") count only the four tabs.

## Routes

| Tab | Branch root | Notes |
|---|---|---|
| Today | `/app/home` | `?quickAdd=1` opens New expense over Home (the home-screen widget's Add) |
| Activity | `/app/expenses` | add, edit and details are pushed on the root navigator |
| Reports | `/app/reports` | |
| Plan | `/app/plan?tab=budget\|bills\|payLater` | `PlanTab.location`; an unknown `tab` opens Budget |

Plan (`lib/features/plan/presentation/pages/plan_screen.dart`) is the app
bar "Plan" with a Settings gear, then the tabs Budget | Bills | Pay later.
Their bodies are the existing screens without their own app bars. A new
link moves Plan to its tab, and choosing a tab updates the link, so a second
link to the same tab still works after the user has moved away.

Settings (`/app/settings`) is a root route pushed from Plan's gear; it
covers the dock. The old More tab is gone and its tiles (Bills, Pay later,
Categories, Currency converter, …) live in Settings.

**Old tab roots redirect.** `AppRouter.legacyPlanRedirect` sends
`/app/budgets`, `/app/bills` and `/app/pay-later` to Plan on their tab, so
links, notifications and deep links made before Plan keep working. Screens
under them (`/app/bills/add`, `/app/pay-later/<id>`, `/app/budgets/all`, …)
are not redirected: they live in the Plan branch, cover the dock, and build
Plan beneath them so Back lands on the right tab.

**Links between tabs use `go`.** A link from one tab to another (Home's
upcoming bills and Pay later rows, a budget's bills) calls
`context.go(PlanTab.<tab>.location)`, which switches branch rather than
stacking Plan on top of Home. Back from the Plan root therefore leaves the
app, like Back from any other tab root. Screens inside a tab are still
pushed with `pushUnique`.

## State comes from the index

The steady selected state is derived from `selectedIndex`: the active tab
shows its filled icon in a 56 × 30 `raised` pill with a 3 dp `brand` bar at
its foot and an `fg` 700 label; the others are `muted` 600. The dock is
therefore correct after navigating, after returning from a pushed screen and
after a cold start, with no animation state to restore.

The mark never animates. During a tab change it switches once the leaving
page has gone (`AppMotion.navOut`), between the page's two moves (spec §5
demo 6); with reduced motion it switches with the tap. Branches stay mounted
and move along a shared axis (`FadeThroughBranchContainer`). Pressing a tab
gives its pill the `raised` fill and a 0.94 scale (120 ms).

The + is a 60 dp `action` circle with a 28 dp `on-brand` plus in a 5 dp
`nav-bg` ring, rising above the slots. After an expense is added
(`AddSuccessSignal`) the plus swaps to a tick for 1.4 s, then back; with
reduced motion the icons swap at once.

## Icons

The spec names Phosphor icons (path, list-bullets, chart-line-up,
map-trifold). The app has no Phosphor set, so the tabs use the closest
Material glyphs: `route`, `format_list_bulleted`, `show_chart` and `map`.
Where Material has a filled twin (Today, Plan) the selected tab uses it.
Colours come from `LineTokens` (`navBg`, `hair`, `raised`, `brand`,
`action`, `onBrand`); `test/core/theme/line_tokens_test.dart` checks their
contrast pairs for every palette.

Until October 2026 the icons were Rive animations. They were replaced because
the Expenses artboard (a detailed clipboard) clashed with the line icons, the
community asset's licence was never confirmed, and the Rive runtime could not
load inside `flutter test`. Removing it also removed the only native library
that needed NDK overrides for 16 KB page sizes.

## Accessibility

The dock is announced as "Main". Each tab is a `Semantics(button: true,
selected: …)` labelled with its name and position, with a long-press tooltip
kept out of the semantics tree so the name is read once, a 56 dp tall
target, a 3 dp `focus` ring for keyboard focus and a selection haptic on
change. The + is announced as "Add expense". Labels are 12 dp and follow
large text up to 16 dp, so whole words always fit their slot; icons keep
their 22 dp size.

## Changing the tabs

Edit `appNavDestinations` and `AppShellBranch` in `app_nav_destinations.dart`
together with the branches in `app_router.dart`. The dock and
`test/features/navigation/navigation_test.dart` read from that list, so the
order defined there is the order on screen; the + always takes the middle
slot.
