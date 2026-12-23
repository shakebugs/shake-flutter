import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shake_flutter/utils/dart_stack_trace_parser.dart';

typedef Future<void> CrashSender(Map<String, dynamic> crash);

/// Captures Dart errors and hands them to the native crash reporters.
class CrashReporter {
  /// The thread of the report. Dart errors are reported on a thread of their own, named after
  /// the runtime, also since Flutter 3.29, where Dart runs on the app's main thread on Android and iOS.
  static const String _threadName = 'Dart';

  /// "FormatException: ..." or "HttpException: ...", how a Dart exception describes itself.
  static final RegExp _isolateErrorClass = RegExp(r'^(\w*(?:Error|Exception))\b');

  final DartStackTraceParser _stackTraceParser = DartStackTraceParser();

  CrashSender? _send;
  FlutterExceptionHandler? _previousFlutterOnError;
  ErrorCallback? _previousPlatformOnError;

  /// Reports uncaught Dart errors as fatal crashes.
  ///
  /// Error handlers the app set up itself keep being called, the same way the
  /// native SDKs chain to the previously set uncaught exception handler.
  void attach(CrashSender send) {
    if (_send != null) return;

    _send = send;

    _previousFlutterOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      report(details.exception, details.stack, true, null);
      _previousFlutterOnError?.call(details);
    };

    _previousPlatformOnError = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (Object error, StackTrace stackTrace) {
      report(error, stackTrace, true, null);

      // False keeps the engine's default handling, which only logs; true would hide that log.
      return _previousPlatformOnError?.call(error, stackTrace) ?? false;
    };
  }

  /// Reports a single error.
  ///
  /// Reporting never throws: an error thrown while reporting an error would
  /// come back through the handlers that called this.
  void report(Object error, StackTrace? stackTrace, bool fatal, String? clusterId, {String? type}) {
    try {
      _send?.call(buildCrash(error, stackTrace, fatal, clusterId, type: type)).catchError((Object _) {});
    } catch (_) {}
  }

  /// Reports an uncaught error of an isolate.
  ///
  /// Isolates send their errors as a list, the error and its stack trace, both as text. That is all
  /// that is left of them, so the class of the error can only be guessed from the text.
  void reportIsolateError(dynamic message, bool fatal, String? clusterId) {
    try {
      final pair = message is List ? message : [message];
      final error = pair.isNotEmpty ? '${pair[0]}' : '';
      final stack = pair.length > 1 && pair[1] != null ? StackTrace.fromString('${pair[1]}') : null;

      report(error, stack, fatal, clusterId, type: _isolateErrorType(error));
    } catch (_) {}
  }

  String _isolateErrorType(String error) {
    return _isolateErrorClass.firstMatch(error)?.group(1) ?? 'IsolateError';
  }

  Map<String, dynamic> buildCrash(Object error, StackTrace? stackTrace, bool fatal, String? clusterId, {String? type}) {
    final rawStackTrace = stackTrace?.toString();
    final parsed = _stackTraceParser.parse(rawStackTrace);

    return {
      'type': type ?? error.runtimeType.toString(),
      'message': error.toString(),
      'frames': parsed.frames,
      'binaryImages': parsed.binaryImages,
      'threadName': _threadName,
      'rawStackTrace': rawStackTrace,
      'fatal': fatal,
      'clusterId': clusterId,
    };
  }
}
