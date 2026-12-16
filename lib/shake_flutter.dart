import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:shake_flutter/enums/log_level.dart';
import 'package:shake_flutter/enums/shake_screen.dart';
import 'package:shake_flutter/helpers/configuration.dart';
import 'package:shake_flutter/helpers/crash_reporter.dart';
import 'package:shake_flutter/helpers/network_tracker.dart';
import 'package:shake_flutter/helpers/notifications_tracker.dart';
import 'package:shake_flutter/models/chat_notification.dart';
import 'package:shake_flutter/models/network_request.dart';
import 'package:shake_flutter/models/notification_event.dart';
import 'package:shake_flutter/models/shake_base_action.dart';
import 'package:shake_flutter/models/shake_file.dart';
import 'package:shake_flutter/models/shake_form.dart';
import 'package:shake_flutter/models/shake_report_configuration.dart';
import 'package:shake_flutter/models/shake_theme.dart';
import 'package:shake_flutter/utils/mapper.dart';

/// Interface for using Shake SDK.
class Shake {
  static const MethodChannel _channel = const MethodChannel('shake');
  static Configuration _configuration = Configuration();
  static NotificationsTracker _notificationsTracker = NotificationsTracker();
  static NetworkTracker _networkTracker = NetworkTracker();
  static Mapper _mapper = Mapper();
  static CrashReporter _crashReporter = CrashReporter();

  /// Initializes Shake.
  ///
  /// It should be called on application start.
  /// Shake won't work if method is not called.
  static Future<void> start(String apiKey) async {
    _channel.setMethodCallHandler(_channelMethodHandler);
    _crashReporter.attach(_handleExternalCrash);
    await _channel.invokeMethod('start', {
      'apiKey': apiKey,
    });
  }

  /// Gets shake form for the new ticket screen.
  static Future<ShakeForm?> getShakeForm() async {
    Map? shakeFormMap = await _channel.invokeMethod('getShakeForm');
    if (shakeFormMap == null) return null;
    return ShakeForm.fromMap(shakeFormMap);
  }

  /// Sets shake form for the new ticket screen.
  static Future<void> setShakeForm(ShakeForm? shakeForm) async {
    var shakeFormMap = shakeForm?.toMap();
    await _channel.invokeMethod('setShakeForm', {
      'shakeForm': shakeFormMap,
    });
  }

  /// Sets shake theme for the Shake UI.
  static Future<void> setShakeTheme(ShakeTheme shakeTheme) async {
    var shakeThemeMap = shakeTheme.toMap();
    await _channel.invokeMethod('setShakeTheme', {
      'shakeTheme': shakeThemeMap,
    });
  }

  /// Sets shake home screen subtitle.
  static Future<void> setHomeSubtitle(String subtitle) async {
    await _channel.invokeMethod('setHomeSubtitle', {
      'subtitle': subtitle,
    });
  }

  /// Sets shake home screen subtitle.
  static Future<void> setHomeActions(List<ShakeBaseAction> homeActions) async {
    _configuration.homeActions = homeActions;
    await _channel.invokeMethod('setHomeActions', {
      'homeActions': homeActions.map((action) => action.toMap()).toList(),
    });
  }

  /// Shows Shake screen.
  ///
  /// [ShakeScreen.home], [ShakeScreen.newTicket] or [ShakeScreen.chat].
  /// The default one is [ShakeScreen.newTicket]
  static Future<void> show([ShakeScreen shakeScreen = ShakeScreen.newTicket]) async {
    await _channel.invokeMethod('show', {
      'shakeScreen': shakeScreen.name,
    });
  }

  /// Sets if user feedback is enabled.
  static Future<void> setUserFeedbackEnabled(bool enabled) async {
    await _channel.invokeMethod('setUserFeedbackEnabled', {
      'enabled': enabled,
    });
  }

  /// Checks if user feedback is enabled.
  static Future<bool?> isUserFeedbackEnabled() async {
    return await _channel.invokeMethod('isUserFeedbackEnabled');
  }

  /// Sets if black-box is enabled.
  static Future<void> setEnableBlackBox(bool enabled) async {
    await _channel.invokeMethod('setEnableBlackBox', {
      'enabled': enabled,
    });
  }

  /// Checks if black-box is enabled.
  static Future<bool?> isEnableBlackBox() async {
    return await _channel.invokeMethod('isEnableBlackBox');
  }

  /// Sets if activity history events are tracked.
  static Future<void> setEnableActivityHistory(bool enabled) async {
    await _channel.invokeMethod('setEnableActivityHistory', {
      'enabled': enabled,
    });
  }

  /// Sets if crash reporting is enabled.
  ///
  /// Covers both crashes of the app and uncaught Dart errors.
  static Future<void> setCrashReportingEnabled(bool enabled) async {
    await _channel.invokeMethod('setCrashReportingEnabled', {
      'enabled': enabled,
    });
  }

  /// Checks if crash reporting is enabled.
  static Future<bool?> isCrashReportingEnabled() async {
    return await _channel.invokeMethod('isCrashReportingEnabled');
  }

  /// Sets if users are asked to describe what they were doing when the app crashed.
  static Future<void> setAskForCrashDescription(bool enabled) async {
    await _channel.invokeMethod('setAskForCrashDescription', {
      'enabled': enabled,
    });
  }

  /// Checks if users are asked to describe what they were doing when the app crashed.
  static Future<bool?> isAskForCrashDescription() async {
    return await _channel.invokeMethod('isAskForCrashDescription');
  }

  /// Sets if screenshot is included in fatal and non-fatal crash reports, Dart errors included.
  ///
  /// ANR reports never include a screenshot. Has no effect on feedback, see
  /// [setFeedbackScreenshotIncluded]. It is enabled by default.
  static Future<void> setCrashScreenshotIncluded(bool enabled) async {
    await _channel.invokeMethod('setCrashScreenshotIncluded', {
      'enabled': enabled,
    });
  }

  /// Checks if screenshot is included in crash reports.
  static Future<bool?> isCrashScreenshotIncluded() async {
    return await _channel.invokeMethod('isCrashScreenshotIncluded');
  }

  /// Sets if the screen is recorded and the last 15 seconds included in fatal and non-fatal
  /// crash reports, Dart errors included.
  ///
  /// The screen is recorded while this or [setFeedbackVideoIncluded] is enabled, and the
  /// system asks the user for permission first. Has no effect on feedback.
  /// ANR reports never include a video. It is disabled by default.
  static Future<void> setCrashVideoIncluded(bool enabled) async {
    await _channel.invokeMethod('setCrashVideoIncluded', {
      'enabled': enabled,
    });
  }

  /// Checks if the screen recording is included in crash reports.
  static Future<bool?> isCrashVideoIncluded() async {
    return await _channel.invokeMethod('isCrashVideoIncluded');
  }

  /// Sets if app freezes are reported: ANRs on Android and app hangs on iOS.
  ///
  /// A freeze is the app's main thread not responding for longer than the threshold, see
  /// [setAnrThresholdMs]. It is enabled by default and independent from crash reporting.
  static Future<void> setAnrDetectionEnabled(bool enabled) async {
    await _channel.invokeMethod('setAnrDetectionEnabled', {
      'enabled': enabled,
    });
  }

  /// Checks if app freezes are reported.
  static Future<bool?> isAnrDetectionEnabled() async {
    return await _channel.invokeMethod('isAnrDetectionEnabled');
  }

  /// Sets how long the app's main thread must not respond, in milliseconds, to be reported as a
  /// freeze. The default is 5000, the smallest value is 1000.
  static Future<void> setAnrThresholdMs(int thresholdMs) async {
    await _channel.invokeMethod('setAnrThresholdMs', {
      'thresholdMs': thresholdMs,
    });
  }

  /// Returns how long the app's main thread must not respond, in milliseconds, to be reported
  /// as a freeze.
  static Future<int?> getAnrThresholdMs() async {
    return await _channel.invokeMethod('getAnrThresholdMs');
  }

  /// Sets if app freezes are reported also while a native debugger is attached.
  ///
  /// Disabled by default, because a breakpoint pauses the main thread and looks exactly like a
  /// freeze. Enable it to test freeze reports while debugging, for example a debug build on a
  /// physical iPhone, which always runs with a debugger attached. Expect a report for every
  /// pause longer than the threshold. Crash detection stays off on iOS while a debugger is
  /// attached.
  static Future<void> setAnrDetectionWithDebuggerEnabled(bool enabled) async {
    await _channel.invokeMethod('setAnrDetectionWithDebuggerEnabled', {
      'enabled': enabled,
    });
  }

  /// Checks if app freezes are reported also while a native debugger is attached.
  static Future<bool?> isAnrDetectionWithDebuggerEnabled() async {
    return await _channel.invokeMethod('isAnrDetectionWithDebuggerEnabled');
  }

  /// Reports a caught error to the crash reporter as a non fatal issue.
  ///
  /// Uncaught Dart errors are reported automatically as fatal ones.
  /// Cluster id affects dashboard grouping.
  static Future<void> handleError(
    Object error,
    StackTrace? stackTrace, {
    String? clusterId,
  }) async {
    await _handleExternalCrash(
      _crashReporter.buildCrash(error, stackTrace, false, clusterId),
    );
  }

  /// Reports uncaught errors of an isolate you started.
  ///
  /// Errors of the main isolate are reported automatically, errors of any other isolate are not.
  /// Isolates only send their errors as text, so the type of the error in the report is taken
  /// from it and falls back to IsolateError.
  ///
  /// Dart does not kill the app when an isolate fails, so by default the error is reported the
  /// way an uncaught error of the main isolate is. Pass `fatal: false` to report it as a non
  /// fatal issue, which never asks the user for a description.
  ///
  /// An isolate can end before a listener is added to it. Start it paused to be sure to catch
  /// its first error, and resume it once the listener is added:
  ///
  /// ```dart
  /// final isolate = await Isolate.spawn(worker, data, paused: true);
  /// Shake.addIsolateErrorListener(isolate);
  /// isolate.resume(isolate.pauseCapability!);
  /// ```
  ///
  /// Returns the port receiving the errors, which is what [removeIsolateErrorListener] needs.
  static RawReceivePort addIsolateErrorListener(
    Isolate isolate, {
    bool fatal = true,
    String? clusterId,
  }) {
    final port = RawReceivePort((dynamic message) {
      _crashReporter.reportIsolateError(message, fatal, clusterId);
    });

    isolate.addErrorListener(port.sendPort);

    return port;
  }

  /// Stops reporting errors of an isolate, [port] is what [addIsolateErrorListener] returned.
  static void removeIsolateErrorListener(Isolate isolate, RawReceivePort port) {
    isolate.removeErrorListener(port.sendPort);
    port.close();
  }

  /// Checks if activity history events are tracked.
  static Future<bool?> isEnableActivityHistory() async {
    return await _channel.invokeMethod('isEnableActivityHistory');
  }

  /// Sets if floating report button is visible.
  static Future<void> setShowFloatingReportButton(bool enabled) async {
    await _channel.invokeMethod('setShowFloatingReportButton', {
      'enabled': enabled,
    });
  }

  /// Checks if floating report button is visible.
  static Future<bool?> isShowFloatingReportButton() async {
    return await _channel.invokeMethod('isShowFloatingReportButton');
  }

  /// Sets if shake gesture invoking is enabled.
  static Future<void> setInvokeShakeOnShakeDeviceEvent(bool enabled) async {
    await _channel.invokeMethod('setInvokeShakeOnShakeDeviceEvent', {
      'enabled': enabled,
    });
  }

  /// Checks if shake gesture invoking is enabled.
  static Future<bool?> isInvokeShakeOnShakeDeviceEvent() async {
    return await _channel.invokeMethod('isInvokeShakeOnShakeDeviceEvent');
  }

  /// Get screen top open when Shake is manually invoked.
  ///
  /// Returns [ShakeScreen.home] or [ShakeScreen.newTicket].
  static Future<ShakeScreen> getDefaultScreen() async {
    var defaultScreenStr = await _channel.invokeMethod('getDefaultScreen');
    return _mapper.mapToShakeScreen(defaultScreenStr);
  }

  /// Sets screen to open when Shake is manually invoked.
  ///
  /// [ShakeScreen.home] or [ShakeScreen.newTicket].
  static Future<void> setDefaultScreen(ShakeScreen shakeScreen) async {
    await _channel.invokeMethod('setDefaultScreen', {
      'shakeScreen': shakeScreen.name,
    });
  }

  ///Checks what value shaking threshold is set on
  static Future<int?> getShakingThreshold() async {
    return await _channel.invokeMethod('getShakingThreshold');
  }

  ///Sets shaking threshold
  static Future<void> setShakingThreshold(int shakingThreshold) async {
    await _channel.invokeMethod('setShakingThreshold', {
      'shakingThreshold': shakingThreshold,
    });
  }

  /// Sets if screenshot invoking is enabled.
  static Future<void> setInvokeShakeOnScreenshot(bool enabled) async {
    await _channel.invokeMethod('setInvokeShakeOnScreenshot', {
      'enabled': enabled,
    });
  }

  /// Checks if screenshot invoking is enabled.
  static Future<bool?> isInvokeShakeOnScreenshot() async {
    return await _channel.invokeMethod('isInvokeShakeOnScreenshot');
  }

  /// Checks if screenshot is included in feedback.
  @Deprecated('Use isFeedbackScreenshotIncluded, which this calls.')
  static Future<bool?> isScreenshotIncluded() => isFeedbackScreenshotIncluded();

  /// Sets screenshot included in feedback.
  @Deprecated('Use setFeedbackScreenshotIncluded, which this calls.')
  static Future<void> setScreenshotIncluded(bool enabled) =>
      setFeedbackScreenshotIncluded(enabled);

  /// Checks if screenshot is included in feedback.
  static Future<bool?> isFeedbackScreenshotIncluded() async {
    return await _channel.invokeMethod('isFeedbackScreenshotIncluded');
  }

  /// Sets screenshot included in feedback.
  ///
  /// Has no effect on crash reports, see [setCrashScreenshotIncluded].
  static Future<void> setFeedbackScreenshotIncluded(bool enabled) async {
    await _channel.invokeMethod('setFeedbackScreenshotIncluded', {
      'enabled': enabled,
    });
  }

  /// Checks if the screen recording is included in feedback.
  static Future<bool?> isFeedbackVideoIncluded() async {
    return await _channel.invokeMethod('isFeedbackVideoIncluded');
  }

  /// Sets if the screen is recorded and the last 15 seconds included in feedback.
  ///
  /// The screen is recorded while this or [setCrashVideoIncluded] is enabled, and the
  /// system asks the user for permission first. Has no effect on crash reports.
  /// It is disabled by default.
  static Future<void> setFeedbackVideoIncluded(bool enabled) async {
    await _channel.invokeMethod('setFeedbackVideoIncluded', {
      'enabled': enabled,
    });
  }

  /// Sets files which will be attached with a ticket.
  static Future<void> setShakeReportData(List<ShakeFile> shakeFiles) async {
    await _channel.invokeMethod('setShakeReportData', {
      'shakeFiles': shakeFiles.map((shakeFile) => shakeFile.toMap()).toList(),
    });
  }

  /// Sends a ticket without showing Shake screen.
  ///
  /// [ShakeReportConfiguration] is required.
  static Future<void> silentReport({
    ShakeReportConfiguration? configuration,
    String? description,
    List<ShakeFile>? shakeFiles,
  }) async {
    configuration ??= ShakeReportConfiguration();
    description ??= '';
    shakeFiles ??= [];

    await _channel.invokeMethod('silentReport', {
      'description': description,
      'shakeFiles': shakeFiles.map((shakeFile) => shakeFile.toMap()).toList(),
      'configuration': configuration.toMap()
    });
  }

  /// Adds metadata to the new tickets.
  static Future<void> setMetadata(String key, String? value) async {
    if (key.isEmpty) return;
    String metadataValue = value == null ? "null" : value;
    
    await _channel.invokeMethod('setMetadata', {
      'key': key,
      'value': metadataValue,
    });
  }

  /// Clears existing metadata.
  static Future<void> clearMetadata() async {
    await _channel.invokeMethod('clearMetadata');
  }

  /// Adds custom log into the activity history.
  static Future<void> log(LogLevel logLevel, String message) async {
    await _channel.invokeMethod('log', {
      'level': logLevel.name,
      'message': message,
    });
  }

  /// Checks if the screen is recorded for feedback or crash reports.
  @Deprecated('Use isFeedbackVideoIncluded and isCrashVideoIncluded.')
  static Future<bool?> isAutoVideoRecording() async {
    final bool feedback = await isFeedbackVideoIncluded() ?? false;
    final bool crash = await isCrashVideoIncluded() ?? false;
    return feedback || crash;
  }

  /// Sets if the screen is recorded for both feedback and crash reports.
  @Deprecated('Use setFeedbackVideoIncluded and setCrashVideoIncluded. This sets both of them.')
  static Future<void> setAutoVideoRecording(bool enabled) async {
    await setFeedbackVideoIncluded(enabled);
    await setCrashVideoIncluded(enabled);
  }

  /// Checks if console logs are attached to the tickets.
  static Future<bool?> isConsoleLogsEnabled() async {
    return await _channel.invokeMethod('isConsoleLogsEnabled');
  }

  /// Sets if console logs are attached to the tickets.
  static Future<void> setConsoleLogsEnabled(bool enabled) async {
    await _channel.invokeMethod('setConsoleLogsEnabled', {
      'enabled': enabled,
    });
  }

  /// Checks if intro message is shown on start.
  static Future<bool?> getShowIntroMessage() async {
    return await _channel.invokeMethod('getShowIntroMessage');
  }

  /// Sets if intro message is shown on start.
  static Future<void> setShowIntroMessage(bool enabled) async {
    await _channel.invokeMethod('setShowIntroMessage', {
      'enabled': enabled,
    });
  }

  /// Checks if automatic sensitive data redaction is enabled.
  static Future<bool?> isSensitiveDataRedactionEnabled() async {
    return await _channel.invokeMethod('isSensitiveDataRedactionEnabled');
  }

  /// Sets if automatic sensitive data redaction is enabled.
  static Future<void> setSensitiveDataRedactionEnabled(bool enabled) async {
    await _channel.invokeMethod('setSensitiveDataRedactionEnabled', {
      'enabled': enabled,
    });
  }

  /// Registers new Shake user.
  static Future<void> registerUser(String userId) async {
    await _channel.invokeMethod('registerUser', {
      'userId': userId,
    });
  }

  /// Updates existing Shake user id.
  static Future<void> updateUserId(String userId) async {
    await _channel.invokeMethod('updateUserId', {
      'userId': userId,
    });
  }

  /// Updates existing Shake user metadata.
  static Future<void> updateUserMetadata(Map<String, String?> metadata) async {
    await _channel.invokeMethod('updateUserMetadata', {
      'metadata': metadata,
    });
  }

  /// Unregister current Shake user.
  static Future<void> unregisterUser() async {
    await _channel.invokeMethod('unregisterUser');
  }

  /// Inserts notification event to the activity history.
  ///
  /// Inserted notification event will be visible in the activity history.
  /// [NotificationEvent] should be filled properly.
  static Future<void> insertNotificationEvent(
      NotificationEvent notificationEvent) async {
    NotificationEvent filteredEvent =
        _notificationsTracker.filterNotificationEvent(notificationEvent);
    await _channel.invokeMethod('insertNotificationEvent',
        {'notificationEvent': filteredEvent.toMap()});
  }

  /// Inserts network request to the activity history.
  ///
  /// Inserted network request will be visible in the activity history.
  /// [NetworkRequest] should be filled properly.
  static Future<void> insertNetworkRequest(
      NetworkRequest networkRequest) async {
    NetworkRequest filteredRequest =
        _networkTracker.filterNetworkRequest(networkRequest);
    await _channel.invokeMethod(
        'insertNetworkRequest', {'networkRequest': filteredRequest.toMap()});
  }

  /// Sets filter for notification events.
  ///
  /// Set null if you want to remove filter.
  static Future<void> setNotificationEventsFilter(
      NotificationEventFilter? filter) async {
    _notificationsTracker.filter = filter;
  }

  /// Sets filter for network requests.
  ///
  /// Set null if you want to remove filter.
  static Future<void> setNetworkRequestsFilter(
      NetworkRequestFilter? filter) async {
    _networkTracker.filter = filter;
  }

  /// Shows notifications settings screen.
  ///
  /// This is used just for Android os.
  static Future<void> showNotificationsSettings() async {
    await _channel.invokeMethod('showNotificationsSettings');
  }

  /// Sets unread chat messages number listener.
  ///
  /// Set null if you want to remove listener.
  static Future<void> setUnreadMessagesListener(
      UnreadMessagesListener? listener) async {
    _configuration.unreadMessagesListener = listener;
    await _channel.invokeMethod('startUnreadMessagesEmitter');
  }

  /// Sets token used to send push notifications (Only Android).
  ///
  /// Set null if you want to remove token.
  static Future<void> setPushNotificationsToken(String? token) async {
    if (Platform.isAndroid) {
      await _channel
          .invokeMethod('setPushNotificationsToken', {'token': token});
    }
  }

  /// Shows Firebase chat notification (Only Android).
  static Future<void> showChatNotification(Map<String, dynamic> data) async {
    if (Platform.isAndroid) {
      ChatNotification chatNotification = ChatNotification(data['ticket_id'],
          data['user_id'], data['ticket_title'], data['message']);
      await _channel.invokeMethod('showChatNotification',
          {'chatNotification': chatNotification.toMap()});
    }
  }

  /// Sets Shake open event listener.
  ///
  /// Set null if you want to remove listener.
  static void setShakeOpenListener(Function? listener) {
    _configuration.onShakeOpen = listener;
  }

  /// Sets Shake dismiss event listener.
  ///
  /// Set null if you want to remove listener.
  static void setShakeDismissListener(Function? listener) {
    _configuration.onShakeDismiss = listener;
  }

  /// Sets Shake submit event listener.
  ///
  /// Set null if you want to remove listener.
  static void setShakeSubmitListener(
      Function(String, Map<String, String>)? listener) {
    _configuration.onShakeSubmit = listener;
  }

  /// Sets ticket tags.
  static Future<void> setTags(List<String> tags) async {
    await _channel.invokeMethod('setTags', {
      'tags': tags,
    });
  }

  /// Sends a Dart crash to the native crash reporter.
  static Future<void> _handleExternalCrash(Map<String, dynamic> crash) async {
    await _channel.invokeMethod('handleExternalCrash', crash);
  }

  /// Handles method calls from native to Flutter
  static Future<void> _channelMethodHandler(MethodCall call) async {
    switch (call.method) {
      case 'onNotificationReceived':
        NotificationEvent notificationEvent =
            NotificationEvent.fromMap(call.arguments);
        insertNotificationEvent(notificationEvent);
        break;
      case 'onUnreadMessagesReceived':
        int count = call.arguments;
        _configuration.unreadMessagesListener?.call(count);
        break;
      case 'onHomeActionTap':
        _configuration.homeActions
            ?.firstWhere((element) => element.title == call.arguments)
            .handler
            ?.call();
        break;
      case 'onShakeOpen':
        _configuration.onShakeOpen?.call();
        break;
      case 'onShakeDismiss':
        _configuration.onShakeDismiss?.call();
        break;
      case 'onShakeSubmit':
        String type = call.arguments['type'];
        Map<String, String> fields =
            Map.castFrom<dynamic, dynamic, String, String>(
                call.arguments['fields']);
        _configuration.onShakeSubmit?.call(type, fields);
        break;
    }
  }
}
