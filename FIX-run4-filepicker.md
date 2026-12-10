# Run #4 fix — file_picker compileSdk error

## Error from run #3

```
Execution failed for task ':file_picker:checkReleaseAarMetadata'
> Dependency ':flutter_plugin_android_lifecycle' requires libraries and applications
  that depend on it to compile against version 36 or later of the Android APIs.
  :file_picker is currently compiled against android-34.
```

## Root cause

`file_picker` 8.x ke apne `android/build.gradle` mein **hard-coded** `compileSdk 34` tha.
App ka `compileSdk 36` isko override nahi kar sakta — plugin ka AAR alag build hota hai.

## Fix (2 changes)

### 1. `pubspec.yaml`
```yaml
file_picker: ^8.1.7   ->   file_picker: ^11.0.3
```
`file_picker` 11.0.3 se apna compileSdk app se inherit karta hai:
```gradle
compileSdk flutter.compileSdkVersion   // app ka 36 use hoga -> metadata check pass
```

### 2. `lib/screens/settings_screen.dart` (line ~272)
11.x mein `FilePicker.platform` getter hata diya, ab static method hai:
```dart
// pehle
final result = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
// ab
final result = await FilePicker.pickFiles(type: FileType.any, withData: true);
```
Baaki API same hai — `result.files`, `file.bytes`, `file.path` sab unchanged, koi aur edit nahi chahiye.

## Compatibility check (sab pass)

| package | version | needs Flutter | needed SDK |
|---|---|---|---|
| file_picker | 11.0.3 | >=3.22 | Dart >=3.4 |
| share_plus | 10.1.4 | >=3.22 | Dart >=3.4 |
| printing | 5.13.2 | >=3.22 | Dart >=3.3 |

Runner pe Flutter **3.50.2** hai — sab comfortably fit.

## Kya upload karna hai

Sirf 2 files badle hain:
1. `pubspec.yaml`
2. `lib/screens/settings_screen.dart`

(Plus `pubspec.lock` **delete** rakhna hai — repo mein commit mat karo.)

## Phir

Actions → *Build InnerForge APK* → **Run workflow** → ~8-10 min.
Artifacts → `innerforge-money-apk` → `app-arm64-v8a-release.apk` install karo.
