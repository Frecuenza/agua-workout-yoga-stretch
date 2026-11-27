import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Pitidos generados en código (sin archivos de audio).
/// Se usan tres sonidos claramente distintos: aviso, repetición y fin.
class BeepService {
  final Map<String, Uint8List> _cache = {};
  final Set<AudioPlayer> _players = {};

  Future<void> aviso() => _reproducir('aviso', const [(880, 120)]);

  Future<void> repeticion() => _reproducir('repeticion', const [(660, 70)]);

  /// Sonido del último segundo / 0: dos tonos ascendentes, distinto de los otros.
  Future<void> fin() => _reproducir('fin', const [(1200, 140), (1700, 260)]);

  /// Confirmación corta de que se aceptó «stop»/«play» por voz. Es el único
  /// pitido que debe oírse al usar comandos: el del reconocedor se silencia.
  Future<void> confirmacion() =>
      _reproducir('confirmacion', const [(900, 70), (1350, 90)]);

  Future<void> _reproducir(String clave, List<(int, int)> tonos) async {
    try {
      final bytes = _cache.putIfAbsent(clave, () => _wav(tonos));
      final duracion = tonos.fold<int>(0, (suma, tono) => suma + tono.$2);

      // Un reproductor nuevo por pitido. Reutilizar el mismo AudioPlayer con
      // BytesSource hace que Android pierda las reproducciones posteriores
      // (solo sonaba el primero), incluso con intervalos de varios segundos.
      final player = AudioPlayer();
      _players.add(player);

      // Se libera en cuanto termina; el temporizador es un respaldo por si el
      // evento de fin no llega (por ejemplo al pasar la app a segundo plano).
      player.onPlayerComplete.first
          .then((_) => _liberar(player))
          .catchError((dynamic _) => _liberar(player));
      Timer(Duration(milliseconds: duracion + 850), () => _liberar(player));

      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {
      // El audio es accesorio: nunca interrumpe el entrenamiento.
    }
  }

  void _liberar(AudioPlayer player) {
    if (_players.remove(player)) {
      unawaited(player.dispose());
    }
  }

  Future<void> dispose() async {
    for (final player in List<AudioPlayer>.from(_players)) {
      _liberar(player);
    }
  }

  Uint8List _wav(List<(int, int)> tonos) {
    const sampleRate = 44100;
    // Silencio al principio: al sonar tras unos segundos de silencio, Android
    // reabre el flujo de audio del hardware en frío (~150 ms) y con un pitido
    // corto se perdía el tono completo. El silencio da tiempo a que el flujo
    // esté listo y el tono se oiga siempre, con cualquier intervalo.
    const silencioMs = 350;
    final totalMilis =
        silencioMs + tonos.fold<int>(0, (suma, tono) => suma + tono.$2);
    final samples = (sampleRate * totalMilis / 1000).round();
    final datos = samples * 2;
    final bytes = Uint8List(44 + datos);
    final view = ByteData.sublistView(bytes);

    void cadena(int offset, String valor) {
      for (var i = 0; i < valor.length; i++) {
        bytes[offset + i] = valor.codeUnitAt(i);
      }
    }

    cadena(0, 'RIFF');
    view.setUint32(4, 36 + datos, Endian.little);
    cadena(8, 'WAVE');
    cadena(12, 'fmt ');
    view.setUint32(16, 16, Endian.little);
    view.setUint16(20, 1, Endian.little); // PCM
    view.setUint16(22, 1, Endian.little); // mono
    view.setUint32(24, sampleRate, Endian.little);
    view.setUint32(28, sampleRate * 2, Endian.little);
    view.setUint16(32, 2, Endian.little);
    view.setUint16(34, 16, Endian.little);
    cadena(36, 'data');
    view.setUint32(40, datos, Endian.little);

    // Los primeros silencioMs son cero: Uint8List ya nace en 0.
    var indice = (sampleRate * silencioMs / 1000).round();
    for (final (frecuencia, milis) in tonos) {
      final cantidad = (sampleRate * milis / 1000).round();
      for (var i = 0; i < cantidad && indice < samples; i++, indice++) {
        final t = i / sampleRate;
        // Fundido breve para evitar clics al empezar y terminar.
        final entrada = min(1.0, i / (sampleRate * 0.004));
        final salida = min(1.0, (cantidad - i) / (sampleRate * 0.008));
        final valor = sin(2 * pi * frecuencia * t) * entrada * salida * 0.3;
        view.setInt16(44 + indice * 2, (valor * 32767).round(), Endian.little);
      }
    }
    return bytes;
  }
}
