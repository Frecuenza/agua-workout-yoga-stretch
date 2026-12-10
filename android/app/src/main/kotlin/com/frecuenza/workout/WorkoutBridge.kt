package com.frecuenza.workout

import io.flutter.plugin.common.MethodChannel

/**
 * Puente estático entre el servicio de primer plano (que vive fuera del
 * ciclo de vida de la Activity) y el código Dart.
 */
object WorkoutBridge {
    private var channel: MethodChannel? = null

    fun setChannel(channel: MethodChannel?) {
        this.channel = channel
    }

    /** Envía una orden de la pantalla bloqueada al reproductor Flutter. */
    fun invoke(method: String, arguments: Any? = null) {
        channel?.invokeMethod(method, arguments)
    }
}
