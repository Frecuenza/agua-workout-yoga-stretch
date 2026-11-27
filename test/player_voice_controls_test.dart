import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/beep_service.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/voice_command_service.dart';
import 'package:yoga_app/services/workout_service.dart';

class _VozFalsa extends VoiceCommandService {
  final StreamController<VoiceCommand> _controller =
      StreamController<VoiceCommand>.broadcast();

  int inicios = 0;
  int detenciones = 0;

  _VozFalsa() : super(recognizer: const NoOpSpeechRecognizer());

  @override
  Stream<VoiceCommand> get commands => _controller.stream;

  void decir(VoiceCommand comando) => _controller.add(comando);

  @override
  Future<bool> iniciar() async {
    inicios++;
    return true;
  }

  @override
  Future<void> detener() async {
    detenciones++;
  }
}

class _BeepSpy extends BeepService {
  final List<String> llamadas = [];

  @override
  Future<void> aviso() async => llamadas.add('aviso');

  @override
  Future<void> repeticion() async => llamadas.add('repeticion');

  @override
  Future<void> fin() async => llamadas.add('fin');

  @override
  Future<void> confirmacion() async => llamadas.add('confirmacion');
}

Future<ConfigService> _armarPlayer(
  WidgetTester tester,
  _VozFalsa voz, {
  int descansoSegundos = 0,
  BeepService? beeps,
}) async {
  final beepService = beeps ?? _BeepSpy();
  SharedPreferences.setMockInitialValues({});
  final config = ConfigService();
  await config.ready;

  final rutinas = RutinaService();
  await rutinas.ready;
  await rutinas.addRutina(
    Rutina(id: 'r', nombre: 'Sentadillas', duracion: 30, repeticiones: 0),
  );
  final workouts = WorkoutService();
  await workouts.ready;

  final workout = Workout(
    id: 'w',
    nombre: 'Piernas',
    rutinaIds: const ['r'],
    descansoSegundos: descansoSegundos,
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: rutinas),
        ChangeNotifierProvider.value(value: workouts),
        ChangeNotifierProvider.value(value: config),
        Provider<TtsService>.value(value: TtsService(config: config)),
      ],
      child: MaterialApp(
        home: WorkoutPlayerScreen(
          workout: workout,
          voiceCommands: voz,
          beeps: beepService,
        ),
      ),
    ),
  );
  await tester.pump();
  return config;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el reproductor empieza a escuchar comandos de voz', (
    tester,
  ) async {
    final voz = _VozFalsa();
    await _armarPlayer(tester, voz);

    expect(voz.inicios, 1);
    expect(find.textContaining('«stop» pausa'), findsOneWidget);
  });

  testWidgets('stop pausa y play reanuda desde la voz', (tester) async {
    final voz = _VozFalsa();
    await _armarPlayer(tester, voz, descansoSegundos: 6);

    expect(find.text('Pausar'), findsOneWidget);
    voz.decir(VoiceCommand.pause);
    await tester.pump();
    await tester.pump();
    expect(find.text('Reanudar'), findsOneWidget);

    voz.decir(VoiceCommand.play);
    await tester.pump();
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
  });

  testWidgets('el pitido de confirmación suena solo si cambia el estado', (
    tester,
  ) async {
    final voz = _VozFalsa();
    final beeps = _BeepSpy();
    await _armarPlayer(tester, voz, beeps: beeps);

    expect(beeps.llamadas, isEmpty);

    // Ya está reproduciendo: un «play» repetido no confirma ni cambia nada.
    voz.decir(VoiceCommand.play);
    await tester.pump();
    await tester.pump();
    expect(beeps.llamadas, isEmpty);

    voz.decir(VoiceCommand.pause);
    await tester.pump();
    await tester.pump();
    expect(beeps.llamadas, ['confirmacion']);

    // Un «stop» repetido (ya pausado) tampoco vuelve a sonar.
    voz.decir(VoiceCommand.pause);
    await tester.pump();
    await tester.pump();
    expect(beeps.llamadas, ['confirmacion']);

    voz.decir(VoiceCommand.play);
    await tester.pump();
    await tester.pump();
    expect(beeps.llamadas, ['confirmacion', 'confirmacion']);
  });

  testWidgets('desactivar la opción suelta el micrófono al instante', (
    tester,
  ) async {
    final voz = _VozFalsa();
    final config = await _armarPlayer(tester, voz);

    expect(voz.inicios, 1);
    expect(find.textContaining('«stop» pausa'), findsOneWidget);

    await config.setComandosVoz(false);
    await tester.pump();
    expect(voz.detenciones, 1);
    expect(find.textContaining('«stop» pausa'), findsNothing);

    await config.setComandosVoz(true);
    await tester.pump();
    expect(voz.inicios, 2);
  });

  testWidgets('salir deja de escuchar el micrófono', (tester) async {
    final voz = _VozFalsa();
    await _armarPlayer(tester, voz);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutPlayerScreen), findsNothing);
    expect(voz.detenciones, greaterThanOrEqualTo(1));
  });
}
