package com.blueshield.blue_shield

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingText: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null) {
            receiveShare(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "blue_shield/share"
        )

        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeSharedText" -> {
                    val text = pendingText
                    pendingText = null
                    result.success(text)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        receiveShare(intent)
        if (pendingText != null) {
            channel?.invokeMethod("shareAvailable", null)
        }
    }

    private fun receiveShare(intent: Intent?) {
        pendingText = null

        if (intent?.action != Intent.ACTION_SEND ||
            intent.type != "text/plain") return

        val text = try {
            intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
        } catch (_: RuntimeException) {
            null
        }

        if (text != null &&
            text.isNotBlank() &&
            text.length <= 10000) {
            pendingText = text
        }

        intent.removeExtra(Intent.EXTRA_TEXT)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
