package com.example.yoga_app

import android.content.Context
import android.os.PowerManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val WAKE_LOCK_CHANNEL = "com.example.yoga_app/wakelock"
        private const val WAKE_LOCK_TAG = "WorkoutApp:WorkoutTimer"
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WAKE_LOCK_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "acquire" -> {
                    adquirirWakeLock()
                    result.success(null)
                }
                "release" -> {
                    liberarWakeLock()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Wake lock parcial: mantiene la CPU activa para que los Timer de Dart y el
     * audio sigan funcionando con la pantalla apagada, sin mantenerla encendida.
     * No se usa timeout: se libera al salir del reproductor o al destruir la
     * actividad.
     */
    private fun adquirirWakeLock() {
        if (wakeLock?.isHeld == true) return
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKE_LOCK_TAG)
            .apply {
                setReferenceCounted(false)
                acquire()
            }
    }

    private fun liberarWakeLock() {
        wakeLock?.let { lock ->
            if (lock.isHeld) lock.release()
        }
        wakeLock = null
    }

    override fun onDestroy() {
        liberarWakeLock()
        super.onDestroy()
    }
}
