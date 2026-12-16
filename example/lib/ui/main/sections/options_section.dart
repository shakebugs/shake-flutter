import 'package:flutter/material.dart';
import 'package:shake_example/controllers/settings_controller.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';
import 'package:shake_example/ui/base/toggle.dart';

class OptionsSection extends StatelessWidget {
  final SettingsController controller;

  OptionsSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Section(
        children: [
          Header('Options'),
          Toggle('User feedback', controller.userFeedbackEnabled,
              controller.setUserFeedback),
          Toggle('Blackbox', controller.blackboxEnabled,
              controller.setBlackbox),
          Toggle('Activity history', controller.activityHistoryEnabled,
              controller.setActivityHistory),
          Toggle('Console logs', controller.consoleLogsEnabled,
              controller.setConsoleLogs),
          Toggle('Screen recording', controller.screenRecordingEnabled,
              controller.setScreenRecording),
          Toggle('Sensitive data redaction', controller.sensitiveDataEnabled,
              controller.setSensitiveData),
          Toggle('Feedback screenshot included', controller.screenshotIncluded,
              controller.setScreenshotIncluded),
          Toggle('Feedback video included', controller.feedbackVideoIncluded,
              controller.setFeedbackVideoIncluded),
        ],
      ),
    );
  }
}
