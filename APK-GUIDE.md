# APK kaise banayein — step by step

Do raaste hain. **Pehla recommended hai** (laptop pe kuch install nahi karna).

---

## Option A — GitHub Actions (5-6 min, laptop pe kuch nahi)

### 1. GitHub account + naya repo
1. [github.com](https://github.com) → **New repository**
2. Naam: `innerforge-money`
3. **Private** chuno (recommended — code sirf tumhara rahega)
4. `Create repository`

### 2. Code upload karo

**Aasan tarika (browser se):**
1. Repo page pe **"uploading an existing file"** link pe click karo
2. `innerforge-money.zip` extract karo
3. `innerforge_money` folder ke **andar ki saari files** drag-drop karo
   (`lib/`, `android/`, `test/`, `.github/`, `pubspec.yaml` …)
4. **Important:** `.github` folder hidden hota hai — agar upload nahi ho raha toh
   neeche wala tarika use karo
5. `Commit changes`

**Behtar tarika (git se — `.github` bhi chala jaayega):**
```bash
cd innerforge_money
git init
git add -A
git commit -m "InnerForge Money"
git branch -M main
git remote add origin https://github.com/<TUMHARA-USERNAME>/innerforge-money.git
git push -u origin main
```

### 3. Build chalao
- Repo → **Actions** tab
- Left side: **Build APK** → right side **Run workflow** → **Run workflow**
- (Push karne pe automatic bhi chal jaata hai)

### 4. APK download karo
1. ~5-6 min baad green tick ✅ aayega
2. Us run pe click karo
3. Neeche **Artifacts** section
4. **`innerforge-money-apk`** pe click → `.zip` download
5. Extract karo → 3 APK milenge

| APK | Kab use karein |
|---|---|
| `app-arm64-v8a-release.apk` | **99% modern phones** (2020 ke baad ke sab) |
| `app-armeabi-v7a-release.apk` | Purane/sasta phones |
| `app-x86_64-release.apk` | Emulator |

**Confusion ho toh:** `Build universal APK` workflow chalao — ek hi APK sab phones pe chalega (size zyada, ~25 MB).

### 5. Phone pe install
1. APK phone pe bhejo (WhatsApp/Drive/USB)
2. File pe tap karo
3. "Unknown sources" allow karo (Settings → Install unknown apps)
4. Install → **InnerForge Money** khul jaayega

> Play Store warning aayega ("app scan nahi hui") — normal hai, yeh self-signed APK hai.

---

## Option B — Apne laptop pe (Flutter already installed?)

```bash
cd innerforge_money
flutter pub get
flutter build apk --release --split-per-abi
```

APK yahan milega:
```
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Flutter install nahi hai? [docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install) — 15-20 min ka setup.

---

## Common problems

**"Flutter not found" / setup fail**
→ Workflow mein `subosito/flutter-action` hai, yeh khud Flutter install karta hai. Tumhe kuch nahi karna.

**Actions tab khaali hai**
→ `.github/workflows/` folder upload nahi hua. Git se push karo (option A ka behtar tarika).

**Build fail — `flutter analyze` errors**
→ Analyze step fail hua. Workflow mein `--no-fatal-infos` hai toh sirf real errors rokte hain. Log bhej dena, main fix kar dunga.

**APK install nahi ho raha**
→ Purana APK uninstall karo, ya `adb install -r app-arm64-v8a-release.apk`

**App khulta hai par crash hota hai**
→ Debug APK banao: workflow mein `--release` ko `--debug` kar do, logcat se error bhej do.

---

## Signing (aage Play Store pe daalna ho toh)

Abhi debug key se signed hai — phone pe install ke liye kaafi hai.
Play Store ke liye apni key chahiye:

```bash
keytool -genkey -v -keystore ~/innerforge.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias innerforge
```

Phir `android/app/build.gradle.kts` mein `signingConfigs` add karo —
[guide](https://docs.flutter.dev/deployment/android#sign-the-app).
