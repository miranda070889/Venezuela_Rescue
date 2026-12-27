package com.jmiranda707.rescue

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var rally: PuenteRally? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        rally = PuenteRally(this, flutterEngine)
        // La vibración de los golpes del boxeo (lib/boxeo/vibracion.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "boxeo/vibrar").setMethodCallHandler { call, result ->
            if (call.method != "vibrar") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val ms = (call.argument<Int>("ms") ?: 50).toLong()
            val fuerza = (call.argument<Int>("fuerza") ?: 255).coerceIn(1, 255)
            @Suppress("DEPRECATION")
            val motor = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            if (motor != null && motor.hasVibrator()) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    motor.vibrate(VibrationEffect.createOneShot(ms, fuerza))
                } else {
                    @Suppress("DEPRECATION")
                    motor.vibrate(ms)
                }
            }
            result.success(null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        rally?.cerrar()
        rally = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
