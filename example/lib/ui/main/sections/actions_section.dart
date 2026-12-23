import 'package:flutter/material.dart';
import 'package:shake_example/controllers/actions_controller.dart';
import 'package:shake_example/ui/base/button.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';

class ActionsSection extends StatelessWidget {
  final ActionsController controller;

  ActionsSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return Section(
      children: [
        Header('Actions'),
        Button('Show Home', controller.showHome),
        Button('Show New', controller.showNew),
        Button('Attach data', controller.attachData),
        Button('Silent report', controller.silentReport),
        Button('Custom log', controller.addCustomLog),
        Button('Add metadata', controller.addMetadata),
        Button('Set custom form', controller.setCustomForm),
        Button('Set custom theme', controller.setCustomTheme),
        Button('Set custom actions', controller.setHomeActions),
        Button('Set tags', controller.setTags),
      ],
    );
  }
}
