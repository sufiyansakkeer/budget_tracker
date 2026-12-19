# Monivo Privacy Policy

_Draft, ready to host. Replace each `TO CONFIRM` before publishing. Every statement below
matches the code and the evidence in `play-data-safety.md` and `app-store-privacy.md`._

**Effective date:** TO CONFIRM (the day the first store version goes live)
**App:** Monivo, for Android and iOS
**Developer:** Sufiyan Sakkeer (TO CONFIRM: the name shown on the store listings)
**Contact:** TO CONFIRM: support e-mail

---

## The short version

- Monivo has **no account, no ads and no analytics**.
- Your budgets, expenses, bills, tabs and receipt photos are **stored only on your device**.
- We, the developer, **receive none of your data**.
- Monivo goes online only to fetch currency exchange rates when you use the currency
  converter. That request contains two currency codes and nothing about you.

## What Monivo stores on your device

Monivo keeps everything you enter in a database inside the app's private storage on your
phone or tablet:

- budgets: name, amount, currency and dates, plus any amount kept aside and savings goal
- expenses: amount, category, date and time, and any note or tags
- bills, bill payments and reminders
- Pay later tabs, including any contact detail you choose to type in
- categories you create
- your settings (theme, palette, notification times, app lock on or off)
- receipt photos you take or pick, saved in the app's own folder
- exchange rates the converter has fetched, so it works offline

None of this is sent to us or to anyone else.

## What leaves your device, and when

**Currency exchange rates.** When you use the currency converter and Monivo doesn't have a
saved rate for that pair yet, it asks Frankfurter (`api.frankfurter.dev`), a free public
exchange-rate service, for the rate. The request is sent over an encrypted connection (HTTPS)
and contains only the two currency codes, for example "USD" and "INR". It contains no
amounts, budgets or anything that identifies you. Like any internet server, Frankfurter can
see your device's IP address while it answers. Frankfurter says it doesn't log personal data,
IP addresses or request URLs. Its own terms apply: <https://frankfurter.dev/>.

**Files you choose to save or share.** Backups, exports (CSV, JSON) and reports (CSV, PDF)
leave the app only when you tap to save them to a folder you pick or to share them with an
app you pick. They then go wherever you sent them, under that service's own policy.

**System backups.** On Android, the phone's own backup feature may include Monivo's data in
your Google account backup if you have it switched on. On iOS, the same applies to iCloud or
computer backups of your device. These backups are managed by Google or Apple under your
account. We can't see them. (TO CONFIRM: update this paragraph if Android backup is switched
off before release.)

Nothing else is sent anywhere.

## Permissions

| Permission | Used for | Optional? |
| --- | --- | --- |
| Camera | Taking a receipt photo | Yes, asked only when you take one |
| Photos | Attaching an existing receipt photo | Yes. You pick the photo in the system picker. |
| Face ID, Touch ID, fingerprint or face unlock | App lock | Yes, only if you switch App lock on. Your phone checks the biometric; Monivo only learns whether it matched. |
| Notifications | Morning amount, evening summary, bill and tab reminders | Yes. You can turn them off in Monivo or in system settings. |
| Run at startup (Android) | Re-scheduling your reminders after the phone restarts | Automatic |
| Internet | The currency converter | Used only as described above |

Notifications, the home-screen widget, app-icon shortcuts, the Android Quick Settings tile and
the iOS Control Center control show your figures (for example what's left today) outside the
app. They are produced on your device. If you don't want amounts visible on your lock screen,
use your phone's lock-screen notification settings. Monivo's App lock also hides item names on
these surfaces.

## Deleting your data

Your data stays on your device, so you control it:

- Delete expenses, bills, tabs, categories or whole budgets inside the app. Deleting a budget
  deletes its expenses.
- Uninstalling Monivo deletes everything the app stored on the device.
- Backup and export files you saved elsewhere stay there until you delete them.

There is no account and no server copy, so there is nothing for us to delete.

## Children

Monivo is a general budgeting tool. It isn't directed at children, and it collects no data
from anyone.

## Builds downloaded from GitHub

The versions on Google Play and the App Store never check for updates themselves. Copies built
from the public source code and downloaded from GitHub Releases also contact GitHub
(`api.github.com`) to check for a newer version. That request contains no personal data.

## Changes to this policy

If this policy changes, the new version will be posted at this address with a new effective
date. If Monivo ever starts sending data off your device, the app will tell you before it
does.

## Contact

Questions about this policy: TO CONFIRM: support e-mail.
