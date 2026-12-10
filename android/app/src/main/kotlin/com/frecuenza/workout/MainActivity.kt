package com.frecuenza.workout

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val WAKE_LOCK_CHANNEL = "com.frecuenza.workout/wakelock"
        private const val MEDIA_CHANNEL = "com.frecuenza.workout/media_controls"
        private const val WAKE_LOCK_TAG = "WorkoutApp:WorkoutTimer"
        private const val REQUEST_POST_NOTIFICATIONS = 2001
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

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

        val mediaChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIA_CHANNEL,
        )
        WorkoutBridge.setChannel(mediaChannel)
        mediaChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> solicitarPermisoNotificaciones(result)
                "start" -> {
                    iniciarServicio(WorkoutPlayerService.ACTION_START, call.arguments)
                    result.success(null)
                }

                "update" -> {
                    iniciarServicio(WorkoutPlayerService.ACTION_UPDATE, call.arguments)
                    result.success(null)
                }

                "stop" -> {
                    stopService(Intent(this, WorkoutPlayerService::class.java))
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }


        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.frecuenza.workout/app",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openUrl" -> {
                    val url = (call.arguments as? Map<*, *>)?.get("url") as? String
                    if (url.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val otorgado =
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(otorgado)
            pendingPermissionResult = null
        }
    }

    private fun solicitarPermisoNotificaciones(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_POST_NOTIFICATIONS,
        )
    }

    private fun iniciarServicio(accion: String, argumentos: Any?) {
        val intent = Intent(this, WorkoutPlayerService::class.java).setAction(accion)
        if (argumentos is Map<*, *>) {
            intent.putExtra(
                WorkoutPlayerService.EXTRA_TITLE,
                argumentos["title"] as? String ?: "Workout",
            )
            intent.putExtra(
                WorkoutPlayerService.EXTRA_SUBTITLE,
                argumentos["subtitle"] as? String ?: "",
            )
            intent.putExtra(
                WorkoutPlayerService.EXTRA_PLAYING,
                argumentos["playing"] as? Boolean ?: false,
            )
        }
        ContextCompat.startForegroundService(this, intent)
    }

    /**
     * Mantiene la pantalla encendida y la CPU activa mientras hay un workout en
     * curso. FLAG_KEEP_SCREEN_ON evita que el sistema apague o atenúe la pantalla
     * (el botón físico de apagado del usuario sigue funcionando). El wake lock
     * parcial mantiene los Timer/audio si la pantalla se apaga por ese motivo.
     * No se usa timeout: se libera al pausar/salir del reproductor o al destruir
     * la actividad.
     */
    private fun adquirirWakeLock() {
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (wakeLock?.isHeld == true) return
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKE_LOCK_TAG)
            .apply {
                setReferenceCounted(false)
                acquire()
            }
    }

    private fun liberarWakeLock() {
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        wakeLock?.let { lock ->
            if (lock.isHeld) lock.release()
        }
        wakeLock = null
    }

    override fun onDestroy() {
        liberarWakeLock()
        WorkoutBridge.setChannel(null)
        stopService(Intent(this, WorkoutPlayerService::class.java))
        super.onDestroy()
    }
}
