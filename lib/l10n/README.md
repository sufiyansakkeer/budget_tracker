# Monivo's languages

English (`app_en.arb`, the template), Arabic (`app_ar.arb`, right to left)
and Hindi (`app_hi.arb`). `flutter gen-l10n` (run by `flutter pub get` and
every build, as `generate: true` is set) writes `app_localizations*.dart`
here from the ARB files and `l10n.yaml`. Never edit those by hand.

Settings → Language picks System, English, العربية or हिन्दी
(`AppLanguage`, stored as `appLanguage` in the settings table and held by
`ThemeBloc`). MaterialApp gets the locale, `L10n.delegates` and
`L10n.supportedLocales`. Arabic turns the whole app right to left through
`GlobalWidgetsLocalizations`, so every `Row`, `EdgeInsetsDirectional` and
`AlignmentDirectional` follows.

## What is translated

Everything the app shows or says: Home and the line, Quick add,
Spending and history, Plan and budgets, Pay later (tabs, the tab form,
payments, "Check the total", tab reminders), Bills, Categories,
Reports, Settings and the sheets it opens, the converter, onboarding, the
lock screen, the dock, the shared widgets (`lib/core`), field errors
(`ValidationCopy`), and the surfaces outside the app (widget, today
notification, reminders, shortcuts, tile, the outside window).

Kept in English on purpose:

- **Stored data:** the seeded category names (`default_categories.dart`,
  renamable rows), budget names (`BudgetNames`, compared when the next
  period is named), the "Personal Budget" default, a paid bill's note
  ("Bill: …") is written in the language in use when it's saved.
- **Documents:** the PDF report (its fonts have no Arabic or Devanagari,
  and the pdf package can't shape Devanagari: `ReportPdf.content` builds
  in English) and the CSV/JSON exports (data).
- Log lines, exception text people never see, keys, the brand name.
- Native labels Dart doesn't send (Android `strings.xml` widget names and
  channel name, iOS control/intent titles): for the native pass.

The ARB files are generated from one table per area (key, English,
Arabic, Hindi, placeholders). Edit the ARB files directly only if you
drop that table; keep the three files in step either way.

## Reading strings

- In a widget: `context.l10n.homeComingUpTitle`. It also works in a widget
  test's bare `MaterialApp` (it falls back to `L10n.current`).
- In a copy class (`HomeCopy`, `AddCopy` …), which has no `BuildContext`:
  `static AppLocalizations get _t => L10n.current;` and getters,
  `static String get comingUpTitle => _t.homeComingUpTitle;`. A copy
  member can't be `const` any more: drop `const` where one was used
  (`Text(AddCopy.more)`, a default parameter becomes nullable with `??`).
- `L10nScope` (MaterialApp's `builder`) keeps `L10n.current` in step and
  rebuilds the screen when the language changes, so copy read without a
  dependency is reworded in place.

## Adding a string

1. Add it to `app_en.arb` with the exact English the code had, so tests
   and goldens don't move, then to `app_ar.arb` and `app_hi.arb`.
2. Replace the literal with the getter, run `flutter gen-l10n` (or
   `flutter pub get`), `flutter analyze`.

**Key names:** `<screen><Thing>` in lower camel case: `home…`, `line…`
(the line's words), `add…` (Quick add), `settings…`, `status…`,
`expense…`/`activity…`/`spending…`, `plan…`/`budget…`, `payLater…`
(Pay later: tabs, payments, the tab form), `onboarding…`,
`bill…`, `category…`, `report…`, `converter…`, `backup…`/`restore…`,
`outside…`/`notify…`/`widget…`, `lock…`, `nav…`, `validation…`,
`core…` (shared widgets), `common…` for words several screens share (`commonTryAgain`,
`commonClose`, `commonUndo`, `commonToday`, `commonListSeparator`). Name
the meaning, not the words: `homeNothingDue`, not `homeNothingDueBy`.

**Placeholders:** declare each in `app_en.arb` with its type:
`"@homeBillLine": {"placeholders": {"title": {"type": "String"}, "date":
{"type": "String"}}}`. Never build a sentence from pieces in Dart
(`'$n by ' + date`): word order differs (Hindi puts the verb last, Arabic
reads the other way). One key per sentence, with placeholders; a sentence
with an optional part gets two keys (`lineAllOffTomorrow`,
`lineAllOffTomorrowLeaving`). Lists are joined with `commonListSeparator`
(", " / "، ").

**Plurals:** wherever a count appears, ICU plural with an `int` placeholder:

```json
"homeDaysValue": "{count, plural, =1{{count} day} other{{count} days}}"
```

English needs `=1` and `other`. Arabic has six forms (`zero`, `one`, `two`,
`few` for 3–10, `many` for 11–99, `other` for 100 and up, and the noun
changes between them): give at least `one`, `two`, `few`, `many` and
`other`. Hindi treats 0 and 1 alike (`one`) and the noun rarely changes:
`other` alone is often enough. Always write `{count}` in a branch, never a
literal digit.

**Money, dates and names:** format them in Dart (`LineCopy.amount`,
`LineCopy.safeFull`, `AppMoney.format`, `AppDates`) and pass the finished
string as a `String` placeholder. Amounts keep Western digits and the
`en_US` grouping in every language: `CurrencyFormatter` uses intl's default
locale, which the app never sets (flutter_localizations doesn't either), and
intl's `ar` and `hi` symbols use Western digits too. The figure must read
the same on Home, in a notice, in the widget and in a backup. The big figures (`TodayBlock`, `HomeFigure`,
Quick add's amount) are laid out left to right in every language, so the
sign stays before the digits.

In `app_ar.arb` every `String` placeholder is preceded by a left-to-right
mark (U+200E). Without it an amount after Arabic letters takes the Arabic
number rules and its sign jumps to the other side ("100₹" for "₹100").
Keep the mark when you add Arabic messages. (An isolate, U+2068…U+2069,
would be cleaner but the analyzer flags it in the generated Dart.)

## Dates

`AppDates` (lib/core/dates/date_range_format.dart) writes every date in
the language on screen (`L10n.current`): month and day names follow it
("5 نوفمبر", "5 नव॰"), the patterns (day before month) stay the app's own,
and **digits stay Western** (`useNativeDigits = false`), like the amounts,
so "5" reads the same in a date, an amount and a widget. English goes
through intl's default locale, so its output is unchanged. Without the
date names loaded (a bare widget test) dates fall back to English. Never
format a date for people with `DateFormat` directly; add a method to
`AppDates`.

## Right to left

Arabic mirrors the layout through `Directionality`. Beyond what Material
does:

- The budget line, its bar and its progress run right to left
  (`line_direction.dart`): painters flip their geometry, never their
  glyphs; overlays use `PositionedDirectional`.
- Stop labels and history rows use start/end, not left/right.
- Pay later's tab line and its stops run down the start side (the right
  in Arabic); a payment's "−₹600" stays left to right.
- Charts with a time axis (Reports' Day by day, the daily columns) run
  right to left, earliest day at the right.
- Amounts and big figures are laid out left to right in every language.

## Fonts

Bricolage has no Arabic or Devanagari. `MonivoNotoArabic` and
`MonivoNotoDevanagari` (Noto Sans, OFL) are the last fallbacks in
`AppTypography.fontFamilyFallback`, about 650 KB together: see
`assets/fonts/noto_arabic/README.md`. The golden harness loads them.

## Tests

`test/l10n/*_locale_test.dart` pump the main screens (Home, Spending,
Plan and onboarding, Bills and Categories, Reports, Settings sheets and
the converter, the outside card) in Arabic and Hindi at 1× and 2× text
and fail on any overflow. `test/goldens/home_rtl_golden_test.dart` keeps
Home's Arabic and Hindi images, `reports_rtl_golden_test.dart` a Reports
chart in Arabic. English goldens must not change when
strings move here.
