import 'package:flutter/material.dart';
import 'package:shake_example/constants/colors.dart';
import 'package:shake_example/controllers/actions_controller.dart';
import 'package:shake_example/controllers/crash_reporting_controller.dart';
import 'package:shake_example/controllers/settings_controller.dart';
import 'package:shake_example/controllers/tools_controller.dart';
import 'package:shake_example/ui/base/logo.dart';
import 'package:shake_example/ui/base/section.dart';
import 'package:shake_example/ui/base/version.dart';
import 'package:shake_example/ui/main/sections/actions_section.dart';
import 'package:shake_example/ui/main/sections/crash_reporting_section.dart';
import 'package:shake_example/ui/main/sections/invoking_section.dart';
import 'package:shake_example/ui/main/sections/links_section.dart';
import 'package:shake_example/ui/main/sections/notifications_section.dart';
import 'package:shake_example/ui/main/sections/options_section.dart';
import 'package:shake_example/ui/main/sections/shaking_threshold_section.dart';
import 'package:shake_example/ui/main/sections/tools_section.dart';
import 'package:shake_example/ui/main/sections/user_section.dart';

class Home extends StatefulWidget {
  @override
  _HomeState createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final ActionsController actions = ActionsController();
  final CrashReportingController crashReporting = CrashReportingController();
  final SettingsController settings = SettingsController();
  final ToolsController tools = ToolsController();

  @override
  void initState() {
    super.initState();

    actions.load();
    crashReporting.load();
    settings.load();
  }

  @override
  void dispose() {
    crashReporting.dispose();
    settings.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        fontFamily: 'HKGrotesk',
        primarySwatch: ThemeColors.white,
      ),
      home: Scaffold(
          appBar: AppBar(
            title: Logo(),
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ActionsSection(actions),
                  CrashReportingSection(crashReporting),
                  InvokingSection(settings),
                  OptionsSection(settings),
                  ShakingThresholdSection(settings),
                  UserSection(tools),
                  NotificationsSection(tools),
                  ToolsSection(tools),
                  LinksSection(),
                  Section(children: [Version()]),
                ],
              ),
            ),
          )),
    );
  }
}
