package com.afterburners.rapidrx

import android.Manifest
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CaretakerSms.CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> result.success(
                        CaretakerSms.schedule(
                            this,
                            call.argument<String>("phone"),
                            call.argument<List<Map<String, Any>>>("alerts") ?: emptyList(),
                        )
                    )
                    "canSend" -> result.success(CaretakerSms.canSend(this))
                    "requestPermission" -> {
                        ActivityCompat.requestPermissions(
                            this, arrayOf(Manifest.permission.SEND_SMS), 7501,
                        )
                        result.success(CaretakerSms.canSend(this))
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
