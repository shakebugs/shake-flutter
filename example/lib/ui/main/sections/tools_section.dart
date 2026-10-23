import 'package:flutter/material.dart';
import 'package:shake_example/controllers/tools_controller.dart';
import 'package:shake_example/ui/base/button.dart';
import 'package:shake_example/ui/base/header.dart';
import 'package:shake_example/ui/base/section.dart';

class ToolsSection extends StatelessWidget {
  final ToolsController controller;

  ToolsSection(this.controller);

  @override
  Widget build(BuildContext context) {
    return Section(
      children: [
        Header('Tools'),
        Button('Send GET request', controller.sendGetRequest),
        Button('Send POST request', controller.sendPostRequest),
        Button('Send GET file request', controller.sendGetFileRequest),
        Button('Send POST file request', controller.sendMultipartFileRequest),
        Button('Send 404 request', controller.send404Request),
        Button('Send timeout request', controller.sendTimeoutRequest),
        Button('Insert network request', controller.insertNetworkRequest),
        Button('Set network requests filter', controller.setNetworkRequestsFilter),
      ],
    );
  }
}
