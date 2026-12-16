import 'package:flutter/foundation.dart';
import 'package:shake_flutter/shake_flutter.dart';

/// State of the Invoking and Options sections, and the Shake settings they change.
class SettingsController extends ChangeNotifier {
  bool userFeedbackEnabled = false;
  bool shakeInvokingEnabled = false;
  bool buttonInvokingEnabled = false;
  bool screenshotInvokingEnabled = false;
  bool blackboxEnabled = false;
  bool activityHistoryEnabled = false;
  bool consoleLogsEnabled = false;
  bool screenRecordingEnabled = false;
  bool sensitiveDataEnabled = false;
  bool screenshotIncluded = false;
  bool feedbackVideoIncluded = false;
  int shakingThreshold = 400;

  Future<void> load() async {
    userFeedbackEnabled = await Shake.isUserFeedbackEnabled() ?? false;
    shakeInvokingEnabled = await Shake.isInvokeShakeOnShakeDeviceEvent() ?? false;
    buttonInvokingEnabled = await Shake.isShowFloatingReportButton() ?? false;
    screenshotInvokingEnabled = await Shake.isInvokeShakeOnScreenshot() ?? false;
    blackboxEnabled = await Shake.isEnableBlackBox() ?? false;
    activityHistoryEnabled = await Shake.isEnableActivityHistory() ?? false;
    consoleLogsEnabled = await Shake.isConsoleLogsEnabled() ?? false;
    screenRecordingEnabled = await Shake.isAutoVideoRecording() ?? false;
    sensitiveDataEnabled = await Shake.isSensitiveDataRedactionEnabled() ?? false;
    shakingThreshold = await Shake.getShakingThreshold() ?? shakingThreshold;
    screenshotIncluded = await Shake.isFeedbackScreenshotIncluded() ?? false;
    feedbackVideoIncluded = await Shake.isFeedbackVideoIncluded() ?? false;

    notifyListeners();
  }

  void setUserFeedback(bool enabled) {
    userFeedbackEnabled = enabled;
    notifyListeners();
    Shake.setUserFeedbackEnabled(enabled);
  }

  void setShakeInvoking(bool enabled) {
    shakeInvokingEnabled = enabled;
    notifyListeners();
    Shake.setInvokeShakeOnShakeDeviceEvent(enabled);
  }

  void setButtonInvoking(bool enabled) {
    buttonInvokingEnabled = enabled;
    notifyListeners();
    Shake.setShowFloatingReportButton(enabled);
  }

  void setScreenshotInvoking(bool enabled) {
    screenshotInvokingEnabled = enabled;
    notifyListeners();
    Shake.setInvokeShakeOnScreenshot(enabled);
  }

  void setBlackbox(bool enabled) {
    blackboxEnabled = enabled;
    notifyListeners();
    Shake.setEnableBlackBox(enabled);
  }

  void setActivityHistory(bool enabled) {
    activityHistoryEnabled = enabled;
    notifyListeners();
    Shake.setEnableActivityHistory(enabled);
  }

  void setConsoleLogs(bool enabled) {
    consoleLogsEnabled = enabled;
    notifyListeners();
    Shake.setConsoleLogsEnabled(enabled);
  }

  void setScreenRecording(bool enabled) {
    screenRecordingEnabled = enabled;
    notifyListeners();
    Shake.setAutoVideoRecording(enabled);
  }

  void setSensitiveData(bool enabled) {
    sensitiveDataEnabled = enabled;
    notifyListeners();
    Shake.setSensitiveDataRedactionEnabled(enabled);
  }

  void setScreenshotIncluded(bool enabled) {
    screenshotIncluded = enabled;
    notifyListeners();
    Shake.setFeedbackScreenshotIncluded(enabled);
  }

  void setFeedbackVideoIncluded(bool enabled) {
    feedbackVideoIncluded = enabled;
    notifyListeners();
    Shake.setFeedbackVideoIncluded(enabled);
  }

  void setShakingThreshold(int threshold) {
    shakingThreshold = threshold;
    notifyListeners();
    Shake.setShakingThreshold(threshold);
  }
}
