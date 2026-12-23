import 'package:flutter/material.dart';
import 'package:shake_example/controllers/tools_controller.dart';
import 'package:shake_example/ui/base/button.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';

class UserSection extends StatelessWidget {
  final ToolsController controller;

  UserSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return Section(
      children: [
        Header('User'),
        Button('Register user', controller.registerUser),
        Button('Update user id', controller.updateUserId),
        Button('Update user metadata', controller.updateUserMetadata),
        Button('Unregister user', controller.unregisterUser),
      ],
    );
  }
}
