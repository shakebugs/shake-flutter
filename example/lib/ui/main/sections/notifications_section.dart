import 'package:flutter/material.dart';
import 'package:shake_example/controllers/tools_controller.dart';
import 'package:shake_example/ui/base/button.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';

class NotificationsSection extends StatelessWidget {
  final ToolsController controller;

  NotificationsSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return Section(
      children: [
        Header('Notifications'),
        Button('Show notification settings', controller.showNotificationSettings),
        Button('Post notification event', controller.postNotificationEvent),
        Button('Insert notification event', controller.insertNotificationEvent),
        Button('Set notification events filter',
            controller.setNotificationEventsFilter),
      ],
    );
  }
}
