# 📦 Zip ready — upload kaise karo

**File:** `innerforge-money-FULL-FIXED.zip` (173 KB, 105 files)

Sab kuch andar hai — saare fixes applied, purane toote tests nikaal diye.

---

## Andar kya hai

| cheez | status |
|---|---|
| 22 Dart source files (`lib/`) | ✅ |
| 4 test files (purane 2 toote hue nikaal diye) | ✅ |
| `pubspec.yaml` — `file_picker ^11.0.3` | ✅ |
| `android/gradle.properties` — CI ke liye tuned | ✅ |
| `android/app/build.gradle.kts` — compileSdk 36 | ✅ |
| `.github/workflows/build-apk.yml` — disk cleanup + GRADLE_OPTS | ✅ |
| `pubspec.lock` | ❌ nikaal diya (CI fresh resolve karega) |

---

## Upload — 2 tareeke

### Tareeka A: Folder drag (aasan, recommended)

1. Zip **download** karo → apne laptop/phone pe **extract** karo
2. Andar ek folder milega: `innerforge_money`
3. Browser mein kholo:
   `https://github.com/PriyanshHG/innerforge-money`
4. **Add file** ▾ → **Upload files**
5. `innerforge_money` folder ke **andar ki saari cheezein** select karo
   (`lib`, `test`, `android`, `pubspec.yaml`, `.github` — sab)
6. **Drag & drop** karo upload area pe
7. Neeche **Commit changes**

> GitHub same-naam ki files **overwrite** kar dega, nayi add kar dega. Bas.

### Tareeka B: Sirf 6 files (zyada control)

Agar folder drag se darr lag raha ho, toh sirf yeh 6 files upload karo:

```
lib/screens/home_screen.dart
lib/screens/txn_editor.dart
test/widget_test.dart
test/db_test.dart
pubspec.yaml
android/gradle.properties
```

Aur **do alag files (workflow)** — `.github/workflows/build-apk.yml`:
`https://github.com/PriyanshHG/innerforge-money/blob/main/.github/workflows/build-apk.yml`
→ pencil ✏️ → `Ctrl+A` → zip ki wahi file ka content paste → Commit

---

## ⚠️ Zaroori: 2 files DELETE karo

Zip mein yeh **jaan-boojh ke nahi** hain. Repo mein padi hain, delete karni hain:

| file | link |
|---|---|
| `test/smoke_test.dart` | `.../blob/main/test/smoke_test.dart` |
| `test/ui_smoke_test.dart` | `.../blob/main/test/ui_smoke_test.dart` |

Har ek pe jao → **trash 🗑️ icon** (upar right) → **Commit changes**

> Yeh purane API pe likhe hain — inhi ka error "loading test/x.dart" aata tha.
> Inka kaam `models_test.dart` + `widget_smoke_test.dart` already kar rahe hain.

---

## Phir build

Upload/commit karte hi **auto-trigger** ho jayega (`push` on hai).

Manually chahiye toh: `.../actions` → **Build APK** → **Run workflow**

**~8-12 min** lagega.

---

## APK milega kahan

Run green ✅ → us run pe click → neeche **Artifacts** → **`innerforge-money-apk`**

Zip kholo, 3 APK honge:

| file | kiske liye |
|---|---|
| **`app-arm64-v8a-release.apk`** | **yeh lo** — 99% phones |
| `app-armeabi-v7a-release.apk` | purane phone |
| `app-x86_64-release.apk` | emulator |

Phone pe bhejo → "unknown sources" allow → install. **Bas.**

---

## Recap — kaunse errors fix ho gaye

| # | error | kaise |
|---|---|---|
| 1 | `shell.dart` missing param | `onDone` add kiya |
| 2 | widget test 7 failures | tests rewrite |
| 3 | `:file_picker:checkReleaseAarMetadata` | **v11.0.3 upgrade** (plugin apna compileSdk app se leta hai ab) |
| 4 | `Out of space in CodeCache` | `gradle.properties` — `ReservedCodeCacheSize 64m → 512m`, `Xmx 1400m → 4096m` |
| 5 | stale test files | **delete** karne hain (upar dekho) |
| 6 | async races / mounted | ticket counter + guards |

---

## Agar phir fail ho

Run pe click → left mein fail hua step → **last 30 lines** copy karke bhej do.

Dekhna:
- `BUILD SUCCESSFUL` aaya? → hogaya
- `checkReleaseAarMetadata` → wapas aaya? (nahi aana chahiye)
- `CodeCache` → wapas aaya? (nahi aana chahiye)
