import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Mantiene la pantalla encendida y la CPU activa mientras hay un workout en
/// curso. En Android usa FLAG_KEEP_SCREEN_ON más un wake lock parcial (por si
/// el usuario apaga la pantalla con el botón físico) a través de un canal
/// nativo; en el resto de las plataformas no hace nada.
abstract class WakeLockService {
  Future<void> adquirir();
  Future<void> liberar();
}

/// Implementación Android mediante FLAG_KEEP_SCREEN_ON +
/// `PowerManager.PARTIAL_WAKE_LOCK`.
///
/// El canal se registra en `MainActivity.kt`. Se captura
/// [MissingPluginException] para que la misma build funcione en web o en
/// tests donde no existe el handler nativo.
class MethodChannelWakeLockService implements WakeLockService {
  static const MethodChannel _channel = MethodChannel(
    'com.frecuenza.workout/wakelock',
  );

  @override
  Future<void> adquirir() => _invocar('acquire');

  @override
  Future<void> liberar() => _invocar('release');

  Future<void> _invocar(String metodo) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>(metodo);
    } on MissingPluginException {
      // Plataforma sin canal nativo: nada que hacer.
    }
  }
}

/// Servicio sin efecto, útil en tests o cuando no hay canal nativo.
class NoOpWakeLockService implements WakeLockService {
  const NoOpWakeLockService();

  @override
  Future<void> adquirir() async {}

  @override
  Future<void> liberar() async {}
}
