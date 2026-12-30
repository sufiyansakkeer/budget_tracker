# Lending and borrowing: build plan

**Goal:** track money lent and borrowed, with the budget as the account, on branch `feature/loans`.

**Spec:** `docs/superpowers/specs/2026-12-25-lending-borrowing-design.md` (approved 2026-12-25).

**Architecture:** one signed figure per budget (`loanEffect`) enters the budget statistics, and from there the
Safe to Spend engine. A set-aside repayment joins the engine's existing set-aside list. Everything else lives in
`lib/features/loans/`, laid out like `pay_later/`.

## Constraints

- No new packages. Equatable entities, hand-written codec, BLoC, Drift, GetIt, gen-l10n (en, ar, hi).
- With no loans, every existing figure, test and golden stays the same.
- Loan movements never enter `expenses`.
- All sums in `MoneyMath` units. Currencies are never added together.
- Each write is one transaction covering the loan rows and `budgets.remaining_amount`.
- Motion: transform and opacity, 300 ms at most, with a reduced-motion version.
- Each step leaves the app working. Nothing is committed for the user.

## Decisions the spec left open

| Question | Decision |
|---|---|
| How a set-aside repayment reaches the engine | As a `CommitmentOccurrence` with `kind: loan`, so existing sums and previews carry it |
| Past-day targets | Loans change a day by their cash **and** their set-aside, dated by movement. Borrowing on the 8th must not move the 7th |
| Spent over the budget, but borrowed money covers it | Not "over budget": money is left. "Over budget" needs both spending above the amount and nothing left |
| Who hears about a loan change | `RefreshBuses.loans` and `RefreshBuses.budgets`, so Home, reports and the widget follow without new wiring |
| Overdue set-aside loan | Stays set aside while its budget runs, as a linked bill does |

## Tasks

### 1. Engine input, no change on screen
- [x] `SafeToSpendInput.copyWith` (nullable fields can be cleared); the calculator, bill, expense, budget and
      target previews use it.
- [x] Budget list reads real spending instead of amount − remaining.
- Proof: every existing engine test passes unchanged; a test that a preview keeps every field.

### 2. Tables, migration, backup
- [x] `loan_people`, `loans`, `loan_entries`; schema 15; indexes; one `principal` per loan.
- [x] Backup, restore, JSON import and export, integrity check, whole-yen step.
- Proof: 14 → 15 with data, schema parity, budget delete sets null, backup round trip, older backup restores empty.

### 3. Ledger and writes
- [x] Entities, `LoanLedger`, `LoanRepository`, `ManageLoan` (create, edit, cancel, restore, delete),
      `LoanRepayment` (record, edit, remove, settle, let go, take back), `GetLoans`.
- Proof: spec sections 2 and 8, one test per row, with 0, 2 and 3 decimal currencies.

### 4. Loan effect in the engine
- [x] Statistics, remaining amount, repair, engine, status rules, `targetSeries`, next period, budget currency lock.
- Proof: every row of the worked example; past days unchanged by a later loan; report totals and CSV identical.

### 5. Screens
- [x] Loans tab (one side at a time), loan page (the line), form (the line to come), repayment sheet (the sum),
      settle, cancel, more.
- Proof: bloc and widget tests; light, dark, 200% text and right-to-left goldens.

### 6. The rest of the app
- [x] Home row and line stop, "How it's worked out", money map, budget delete wording.

### 7. Reminders
- [x] `LoanReminderService`: ids from 100,000,000, at 09:00, at most three, never in the past.

### 8. Validation
- [x] Arabic and Hindi, whole suite in two time zones, `flutter analyze`, emulator run.
- Still open: a real phone, a delivered reminder, iOS, and a native speaker's read of the Arabic and Hindi.

## Most likely to bite

1. A preview that drops the loan effect: the figure jumps back while typing. Pinned in task 1.
2. A budget with loans but no expenses: the statistics return early today. Pinned in task 4.
3. A repayment dated in a budget that has ended or been deleted. Pinned in task 3.
4. Editing the loan's amount after repayments. Pinned in task 3.
5. Restoring a backup made before loans existed. Pinned in task 2.
