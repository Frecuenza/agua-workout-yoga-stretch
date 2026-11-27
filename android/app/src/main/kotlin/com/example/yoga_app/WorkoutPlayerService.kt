package com.example.yoga_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.support.v4.media.MediaMetadataCompat
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.media.app.NotificationCompat.MediaStyle

/**
 * Servicio de primer plano que mantiene la notificación del workout y expone
 * una MediaSession para que los controles aparezcan en la pantalla bloqueada.
 * Las órdenes se reenvían al reproductor Flutter mediante [WorkoutBridge].
 */
class WorkoutPlayerService : Service() {
    companion object {
        const val ACTION_START = "com.example.yoga_app.START"
        const val ACTION_UPDATE = "com.example.yoga_app.UPDATE"
        const val ACTION_STOP = "com.example.yoga_app.STOP"
        const val ACTION_PLAY = "com.example.yoga_app.PLAY"
        const val ACTION_PAUSE = "com.example.yoga_app.PAUSE"
        const val ACTION_NEXT = "com.example.yoga_app.NEXT"
        const val ACTION_PREVIOUS = "com.example.yoga_app.PREVIOUS"

        const val EXTRA_TITLE = "title"
        const val EXTRA_SUBTITLE = "subtitle"
        const val EXTRA_PLAYING = "playing"

        private const val CHANNEL_ID = "workout_player"
        private const val NOTIFICATION_ID = 1001
    }

    private lateinit var mediaSession: MediaSessionCompat
    private var title = "Workout"
    private var subtitle = ""
    private var playing = false

    override fun onCreate() {
        super.onCreate()
        crearCanal()
        mediaSession = MediaSessionCompat(this, "WorkoutPlayer").apply {
            setFlags(
                MediaSessionCompat.FLAG_HANDLES_MEDIA_BUTTONS or
                    MediaSessionCompat.FLAG_HANDLES_TRANSPORT_CONTROLS,
            )
            setCallback(object : MediaSessionCompat.Callback() {
                override fun onPlay() = manejarPlay()

                // Frases como "start workout" / "play workout" pueden llegar
                // como búsqueda o media id en lugar de un onPlay simple.
                override fun onPlayFromSearch(query: String?, extras: Bundle?) =
                    manejarPlay()

                override fun onPlayFromMediaId(mediaId: String?, extras: Bundle?) =
                    manejarPlay()

                override fun onPause() = manejarPause()

                // Google Assistant interpreta "stop" como ACTION_STOP. Para un
                // workout eso debe pausar, no cerrar la sesión ni perder avance.
                override fun onStop() = manejarPause()

                override fun onSkipToNext() {
                    WorkoutBridge.invoke("onSkipToNext")
                }

                override fun onSkipToPrevious() {
                    WorkoutBridge.invoke("onSkipToPrevious")
                }
            })
            // Tocar el reproductor de la pantalla bloqueada abre la app.
            setSessionActivity(actividadPending())
            isActive = true
        }
        actualizarMetadata()
        actualizarEstado()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                title = intent.getStringExtra(EXTRA_TITLE) ?: "Workout"
                subtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: ""
                playing = intent.getBooleanExtra(EXTRA_PLAYING, false)
                iniciarPrimerPlano()
                actualizarMetadata()
                actualizarEstado()
            }

            ACTION_UPDATE -> {
                leerExtras(intent)
                actualizarMetadata()
                actualizarEstado()
                notificar()
            }

            ACTION_PLAY -> manejarPlay()
            ACTION_PAUSE -> manejarPause()
            ACTION_NEXT -> WorkoutBridge.invoke("onSkipToNext")
            ACTION_PREVIOUS -> WorkoutBridge.invoke("onSkipToPrevious")
            ACTION_STOP -> manejarPause()
        }
        return START_STICKY
    }

    /**
     * Android 14+ exige declarar el tipo en la propia llamada a startForeground.
     * Se piden a la vez `mediaPlayback` (reproductor) y `microphone` (comandos
     * de voz con la pantalla bloqueada).
     */
    private fun iniciarPrimerPlano() {
        val notificacion = construirNotificacion()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val tipos = ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK or
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            try {
                ServiceCompat.startForeground(this, NOTIFICATION_ID, notificacion, tipos)
            } catch (_: SecurityException) {
                // Si el micrófono aún no fue concedido, al menos queda el reproductor.
                startForeground(NOTIFICATION_ID, notificacion)
            }
        } else {
            startForeground(NOTIFICATION_ID, notificacion)
        }
    }

    private fun leerExtras(intent: Intent) {
        title = intent.getStringExtra(EXTRA_TITLE) ?: title
        subtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: subtitle
        playing = intent.getBooleanExtra(EXTRA_PLAYING, playing)
    }

    private fun manejarPlay() {
        WorkoutBridge.invoke("onPlay")
        playing = true
        actualizarEstado()
        notificar()
    }

    private fun manejarPause() {
        WorkoutBridge.invoke("onPause")
        playing = false
        actualizarEstado()
        notificar()
    }

    private fun crearCanal() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val canal = NotificationChannel(
                CHANNEL_ID,
                "Reproductor de workout",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Controles del entrenamiento en la pantalla bloqueada"
                setLockscreenVisibility(Notification.VISIBILITY_PUBLIC)
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(canal)
        }
    }

    private fun pendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, WorkoutPlayerService::class.java).setAction(action)
        return PendingIntent.getService(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun actividadPending(): PendingIntent {
        val abrir = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            this,
            0,
            abrir,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun construirNotificacion(): android.app.Notification {
        val playPauseIcon = if (playing) R.drawable.ic_pause else R.drawable.ic_play
        val playPauseAccion = if (playing) "Pausar" else "Reanudar"
        val playPauseIntent =
            pendingIntent(if (playing) ACTION_PAUSE else ACTION_PLAY, 2)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_play)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setContentIntent(actividadPending())
            .setOngoing(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setStyle(
                MediaStyle()
                    .setMediaSession(mediaSession.sessionToken)
                    .setShowActionsInCompactView(0, 1, 2),
            )
            .addAction(
                R.drawable.ic_skip_previous,
                "Anterior",
                pendingIntent(ACTION_PREVIOUS, 1),
            )
            .addAction(playPauseIcon, playPauseAccion, playPauseIntent)
            .addAction(R.drawable.ic_skip_next, "Siguiente", pendingIntent(ACTION_NEXT, 3))
            .build()
    }

    private fun notificar() {
        getSystemService(NotificationManager::class.java)
            .notify(NOTIFICATION_ID, construirNotificacion())
    }

    private fun actualizarMetadata() {
        mediaSession.setMetadata(
            MediaMetadataCompat.Builder()
                .putString(MediaMetadataCompat.METADATA_KEY_TITLE, title)
                .putString(MediaMetadataCompat.METADATA_KEY_ARTIST, subtitle)
                .build(),
        )
    }

    private fun actualizarEstado() {
        val estado = if (playing) {
            PlaybackStateCompat.STATE_PLAYING
        } else {
            PlaybackStateCompat.STATE_PAUSED
        }
        val acciones = PlaybackStateCompat.ACTION_PLAY or
            PlaybackStateCompat.ACTION_PAUSE or
            PlaybackStateCompat.ACTION_PLAY_PAUSE or
            PlaybackStateCompat.ACTION_SKIP_TO_NEXT or
            PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS or
            PlaybackStateCompat.ACTION_STOP
        mediaSession.setPlaybackState(
            PlaybackStateCompat.Builder()
                .setActions(acciones)
                .setState(estado, PlaybackStateCompat.PLAYBACK_POSITION_UNKNOWN, 1f)
                .build(),
        )
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        mediaSession.isActive = false
        mediaSession.release()
        super.onDestroy()
    }
}
