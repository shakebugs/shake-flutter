import 'package:flutter/material.dart';
import 'package:shake_example/controllers/settings_controller.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';
import 'package:shake_example/ui/base/toggle.dart';

class InvokingSection extends StatelessWidget {
  final SettingsController controller;

  InvokingSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Section(
        children: [
          Header('Invoking'),
          Toggle('Shaking', controller.shakeInvokingEnabled,
              controller.setShakeInvoking),
          Toggle('Button', controller.buttonInvokingEnabled,
              controller.setButtonInvoking),
          Toggle('Screenshot', controller.screenshotInvokingEnabled,
              controller.setScreenshotInvoking),
        ],
      ),
    );
  }
}
