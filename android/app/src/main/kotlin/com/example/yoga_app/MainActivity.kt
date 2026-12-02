package com.example.yoga_app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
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
        private const val WAKE_LOCK_CHANNEL = "com.example.yoga_app/wakelock"
        private const val MEDIA_CHANNEL = "com.example.yoga_app/media_controls"
        private const val VOICE_CHANNEL = "com.example.yoga_app/voice_commands"
        private const val WAKE_LOCK_TAG = "WorkoutApp:WorkoutTimer"
        private const val REQUEST_POST_NOTIFICATIONS = 2001
        private const val REQUEST_RECORD_AUDIO = 2002
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingMicPermissionResult: MethodChannel.Result? = null

    // El pitido de apertura/cierre del reconocedor NO sale siempre por
    // STREAM_SYSTEM: en Samsung puede ir por notificación o ring. Se silencian
    // todos menos STREAM_MUSIC (donde suenan los pitidos del workout y la voz).
    private val streamsDelReconocedor = intArrayOf(
        AudioManager.STREAM_SYSTEM,
        AudioManager.STREAM_NOTIFICATION,
        AudioManager.STREAM_RING,
        AudioManager.STREAM_DTMF,
    )
    private val silenciadosPorNosotros = mutableSetOf<Int>()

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
            VOICE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // El reconocedor de Android reproduce un pitido al abrir y
                // cerrar cada sesión. Se silencian sus streams mientras la app
                // está escuchando; STREAM_MUSIC (workout/TTS) no se toca.
                "muteSystem" -> {
                    silenciarSonidoDelSistema()
                    result.success(null)
                }

                "unmuteSystem" -> {
                    restaurarSonidoDelSistema()
                    result.success(null)
                }

                // Se pide antes de iniciar el reconocimiento (y por tanto antes
                // de que el servicio use el tipo `microphone` en segundo plano).
                "requestRecordAudio" -> solicitarPermisoMicrofono(result)

                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun silenciarSonidoDelSistema() {
        val audio = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        for (stream in streamsDelReconocedor) {
            if (silenciadosPorNosotros.contains(stream)) continue
            if (!audio.isStreamMute(stream)) {
                audio.adjustStreamVolume(stream, AudioManager.ADJUST_MUTE, 0)
                silenciadosPorNosotros.add(stream)
            }
        }
    }

    private fun restaurarSonidoDelSistema() {
        if (silenciadosPorNosotros.isEmpty()) return
        val audio = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        for (stream in silenciadosPorNosotros) {
            audio.adjustStreamVolume(stream, AudioManager.ADJUST_UNMUTE, 0)
        }
        silenciadosPorNosotros.clear()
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
        } else if (requestCode == REQUEST_RECORD_AUDIO) {
            val otorgado =
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingMicPermissionResult?.success(otorgado)
            pendingMicPermissionResult = null
        }
    }

    private fun solicitarPermisoMicrofono(result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.RECORD_AUDIO,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        pendingMicPermissionResult?.success(false)
        pendingMicPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            REQUEST_RECORD_AUDIO,
        )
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
        restaurarSonidoDelSistema()
        WorkoutBridge.setChannel(null)
        stopService(Intent(this, WorkoutPlayerService::class.java))
        super.onDestroy()
    }
}
