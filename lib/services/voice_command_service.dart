import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
    Duration pauseFor = const Duration(seconds: 8),
    Duration listenFor = const Duration(seconds: 60),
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
    Duration pauseFor = const Duration(seconds: 8),
    Duration listenFor = const Duration(seconds: 60),
  }) async {
    await _speech.listen(
      onResult: (resultado) =>
          onResultado(resultado.recognizedWords, resultado.finalResult),
      partialResults: true,
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        partialResults: true,
        listenMode: ListenMode.confirmation,
        localeId: localeId,
        pauseFor: pauseFor,
        listenFor: listenFor,
        contextualPhrases: const ['stop', 'play', 'start', 'pause'],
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
    Duration pauseFor = const Duration(seconds: 8),
    Duration listenFor = const Duration(seconds: 60),
  }) async {}

  @override
  Future<void> detener() async {}
}

/// Escucha permanente mientras el reproductor está abierto y traduce frases
/// como «stop» / «play» en comandos de pausa y reanudación.
///
/// El reconocimiento se reinicia automáticamente después de cada silencio o
/// error transitorio: Android cierra la sesión cuando deja de detectar voz.
/// Las sesiones se mantienen abiertas varios segundos (y los reinicios se
/// espacian) para no disparar el pitido del sistema a cada momento.
class VoiceCommandService {
  static const MethodChannel _canal = MethodChannel(
    'com.example.yoga_app/voice_commands',
  );
  static const Duration _reinicio = Duration(seconds: 2);
  static const Duration _reinicioTrasComando = Duration(seconds: 4);
  static const Duration _reinicioError = Duration(seconds: 6);
  static const Duration _dedupe = Duration(milliseconds: 3000);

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
  /// Las palabras en español que son ambiguas («para», «sigue»…) solo cuentan
  /// si se dicen solas, para no pausar cuando la voz lee una descripción.
  static VoiceCommand? comandoDesdeTexto(String texto) {
    const equivalencias = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
      'ñ': 'n',
    };
    final normalizado = texto
        .toLowerCase()
        .split('')
        .map((caracter) => equivalencias[caracter] ?? caracter)
        .join()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .trim();
    if (normalizado.isEmpty) return null;
    final palabras = normalizado
        .split(RegExp(r'\s+'))
        .where((palabra) => palabra.isNotEmpty)
        .toList();

    const pausaClara = {'stop', 'pause', 'estop', 'halt'};
    const reanudarClaro = {'play', 'start', 'resume'};
    var ultimaPausa = -1;
    var ultimoPlay = -1;
    for (var i = 0; i < palabras.length; i++) {
      if (pausaClara.contains(palabras[i])) ultimaPausa = i;
      if (reanudarClaro.contains(palabras[i])) ultimoPlay = i;
    }
    if (ultimaPausa >= 0 || ultimoPlay >= 0) {
      return ultimaPausa > ultimoPlay ? VoiceCommand.pause : VoiceCommand.play;
    }

    if (palabras.length != 1) return null;
    const pausaUnica = {'para', 'pausa', 'pare', 'deten', 'alto'};
    const reanudarUnico = {'reanuda', 'reanua', 'continua', 'sigue'};
    if (pausaUnica.contains(palabras.first)) return VoiceCommand.pause;
    if (reanudarUnico.contains(palabras.first)) return VoiceCommand.play;
    return null;
  }

  /// Los comandos son palabras en inglés: pedir `es-US` hacía que el motor las
  /// transcribiera mal. Se usa `en-US` cuando el dispositivo lo tiene.
  String _localeIdParaComandos() {
    for (final locale in PlatformDispatcher.instance.locales) {
      if (locale.languageCode.toLowerCase() == 'en') {
        return locale.toLanguageTag();
      }
    }
    return 'en-US';
  }

  Future<void> _silenciarPitidosDelSistema() async {
    if (kIsWeb) return;
    try {
      await _canal.invokeMethod<void>('muteSystem');
    } catch (_) {
      // Sin canal nativo (Web/tests) no hay pitido que silenciar.
    }
  }

  Future<void> _restaurarPitidosDelSistema() async {
    if (kIsWeb) return;
    try {
      await _canal.invokeMethod<void>('unmuteSystem');
    } catch (_) {}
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
    await _silenciarPitidosDelSistema();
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
        localeId: _localeIdParaComandos(),
      );
    } catch (_) {
      _escuchaSolicitada = false;
      _programarReinicio(_reinicioError);
    }
  }

  void _onResultado(String texto, bool esFinal) {
    if (!_activo) return;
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
    _programarReinicio();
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

  void _programarReinicio([Duration? retardo]) {
    final recienHuboComando =
        _ultimoComandoEn != null &&
        DateTime.now().difference(_ultimoComandoEn!) < _dedupe;
    final espera =
        retardo ?? (recienHuboComando ? _reinicioTrasComando : _reinicio);
    _reinicioTimer?.cancel();
    if (!_activo) return;
    _reinicioTimer = Timer(espera, () {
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
    await _restaurarPitidosDelSistema();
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
