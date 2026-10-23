import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:shake_flutter/shake_flutter.dart';

/// State of the Crash reporting section, and the errors it can throw.
class CrashReportingController extends ChangeNotifier {
  bool crashReportingEnabled = false;
  bool askForCrashDescription = false;

  /// While set, the section shows a widget that fails to build.
  bool throwOnBuild = false;

  Future<void> load() async {
    crashReportingEnabled = await Shake.isCrashReportingEnabled() ?? false;
    askForCrashDescription = await Shake.isAskForCrashDescription() ?? false;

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
