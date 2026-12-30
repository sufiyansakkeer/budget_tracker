# Lending and borrowing: architecture proposal

Date: 2026-12-25. Status: **approved 2026-12-25** (approach A, with the defaults in section 13). Designs picked and built the same day on `feature/loans`.

Stages: 1 investigation (done), 2 proposal (this document, approved), 3 three designs per screen (done), 4 build (done), 5 validation (done).

## 1. The decision everything else depends on

The brief asks for an account to be debited and credited on every movement. **Monivo has no accounts.**
There is no cash, bank or wallet table, no account balance, and no income. The only money the app holds is a
budget: its amount, less what was spent in its period.

| | Approach | What happens when you lend ₹10,000 | Trade-off |
|---|---|---|---|
| **A** | **The budget is the account** (recommended) | You pick the budget it came from. That budget has ₹10,000 less to spend. No expense is recorded. | Changes the calculation engine in one place. Needs care with a few existing figures (section 5). |
| B | Ledger only | The loan is tracked. No budget changes. | Simplest and safest to build. Today's Safe Spending still offers money you no longer have, and your rule 5 isn't met. |
| C | Real accounts | A new accounts feature is debited. | Meets the brief word for word. Needs opening balances, transfers, income and an account on every expense: a larger project than this one, and a different product. |

**Why A.** Monivo answers "what can I spend today?". If ₹10,000 of this month's money is with Rahul, that answer
has to change. A does this using money the app already tracks. It doesn't block C later: a movement would then
point at an account where it now points at a budget.

"Not from a budget" is always offered, for old debts and for money held elsewhere. Those loans are tracked and
change no budget.

The rest of this document assumes A.

## 2. Accounting rules

`loan effect` = the signed sum of a budget's loan movements dated inside its period.

| Movement | Budget | Expense or income |
|---|---|---|
| Lend | − | none |
| Get repaid | + | none |
| Borrow | + | none |
| Repay | − | none |
| Let the rest go (write off) | no change, no cash moves | none |

```
Left in budget (A) = Budget amount − Period spending + Loan effect
Outstanding        = Original − Repayments − Written off      (always calculated, never stored)
```

1. Loan movements never enter the `expenses` table. Reports, categories, history and CSV read only that table, so
   they can't count a loan as spending.
2. A repayment can't exceed the outstanding amount. This is checked inside the write transaction.
3. **Expected money is never counted.** Rahul's ₹10,000 raises a budget when it arrives, not when it is due.
4. **Borrowed money can be set aside for its repayment.** With a due date inside the budget's period, the
   outstanding amount is set aside like a linked bill, so borrowed money doesn't look free to spend. On by
   default; the user can turn it off.
5. Lending is not today's spending. It lowers today's amount the way Kept aside does. It never says "over today".
6. All sums use `MoneyMath` integer units. A loan has one currency and can only touch a budget in that currency.
   Totals are shown per currency and never added together.

### Worked example

This is the example budget in `CALCULATION_RULES.md`: ₹30,000, 22 days left, ₹18,800 free to spend, ₹300 spent today.
Each row starts from that same point unless it says otherwise. Daily amounts are rounded down, as the app shows them.

| Action | Free to spend | Today's Safe Spending |
|---|---|---|
| Start | ₹18,800 | ₹868.18 |
| Lend ₹10,000 | ₹8,800 | ₹413.63 |
| …then get ₹3,000 back | ₹11,800 | ₹550.00 |
| Borrow ₹15,000, due after this budget ends, or no due date | ₹33,800 | ₹1,550.00 |
| Borrow ₹15,000, due in this period and set aside | ₹18,800 | ₹868.18 |
| …then repay ₹5,000 | ₹18,800 | ₹868.18 |

The form shows this before and after figure before saving.

## 3. How it differs from Pay later

Pay later has tabs, which can already be with a friend. The two must not overlap:

- **Pay later:** you got goods now and pay later. The purchase is an expense.
- **Borrowed:** you got cash. Nothing was bought, so there is no expense.

The Borrow form says this in one line, with a link to Pay later. Neither feature reads the other's tables.

## 4. Database: schema 14 → 15

Three new tables. No existing table or row changes.

**`loan_people`**: `id`, `name` (1–100), `contact` (optional text), `created_at`, `updated_at`.
No contacts exist in the app today. Pay later's `contact` is free text on a tab. Reading the phone's address book
would need a new package and a permission, so it is left out.

**`loans`**

| Column | Notes |
|---|---|
| `id` | |
| `person_id` | FK to `loan_people`, restrict |
| `direction` | `lent` or `borrowed` |
| `currency` | locked once a repayment exists |
| `due_date` | optional |
| `note` | optional |
| `set_aside_budget_id` | FK to `budgets`, set null on delete. Borrowed only. |
| `wants_set_aside` | False once the person turned setting aside off for this loan |
| `reminder_enabled`, `reminder_offset_days` | |
| `cancelled_at` | optional |
| `created_at`, `updated_at` | |

**`loan_entries`** (every movement, including the original amount)

| Column | Notes |
|---|---|
| `id` | created by the form when it opens, so a double tap saves once |
| `loan_id` | FK to `loans`, cascade |
| `kind` | `principal`, `repayment` or `written_off` |
| `amount` | above 0 |
| `date` | |
| `budget_id` | FK to `budgets`, **set null** on delete. Null = not from a budget. |
| `note`, `created_at`, `updated_at` | |

Indexes: `loans(person_id)`, `loans(due_date)`, `loan_entries(loan_id, date)`, `loan_entries(budget_id, date)`.
One `principal` per loan.

**Why the original amount is an entry.** A budget's loan effect is then one SQL sum over one table, and the original
amount is stored once.

Active, Settled and Overdue are worked out from the entries and dates and never stored, as with bills.

## 5. What changes in existing code

These are the places where a careless version would give a wrong figure without any error.

| Risk | Where | Plan |
|---|---|---|
| **Past days change retroactively.** Day results are recalculated from today's figures. If you spent ₹700 on 8 Aug against a target of ₹860.87, lending ₹10,000 today would drop that target to ₹426.09 and show the day as over. | `SafeToSpendCalculator.targetSeries` | Give it loan movements by day. A day counts only movements dated on or before it. |
| **Loans shown as spending.** The budget list works out spent as amount − remaining. | `budget_list_items.dart:316` | Read real spending. |
| **The loan effect is dropped in previews.** `preview`, `withoutExpense` and `withExpensesAdded` rebuild the engine input field by field, so a new field with a default is lost without a compile error. Some forms also build that input themselves. | `safe_to_spend_calculator.dart` and the bill, budget and expense previews | Add `copyWith` to `SafeToSpendInput` first and move these over to it. |
| **"Over budget" when nothing was overspent.** Lending can take A below 0. | Status rules | "Over budget" only when spending passed the budget amount. Otherwise "Overcommitted". |
| **Stored remaining amount goes stale.** It is computed in the repository and in the repair use case. | `budgets.remaining_amount` | Both use one new function that includes the loan effect. |
| **Bars overflow.** Borrowed money can make "left" larger than the budget amount. | Money map, budget track | Add "Lent out" and "Borrowed" parts. |
| **The working doesn't add up.** | "How it's worked out" | Add a "Lent and borrowed" line, only when it isn't 0. |

With no loans, every figure stays exactly as it is now. The existing parity tests guard this.

Other integration points: a `loans` refresh bus, backup and restore, JSON import and export, the integrity check,
the widget and morning notification (both read the engine, so they follow), and English, Arabic and Hindi strings.

**Freezed:** the brief mentions it, but the project doesn't use it. I would follow the project's own convention
(Equatable entities, hand-written `DataCodec`). No new packages.

## 6. Structure

`lib/features/loans/`, laid out like `pay_later/`:

- **domain:** entities; `LoanLedger` (pure: outstanding, status, totals per currency); use cases `ManageLoan`,
  `LoanRepayment`, `GetLoans`, `GetLoanDetail`, `GetLoanEffect`
- **data:** Drift data source, repository, `LoanReminderService`
- **presentation:** overview, detail and form blocs, their pages and sheets

Each write is one transaction covering the loan rows and the budget's remaining amount.

## 7. Screens and navigation

**Recommended place: a fourth Plan tab, "Loans"**, after Budget, Bills and Pay later.

- Plan is where money that is promised already lives. Bills and Pay later are its neighbours.
- The dock is full (Today, Spending, +, Plan, Settings), and loans are used far less often than any of them.
- It fits: on a 360 dp phone each of four labels gets 68 dp, and the widest, "Pay later", needs about 65 dp. Arabic
  and Hindi still have to be measured. Plan already switches to two rows when labels don't fit.
- Home shows a loans row only once a loan exists, as Pay later does. A borrowed repayment that is set aside also
  appears on Home's line on its due date.

| Screen | Holds |
|---|---|
| Overview | You're owed and you owe, per currency; overdue; next repayments; Lent and Borrowed; All / Active / Settled / Overdue; search by name |
| Loan | Person, original, repaid, outstanding, dates, note, timeline; Record repayment, Edit, Settle, Delete |
| Lend / Borrow form | Person, amount, budget, date, due date, reminder, note; today's amount before and after |
| Repayment sheet | Amount (with "All of it"), budget, date; outstanding after |

**Mark as settled** asks what happened: **"The rest was paid"** records a repayment, and **"Let the rest go"** writes it
off. Neither hides a difference.

## 8. Edge cases

| Case | Behaviour |
|---|---|
| Several loans with one person | Separate loans under one person, with a total for that person |
| Repaid into a different budget | Allowed in the same currency. The movement counts in the budget and period where the cash moved. |
| Lent in December, repaid in January | December stays lower. January rises when the money arrives. |
| Original amount edited after repayments | Can't go below what was repaid and written off |
| Due date changed | Set-aside money, overdue state and reminders are worked out again |
| Delete, no repayments | Deleted with Undo, like an expense |
| Delete, with repayments | Not deleted. **Cancel** keeps the loan and its history, takes it out of every figure, and can be reversed. The confirmation names the budgets that change. |
| Budget deleted | The loan and its history stay. Its movements become "not from a budget". The delete confirmation says so. |
| Budget currency changed | Refused while the budget holds loan movements, as with Pay later |
| New period started today | Loan movements dated today move to the new budget with today's expenses. Set-aside links move like bill links. |
| Date outside the budget's period | Refused for that budget, the same rule as expenses |
| Repayment larger than what's outstanding | Refused, naming the outstanding amount |
| Double tap on Save | Same id, saved once |
| Older backup restored | Loans are empty. A backup from a newer schema is refused, as today. |
| Offline, restart | Everything is local |

### Found in the review of the build

- A period planned ahead takes over borrowed money set aside when the one before it ends, not only when it is created.
- "Turned off" is stored on the loan (`wants_set_aside`), so no later budget sets it aside.
- A budget that runs beside the one the money went into never takes the loan.
- Changing a budget's dates says how many loan payments fall outside them, and lets go of what it can no longer keep.
- "Over today" is measured against today's amount before anything was lent today.

### Found while testing the prototype

Each of these was a real fault in the prototype, so each needs a test in the build.

- Compare budgets with the signed figure. "Safe to spend" stops at zero, so it hides how short a budget is.
- A loan in another currency keeps that currency when it is edited, and never offers a budget to move.
- The loan date can't be later than the due date, whichever of the two changes.
- Changing the due date, the direction or the budget works out the set-aside again. Borrowed money starts set aside
  each time it becomes possible, unless the person has turned it off for that loan.
- A repayment defaults to the budget that set it aside, then the last repayment's budget, then the loan's own. A loan
  that never touched a budget defaults to no budget. If the budget has ended, say why it can't be used.
- Cancelling shows the effect on every budget the loan touched, including the ones repayments went to.
- A reminder is never scheduled in the past.
- Undo belongs to the change that offered it: a later change removes the old Undo, and undoing never leaves the
  person on a loan that no longer exists.
- A second tap while a sheet is opening must not record a repayment or close the sheet.
- The amounts typed on the number pad are read out by a screen reader, and focus stays in the sheet when the control
  that had it disappears.
- Undo stays longer than four seconds while a screen reader is on.
- The filter counts add up: overdue loans are not also counted as active, and cancelled loans sit with settled ones.

## 9. Reminders

- Off by default, per loan, and only with a due date.
- At most three per loan, each sent once: the chosen number of days before, on the day, and one day after if
  something is still outstanding.
- At 09:00, on their own channel, with ids from 100,000,000 (clear of Bills and Pay later). A tap opens the loan.
- No amount in the text, so it is never out of date and doesn't show on the lock screen.
- Worked out again after every loan change. Settling or cancelling removes what is still waiting.

## 10. Tests

- **Ledger:** outstanding, status, overdue, partial and full repayment, overpayment, 0, 2 and 3 decimal currencies.
- **Engine:** every row of the worked example; no-loan parity; past days unchanged by a later loan.
- **No double counting:** report totals, categories and CSV are identical before and after each movement.
- **Database:** 14 → 15 migration with data, schema parity, rollback, budget delete, backup round trip.
- **Blocs, widgets, goldens:** light, dark, 200% text, right to left.
- **Whole suite:** default time zone and `TZ=America/New_York`, plus `flutter analyze`.

## 11. Build order

Each step leaves the app working.

1. `SafeToSpendInput.copyWith` and the budget list fix, with no change on screen
2. Tables, migration, backup
3. Ledger and use cases
4. Loan effect in the engine
5. Loans tab, loan screen, forms
6. Home row, line stop, "How it's worked out", money map
7. Reminders
8. Languages, goldens, full validation

## 12. Not included

Interest, instalment schedules, splitting a bill between people, currency conversion inside a loan, attachments,
address book access, sending reminders to the other person.

## 13. Confirmed on 2026-12-25

1. **Approach A**: the budget acts as the account. (Section 1)
2. Borrowed money due in the period is set aside by default. (Section 2, rule 4)
3. A loan with repayments is cancelled, not deleted. (Section 8)
4. The place: a fourth Plan tab. (Section 7)
