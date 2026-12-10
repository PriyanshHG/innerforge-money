# Workflow ki file GitHub pe kaise banayein (browser se, 2 min)

`.github` folder hidden hone ki wajah se upload nahi hua, isliye workflow
missing hai. GitHub ki website se hi seedha bana lete hain — koi git command
nahi chahiye.

---

## Step 1 — Naya file banao

1. Apna repo kholo: `github.com/<tumhara-username>/innerforge-money`
2. **"Add file"** button (green, right side) → **"Create new file"**
3. Naam wale box mein **exactly** yeh type karo (slash ke saath):

```
.github/workflows/build-apk.yml
```

> Jaise hi tum `/` type karoge, GitHub khud folder bana dega. Neeche
> "Create .github/workflows/build-apk.yml" dikhne lagega — matlab sahi ja rahe ho.

---

## Step 2 — Neeche wala content paste karo

Upar wale naam box ke neeche bada text area hai. **Poora neeche wala code**
copy karke wahan paste karo:

```yaml
name: Build APK

on:
  push:
    branches: [main, master]
  workflow_dispatch:

jobs:
  build:
    name: Build release APKs
    runs-on: ubuntu-latest
    timeout-minutes: 30

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '21'

      - name: Set up Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true

      - name: Flutter version
        run: flutter --version

      - name: Install dependencies
        run: flutter pub get

      - name: Analyze
        run: flutter analyze --no-fatal-infos

      - name: Run tests
        continue-on-error: true
        run: flutter test --reporter expanded

      - name: Build release APKs (per ABI)
        run: flutter build apk --release --split-per-abi

      - name: Show output
        run: ls -lh build/app/outputs/flutter-apk/

      - name: Upload APKs
        uses: actions/upload-artifact@v4
        with:
          name: innerforge-money-apk
          path: build/app/outputs/flutter-apk/*.apk
          retention-days: 90
          if-no-files-found: error
```

---

## Step 3 — Commit

1. Neeche scroll karo
2. Commit message: `Add build workflow`
3. **"Commit changes"** green button

---

## Step 4 — Build chalao

1. Repo mein **Actions** tab kholo
2. Ab left sidebar mein **"Build APK"** dikhega ✅
3. Us pe click → right side **"Run workflow"** → **"Run workflow"**
4. Page refresh karo
5. Yellow dot wala run dikhega — chal raha hai (5-6 min)

---

## Step 5 — APK download

1. Green ✅ aane ka wait karo
2. Run pe click karo
3. Neeche scroll → **Artifacts**
4. **innerforge-money-apk** → download
5. Extract → `app-arm64-v8a-release.apk` phone pe install karo

---

## Agar YAML mein error aaye

GitHub file ko red mark kar dega. Sabse common galti: **indentation**
(spaces ki ginti). Har level pe exactly 2 space. Copy-paste karo toh yeh
problem nahi aayegi — haath se type mat karna.

---

## Alternative: sab kuch git se ek saath

Agar terminal comfortable hai:

```bash
cd innerforge_money
git init
git add -A
git commit -m "InnerForge Money"
git branch -M main
git remote add origin https://github.com/<username>/innerforge-money.git
git push -u origin main
```

Yeh `.github` folder bhi saath le jaayega — phir Step 4 se shuru karo.
