import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Comandos que se pueden decir durante el workout.
enum VoiceCommand { play, pause }

/// Interfaz mínima del reconocedor de voz. Permite inyectar un falso en tests
/// y mantener el resto de la app independiente del plugin.
abstract class SpeechRecognizer {
  /// Inicializa el reconocedor. En Android esta llamada pide `RECORD_AUDIO`
  /// la primera vez, si aún no fue concedido.
  Future<bool> inicializar({
    required void Function(String mensaje, bool permanente) onError,
    required void Function(String estado) onStatus,
  });

  Future<void> escuchar({
    required void Function(String texto, bool esFinal) onResultado,
    required String localeId,
  });

  Future<void> detener();
}

/// Adaptador del plugin `speech_to_text`.
class SpeechToTextRecognizer implements SpeechRecognizer {
  final SpeechToText _speech;

  SpeechToTextRecognizer({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  @override
  Future<bool> inicializar({
    required void Function(String mensaje, bool permanente) onError,
    required void Function(String estado) onStatus,
  }) async {
    try {
      return await _speech.initialize(
        onError: (error) => onError(error.errorMsg, error.permanent),
        onStatus: onStatus,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> escuchar({
    required void Function(String texto, bool esFinal) onResultado,
    required String localeId,
  }) async {
    await _speech.listen(
      onResult: (resultado) =>
          onResultado(resultado.recognizedWords, resultado.finalResult),
      partialResults: false,
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        partialResults: false,
        listenMode: ListenMode.confirmation,
        localeId: localeId,
      ),
    );
  }

  @override
  Future<void> detener() => _speech.stop();
}

/// Reconocedor sin efecto para Web, tests o plataformas sin micrófono.
class NoOpSpeechRecognizer implements SpeechRecognizer {
  const NoOpSpeechRecognizer();

  @override
  Future<bool> inicializar({
    required void Function(String mensaje, bool permanente) onError,
    required void Function(String estado) onStatus,
  }) async => false;

  @override
  Future<void> escuchar({
    required void Function(String texto, bool esFinal) onResultado,
    required String localeId,
  }) async {}

  @override
  Future<void> detener() async {}
}

/// Escucha permanente mientras el reproductor está abierto y traduce frases
/// como «stop» / «play» en comandos de pausa y reanudación.
///
/// El reconocimiento se reinicia automáticamente después de cada silencio o
/// error transient: Android cierra la sesión cuando deja de detectar voz.
class VoiceCommandService {
  static const Duration _reinicio = Duration(milliseconds: 400);
  static const Duration _reinicioError = Duration(seconds: 3);
  static const Duration _dedupe = Duration(milliseconds: 1500);

  final SpeechRecognizer _recognizer;
  final StreamController<VoiceCommand> _controller =
      StreamController<VoiceCommand>.broadcast(sync: true);

  Timer? _reinicioTimer;
  bool _activo = false;
  bool _inicializado = false;
  bool _escuchaSolicitada = false;
  VoiceCommand? _ultimoComando;
  DateTime? _ultimoComandoEn;

  VoiceCommandService({SpeechRecognizer? recognizer})
    : _recognizer = recognizer ?? SpeechToTextRecognizer();

  Stream<VoiceCommand> get commands => _controller.stream;

  bool get activo => _activo;

  /// Acepta palabras sueltas y frases cortas («stop workout», «ok play»).
  /// Se ignoran los resultados parciales para no actuar por un falso inicio.
  static VoiceCommand? comandoDesdeTexto(String texto) {
    final normalizado = texto.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9\s]'),
      ' ',
    );
    final palabras = normalizado
        .split(RegExp(r'\s+'))
        .where((palabra) => palabra.isNotEmpty)
        .toList();
    const pausa = {'stop', 'pause'};
    const reanudar = {'play', 'start', 'resume'};
    final quierePausar = palabras.any(pausa.contains);
    final quiereReanudar = palabras.any(reanudar.contains);
    if (quierePausar && !quiereReanudar) return VoiceCommand.pause;
    if (quiereReanudar && !quierePausar) return VoiceCommand.play;
    return null;
  }

  /// Pide permiso de micrófono (si hace falta) y empieza a escuchar.
  /// Devuelve `false` en Web o si el usuario rechaza el permiso.
  Future<bool> iniciar() async {
    if (kIsWeb) return false;
    if (_activo) return true;
    _activo = true;

    if (!_inicializado) {
      try {
        _inicializado = await _recognizer.inicializar(
          onError: _onError,
          onStatus: _onStatus,
        );
      } catch (_) {
        _inicializado = false;
      }
    }
    if (!_inicializado || !_activo) {
      _activo = false;
      return false;
    }
    await _escuchar();
    return true;
  }

  Future<void> _escuchar() async {
    if (!_activo || !_inicializado || _escuchaSolicitada) return;
    _reinicioTimer = null;
    _escuchaSolicitada = true;
    try {
      await _recognizer.escuchar(
        onResultado: _onResultado,
        localeId: PlatformDispatcher.instance.locale.toLanguageTag(),
      );
    } catch (_) {
      _escuchaSolicitada = false;
      _programarReinicio(_reinicioError);
    }
  }

  void _onResultado(String texto, bool esFinal) {
    if (!_activo || !esFinal) return;
    final comando = comandoDesdeTexto(texto);
    if (comando == null) return;

    final ahora = DateTime.now();
    if (comando == _ultimoComando &&
        _ultimoComandoEn != null &&
        ahora.difference(_ultimoComandoEn!) < _dedupe) {
      return;
    }
    _ultimoComando = comando;
    _ultimoComandoEn = ahora;
    _controller.add(comando);
  }

  void _onStatus(String estado) {
    if (estado == SpeechToText.listeningStatus) {
      _escuchaSolicitada = true;
      return;
    }
    if (estado == SpeechToText.doneStatus ||
        estado == SpeechToText.notListeningStatus) {
      _escuchaSolicitada = false;
      _programarReinicio();
    }
  }

  void _onError(String mensaje, bool permanente) {
    _escuchaSolicitada = false;
    _programarReinicio(permanente ? _reinicioError : _reinicio);
  }

  void _programarReinicio([Duration retardo = _reinicio]) {
    _reinicioTimer?.cancel();
    if (!_activo) return;
    _reinicioTimer = Timer(retardo, () {
      unawaited(_escuchar());
    });
  }

  Future<void> detener() async {
    _activo = false;
    _reinicioTimer?.cancel();
    _reinicioTimer = null;
    _escuchaSolicitada = false;
    try {
      await _recognizer.detener();
    } catch (_) {
      // El micrófono puede no estar disponible (Web/tests).
    }
  }

  void dispose() {
    unawaited(detener());
    _controller.close();
  }
}

/// Variante sin micrófono para tests o plataformas sin reconocimiento.
class NoOpVoiceCommandService extends VoiceCommandService {
  NoOpVoiceCommandService() : super(recognizer: const NoOpSpeechRecognizer());

  @override
  Stream<VoiceCommand> get commands => const Stream.empty();

  @override
  Future<bool> iniciar() async => false;

  @override
  Future<void> detener() async {}
}
