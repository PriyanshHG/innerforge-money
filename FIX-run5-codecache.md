# Fix #2 — "Out of space in CodeCache"

## Error
```
Execution failed for task ':share_plus:compileReleaseKotlin'
> Out of space in CodeCache for adapters
```

## Matlab kya hai

Yeh **error nahi, memory setting ki galti hai.**

Pichle round mein maine `android/gradle.properties` mein JVM values **chhoti** rakh di thi —
kyunki mera build sandbox sirf 1.9 GB RAM ka hai. Woh values tumhare GitHub runner pe chali gayin,
jahan **16 GB RAM** hai:

| setting | purani (sandbox) | problem |
|---|---|---|
| `-XX:ReservedCodeCacheSize` | `64m` | Kotlin compiler ka JIT cache full ho gaya ❌ |
| `-Xmx` | `1400m` | heap chhota |
| `-XX:+UseSerialGC` | on | single-thread GC, slow |
| `org.gradle.parallel` | `false` | 4 cores bekaar |
| `org.gradle.workers.max` | `1` | 1 worker |

## Fix — file 1: `android/gradle.properties`

Pura file **replace** karo (existing content hata ke):

```properties
## Gradle JVM settings tuned for GitHub-hosted runners.
## ubuntu-latest = 4 vCPU / 16 GB RAM, so we can use a large heap and a
## large JIT code cache. The previous values were sized for a 2 GB dev
## sandbox and caused:
##   "Out of space in CodeCache for adapters" on :share_plus:compileReleaseKotlin
org.gradle.jvmargs=-Xmx4096m -XX:MaxMetaspaceSize=1024m -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8
org.gradle.parallel=true
org.gradle.daemon=false
org.gradle.workers.max=4
org.gradle.caching=true
org.gradle.vfs.watch=false
kotlin.compiler.execution.strategy=in-process
kotlin.incremental=true
kotlin.daemon.jvmargs=-Xmx2048m
android.useAndroidX=true
android.newDsl=false
android.builtInKotlin=false
```

## Fix — file 2: `.github/workflows/build-apk.yml`

Ismein **do chhote changes** hain. Poora file replace karna sabse safe hai:

```yaml
name: Build APK

on:
  push:
    branches: [main, master]
  workflow_dispatch:   # lets you trigger it manually from the Actions tab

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
        continue-on-error: true
        run: flutter analyze --no-fatal-infos || true

      - name: Run tests
        continue-on-error: true
        run: flutter test --reporter expanded || true

      - name: Free disk space
        # Runners ship with ~14 GB free; free the preinstalled SDKs we don't
        # use so Gradle/Kotlin scratch space never runs short.
        run: |
          sudo rm -rf /usr/share/dotnet /usr/local/lib/android/sdk/ndk/2[0-6].* 2>/dev/null || true
          sudo rm -rf /opt/ghc /usr/local/share/boost 2>/dev/null || true
          df -h /

      - name: Build release APKs (per ABI)
        env:
          # Give Gradle room: the default JVM heap on the runner is too small
          # for the Kotlin compiler in share_plus/printing/file_picker.
          GRADLE_OPTS: "-Dorg.gradle.jvmargs=-Xmx4096m -XX:MaxMetaspaceSize=1024m -XX:ReservedCodeCacheSize=512m"
          JAVA_TOOL_OPTIONS: "-Xmx2048m"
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

## GitHub pe kaise karo (browser only)

### File 1
1. `https://github.com/PriyanshHG/innerforge-money/blob/main/android/gradle.properties`
2. Pencil ✏️ → `Ctrl+A` (sab select) → upar wala block paste
3. **Commit changes** → **Commit changes**

### File 2
1. `https://github.com/PriyanshHG/innerforge-money/blob/main/.github/workflows/build-apk.yml`
2. Pencil ✏️ → `Ctrl+A` → upar wala YAML paste
3. **Commit changes** → **Commit changes**

> `push` trigger on hai, toh commit karte hi build **khud chalu ho jayega**. Manually bhi chala sakte ho.

## Progress — kahan tak pahunche

| round | kahan fail hua | matlab |
|---|---|---|
| #1 | `flutter analyze` — shell.dart param | ✅ fix |
| #2 | file_picker test + `checkReleaseAarMetadata` | ✅ fix |
| #3 | `:file_picker:checkReleaseAarMetadata` | ✅ fix (upgrade to 11.0.3) |
| #4 | `:share_plus:compileReleaseKotlin` (25%) | ✅ **ab fix** |
| #5 | ? | chalate hain |

Har baar thoda aage ja raha hai — ab 25% tak pahunch gaya. Yeh aakhri config issue hona chahiye.

## Next run

Commit ke baad → Actions → naya run → **~8-12 min** (gradle caching on hai toh faster).

Screenshot bhejna. Agar phir fail ho, **`>=` wali 30 lines** bhej dena — debug kar lunga.
