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

To get readable Dart stack traces from release builds, upload the debug files of the build to Shake
after building. Build with `--obfuscate --split-debug-info=build/symbols` and run `upload_symbols`.
The version is read from `version:` in `pubspec.yaml` (`17.0.0+1`).

Use the api key of the Flutter app for that platform. Android and iOS have different keys.
Skip the upload if crash reporting is disabled in the app.

### Staging

Android:
```
SHAKE_API_KEY=<flutter-android-staging-key> dart run shake_flutter:upload_symbols --os android --app-id com.shakebugs.flutter.example.rc
```

iOS:
```
SHAKE_API_KEY=<flutter-ios-staging-key> dart run shake_flutter:upload_symbols --os ios --app-id com.shakebugs.flutter.sample.rc
```

### Production

Android:
```
SHAKE_API_KEY=<flutter-android-production-key> dart run shake_flutter:upload_symbols --os android --app-id com.shakebugs.flutter.example
```

iOS:
```
SHAKE_API_KEY=<flutter-ios-production-key> dart run shake_flutter:upload_symbols --os ios --app-id com.shakebugs.flutter.sample
```

By default the command finds the Dart symbols in `build/symbols`, the only mapping file in
`build/app/outputs/mapping` and the only archive in `build/ios/archive`. If it finds more than one,
pass `--mapping <file>` or `--dsym <folder with .dSYM bundles>`. For `flutter build ios` the dSYMs are in
`build/ios/Release-<flavor>-iphoneos`. Run `dart run shake_flutter:upload_symbols --help` for all options.


## Push notifications

Example project contains Google Play services json and plist generated from Firebase in order
to test Push notifications.

## Shake SDK

Example app is connected to the local Shake SDK package through **pubspec.yaml** file.