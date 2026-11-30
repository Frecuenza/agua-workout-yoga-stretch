import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Pitidos generados en código (sin archivos de audio).
/// Se usan cuatro sonidos claramente distintos: aviso, repetición, fin suave
/// y cuenco de finalización del workout.
class BeepService {
  static const int _cuencoMilis = 4800;

  final Map<String, Uint8List> _cache = {};
  final Set<AudioPlayer> _players = {};
  final Set<Timer> _timers = {};

  /// Aviso sutil de la cuenta regresiva. Se repite en cada segundo de aviso
  /// (3, 2 y 1 con el valor por defecto).
  Future<void> aviso() =>
      _reproducir('aviso', const [(520, 110)], amplitude: 0.12);

  /// Sonido del contador de repeticiones: suena al terminar cada intervalo.
  Future<void> repeticion() => _reproducir('repeticion', const [(660, 70)]);

  /// Fin de un paso, de una repetición o del cronómetro en 0: el tono claro
  /// que antes marcaba los segundos 3 y 2 de la cuenta regresiva.
  Future<void> fin() => _reproducir('fin', const [(880, 120)]);

  /// Gong/cuenco tibetano al terminar **todo** el workout: tono agudo y
  /// metálico, más fuerte y prolongado que los pitidos, con tres golpes
  /// decrecientes que quedan como una campanada de meta.
  Future<void> workoutCompletado() async {
    final bytes = _cache.putIfAbsent('cuenco', _wavCuenco);
    await _reproducirBytes(bytes, _cuencoMilis);
  }

  /// Confirmación corta de que se aceptó «stop»/«play» por voz. Es el único
  /// pitido que debe oírse al usar comandos: el del reconocedor se silencia.
  Future<void> confirmacion() =>
      _reproducir('confirmacion', const [(900, 70), (1350, 90)]);

  Future<void> _reproducir(
    String clave,
    List<(int, int)> tonos, {
    double amplitude = 0.3,
  }) async {
    final bytes = _cache.putIfAbsent(
      clave,
      () => _wav(tonos, amplitude: amplitude),
    );
    final duracion = tonos.fold<int>(0, (suma, tono) => suma + tono.$2);
    await _reproducirBytes(bytes, duracion);
  }

  Future<void> _reproducirBytes(Uint8List bytes, int duracionMilis) async {
    try {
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
      _timers.add(
        Timer(
          Duration(milliseconds: duracionMilis + 850),
          () => _liberar(player),
        ),
      );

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
    for (final temporizador in _timers) {
      temporizador.cancel();
    }
    _timers.clear();
    for (final player in List<AudioPlayer>.from(_players)) {
      _liberar(player);
    }
  }

  Uint8List _wav(List<(int, int)> tonos, {double amplitude = 0.3}) {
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
        final valor =
            sin(2 * pi * frecuencia * t) * entrada * salida * amplitude;
        view.setInt16(44 + indice * 2, (valor * 32767).round(), Endian.little);
      }
    }
    return bytes;
  }

  Uint8List _wavCuenco() {
    const sampleRate = 44100;
    const silencioMs = 250;
    final samples = (sampleRate * (silencioMs + _cuencoMilis) / 1000).round();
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
    view.setUint16(20, 1, Endian.little);
    view.setUint16(22, 1, Endian.little);
    view.setUint32(24, sampleRate, Endian.little);
    view.setUint32(28, sampleRate * 2, Endian.little);
    view.setUint16(32, 2, Endian.little);
    view.setUint16(34, 16, Endian.little);
    cadena(36, 'data');
    view.setUint32(40, datos, Endian.little);

    // Armónicos más agudos: los graves de un cuenco grande casi no se oyen en
    // el altavoz del celular. Así suena a gong/cuenco tibetano golpeado.
    const frecuencias = [440.0, 660.0, 880.0, 1320.0];
    const amplitudes = [0.30, 0.20, 0.12, 0.07];
    // Tres golpes decrecientes: el primero anuncia la meta y los otros dos la
    // repiten como una campanada mientras el cuenco sigue sonando.
    const golpes = [(0.0, 1.0), (1.6, 0.5), (3.1, 0.32)];
    final inicio = (sampleRate * silencioMs / 1000).round();
    for (var i = 0; i < _cuencoMilis * sampleRate ~/ 1000; i++) {
      final indice = inicio + i;
      if (indice >= samples) break;
      final t = i / sampleRate;
      var muestra = 0.0;
      for (final (retardo, factor) in golpes) {
        final tg = t - retardo;
        if (tg < 0) continue;
        final ataque = min(1.0, tg / 0.010);
        final decaimiento = exp(-tg * 1.05);
        for (var h = 0; h < frecuencias.length; h++) {
          muestra +=
              amplitudes[h] *
              factor *
              ataque *
              decaimiento *
              sin(2 * pi * frecuencias[h] * tg);
        }
        // Chispazo inicial del golpe: agudo y muy breve, le da el carácter
        // metálico y se escucha bien incluso en altavoces pequeños.
        muestra += 0.12 * factor * exp(-tg * 90) * sin(2 * pi * 1760 * tg);
      }
      final valor = muestra;
      view.setInt16(44 + indice * 2, (valor * 32767).round(), Endian.little);
    }
    return bytes;
  }
}
