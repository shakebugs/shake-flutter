import 'package:flutter/material.dart';
import 'package:shake_example/controllers/crash_reporting_controller.dart';
import 'package:shake_example/ui/base/button.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';
import 'package:shake_example/ui/base/toggle.dart';

class CrashReportingSection extends StatelessWidget {
  final CrashReportingController controller;

  CrashReportingSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Section(
        children: [
          Header('Crash reporting'),
          Toggle('Crash reporting enabled', controller.crashReportingEnabled,
              controller.setCrashReportingEnabled),
          Toggle('Ask for crash description', controller.askForCrashDescription,
              controller.setAskForCrashDescription),
          Toggle('Crash screenshot included', controller.crashScreenshotIncluded,
              controller.setCrashScreenshotIncluded),
          Toggle('Crash video included', controller.crashVideoIncluded,
              controller.setCrashVideoIncluded),
          Button('Widget error (fatal)', controller.throwWidgetError),
          Button('Async error (fatal)', controller.throwAsyncError),
          Button('Isolate error (fatal)', controller.throwIsolateError),
          Button('Handled error (non fatal)', controller.reportHandledError),
          Toggle('ANR detection enabled', controller.anrDetectionEnabled,
              controller.setAnrDetectionEnabled),
          Toggle('ANR detection with debugger',
              controller.anrDetectionWithDebuggerEnabled,
              controller.setAnrDetectionWithDebuggerEnabled),
          Toggle('Short ANR threshold (2 s)', controller.shortAnrThreshold,
              controller.setShortAnrThreshold),
          Button('Block Dart for 3 s', () => controller.blockDart(3)),
          Button('Block Dart for 8 s (ANR)', () => controller.blockDart(8)),
          Button('Block main thread for 8 s (ANR)',
              () => controller.blockMainThread(8)),
          if (controller.throwOnBuild) _CrashingWidget(),
        ],
      ),
    );
  }
}

/// Fails to build, so Flutter reports it through FlutterError.onError.
class _CrashingWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    throw StateError('Widget error from the Flutter example app.');
  }
}