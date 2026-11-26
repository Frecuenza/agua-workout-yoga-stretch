import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:yoga_app/services/voice_command_service.dart';

class _RecognizerFalso implements SpeechRecognizer {
  void Function(String texto, bool esFinal)? _onResultado;
  void Function(String estado)? _onStatus;

  bool inicializara = true;
  int inicializaciones = 0;
  int escuchas = 0;
  int detenciones = 0;
  String? localeId;

  @override
  Future<bool> inicializar({
    required void Function(String mensaje, bool permanente) onError,
    required void Function(String estado) onStatus,
  }) async {
    inicializaciones++;
    _onStatus = onStatus;
    return inicializara;
  }

  @override
  Future<void> escuchar({
    required void Function(String texto, bool esFinal) onResultado,
    required String localeId,
  }) async {
    escuchas++;
    this.localeId = localeId;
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
    expect(VoiceCommandService.comandoDesdeTexto('play'), VoiceCommand.play);
    expect(
      VoiceCommandService.comandoDesdeTexto('start workout'),
      VoiceCommand.play,
    );
    expect(
      VoiceCommandService.comandoDesdeTexto('resume, please'),
      VoiceCommand.play,
    );
    expect(VoiceCommandService.comandoDesdeTexto('sentadillas'), isNull);
  });

  test(
    'escucha, emite comandos y se reinicia al terminar una sesión',
    () async {
      final recognizer = _RecognizerFalso();
      final servicio = VoiceCommandService(recognizer: recognizer);
      final comandos = <VoiceCommand>[];
      servicio.commands.listen(comandos.add);

      expect(await servicio.iniciar(), isTrue);
      expect(recognizer.inicializaciones, 1);
      expect(recognizer.escuchas, 1);
      expect(recognizer.localeId, isNotEmpty);

      recognizer.decir('stop', esFinal: false);
      expect(comandos, isEmpty);

      recognizer.decir('Stop');
      recognizer.decir('stop workout'); // duplicado: no debe repetirse
      recognizer.decir('hola');
      expect(comandos, [VoiceCommand.pause]);

      recognizer.decir('play');
      expect(comandos, [VoiceCommand.pause, VoiceCommand.play]);

      recognizer.terminar();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(recognizer.escuchas, 2);

      await servicio.detener();
      recognizer.decir('play');
      expect(comandos, hasLength(2));
      expect(recognizer.detenciones, 1);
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
