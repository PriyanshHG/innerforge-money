# Fixes applied — async, tests, FAB, theme

Sab fixes **ho gaye**. Neeche dekho kya badla, aur GitHub pe kya karna hai.

> **Note:** `file_picker` AAR error **already fix ho chuka hai** (v11.0.3 upgrade se).
> Build 25% nikal gaya tha, woh error gaya. Usme kuch karne ki zarurat nahi.
> `share_plus` CodeCache error bhi `gradle.properties` fix se gaya.

---

## Kya badla (5 files)

### 1. `lib/screens/home_screen.dart` — cancel-safe async load

**Problem:** `_load()` mein `mounted` check tha, lekin **stale-result race** nahi rukta tha.
Agar user tez-tez month change kare, toh purana slow query naye result ko overwrite kar deta.

```dart
int _loadTicket = 0;   // har call pe badhta hai

@override
void dispose() {
  _loadTicket++;       // in-flight load ko invalidate karo
  super.dispose();
}

Future<void> _load() async {
  final ticket = ++_loadTicket;
  final month = _month;          // local copy — _month badal sakta hai
  final app = context.read<AppState>();

  final totals = await app.monthTotals(month);
  final spent  = await app.spentThisMonth();
  final recent = await app.filterTxns(from: ..., to: ..., limit: 6);

  if (!mounted || ticket != _loadTicket) return;   // dono guards
  setState(() { ... _ready = true; });
}
```

`initState` ka postFrame callback bhi ab `mounted` check karta hai.

---

### 2. `lib/screens/txn_editor.dart` — 2 missing mounted guards

**Bug 1** — `_pickDate()`: `await showDatePicker` ke baad seedha `setState`. User dialog khula chhod ke back dabaye toh crash.

```dart
final picked = await showDatePicker(...);
if (!mounted || picked == null) return;   // ✅ ab
setState(() { _date = ...; });
```

**Bug 2** — `_ensureDefaults()`: postFrame callback mein `setState` bina guard.

```dart
if (!mounted) return;
setState(() {});
```

---

### 3. `test/widget_test.dart` — **poora replace** (asli wajah)

Purane test do jagah se **fundamentally toote** the:

**(a) `tester.runAsync` ke andar `tester.pump()`** — Flutter mein yeh **illegal** hai:
```
Cannot pump while an async operation is in progress
```
Purane file mein har test `runAsync(() async { await pumpApp(tester); ... })` mein tha.
Yahi asli failure tha. Ab:
- `runAsync` sirf **DB kaam** ke liye (koi UI call nahi)
- har interaction ke baad `pump()` + `pumpAndSettle()`

**(b) First-run bottom sheet** — `AppShell` pehli baar khulte hi `AccountPickerSheet`
dikhata hai. Test mein woh UI ke upar aa jata tha, isliye **saare finders fail** ho rahe the.

Fix — test setup mein hi onboarding skip:
```dart
state = AppState();
await state.init();
await state.completeBazaarSetup();   // ✅ sheet kabhi nahi khulegi
```

**(c) FAB finder scoped** — `find.byType(FloatingActionButton)` ambiguous ho sakta tha:
```dart
Finder shellFab() => find.descendant(
      of: find.byType(Scaffold).first,
      matching: find.byType(FloatingActionButton),
    );
```

---

### 4. `test/db_test.dart` — 2 fixes

**`expect(() => db.restoreBackup(...), throwsA(...))`** — `restoreBackup` async hai.
Closure form async throw ko **swallow** kar deta hai. Ab:
```dart
await expectLater(
  db.restoreBackup('{"app":"Nope"}'),
  throwsA(isA<FormatException>()),
);
```

**Seed sanity check** — `Db` singleton hai, `close()` → `openTestDb()` ke baad
confirm karo ki seed chala:
```dart
expect(await db.getAccounts(), isNotEmpty,
    reason: 'seed did not run for the fresh test database');
```
Agar DB khali ho toh test loud fail karega, "loading" jaisa confusing error nahi aayega.

Plus teardown safe: `if (tmp.existsSync()) await tmp.delete(...)`.

---

### 5. Settings / theme — **koi change nahi chahiye**

Check kiya, path already sahi hai:
```
context.watch<AppState>()          // settings_screen.dart:421
  → app.setTheme(i)                // line 431
  → updateSettings()               // state.dart:185
  → _db.setSetting('theme_index')  // persist
  → reload() → notifyListeners()   // line 198
  → context.select in main.dart    // MaterialApp rebuild
```
`ChangeNotifierProvider` `main.dart:14` pe already laga hua hai. **Yeh already kaam kar raha hai.**

---

## GitHub pe kya karna hai

### Step 1 — 3 purane test files DELETE karo

Yeh files tumhare repo mein padi hain aur inhi ka error aa raha tha:

| file | URL |
|---|---|
| `test/smoke_test.dart` | `https://github.com/PriyanshHG/innerforge-money/blob/main/test/smoke_test.dart` |
| `test/ui_smoke_test.dart` | `https://github.com/PriyanshHG/innerforge-money/blob/main/test/ui_smoke_test.dart` |

Har ek pe jao → **trash 🗑️ icon** → **Commit changes**

> `smoke_test.dart` mein purane model constructor hai jo ab exist nahi karta.
> `ui_smoke_test.dart` bhi purane API pe likha hai.
> Dono ka kaam `models_test.dart` + `widget_smoke_test.dart` already kar rahe hain.

### Step 2 — `test/widget_test.dart` REPLACE karo

1. `https://github.com/PriyanshHG/innerforge-money/blob/main/test/widget_test.dart`
2. Pencil ✏️ → `Ctrl+A` → **`widget_test.dart` ka naya content paste** (workspace se, ya zip se)
3. **Commit changes**

### Step 3 — `test/db_test.dart` REPLACE karo

Same process — write_file se `test/db_test.dart` ka naya content.

### Step 4 — source files REPLACE karo

| file | URL path |
|---|---|
| `lib/screens/home_screen.dart` | `/blob/main/lib/screens/home_screen.dart` |
| `lib/screens/txn_editor.dart` | `/blob/main/lib/screens/txn_editor.dart` |

Dono ka naya content workspace mein hai (`innerforge_money/` folder).

---

## Aasan tareeka (recommended)

**`innerforge_money_source.zip`** download karo (170 KB) — usme saari fixed files hain.
Zip se exactly yeh 5 files utha lo:

```
innerforge_money/lib/screens/home_screen.dart
innerforge_money/lib/screens/txn_editor.dart
innerforge_money/test/widget_test.dart
innerforge_money/test/db_test.dart
innerforge_money/test/models_test.dart      (unchanged, but safe)
innerforge_money/test/widget_smoke_test.dart (unchanged, but safe)
```

Aur 3 delete karo: `test/smoke_test.dart`, `test/ui_smoke_test.dart`, `test/widget_test.dart` (purana).

---

## Important

Analyze aur Tests **non-blocking** hain (`continue-on-error: true`). Matlab:

- Yeh fixes **APK build ko nahi rok rahe the**.
- APK ka asli blocker `share_plus` CodeCache tha — woh `gradle.properties` fix se gaya.
- Yeh sirf **clean CI** ke liye hai — red ❌ ki jagah green ✅ dikhe.

Toh **priority**: APK pehle chalao (commit karte hi auto-trigger hoga). Tests ke fixes
baad mein bhi daal sakte ho, build rukega nahi.
