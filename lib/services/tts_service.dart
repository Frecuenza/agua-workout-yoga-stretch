import 'package:flutter_tts/flutter_tts.dart';

/// Lectura en voz alta usando el motor y el idioma configurados en el sistema.
/// No se fuerza ningún idioma: se respeta la voz por defecto del dispositivo.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _inicializado = false;

  Future<void> initialize() async {
    if (_inicializado) return;
    try {
      await _tts.setSpeechRate(1.0);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _inicializado = true;
    } catch (_) {
      // Si el motor no está disponible, la app sigue funcionando sin voz.
    }
  }

  Future<void> hablar({
    required String titulo,
    String? descripcion,
    required bool leerDescripcion,
  }) async {
    await initialize();
    await detener();
    try {
      await _tts.speak(titulo);
      final texto = descripcion == null ? null : _limpiarMarkdown(descripcion);
      if (leerDescripcion && texto != null && texto.isNotEmpty) {
        await _tts.speak(texto);
      }
    } catch (_) {
      // Nunca interrumpir el workout por un error del motor de voz.
    }
  }

  Future<void> detener() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Quita marcadores Markdown para que no se lean en voz alta.
  String _limpiarMarkdown(String texto) {
    return texto
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\([^)]+\)'),
          (m) => m.group(1) ?? '',
        )
        .replaceAll(RegExp(r'`{1,3}'), '')
        .replaceAll(RegExp(r'(\*\*|__|~~|\*|_)'), '')
        .replaceAllMapped(RegExp(r'^\s*#{1,6}\s*', multiLine: true), (_) => '')
        .replaceAllMapped(RegExp(r'^\s*[-+>]\s+', multiLine: true), (_) => '')
        .replaceAllMapped(RegExp(r'^\s*\d+\.\s+', multiLine: true), (_) => '')
        .trim();
  }
}
