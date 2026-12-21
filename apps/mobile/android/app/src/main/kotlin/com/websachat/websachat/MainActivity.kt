package com.websachat.websachat

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * websachat://app/... bağlantılarını Flutter tarafına iletir.
 *
 * Uygulama kapalıyken gelen bağlantı "initial" çağrısıyla bir kez verilir;
 * açıkken gelen bağlantılar "link" olarak yayınlanır.
 */
class MainActivity : FlutterActivity() {
    private var pendingLink: String? = null
    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        pendingLink = intent?.dataString
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "websachat/deeplink")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "initial" -> {
                    result.success(pendingLink)
                    pendingLink = null
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val link = intent.dataString ?: return
        pendingLink = link
        channel?.invokeMethod("link", link)
    }
}
