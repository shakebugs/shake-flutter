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
          Button('Widget error (fatal)', controller.throwWidgetError),
          Button('Async error (fatal)', controller.throwAsyncError),
          Button('Isolate error (fatal)', controller.throwIsolateError),
          Button('Handled error (non fatal)', controller.reportHandledError),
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
