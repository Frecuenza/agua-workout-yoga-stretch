import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga_app/models/rutina.dart';
import 'package:yoga_app/models/workout.dart';
import 'package:yoga_app/screens/workout_player_screen.dart';
import 'package:yoga_app/services/config_service.dart';
import 'package:yoga_app/services/media_controls_service.dart';
import 'package:yoga_app/services/rutina_service.dart';
import 'package:yoga_app/services/tts_service.dart';
import 'package:yoga_app/services/workout_service.dart';

class _MediaFalso extends MediaControlsService {
  final StreamController<MediaCommand> _controller =
      StreamController<MediaCommand>.broadcast();

  int inicios = 0;
  int actualizaciones = 0;
  int detenciones = 0;

  @override
  Stream<MediaCommand> get commands => _controller.stream;

  void emitir(MediaCommand comando) => _controller.add(comando);

  @override
  Future<void> iniciar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {
    inicios++;
  }

  @override
  Future<void> actualizar({
    required String titulo,
    required String subtitulo,
    required bool reproduciendo,
  }) async {
    actualizaciones++;
  }

  @override
  Future<void> detener() async {
    detenciones++;
  }
}

Future<void> _armarPlayer(WidgetTester tester, _MediaFalso media) async {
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
    descansoSegundos: 6,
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
        home: WorkoutPlayerScreen(workout: workout, mediaControls: media),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el reproductor inicia los controles externos', (tester) async {
    final media = _MediaFalso();
    await _armarPlayer(tester, media);

    expect(media.inicios, 1);
  });

  testWidgets('pausa y reanuda desde la pantalla bloqueada', (tester) async {
    final media = _MediaFalso();
    await _armarPlayer(tester, media);

    expect(find.text('Pausar'), findsOneWidget);
    media.emitir(MediaCommand.pause);
    await tester.pump();
    await tester.pump();
    expect(find.text('Reanudar'), findsOneWidget);

    media.emitir(MediaCommand.play);
    await tester.pump();
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
    expect(media.actualizaciones, greaterThanOrEqualTo(2));
  });

  testWidgets('salir detiene los controles externos', (tester) async {
    final media = _MediaFalso();
    await _armarPlayer(tester, media);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutPlayerScreen), findsNothing);
    expect(media.detenciones, greaterThanOrEqualTo(1));
  });
}
