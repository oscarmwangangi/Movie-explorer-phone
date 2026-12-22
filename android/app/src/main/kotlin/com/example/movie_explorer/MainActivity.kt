package com.example.movie_explorer

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Channel identifier for communicating TV hardware status to Flutter
    private val CHANNEL = "com.example.movie_explorer/tv_detection"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "isAndroidTV") {
                // Check if device supports Android TV leanback hardware feature
                val isTv = packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
                           packageManager.hasSystemFeature("android.hardware.type.television")
                result.success(isTv)
            } else {
                result.notImplemented()
            }
        }
    }
}
