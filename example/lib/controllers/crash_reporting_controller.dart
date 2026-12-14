import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shake_flutter/shake_flutter.dart';

/// State of the Crash reporting section, and the errors it can throw.
class CrashReportingController extends ChangeNotifier {
  bool crashReportingEnabled = false;
  bool askForCrashDescription = false;
  bool crashScreenshotIncluded = false;
  bool crashVideoIncluded = false;
  bool anrDetectionEnabled = false;

  /// Reports freezes also while a native debugger is attached, for example in a debug build on a
  /// physical iPhone.
  bool anrDetectionWithDebuggerEnabled = false;

  /// A short ANR threshold, 2 s instead of the default 5 s, to test with shorter freezes.
  bool shortAnrThreshold = false;

  /// Implemented by the example app itself (MainActivity, AppDelegate), it blocks the main thread
  /// from native code.
  static const _anrChannel = MethodChannel('shake_example/anr');

  /// While set, the section shows a widget that fails to build.
  bool throwOnBuild = false;

  Future<void> load() async {
    crashReportingEnabled = await Shake.isCrashReportingEnabled() ?? false;
    askForCrashDescription = await Shake.isAskForCrashDescription() ?? false;
    crashScreenshotIncluded = await Shake.isCrashScreenshotIncluded() ?? false;
    crashVideoIncluded = await Shake.isCrashVideoIncluded() ?? false;
    anrDetectionEnabled = await Shake.isAnrDetectionEnabled() ?? false;
    anrDetectionWithDebuggerEnabled = await Shake.isAnrDetectionWithDebuggerEnabled() ?? false;
    shortAnrThreshold = (await Shake.getAnrThresholdMs() ?? 5000) < 5000;

    notifyListeners();
  }

  void setCrashReportingEnabled(bool enabled) {
    crashReportingEnabled = enabled;
    notifyListeners();
    Shake.setCrashReportingEnabled(enabled);
  }

  void setAskForCrashDescription(bool enabled) {
    askForCrashDescription = enabled;
    notifyListeners();
    Shake.setAskForCrashDescription(enabled);
  }

  void setCrashScreenshotIncluded(bool enabled) {
    crashScreenshotIncluded = enabled;
    notifyListeners();
    Shake.setCrashScreenshotIncluded(enabled);
  }

  void setCrashVideoIncluded(bool enabled) {
    crashVideoIncluded = enabled;
    notifyListeners();
    Shake.setCrashVideoIncluded(enabled);
  }

  void setAnrDetectionEnabled(bool enabled) {
    anrDetectionEnabled = enabled;
    notifyListeners();
    Shake.setAnrDetectionEnabled(enabled);
  }

  void setAnrDetectionWithDebuggerEnabled(bool enabled) {
    anrDetectionWithDebuggerEnabled = enabled;
    notifyListeners();
    Shake.setAnrDetectionWithDebuggerEnabled(enabled);
  }

  void setShortAnrThreshold(bool enabled) {
    shortAnrThreshold = enabled;
    notifyListeners();
    Shake.setAnrThresholdMs(enabled ? 2000 : 5000);
  }

  /// Keeps the Dart code busy. Since Flutter 3.29 Dart runs on the app's main thread on Android
  /// and iOS, so this freezes the app and is reported as an ANR (app hang on iOS) once it is longer
  /// than the threshold. With older Flutter versions Dart has a thread of its own and it is not.
  void blockDart(int seconds) {
    final stopwatch = Stopwatch()..start();
    while (stopwatch.elapsed < Duration(seconds: seconds)) {}
  }

  /// Blocks the main thread from native code, the way a plugin doing slow work on the platform
  /// thread would. Reported with every Flutter version.
  void blockMainThread(int seconds) {
    _anrChannel.invokeMethod('blockMainThread', {'seconds': seconds});
  }

  /// Reported automatically as a fatal crash, the widget tree could not build.
  void throwWidgetError() {
    throwOnBuild = true;
    notifyListeners();
  }

  /// Reported automatically as a fatal crash, nothing awaits this error.
  void throwAsyncError() {
    Future(() {
      throw StateError('Async error from the Flutter example app.');
    });
  }

  /// Errors of an isolate started by the app are not caught automatically, Shake has to listen to it.
  /// The isolate starts paused so it can not fail before the listener is added.
  void throwIsolateError() async {
    final isolate = await Isolate.spawn(_crashingIsolate, null, paused: true);

    Shake.addIsolateErrorListener(isolate);
    isolate.resume(isolate.pauseCapability!);
  }

  /// Reported manually as a non fatal issue.
  void reportHandledError() {
    try {
      throw Exception('Caught error from the Flutter example app.');
    } catch (error, stackTrace) {
      Shake.handleError(error, stackTrace, clusterId: 'flutter_example');
    }
  }
}

/// Entry point of the isolate, fails right away.
void _crashingIsolate(Object? message) {
  throw StateError('Isolate error from the Flutter example app.');
}
