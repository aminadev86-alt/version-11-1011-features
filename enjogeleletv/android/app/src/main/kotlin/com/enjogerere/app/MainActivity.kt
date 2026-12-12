package com.enjogerere.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private var originalBrightness: Float? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TvApkUpdater.register(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "enjogerere/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "window_brightness" -> result.success(window.attributes.screenBrightness.toDouble())
                "set_window_brightness" -> {
                    val value = call.argument<Number>("value")?.toFloat()
                    if (value == null || !value.isFinite() || value < 0.05f || value > 1f) {
                        result.error("invalid_brightness", "Expected 0.05–1.0", null)
                    } else {
                        if (originalBrightness == null) originalBrightness = window.attributes.screenBrightness
                        val params = window.attributes
                        params.screenBrightness = value
                        window.attributes = params
                        result.success(true)
                    }
                }
                "reset_window_brightness" -> { restoreBrightness(); result.success(true) }
                else -> result.notImplemented()
            }
        }
    }
    private fun restoreBrightness() {
        originalBrightness?.let { value ->
            val params = window.attributes
            params.screenBrightness = value
            window.attributes = params
        }
        originalBrightness = null
    }
    override fun onDestroy() { restoreBrightness(); super.onDestroy() }
}
