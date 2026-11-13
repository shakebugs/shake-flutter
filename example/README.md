# Shake SDK Example

Demonstrates how to use the Shake plugin.

## Running the project

Example app can be run in two environments: **staging** and **production**

Environment variables are used to configure native Shake dependency. On CI those dependencies are replaced directly.
Version of native Shake is hardcoded.

Run project through Run configurations from example directory or use the following commands to run example app:

### Staging:

First set up environment variables:
```
export ANDROID_DEPENDENCY=com.shakebugs:shake-staging                                                                                                                                                                                    
export IOS_SHAKE_COCOAPOD_PACKAGE=Shake-Staging                                                                                                                                                                                          
export IOS_SHAKE_SPM_PACKAGE=shake-ios-staging                                                                                                                                                                                           
export IOS_SHAKE_SPM_URL=git@github.com:shakebugs/shake-ios-staging.git
```

Then run:
```
flutter run -t lib/main.dart --flavor staging
```

If you want to build app in release mode, then run:

```
flutter build apk -t lib/main.dart --flavor staging --release --obfuscate --split-debug-info=build/symbols
flutter build ios -t lib/main.dart --flavor staging --release --obfuscate --split-debug-info=build/symbols
```

### Production

First set up environment variables:
```
export ANDROID_DEPENDENCY=com.shakebugs:shake
export IOS_SHAKE_COCOAPOD_PACKAGE=Shake
export IOS_SHAKE_SPM_URL=https://github.com/shakebugs/shake-ios.git
export IOS_SHAKE_SPM_PACKAGE=shake-ios
```

Then run: 
```
flutter run -t lib/main.dart --flavor production
```

If you want to build app in release mode, then run:

```
flutter build apk -t lib/main.dart --flavor production --release --obfuscate --split-debug-info=build/symbols
flutter build ios -t lib/main.dart --flavor production --release --obfuscate --split-debug-info=build/symbols
```


Note: The project is currently configured to use Cocoapods for iOS dependencies. In the future this will be removed from Flutter so will need to be removed from example also.
It is still available in the project for testing purposes.

## Crash reporting

To get readable Dart stack traces from release builds, upload the debug files of the build to Shake.
Build with `--obfuscate --split-debug-info=build/symbols`. Use the api key of the Flutter app for that platform.
Android and iOS have different keys. Without a key nothing is uploaded.

### Upload during the build (recommended)

The build uploads the files itself, with the application id and the version of that build. The Android app of this example applies
`android/upload-debug-files.gradle` of the plugin at the end of `android/app/build.gradle`, so every variant
(`stagingRelease`, ...) uploads the files its build creates after `assemble<Variant>` / `package<Variant>` / `bundle<Variant>` when `SHAKE_API_KEY_ANDROID` is set.
A debug variant has no Dart symbols, so it uploads only an R8 mapping, if R8 runs for it. For iOS add a last Run Script
build phase to the Runner target that runs `/bin/sh "$SRCROOT/.symlinks/plugins/shake_flutter/ios/upload-debug-files.sh"`, with the Input File
`$(DWARF_DSYM_FOLDER_PATH)/$(DWARF_DSYM_FILE_NAME)/Contents/Resources/DWARF/$(EXECUTABLE_NAME)`. It uploads after every build that creates
the files (an archive with `flutter build ipa`, or a run from Xcode) when `SHAKE_API_KEY_IOS` is set. A Debug configuration uploads only the dSYM, and only if
the build writes one. A failed upload only prints a message, `SHAKE_FAIL_BUILD_ON_ERROR=1` fails
the build. `SHAKE_SYMBOLS_DIR` is the `--split-debug-info` folder (default `build/symbols`) and `SHAKE_ENDPOINT_URL` points the upload
to another backend. The scripts explain their options at the top.

### Upload with the command

The command is for uploading files by hand, for example to repeat a failed upload. It uploads the files you give it and
looks for nothing: pass the app id, the version of that build and the files. Run it from this directory.

Staging, Android (`--version-name` and `--version-code` are the version of the build, leave out `--mapping` if R8 is off):
```
SHAKE_API_KEY=<flutter-android-staging-key> dart run shake_flutter:upload_symbols --os android --app-id com.shakebugs.flutter.example.rc \
  --version-name 18.0.0 --version-code 1 \
  --symbols-dir build/symbols \
  --mapping build/app/outputs/mapping/stagingRelease/mapping.txt
```

Staging, iOS (`--dsym` is one `.dSYM` or a folder of them, for example the dSYM of the app in the archive):
```
SHAKE_API_KEY=<flutter-ios-staging-key> dart run shake_flutter:upload_symbols --os ios --app-id com.shakebugs.flutter.sample.rc \
  --version-name 18.0.0 --version-code 1 \
  --symbols-dir build/symbols \
  --dsym build/ios/archive/<archive>.xcarchive/dSYMs/<app>.app.dSYM
```

Production: the same with the app ids `com.shakebugs.flutter.example` (Android) and `com.shakebugs.flutter.sample` (iOS), the production api keys
and the production build paths. Run `dart run shake_flutter:upload_symbols --help` for all options.

## Push notifications

Example project contains Google Play services json and plist generated from Firebase in order
to test Push notifications.

## Shake SDK

Example app is connected to the local Shake SDK package through **pubspec.yaml** file.