import 'package:flutter/material.dart';
import 'package:shake_example/controllers/settings_controller.dart';
import 'package:shake_example/ui/base/button.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';

class ShakingThresholdSection extends StatelessWidget {
  final SettingsController controller;

  ShakingThresholdSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return Section(
      children: [
        Header('Shaking threshold'),
        Button('100 ', () => controller.setShakingThreshold(100)),
        Button('600', () => controller.setShakingThreshold(600)),
        Button('900', () => controller.setShakingThreshold(900)),
      ],
    );
  }
}
