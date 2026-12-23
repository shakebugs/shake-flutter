# 18.2.0

- Introduced Dart crash reporting, including errors of isolates you start (`Shake.addIsolateErrorListener`)
- Introduced app hang detection (`setAnrDetectionEnabled`, `setAnrThresholdMs`, `setAnrDetectionWithDebuggerEnabled`)
- Added the `dart run shake_flutter:upload_symbols` command for uploading debug files
- Crashes and app hangs are added to the activity history
- Raised the minimum iOS version to 15.0 for Xcode 27
- Apps that use CocoaPods get the Shake iOS SDK from GitHub, because CocoaPods Trunk is read-only
- Fixed the back button, large title and navigation bar on Shake screens on iOS 26 and later
- Fixed the device memory shown in reports on iOS
- Only HTTP and HTTPS requests are added to the session data

# 18.0.0

- Introduced crash reporting
- Introduced session tracking

# 17.2.3

- Swift Package manager support

# 17.2.2

- Fixed Shake.setHomeActions method async call

# 17.2.1

- Fixed iOS LogLevel build error

# 17.2.0

- Fixed keyboard hiding inputs on Android
- Fixed crash on submit button click on Android
- Fixed crash caused by console logs on iOS

# 17.1.2

- Added null checks to prevent crashes

# 17.1.1

- Fixed network requests status code

# 17.1.0

- Support for null metadata

# 17.0.1

- Updated Android native module

# 17.0.0

- Starting Shake using apiKey instead clientId and clientSecret

# 16.2.1

- Implemented setTags method for setting tags from code

# 16.2.0

- Upgraded to Shake Android and iOS native SDK 16.2+
- Implemented methods for integrating Firebase/APNS push notifications
- Implemented methods for setting custom Shake home screen actions
- Implemented Shake open, dismiss and submit events callbacks
- Added option to show new chat screen from the code

# 16.1.0

- Upgraded to Shake Android and iOS native SDK 16.1+
- Implemented method for changing Shake screens theme
- Implemented method for changing Shake home screen subtitle

# 16.0.0

- Upgraded to Shake Android and iOS native SDK 16.0+
- Implemented models and method for creating Shake custom forms
- Removed old methods for Shake form customization
- Updated example project dependencies and added custom form code example
- Added OSI-approved license and fixed static analysis errors

# 15.3.0

Added chat messages listener
Added duration to network requests

# 15.2.0

Upgraded inspect screen

# 15.1.0

Real-time chat

# 15.0.0

Shake 15 release

# 14.1.2

Null safety support

# 14.1.1

Fix platform metadata for iOS apps

# 14.1.0

Shake 14.1 release

# 10.0.0

Shake 10 release
