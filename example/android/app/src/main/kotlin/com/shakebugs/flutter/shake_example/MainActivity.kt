package com.shakebugs.flutter.shake_example

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Test hook of the example app: blocks the main thread from native code, so the ANR
        // detection of the Android SDK can be tried with a freeze outside the Dart code.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shake_example/anr")
            .setMethodCallHandler { call, result ->
                if (call.method == "blockMainThread") {
                    val seconds: Int = call.argument("seconds") ?: 8
                    Thread.sleep(seconds * 1000L)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
