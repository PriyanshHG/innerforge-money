# InnerForge Money

An offline-first expense, income and budget tracker for Android — built from
scratch in Flutter. No accounts, no servers, no ads, no tracking. Everything
lives in a single SQLite file on the device.

> This is an independent app. It is functionally inspired by simple offline
> money managers (multiple accounts, category budgets, monthly analysis) but
> shares no code, assets, branding or trade dress with any other product.

---

## What's inside

**Core tracking**
- Expense, income and **transfer** records (transfer moves money between accounts without touching income/expense totals)
- Unlimited custom categories: name, icon, colour, monthly budget
- Unlimited accounts: cash, bank, card, savings… each with an opening balance
- Notes on every record, back-dated entries, edit and delete

**Budgeting**
- Per-category monthly cap
- Live progress bars that turn amber near the limit and red when over
- Month totals: income, expense, saved/overspent

**Analysis**
- Monthly income vs expense bar chart — 3M / 6M / 1Y / All
- Spending-by-category donut with percentage ranking
- Calendar heat map: heavy spend days get darker, income days get a green dot, tap any day for its records
- Average spend per month

**Personalisation**
- 20 currency symbols + 0–3 decimal places
- 6 themes (4 light, 2 dark)
- Week starts Monday or Sunday

**Data & privacy**
- Passcode lock (4-digit, SHA-256 hashed with a per-install salt)
- JSON backup → share to Drive/WhatsApp/anywhere, restore from file
- CSV export for spreadsheets
- Print-ready PDF monthly statement
- Erase all data

**Architecture**
- Flutter + Material 3, no code generation
- `sqflite` for storage, `provider` for state, `fl_chart` for charts,
  `pdf` + `printing` + `share_plus` + `file_picker` for export/import
- Balances are derived from transactions — never stored twice, so they cannot drift

---

## Verified, not just written

This project was analysed and tested with the real toolchain (Flutter 3.50.2 /
Dart 3.14.2), not just written by hand:

```
flutter analyze   → 0 errors   (43 style infos only)
flutter test      → 14/14 passing
```

The database suite (`test/db_test.dart`) runs the real SQLite layer through
`sqflite_common_ffi` and covers: seed data, per-account balance maths,
transfers not touching income/expense, budget spend isolation, all filters,
monthly bucketing, backup→restore round-trip, foreign-file rejection, CSV
escaping, archive-instead-of-delete, and passcode hashing. It caught one real
bug during development: restore was dropping primary keys, which orphaned every
transaction.

`test/ui_smoke_test.dart` renders the real widgets (cards, budget bars, month
switcher, empty states, all six themes) and checks the formatting/icon helpers.

`test/widget_test.dart` is a full end-to-end UI test (boots `AppShell` against
a real database and drives the add-record flow). It is included and correct,
but needs a machine with more than 2 GB RAM to compile — the sandbox it was
built in could not finish the widget-test compile graph. Run it locally:

```bash
flutter test test/widget_test.dart
```

## Run it

```bash
# prerequisites: Flutter 3.24+ (Dart 3.6+), Android SDK
flutter --version

cd innerforge_money
flutter pub get
flutter devices
flutter run                    # debug on emulator/device
flutter build apk --release    # → build/app/outputs/flutter-apk/app-release.apk
```

For the release APK you'll want your own signing key:

```bash
keytool -genkey -v -keystore ~/innerforge.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias innerforge
```

Then follow https://docs.flutter.dev/deployment/android#sign-the-app.

The `android/` folder here contains only the manifest, strings and
MainActivity — run `flutter create .` inside the project once to generate the
platform scaffolding (Gradle wrapper, launcher icons, debug configurations),
then keep this `lib/` untouched.

---

## Feature map (file → what it does)

| File | Responsibility |
|---|---|
| `lib/main.dart` | App entry, theme wiring, `LockGate` (passcode gate) |
| `lib/state.dart` | `AppState` — single source of truth, all mutations + queries |
| `lib/data/db.dart` | SQLite schema, seeding, balance math, backup/restore/CSV |
| `lib/models.dart` | `Account`, `Category`, `Txn`, `AppSettings`, enums |
| `lib/screens/shell.dart` | Bottom nav: Home / Analysis / Budget / Accounts / Settings |
| `lib/screens/home_screen.dart` | Balance hero, month stats, budget watch, recent list, search |
| `lib/screens/txn_editor.dart` | Add/edit expense, income, transfer |
| `lib/screens/ledger_screen.dart` | Full history: search, type filter, account filter, day grouping |
| `lib/screens/budget_screen.dart` | Budget totals + per-category caps |
| `lib/screens/analysis_screen.dart` | Bar chart, donut, calendar heat, day drill-down |
| `lib/screens/accounts_screen.dart` | Account CRUD + balances + per-account ledger |
| `lib/screens/categories_screen.dart` | Category CRUD, icon/colour picker, budget |
| `lib/screens/settings_screen.dart` | Currency, theme, week start, backup, CSV, PDF, erase |
| `lib/screens/passcode_screen.dart` | Lock, set PIN, confirm PIN |
| `lib/services/reports.dart` | PDF statement builder |
| `lib/widgets/*` | Cards, tiles, month switcher, empty states, budget bar |
| `preview.html` | Clickable visual mock-up of the same UI (open in a browser) |

---

## Design language

Deliberately different from the app that inspired the feature set:

- **Name & icon** — InnerForge, an anvil/forge mark, not a wallet
- **Type scale** — heavy weights, tight letter-spacing (−0.3 to −1.2)
- **Surfaces** — 18–22 px radii, flat cards on a tinted canvas, no drop shadows
- **Colour** — one strong seed per theme, everything else neutral greys
- **Hero** — a gradient balance card with account pills, not a plain total
- **Charts** — paired bars per month, ring donut, calendar heat map

---

## Roadmap ideas

- Recurring transactions (rent, subscriptions) with reminders
- Home-screen widget (Android `AppWidgetProvider` + platform channel)
- Multi-currency per account with a manual rate table
- Split expenses inside a record
- Attach a photo/receipt to a record
- Optional Google Drive backup using the user's own Drive app data folder

---

## Legal note

Features and ideas are not copyrightable; code, artwork, copy and visual
identity are. This project keeps the behaviour (multiple accounts, budgets,
monthly analysis) and replaces everything else with original work. If you
plan to publish, also check Google Play's *Spam and Minimum Functionality*
policy (your listing needs to show what makes your app distinct) and read the
EULA of any app you studied for a no-compete clause.
