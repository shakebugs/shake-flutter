import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shake_example/assets/sample_image.dart';
import 'package:shake_example/utils/files.dart';
import 'package:shake_flutter/enums/log_level.dart';
import 'package:shake_flutter/enums/shake_screen.dart';
import 'package:shake_flutter/models/shake_attachments.dart';
import 'package:shake_flutter/models/shake_base_action.dart';
import 'package:shake_flutter/models/shake_chat_action.dart';
import 'package:shake_flutter/models/shake_email.dart';
import 'package:shake_flutter/models/shake_file.dart';
import 'package:shake_flutter/models/shake_form.dart';
import 'package:shake_flutter/models/shake_home_action.dart';
import 'package:shake_flutter/models/shake_inspect_button.dart';
import 'package:shake_flutter/models/shake_picker.dart';
import 'package:shake_flutter/models/shake_picker_item.dart';
import 'package:shake_flutter/models/shake_report_configuration.dart';
import 'package:shake_flutter/models/shake_submit_action.dart';
import 'package:shake_flutter/models/shake_text_input.dart';
import 'package:shake_flutter/models/shake_theme.dart';
import 'package:shake_flutter/models/shake_title.dart';
import 'package:shake_flutter/shake_flutter.dart';

/// One-shot Shake calls of the Actions section, there is no state to show.
class ActionsController {
  File? _file1;
  File? _file2;

  Future<void> load() async {
    _file1 = await Files.createDummyFile('file1.txt');
    _file2 = await Files.createDummyFile('file2.txt');
  }

  void showHome() {
    Shake.show(ShakeScreen.home);
  }

  void showNew() {
    Shake.show();
  }

  void attachData() {
    Shake.setShakeReportData(_shakeFiles());
  }

  void silentReport() {
    ShakeReportConfiguration configuration = ShakeReportConfiguration();
    configuration.activityHistoryData = true;
    configuration.blackBoxData = true;
    configuration.screenshot = true;
    configuration.video = true;
    configuration.showReportSentMessage = true;

    Shake.silentReport(
      configuration: configuration,
      description: 'Description',
      shakeFiles: _shakeFiles(),
    );
  }

  void addCustomLog() {
    Shake.log(LogLevel.info, 'Custom log.');
  }

  void addMetadata() {
    Shake.setMetadata("Shake", "Metadata to clear.");
    Shake.clearMetadata();
    Shake.setMetadata('Shake', 'This is a Shake metadata.');
  }

  void setCustomForm() async {
    // ShakeForm? oldForm = await Shake.getShakeForm();
    // oldForm?.components.removeWhere((element) => element.type == 'inspect');

    List<ShakePickerItem> pickerItems = [
      ShakePickerItem('Mouse', 'Mouse', icon: sampleImage, tag: 'mouse'),
      ShakePickerItem('Keyboard', 'Keyboard',
          icon: sampleImage, tag: 'keyboard'),
      ShakePickerItem('Display', 'Display', tag: 'display')
    ];

    ShakeForm shakeForm = ShakeForm([
      ShakePicker('Category', 'Category', pickerItems),
      ShakeTitle('Short title', 'Short title',
          initialValue: '', required: true),
      ShakeTextInput('Repro Steps', 'Repro Steps',
          initialValue: '', required: false),
      ShakeEmail('YourEmail', 'YourEmail'),
      ShakeInspectButton(),
      ShakeAttachments(),
    ]);

    await Shake.setShakeForm(shakeForm);
  }

  void setCustomTheme() async {
    ShakeTheme shakeTheme = ShakeTheme();
    shakeTheme.fontFamilyBold = 'lib/assets/fonts/Lexend-Bold.ttf';
    shakeTheme.fontFamilyMedium = 'lib/assets/fonts/Lexend-Regular.ttf';
    shakeTheme.backgroundColor = '#FFFFFF';
    shakeTheme.secondaryBackgroundColor = '#FFFFFF';
    shakeTheme.textColor = '#0e0e0e';
    shakeTheme.secondaryTextColor = '#3f3f3f';
    shakeTheme.accentColor = '#ff0000';
    shakeTheme.accentTextColor = '#ffffff';
    shakeTheme.outlineColor = '#464646';
    shakeTheme.borderRadius = 0.0;
    shakeTheme.elevation = 10.0;
    shakeTheme.shadowOffset = Offset(0.1, 0.1);
    shakeTheme.shadowRadius = 3;
    shakeTheme.shadowOpacity = 0.5;

    await Shake.setShakeTheme(shakeTheme);
  }

  void setHomeActions() async {
    List<ShakeBaseAction> homeAction = [
      new ShakeHomeAction(
        "A custom home action",
        () {
          print("Whoopppyy!");
        },
        subtitle: "This is a test subtitle",
        icon: sampleImage,
      ),
      new ShakeSubmitAction(),
      new ShakeChatAction(),
    ];
    await Shake.setHomeActions(homeAction);
  }

  void setTags() {
    Shake.setTags(["test-tag"]);
  }

  List<ShakeFile> _shakeFiles() {
    return [
      ShakeFile.create(_file1!.path),
      ShakeFile.create(_file2!.path, 'customName'),
    ];
  }
}
