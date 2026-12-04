import UIKit
import Flutter
import Shake
import FirebaseCore

@main
@objc class AppDelegate: FlutterAppDelegate {
    override func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        UNUserNotificationCenter.current().delegate = self

        UIApplication.shared.registerForRemoteNotifications()
        
        FirebaseApp.configure()

        GeneratedPluginRegistrant.register(with: self)
        registerAnrTestChannel()
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    /// Test hook of the example app: blocks the main thread from native code, so the app hang
    /// detection of the iOS SDK can be tried with a freeze outside the Dart code.
    private func registerAnrTestChannel() {
        guard let registrar = self.registrar(forPlugin: "ShakeExampleAnr") else { return }
        let channel = FlutterMethodChannel(name: "shake_example/anr", binaryMessenger: registrar.messenger())
        channel.setMethodCallHandler { call, result in
            guard call.method == "blockMainThread" else {
                result(FlutterMethodNotImplemented)
                return
            }
            let arguments = call.arguments as? [String: Any]
            let seconds = arguments?["seconds"] as? Int ?? 8
            Thread.sleep(forTimeInterval: TimeInterval(seconds))
            result(nil)
        }
    }

    override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Shake.didRegisterForRemoteNotifications(withDeviceToken: deviceToken)
    }

    override func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        if Shake.isShakeNotification(response.notification) {
            Shake.report(center, didReceive: response, withCompletionHandler: completionHandler)
            return;
        }

        completionHandler()
    }

    override func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if Shake.isShakeNotification(notification) {
            Shake.report(center, willPresent: notification, withCompletionHandler: completionHandler)
            return;
        }

        completionHandler([.badge, .sound, .alert])
    }
}
