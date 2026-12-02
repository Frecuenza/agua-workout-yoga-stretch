import 'dart:async';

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
    Duration pauseFor = const Duration(milliseconds: 800),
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
    Duration pauseFor = const Duration(milliseconds: 800),
  }) async {
    // Ojo: en speech_to_text 7.x `listen()` devuelve `void`; el resultado de
    // inicio no se puede leer como bool. Si falla lanza una excepción, que el
    // servicio captura y reintenta. Antes se comprobaba el valor de retorno y
    // eso hacía que cada escucha se tratara como fallida, generando reinicios
    // encimados y una detección intermitente.
    // Sin `listenFor`: la sesión termina por silencio/error, nunca a mitad de
    // una frase por un temporizador fijo.
    await _speech.listen(
      onResult: (resultado) =>
          onResultado(resultado.recognizedWords, resultado.finalResult),
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        partialResults: true,
        listenMode: ListenMode.confirmation,
        localeId: localeId,
        pauseFor: pauseFor,
        contextualPhrases: const [
          'stop',
          'play',
          'start',
          'pause',
          'resume',
          'estop',
        ],
      ),
    );
  }

  @override
  Future<void> detener() => _speech.cancel();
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
    Duration pauseFor = const Duration(milliseconds: 800),
  }) async {}

  @override
  Future<void> detener() async {}
}

/// Escucha permanente mientras el reproductor está abierto y traduce frases
/// como «stop» / «play» en comandos de pausa y reanudación.
///
/// El reconocimiento se reinicia casi de inmediato después de cada silencio,
/// error u orden: Android cierra la sesión cuando deja de detectar voz y
/// cualquier hueco hace que se pierda la palabra que se dice justo en ese
/// momento. Además, al reconocer una orden se corta la sesión en el acto (en
/// lugar de esperar a que el plugin avise que terminó), porque esa espera era
/// la principal causa de que «play» después de «stop» no se detectara. El
/// pitido del reconocedor está silenciado mientras la escucha está activa.
class VoiceCommandService {
  static const MethodChannel _canal = MethodChannel(
    'com.example.yoga_app/voice_commands',
  );
  static const Duration _reinicio = Duration(milliseconds: 120);
  static const Duration _reinicioError = Duration(milliseconds: 500);
  static const Duration _reinicioPermanente = Duration(seconds: 5);
  static const Duration _reinicioBusy = Duration(milliseconds: 250);
  static const Duration _dedupe = Duration(seconds: 2);
  static const Duration _pauseFor = Duration(milliseconds: 800);
  static const Duration _vigilanciaDuracion = Duration(milliseconds: 1200);

  final SpeechRecognizer _recognizer;
  final StreamController<VoiceCommand> _controller =
      StreamController<VoiceCommand>.broadcast(sync: true);

  Timer? _reinicioTimer;
  Timer? _vigilancia;
  bool _activo = false;
  bool _inicializado = false;
  bool _escuchaSolicitada = false;
  bool _permisoMicrofonoSolicitado = false;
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

    const pausaClara = {
      'stop',
      'pause',
      'estop',
      'estap',
      'stap',
      'stopa',
      'paus',
      'halt',
    };
    const reanudarClaro = {
      'play',
      'start',
      'resume',
      'plei',
      'plai',
      'pley',
      'continue',
    };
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
    // Palabras en español que también aparecen en descripciones: solo cuentan
    // si el usuario dijo exactamente esa palabra, para no pausar por error
    // cuando la voz del workout lee una frase.
    const pausaUnica = {
      'para',
      'pausa',
      'pare',
      'deten',
      'detente',
      'detener',
      'parar',
      'alto',
      'basta',
      'top',
    };
    const reanudarUnico = {
      'reanuda',
      'reanua',
      'continua',
      'sigue',
      'continuar',
      'seguir',
      'reanudar',
      'arranca',
      'arrancar',
    };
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

  /// En Android 14+ el servicio en primer plano con tipo `microphone` exige
  /// `RECORD_AUDIO` concedido. Se pide aquí antes de que el reconocedor intente
  /// abrir el micrófono (también con la pantalla apagada).
  Future<bool> _pedirPermisoMicrofono() async {
    if (kIsWeb || _permisoMicrofonoSolicitado) return true;
    try {
      final concedido = await _canal.invokeMethod<bool>('requestRecordAudio');
      // En tests/Web no hay canal nativo: se continúa con el reconocedor inyectado.
      if (concedido == false) return false;
    } catch (_) {
      // Sin canal nativo no hay permiso que pedir.
    }
    _permisoMicrofonoSolicitado = true;
    return true;
  }

  /// Pide permiso de micrófono (si hace falta) y empieza a escuchar.
  /// Devuelve `false` en Web o si el usuario rechaza el permiso.
  Future<bool> iniciar() async {
    if (kIsWeb) return false;
    if (_activo) return true;

    if (!await _pedirPermisoMicrofono()) {
      _activo = false;
      return false;
    }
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
        pauseFor: _pauseFor,
      );
      // El plugin espera `pauseFor` después de onEndOfSpeech antes de avisar
      // que terminó; si se deja actuar solo, hay una ventana muerta de casi un
      // segundo en la que no se escucha. La vigilancia corta la sesión un poco
      // después del silencio y la reinicia, reduciendo ese hueco.
      _reiniciarVigilancia();
    } catch (_) {
      _escuchaSolicitada = false;
      _programarReinicio(_reinicioError);
    }
  }

  void _reiniciarVigilancia() {
    _vigilancia?.cancel();
    if (!_activo || !_escuchaSolicitada) return;
    _vigilancia = Timer(_vigilanciaDuracion, () {
      if (!_activo || !_escuchaSolicitada) return;
      unawaited(_reiniciarSesion());
    });
  }

  void _onResultado(String texto, bool esFinal) {
    if (!_activo) return;
    // Mientras el usuario habla, se posterga el corte por silencio.
    _reiniciarVigilancia();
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

    // Al reconocer una orden se corta la sesión y se reinicia enseguida. Si se
    // deja terminar sola, el plugin espera `pauseFor` después de onEndOfSpeech
    // antes de avisar que terminó: durante esa espera no se escucha nada y la
    // siguiente orden (por ejemplo «play» después de «stop») se perdía.
    unawaited(_reiniciarSesion());
  }

  Future<void> _reiniciarSesion() async {
    _reinicioTimer?.cancel();
    _reinicioTimer = null;
    _vigilancia?.cancel();
    _vigilancia = null;
    _escuchaSolicitada = false;
    try {
      await _recognizer.detener();
    } catch (_) {
      // Si ya estaba detenido, el reinicio programado abajo lo retoma.
    }
    if (!_activo) return;
    _programarReinicio(_reinicio);
  }

  void _onStatus(String estado) {
    if (estado == SpeechToText.listeningStatus) {
      _escuchaSolicitada = true;
      _reiniciarVigilancia();
      return;
    }
    if (estado == SpeechToText.doneStatus ||
        estado == SpeechToText.notListeningStatus) {
      _escuchaSolicitada = false;
      _programarReinicio(_reinicio);
    }
  }

  void _onError(String mensaje, bool permanente) {
    _escuchaSolicitada = false;
    if (permanente) {
      _programarReinicio(_reinicioPermanente);
      return;
    }
    // «busy» suele ser el reconocedor que todavía está cerrando la sesión
    // anterior: conviene reintentar pronto para no perder la orden siguiente.
    final retardo = mensaje.toLowerCase().contains('busy')
        ? _reinicioBusy
        : _reinicioError;
    _programarReinicio(retardo);
  }

  void _programarReinicio(Duration retardo) {
    _reinicioTimer?.cancel();
    _vigilancia?.cancel();
    _vigilancia = null;
    if (!_activo) return;
    _reinicioTimer = Timer(retardo, () {
      unawaited(_escuchar());
    });
  }

  Future<void> detener() async {
    _activo = false;
    _reinicioTimer?.cancel();
    _reinicioTimer = null;
    _vigilancia?.cancel();
    _vigilancia = null;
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
