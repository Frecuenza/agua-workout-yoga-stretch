import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:yoga_app/services/voice_command_service.dart';

class _RecognizerFalso implements SpeechRecognizer {
  void Function(String texto, bool esFinal)? _onResultado;
  void Function(String estado)? _onStatus;
  void Function(String mensaje, bool permanente)? _onError;

  bool inicializara = true;
  int inicializaciones = 0;
  int escuchas = 0;
  int detenciones = 0;
  String? localeId;
  Duration? pauseFor;

  @override
  Future<bool> inicializar({
    required void Function(String mensaje, bool permanente) onError,
    required void Function(String estado) onStatus,
  }) async {
    inicializaciones++;
    _onStatus = onStatus;
    _onError = onError;
    return inicializara;
  }

  @override
  Future<void> escuchar({
    required void Function(String texto, bool esFinal) onResultado,
    required String localeId,
    Duration pauseFor = const Duration(milliseconds: 800),
  }) async {
    escuchas++;
    this.localeId = localeId;
    this.pauseFor = pauseFor;
    _onResultado = onResultado;
    _onStatus?.call(SpeechToText.listeningStatus);
  }

  @override
  Future<void> detener() async {
    detenciones++;
    _onStatus?.call(SpeechToText.doneStatus);
  }

  void decir(String texto, {bool esFinal = true}) {
    _onResultado?.call(texto, esFinal);
  }

  void terminar() => _onStatus?.call(SpeechToText.doneStatus);

  void error(String mensaje, {bool permanente = false}) =>
      _onError?.call(mensaje, permanente);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reconoce stop/play en palabras sueltas y frases cortas', () {
    expect(VoiceCommandService.comandoDesdeTexto('stop'), VoiceCommand.pause);
    expect(VoiceCommandService.comandoDesdeTexto('Stop!'), VoiceCommand.pause);
    expect(
      VoiceCommandService.comandoDesdeTexto('ok pause workout'),
      VoiceCommand.pause,
    );
    expect(VoiceCommandService.comandoDesdeTexto('estop'), VoiceCommand.pause);
    expect(VoiceCommandService.comandoDesdeTexto('estap'), VoiceCommand.pause);
    expect(VoiceCommandService.comandoDesdeTexto('stap'), VoiceCommand.pause);
    expect(VoiceCommandService.comandoDesdeTexto('play'), VoiceCommand.play);
    expect(
      VoiceCommandService.comandoDesdeTexto('start workout'),
      VoiceCommand.play,
    );
    expect(
      VoiceCommandService.comandoDesdeTexto('resume, please'),
      VoiceCommand.play,
    );
    expect(VoiceCommandService.comandoDesdeTexto('plei'), VoiceCommand.play);
    expect(VoiceCommandService.comandoDesdeTexto('plai'), VoiceCommand.play);
    expect(VoiceCommandService.comandoDesdeTexto('pley'), VoiceCommand.play);
    expect(VoiceCommandService.comandoDesdeTexto('sentadillas'), isNull);
  });

  test('acepta español solo cuando se dice la palabra suelta', () {
    expect(VoiceCommandService.comandoDesdeTexto('para'), VoiceCommand.pause);
    expect(VoiceCommandService.comandoDesdeTexto('reanúa'), VoiceCommand.play);
    expect(
      VoiceCommandService.comandoDesdeTexto('detente'),
      VoiceCommand.pause,
    );
    expect(
      VoiceCommandService.comandoDesdeTexto('continuar'),
      VoiceCommand.play,
    );
    // "para" dentro de una descripción no debe pausar el workout.
    expect(VoiceCommandService.comandoDesdeTexto('para la postura'), isNull);
  });

  test('usa inglés y resultados parciales para reaccionar rápido', () async {
    final recognizer = _RecognizerFalso();
    final servicio = VoiceCommandService(recognizer: recognizer);
    final comandos = <VoiceCommand>[];
    servicio.commands.listen(comandos.add);

    expect(await servicio.iniciar(), isTrue);
    expect(recognizer.inicializaciones, 1);
    expect(recognizer.escuchas, 1);
    expect(recognizer.localeId, 'en-US');
    expect(recognizer.pauseFor, const Duration(milliseconds: 800));

    // Un resultado parcial ya alcanza para pausar, sin esperar al final.
    recognizer.decir('stop', esFinal: false);
    recognizer.decir('stop workout'); // duplicado: no debe repetirse
    recognizer.decir('hola');
    expect(comandos, [VoiceCommand.pause]);

    // Distinto comando dentro del plazo de deduplicación sí se acepta.
    recognizer.decir('play');
    expect(comandos, [VoiceCommand.pause, VoiceCommand.play]);

    await servicio.detener();
    recognizer.decir('play');
    expect(comandos, hasLength(2));
    expect(recognizer.detenciones, greaterThanOrEqualTo(1));
    servicio.dispose();
  });

  test('reinicia enseguida tras un silencio sin dejar hueco', () async {
    final recognizer = _RecognizerFalso();
    final servicio = VoiceCommandService(recognizer: recognizer);

    expect(await servicio.iniciar(), isTrue);
    recognizer.terminar();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(recognizer.escuchas, 2);

    await servicio.detener();
    servicio.dispose();
  });

  test('al reconocer una orden reinicia la escucha para no quedar en la '
      'ventana muerta del plugin', () async {
    final recognizer = _RecognizerFalso();
    final servicio = VoiceCommandService(recognizer: recognizer);
    final comandos = <VoiceCommand>[];
    servicio.commands.listen(comandos.add);

    expect(await servicio.iniciar(), isTrue);
    recognizer.decir('stop', esFinal: false);
    expect(comandos, [VoiceCommand.pause]);

    // La sesión se corta y vuelve a escuchar sola en pocos milisegundos.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(recognizer.escuchas, 2);

    // La siguiente orden se reconoce en la sesión nueva.
    recognizer.decir('play', esFinal: false);
    expect(comandos, [VoiceCommand.pause, VoiceCommand.play]);

    await servicio.detener();
    servicio.dispose();
  });

  test(
    'un error temporal reintenta rápido y uno busy más rápido aún',
    () async {
      final recognizer = _RecognizerFalso();
      final servicio = VoiceCommandService(recognizer: recognizer);

      expect(await servicio.iniciar(), isTrue);
      recognizer.error('error_network');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      // 500 ms de espera: todavía no volvió a escuchar.
      expect(recognizer.escuchas, 1);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(recognizer.escuchas, 2);

      recognizer.error('error_busy');
      await Future<void>.delayed(const Duration(milliseconds: 320));
      expect(recognizer.escuchas, 3);

      await servicio.detener();
      servicio.dispose();
    },
  );

  test('no escucha si el reconocedor no se pudo inicializar', () async {
    final recognizer = _RecognizerFalso()..inicializara = false;
    final servicio = VoiceCommandService(recognizer: recognizer);

    expect(await servicio.iniciar(), isFalse);
    expect(recognizer.escuchas, 0);
    servicio.dispose();
  });
}
